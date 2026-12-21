"""Zero-dependency pure-Python QR code generator and terminal Unicode renderer."""

from __future__ import annotations

import ipaddress
import socket
from collections.abc import Iterable

# GF(256) lookup tables for Reed-Solomon over x^8 + x^4 + x^3 + x^2 + 1 (0x11d).
_GF_EXP = [0] * 512
_GF_LOG = [0] * 256


def _init_gf() -> None:
    x = 1
    for i in range(255):
        _GF_EXP[i] = x
        _GF_LOG[x] = i
        x <<= 1
        if x & 0x100:
            x ^= 0x11D
    for i in range(255, 512):
        _GF_EXP[i] = _GF_EXP[i - 255]


_init_gf()


def _gf_mul(a: int, b: int) -> int:
    if a == 0 or b == 0:
        return 0
    return _GF_EXP[_GF_LOG[a] + _GF_LOG[b]]


def _rs_generator_poly(degree: int) -> list[int]:
    poly = [1]
    for i in range(degree):
        next_poly = [0] * (len(poly) + 1)
        factor = _GF_EXP[i]
        for idx, coeff in enumerate(poly):
            next_poly[idx] ^= coeff
            next_poly[idx + 1] ^= _gf_mul(coeff, factor)
        poly = next_poly
    return poly


def _rs_remainder(data: list[int], ec_count: int) -> list[int]:
    gen = _rs_generator_poly(ec_count)
    reg = list(data) + [0] * ec_count
    for i in range(len(data)):
        lead = reg[i]
        if lead != 0:
            for j in range(1, len(gen)):
                reg[i + j] ^= _gf_mul(gen[j], lead)
    return reg[len(data) :]


# ISO/IEC 18004 parameters for Versions 1..6 at Error Correction Levels L and M:
# (version, ec_level) -> (data_codewords, ec_per_block, blocks_group1, data_per_block1, align_coords)
_QR_SPECS: dict[tuple[int, str], tuple[int, int, int, int, tuple[int, ...]]] = {
    (1, "M"): (16, 10, 1, 16, ()),
    (1, "L"): (19, 7, 1, 19, ()),
    (2, "M"): (28, 16, 1, 28, (6, 18)),
    (2, "L"): (34, 10, 1, 34, (6, 18)),
    (3, "M"): (44, 26, 1, 44, (6, 22)),
    (3, "L"): (55, 15, 1, 55, (6, 22)),
    (4, "M"): (64, 18, 2, 32, (6, 26)),
    (4, "L"): (80, 20, 1, 80, (6, 26)),
    (5, "M"): (86, 24, 2, 43, (6, 30)),
    (5, "L"): (108, 26, 1, 108, (6, 30)),
    (6, "M"): (108, 16, 4, 27, (6, 34)),
    (6, "L"): (136, 18, 2, 68, (6, 34)),
}

_EC_LEVEL_BITS = {"M": 0b00, "L": 0b01}


def _select_version(byte_len: int, ec_level: str) -> tuple[int, str]:
    level = ec_level.upper()
    if level not in ("L", "M"):
        raise ValueError(f"Unsupported EC level: {ec_level}")
    # Order preference: requested EC level across Versions 1..6, fallback to L if needed.
    candidates: list[tuple[int, str]] = [(v, level) for v in range(1, 7)]
    if level != "L":
        candidates.extend((v, "L") for v in range(1, 7))
    for ver, lvl in candidates:
        data_cw = _QR_SPECS[(ver, lvl)][0]
        # Byte mode overhead: 4-bit mode + 8-bit char count = 12 bits; +4 terminator -> fits if 2 + byte_len <= data_cw
        # (more precisely: 4 + 8 + 8*byte_len <= 8*data_cw => 12 + 8*byte_len <= 8*data_cw => 1.5 + byte_len <= data_cw)
        if 12 + 8 * byte_len <= 8 * data_cw:
            return ver, lvl
    raise ValueError(
        f"Payload too long ({byte_len} bytes) for pure-Python QR encoder v1-v6 (max 134 bytes)."
    )


def _encode_data_codewords(payload: bytes, data_cw: int) -> list[int]:
    bits: list[int] = []

    def push_bits(val: int, width: int) -> None:
        for shift in range(width - 1, -1, -1):
            bits.append((val >> shift) & 1)

    push_bits(0b0100, 4)  # Byte mode indicator
    push_bits(len(payload), 8)  # Character count indicator (V1..V9)
    for b in payload:
        push_bits(b, 8)

    capacity_bits = data_cw * 8
    terminator = min(4, capacity_bits - len(bits))
    bits.extend([0] * terminator)
    while len(bits) % 8 != 0:
        bits.append(0)

    out: list[int] = []
    for idx in range(0, len(bits), 8):
        val = 0
        for b in bits[idx : idx + 8]:
            val = (val << 1) | b
        out.append(val)

    pad_bytes = (0xEC, 0x11)
    pad_idx = 0
    while len(out) < data_cw:
        out.append(pad_bytes[pad_idx % 2])
        pad_idx += 1
    return out


def _interleave_codewords(
    data_codewords: list[int],
    version: int,
    ec_level: str,
) -> list[int]:
    _, ec_per_block, num_blocks, data_per_block, _ = _QR_SPECS[(version, ec_level)]
    data_blocks: list[list[int]] = []
    ec_blocks: list[list[int]] = []
    offset = 0
    for _ in range(num_blocks):
        block = data_codewords[offset : offset + data_per_block]
        offset += data_per_block
        data_blocks.append(block)
        ec_blocks.append(_rs_remainder(block, ec_per_block))

    interleaved: list[int] = []
    for i in range(data_per_block):
        for block in data_blocks:
            interleaved.append(block[i])
    for i in range(ec_per_block):
        for ec in ec_blocks:
            interleaved.append(ec[i])
    return interleaved


def _format_bits(ec_level: str, mask_id: int) -> int:
    data = (_EC_LEVEL_BITS[ec_level] << 3) | (mask_id & 0x07)
    rem = data << 10
    for bit in range(14, 9, -1):
        if rem & (1 << bit):
            rem ^= 0x537 << (bit - 10)
    raw = ((data << 10) | rem) ^ 0x5412
    return raw


def _mask_condition(mask_id: int, r: int, c: int) -> bool:
    if mask_id == 0:
        return (r + c) % 2 == 0
    if mask_id == 1:
        return r % 2 == 0
    if mask_id == 2:
        return c % 3 == 0
    if mask_id == 3:
        return (r + c) % 3 == 0
    if mask_id == 4:
        return ((r // 2) + (c // 3)) % 2 == 0
    if mask_id == 5:
        return ((r * c) % 2 + (r * c) % 3) == 0
    if mask_id == 6:
        return (((r * c) % 2 + (r * c) % 3) % 2) == 0
    return (((r + c) % 2 + (r * c) % 3) % 2) == 0


def _penalty_score(grid: list[list[bool]]) -> int:
    n = len(grid)
    penalty = 0

    # N1: 5+ consecutive same-color modules in rows and columns.
    for row in grid:
        run = 1
        for i in range(1, n):
            if row[i] == row[i - 1]:
                run += 1
            else:
                if run >= 5:
                    penalty += 3 + (run - 5)
                run = 1
        if run >= 5:
            penalty += 3 + (run - 5)

    for c in range(n):
        run = 1
        for r in range(1, n):
            if grid[r][c] == grid[r - 1][c]:
                run += 1
            else:
                if run >= 5:
                    penalty += 3 + (run - 5)
                run = 1
        if run >= 5:
            penalty += 3 + (run - 5)

    # N2: 2x2 blocks of identical color.
    for r in range(n - 1):
        for c in range(n - 1):
            v = grid[r][c]
            if grid[r][c + 1] == v and grid[r + 1][c] == v and grid[r + 1][c + 1] == v:
                penalty += 3

    # N3: finder-like 1:1:3:1:1 patterns with 4 light modules on either side.
    pat_a = (True, False, True, True, True, False, True, False, False, False, False)
    pat_b = (False, False, False, False, True, False, True, True, True, False, True)
    for r in range(n):
        row = grid[r]
        for c in range(n - 10):
            seg = tuple(row[c : c + 11])
            if seg in (pat_a, pat_b):
                penalty += 40
    for c in range(n):
        col = [grid[r][c] for r in range(n)]
        for r in range(n - 10):
            seg = tuple(col[r : r + 11])
            if seg in (pat_a, pat_b):
                penalty += 40

    # N4: dark module ratio deviation from 50%.
    dark = sum(1 for row in grid for cell in row if cell)
    percent = (dark * 100) // (n * n)
    prev_mult5 = (percent // 5) * 5
    next_mult5 = prev_mult5 + 5
    penalty += min(abs(prev_mult5 - 50) // 5, abs(next_mult5 - 50) // 5) * 10
    return penalty


def build_qr_matrix(text: str, *, ec_level: str = "M") -> list[list[bool]]:
    """Build a standard ISO/IEC 18004 QR boolean matrix (True = dark module)."""
    payload = text.encode("utf-8")
    version, effective_ec = _select_version(len(payload), ec_level)
    data_cw, _, _, _, align_coords = _QR_SPECS[(version, effective_ec)]
    size = version * 4 + 17

    data = _encode_data_codewords(payload, data_cw)
    codewords = _interleave_codewords(data, version, effective_ec)
    bitstream: list[int] = []
    for cw in codewords:
        for shift in range(7, -1, -1):
            bitstream.append((cw >> shift) & 1)
    # Remainder bits (7 for V2..V6, 0 for V1)
    if version >= 2:
        bitstream.extend([0] * 7)

    modules = [[False] * size for _ in range(size)]
    is_func = [[False] * size for _ in range(size)]

    def set_func(r: int, c: int, dark: bool) -> None:
        if 0 <= r < size and 0 <= c < size:
            modules[r][c] = dark
            is_func[r][c] = True

    def place_finder(top: int, left: int) -> None:
        for dr in range(-1, 8):
            for dc in range(-1, 8):
                r, c = top + dr, left + dc
                if not (0 <= r < size and 0 <= c < size):
                    continue
                if dr in (-1, 7) or dc in (-1, 7):
                    set_func(r, c, False)
                elif dr in (0, 6) or dc in (0, 6) or (2 <= dr <= 4 and 2 <= dc <= 4):
                    set_func(r, c, True)
                else:
                    set_func(r, c, False)

    place_finder(0, 0)
    place_finder(0, size - 7)
    place_finder(size - 7, 0)

    # Alignment patterns
    for ar in align_coords:
        for ac in align_coords:
            if (ar <= 8 and ac <= 8) or (ar <= 8 and ac >= size - 8) or (ar >= size - 8 and ac <= 8):
                continue
            for dr in range(-2, 3):
                for dc in range(-2, 3):
                    dark = max(abs(dr), abs(dc)) != 1
                    set_func(ar + dr, ac + dc, dark)

    # Timing patterns
    for i in range(8, size - 8):
        dark = i % 2 == 0
        set_func(6, i, dark)
        set_func(i, 6, dark)

    # Dark module
    set_func(size - 8, 8, True)

    # Reserve format info cells
    for i in range(9):
        if i != 6:
            set_func(8, i, False)
            set_func(i, 8, False)
    for i in range(size - 8, size):
        set_func(8, i, False)
    for i in range(size - 7, size):
        set_func(i, 8, False)

    # Place data bits in zig-zag columns from right to left (skipping column 6)
    bit_idx = 0
    col = size - 1
    upward = True
    while col > 0:
        if col == 6:
            col -= 1
        rows: Iterable[int] = range(size - 1, -1, -1) if upward else range(size)
        for r in rows:
            for dc in (0, -1):
                c = col + dc
                if not is_func[r][c]:
                    bit = bitstream[bit_idx] if bit_idx < len(bitstream) else 0
                    modules[r][c] = bool(bit)
                    bit_idx += 1
        upward = not upward
        col -= 2

    best_mask = 0
    best_score = 10**9
    best_grid: list[list[bool]] = modules

    for mask_id in range(8):
        candidate = [list(row) for row in modules]
        for r in range(size):
            for c in range(size):
                if not is_func[r][c] and _mask_condition(mask_id, r, c):
                    candidate[r][c] = not candidate[r][c]

        fmt = _format_bits(effective_ec, mask_id)
        # Write 15 format bits with MSB (bit 14) at k=0 and LSB (bit 0) at k=14.
        for k in range(6):
            bit = bool((fmt >> (14 - k)) & 1)
            candidate[8][k] = bit
            candidate[size - 1 - k][8] = bit
        bit6 = bool((fmt >> (14 - 6)) & 1)
        candidate[8][7] = bit6
        candidate[size - 7][8] = bit6
        bit7 = bool((fmt >> (14 - 7)) & 1)
        candidate[8][8] = bit7
        candidate[8][size - 8] = bit7
        bit8 = bool((fmt >> (14 - 8)) & 1)
        candidate[7][8] = bit8
        candidate[8][size - 7] = bit8
        for k in range(9, 15):
            bit = bool((fmt >> (14 - k)) & 1)
            candidate[14 - k][8] = bit
            candidate[8][size - 15 + k] = bit

        score = _penalty_score(candidate)
        if score < best_score:
            best_score = score
            best_mask = mask_id
            best_grid = candidate

    _ = best_mask
    return best_grid


def render_qr_terminal(text: str, *, quiet_zone: int = 2, invert: bool = False) -> str:
    """Render a compact Unicode half-block QR string suitable for macOS Terminal."""
    matrix = build_qr_matrix(text)
    n = len(matrix)
    padded_size = n + quiet_zone * 2
    # In dark terminals, white paper background modules look clearest when invert=False
    # maps dark QR module -> space (or dark pixel) and light quiet zone -> bright block,
    # OR explicit ANSI black-on-white. Using inverted=True is best on dark terminals,
    # while pure half-blocks work cleanly on both light and dark themes when dark='█' and light=' '.
    # Wait: phone cameras read high-contrast QR codes best with dark='█' on light terminal or
    # light='█' with dark=' ' on dark terminal! Using white quiet-zone '█' with invert=True
    # or ANSI black-on-white guarantees readability on BOTH light and dark Terminal profiles!
    padded = [[False] * padded_size for _ in range(padded_size)]
    for r in range(n):
        for c in range(n):
            padded[r + quiet_zone][c + quiet_zone] = matrix[r][c]

    lines: list[str] = []
    # Using ANSI white background + black foreground ensures phone cameras see black modules on crisp white paper!
    bg_white_fg_black = "\x1b[47;30m"
    reset = "\x1b[0m"
    for r in range(0, padded_size, 2):
        row_chars: list[str] = []
        top_row = padded[r]
        bot_row = padded[r + 1] if (r + 1) < padded_size else [False] * padded_size
        for c in range(padded_size):
            top = not top_row[c] if invert else top_row[c]
            bot = not bot_row[c] if invert else bot_row[c]
            if top and bot:
                row_chars.append("█")
            elif top and not bot:
                row_chars.append("▀")
            elif not top and bot:
                row_chars.append("▄")
            else:
                row_chars.append(" ")
        lines.append(f"{bg_white_fg_black}{''.join(row_chars)}{reset}")
    return "\n".join(lines)


def render_qr_svg(text: str, *, quiet_zone: int = 4, module_size: int = 8) -> str:
    """Render a crisp, high-contrast standalone SVG QR code."""
    matrix = build_qr_matrix(text)
    n = len(matrix)
    total = n + quiet_zone * 2
    px = total * module_size
    m = module_size
    parts: list[str] = []
    for r, row in enumerate(matrix):
        y = (r + quiet_zone) * m
        for c, dark in enumerate(row):
            if dark:
                x = (c + quiet_zone) * m
                parts.append(f"M{x},{y}h{m}v{m}h-{m}z")
    path_data = "".join(parts)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {px} {px}" '
        f'width="{px}" height="{px}" shape-rendering="crispEdges" '
        f'role="img" aria-label="Código QR de conexión Kandly">'
        f'<rect width="{px}" height="{px}" fill="#ffffff"/>'
        f'<path d="{path_data}" fill="#1f1c1a"/>'
        f"</svg>"
    )


def get_lan_ipv4(preferred_host: str | None = None) -> str:
    """Detect the Mac's primary LAN IPv4 address for iPad local Wi-Fi connections."""
    if preferred_host and preferred_host not in ("0.0.0.0", "127.0.0.1", "localhost", "::"):
        return preferred_host

    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        # UDP connect does not send packets, just queries the OS routing table.
        sock.connect(("10.255.255.255", 1))
        candidate = str(sock.getsockname()[0])
        ip = ipaddress.ip_address(candidate)
        if not ip.is_loopback and not ip.is_link_local:
            return candidate
    except OSError:
        pass
    finally:
        sock.close()

    try:
        hostname = socket.gethostname()
        for info in socket.getaddrinfo(hostname, None, socket.AF_INET):
            addr = str(info[4][0])
            ip = ipaddress.ip_address(addr)
            if not ip.is_loopback and not ip.is_link_local:
                return addr
    except OSError:
        pass

    return "127.0.0.1"


def build_kandly_connect_uri(host: str, port: int, token: str | None = None) -> str:
    """Build the QR deep-link URI understood by Kandly iPad scanner."""
    base = f"kandly://connect?url=http://{host}:{port}"
    if token and token.strip():
        return f"{base}&token={token.strip()}"
    return base
