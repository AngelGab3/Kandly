"""CollaNote (.cnote / .cpage) and PDF incremental ingest & high-DPI rasterizer."""

from __future__ import annotations

import base64
import hashlib
import json
import os
import struct
import zipfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import pymupdf as fitz  # PyMuPDF
from PIL import Image, ImageDraw

from studio_worker.config import AppConfig
from studio_worker.ingest.state_db import StateDB

# macOS BSD flag indicating an iCloud file whose contents are evicted (dataless).
# Opening such a file synchronously triggers a blocking iCloud download.
SF_DATALESS = 0x40000000

CREAM_BG_RGB = (251, 248, 241)
DARK_PAPER_RGB = (26, 26, 26)


@dataclass(slots=True)
class StrokePoint:
    x: float
    y: float
    width: float
    timestamp: float = 0.0


@dataclass(slots=True)
class StrokeStyle:
    base_width: float = 3.0
    r: float = 0.0
    g: float = 0.0
    b: float = 0.0
    a: float = 1.0
    tool_type: int = 1

    @property
    def is_highlighter(self) -> bool:
        return self.tool_type == 27 or self.a < 0.95

    @property
    def rgb_tuple(self) -> tuple[int, int, int]:
        return (
            max(0, min(255, int(round(self.r * 255)))),
            max(0, min(255, int(round(self.g * 255)))),
            max(0, min(255, int(round(self.b * 255)))),
        )


@dataclass(slots=True)
class Stroke:
    uuid: str
    points: list[StrokePoint]
    style: StrokeStyle


@dataclass(slots=True)
class SourceItem:
    source_type: str  # "collanote" | "pdf_inbox"
    path: Path
    relative_name: str
    status: str  # "local_ready" | "excluded" | "cloud_evicted" | "invalid"
    page_count: int = 0
    total_strokes: int = 0
    changed_pages: list[str] = field(default_factory=list)


def is_cloud_evicted(path: Path) -> bool:
    """Return True if macOS reports the file as iCloud dataless (not downloaded locally)."""
    try:
        st = os.stat(path)
    except OSError:
        return False
    return bool(getattr(st, "st_flags", 0) & SF_DATALESS)


def should_skip_icloud_file(path: Path, cfg: AppConfig) -> bool:
    """Skip dataless iCloud files only when on-demand materialization is off or file exceeds limit."""
    if not is_cloud_evicted(path):
        return False
    if not cfg.sources.allow_icloud_ondemand:
        return True
    try:
        size_mb = os.stat(path).st_size / (1024 * 1024)
        return size_mb > cfg.sources.max_ondemand_mb
    except OSError:
        return True


def _matches_exclusion(rel_path: str, exclude_patterns: list[str]) -> bool:
    normalized = rel_path.replace("\\", "/")
    parts = set(normalized.split("/"))
    for pat in exclude_patterns:
        if pat in parts or pat in normalized:
            return True
    return False


def _read_varint(buf: bytes, pos: int) -> tuple[int, int]:
    result = 0
    shift = 0
    while pos < len(buf):
        b = buf[pos]
        pos += 1
        result |= (b & 0x7F) << shift
        if not (b & 0x80):
            return result, pos
        shift += 7
    raise ValueError("Truncated varint in protobuf buffer")


def _parse_proto_fields(buf: bytes) -> dict[tuple[int, int], list[Any]]:
    """Minimal dependency-free Protobuf wire-format decoder."""
    pos = 0
    fields: dict[tuple[int, int], list[Any]] = {}
    length = len(buf)
    while pos < length:
        tag, pos = _read_varint(buf, pos)
        field_num = tag >> 3
        wire_type = tag & 0x07
        if wire_type == 0:
            val, pos = _read_varint(buf, pos)
        elif wire_type == 1:
            if pos + 8 > length:
                break
            val = struct.unpack("<d", buf[pos : pos + 8])[0]
            pos += 8
        elif wire_type == 2:
            sublen, pos = _read_varint(buf, pos)
            if pos + sublen > length:
                break
            val = buf[pos : pos + sublen]
            pos += sublen
        elif wire_type == 5:
            if pos + 4 > length:
                break
            val = struct.unpack("<f", buf[pos : pos + 4])[0]
            pos += 4
        else:
            break
        fields.setdefault((field_num, wire_type), []).append(val)
    return fields


def decode_dk_drawing(dk_drawing_b64_list: list[str]) -> list[Stroke]:
    """Decode CollaNote `_dkDrawing` Base64 protobuf blobs into Stroke objects."""
    strokes: list[Stroke] = []
    for blob_b64 in dk_drawing_b64_list:
        if not blob_b64:
            continue
        raw = base64.b64decode(blob_b64)
        top = _parse_proto_fields(raw)
        for stroke_raw in top.get((1, 2), []):
            sf = _parse_proto_fields(stroke_raw)
            uuid_bytes = sf.get((1, 2), [b""])[0]
            stroke_uuid = uuid_bytes.decode("utf-8", errors="replace")

            style = StrokeStyle()
            brush_list = sf.get((3, 2), [])
            if brush_list:
                bf = _parse_proto_fields(brush_list[0])
                style.base_width = float(bf.get((1, 5), [3.0])[0])
                style.tool_type = int(bf.get((3, 0), [1])[0])
                color_list = bf.get((2, 2), [])
                if color_list:
                    cf = _parse_proto_fields(color_list[0])
                    style.r = float(cf.get((1, 5), [0.0])[0])
                    style.g = float(cf.get((2, 5), [0.0])[0])
                    style.b = float(cf.get((3, 5), [0.0])[0])
                    style.a = float(cf.get((4, 5), [1.0])[0])

            points: list[StrokePoint] = []
            for pt_raw in sf.get((2, 2), []):
                pf = _parse_proto_fields(pt_raw)
                if (1, 5) not in pf or (2, 5) not in pf:
                    continue
                points.append(
                    StrokePoint(
                        x=float(pf[(1, 5)][0]),
                        y=float(pf[(2, 5)][0]),
                        width=float(pf.get((3, 5), [style.base_width])[0]),
                        timestamp=float(pf.get((4, 1), [0.0])[0]),
                    )
                )

            if points:
                strokes.append(Stroke(uuid=stroke_uuid, points=points, style=style))
    return strokes


def _sorted_cpage_names(namelist: list[str]) -> list[str]:
    cpages = [n for n in namelist if n.endswith(".cpage")]

    def _sort_key(name: str) -> tuple[int, str]:
        stem = name[:-6]
        return (0, f"{int(stem):08d}") if stem.isdigit() else (1, name)

    return sorted(cpages, key=_sort_key)


def _read_cnote_metadata(zf: zipfile.ZipFile) -> dict[str, Any]:
    meta_entries = [n for n in zf.namelist() if n.endswith(".cnote")]
    if not meta_entries:
        return {}
    try:
        return json.loads(zf.read(meta_entries[0]).decode("utf-8"))
    except Exception:
        return {}


def scan_sources(
    cfg: AppConfig,
    state_db: StateDB | None = None,
    include_excluded: bool = False,
) -> list[SourceItem]:
    """Scan CollaNote iCloud directory and inbox_pdfs/ without downloading evicted files."""
    items: list[SourceItem] = []

    collanote_dir = cfg.sources.collanote_dir
    if collanote_dir.exists():
        for path in sorted(collanote_dir.rglob("*.cnote")):
            if not path.is_file():
                continue
            rel = str(path.relative_to(collanote_dir))
            if _matches_exclusion(rel, cfg.sources.exclude_patterns):
                if include_excluded:
                    items.append(
                        SourceItem(
                            source_type="collanote",
                            path=path,
                            relative_name=rel,
                            status="excluded",
                        )
                    )
                continue

            if should_skip_icloud_file(path, cfg):
                items.append(
                    SourceItem(
                        source_type="collanote",
                        path=path,
                        relative_name=rel,
                        status="cloud_evicted",
                    )
                )
                continue

            if not zipfile.is_zipfile(path):
                items.append(
                    SourceItem(
                        source_type="collanote",
                        path=path,
                        relative_name=rel,
                        status="invalid",
                    )
                )
                continue

            with zipfile.ZipFile(path, "r") as zf:
                cpages = _sorted_cpage_names(zf.namelist())
                total_strokes = 0
                changed: list[str] = []
                for cpage_name in cpages:
                    raw_bytes = zf.read(cpage_name)
                    page_hash = hashlib.sha256(raw_bytes).hexdigest()
                    try:
                        pdata = json.loads(raw_bytes.decode("utf-8"))
                        sc = int(pdata.get("strokeCountBeforeSaving", 0))
                    except Exception:
                        sc = 0
                    total_strokes += sc
                    if state_db is None or state_db.has_page_changed(str(path), cpage_name, page_hash):
                        changed.append(cpage_name)

                items.append(
                    SourceItem(
                        source_type="collanote",
                        path=path,
                        relative_name=rel,
                        status="local_ready",
                        page_count=len(cpages),
                        total_strokes=total_strokes,
                        changed_pages=changed,
                    )
                )

    inbox_dir = cfg.sources.inbox_pdfs_dir
    if inbox_dir.exists():
        for path in sorted(inbox_dir.rglob("*.pdf")):
            if not path.is_file():
                continue
            rel = str(path.relative_to(inbox_dir))
            if _matches_exclusion(rel, cfg.sources.exclude_patterns):
                if include_excluded:
                    items.append(
                        SourceItem(
                            source_type="pdf_inbox",
                            path=path,
                            relative_name=rel,
                            status="excluded",
                        )
                    )
                continue
            if should_skip_icloud_file(path, cfg):
                items.append(
                    SourceItem(
                        source_type="pdf_inbox",
                        path=path,
                        relative_name=rel,
                        status="cloud_evicted",
                    )
                )
                continue

            try:
                with fitz.open(path) as doc:
                    page_count = doc.page_count
                    changed = []
                    for idx in range(page_count):
                        page_key = f"pdf_page_{idx}"
                        page_hash = hashlib.sha256(doc[idx].get_text("rawdict").__repr__().encode("utf-8")).hexdigest()
                        if state_db is None or state_db.has_page_changed(str(path), page_key, page_hash):
                            changed.append(page_key)
                items.append(
                    SourceItem(
                        source_type="pdf_inbox",
                        path=path,
                        relative_name=rel,
                        status="local_ready",
                        page_count=page_count,
                        total_strokes=0,
                        changed_pages=changed,
                    )
                )
            except Exception:
                items.append(
                    SourceItem(
                        source_type="pdf_inbox",
                        path=path,
                        relative_name=rel,
                        status="invalid",
                    )
                )

    return items


def _draw_round_polyline(
    draw: ImageDraw.ImageDraw,
    pts: list[tuple[float, float, float]],
    fill: Any,
) -> None:
    """Draw a smooth variable-width stroke with circular endcaps and joins."""
    if not pts:
        return
    if len(pts) == 1:
        x, y, w = pts[0]
        r = max(1.0, w * 0.5)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=fill)
        return

    for i in range(len(pts) - 1):
        x0, y0, w0 = pts[i]
        x1, y1, w1 = pts[i + 1]
        w_avg = max(1, int(round((w0 + w1) * 0.5)))
        draw.line([(x0, y0), (x1, y1)], fill=fill, width=w_avg)
        r0 = max(0.8, w0 * 0.5)
        draw.ellipse((x0 - r0, y0 - r0, x0 + r0, y0 + r0), fill=fill)

    xl, yl, wl = pts[-1]
    rl = max(0.8, wl * 0.5)
    draw.ellipse((xl - rl, yl - rl, xl + rl, yl + rl), fill=fill)


def _detect_dark_ink_polarity(strokes: list[Stroke]) -> bool:
    """Return True if opaque ink is predominantly light/white (meant for dark paper)."""
    luminances: list[float] = []
    for st in strokes:
        if not st.style.is_highlighter:
            lum = 0.2126 * st.style.r + 0.7152 * st.style.g + 0.0722 * st.style.b
            luminances.append(lum)
    if not luminances:
        return False
    return (sum(luminances) / len(luminances)) > 0.85


def _try_render_imported_pdf_bg(
    meta: dict[str, Any],
    page_index: int,
    target_w: int,
    target_h: int,
) -> Image.Image | None:
    """If the .cnote embeds an imported PDF page, render it to target dimensions."""
    imp = meta.get("importedPdfDatas")
    if not isinstance(imp, list) or not imp:
        return None
    for entry in imp:
        raw_b64 = None
        if isinstance(entry, str):
            raw_b64 = entry
        elif isinstance(entry, dict):
            raw_b64 = entry.get("data") or entry.get("pdfData")
        if not raw_b64:
            continue
        try:
            pdf_bytes = base64.b64decode(raw_b64)
            with fitz.open(stream=pdf_bytes, filetype="pdf") as doc:
                if 0 <= page_index < doc.page_count:
                    page = doc[page_index]
                    rect = page.rect
                    zoom_x = target_w / max(1.0, rect.width)
                    zoom_y = target_h / max(1.0, rect.height)
                    pix = page.get_pixmap(matrix=fitz.Matrix(zoom_x, zoom_y), alpha=False)
                    return Image.frombytes("RGB", (pix.width, pix.height), pix.samples)
        except Exception:
            continue
    return None


def render_cpage_to_png(
    cnote_path: Path,
    page_key: str,
    out_png_path: Path,
    scale: float = 2.0,
    supersample: int = 2,
) -> dict[str, Any]:
    """Rasterize a single .cpage from a .cnote archive into a high-resolution PNG."""
    with zipfile.ZipFile(cnote_path, "r") as zf:
        if page_key not in zf.namelist():
            raise FileNotFoundError(f"Page '{page_key}' not found in {cnote_path}")
        meta = _read_cnote_metadata(zf)
        page_json = json.loads(zf.read(page_key).decode("utf-8"))

    size = meta.get("size") or [1050, 1485]
    logical_w = float(size[0])
    logical_h = float(size[1])

    out_w = max(1, int(round(logical_w * scale)))
    out_h = max(1, int(round(logical_h * scale)))
    ss_scale = scale * supersample
    ss_w = out_w * supersample
    ss_h = out_h * supersample

    strokes = decode_dk_drawing(page_json.get("_dkDrawing", []))
    dark_paper = _detect_dark_ink_polarity(strokes)
    bg_rgb = DARK_PAPER_RGB if dark_paper else CREAM_BG_RGB

    page_idx = int(page_key[:-6]) if page_key[:-6].isdigit() else 0
    bg_img = _try_render_imported_pdf_bg(meta, page_idx, ss_w, ss_h)
    if bg_img is not None:
        canvas = bg_img.convert("RGBA")
    else:
        canvas = Image.new("RGBA", (ss_w, ss_h), (*bg_rgb, 255))

    highlight_strokes = [s for s in strokes if s.style.is_highlighter]
    pen_strokes = [s for s in strokes if not s.style.is_highlighter]

    # Render each highlighter stroke on its own alpha mask so overlapping segments
    # within the same stroke do not double-darken, and keep highlights below ink.
    for st in highlight_strokes:
        mask = Image.new("L", (ss_w, ss_h), 0)
        mask_draw = ImageDraw.Draw(mask)
        scaled_pts = [(p.x * ss_scale, p.y * ss_scale, p.width * ss_scale) for p in st.points]
        _draw_round_polyline(mask_draw, scaled_pts, fill=255)
        alpha_val = max(20, min(230, int(round(st.style.a * 255))))
        scaled_mask = mask.point(lambda v, a=alpha_val: (v * a) // 255)
        color_layer = Image.new("RGBA", (ss_w, ss_h), (*st.style.rgb_tuple, 255))
        color_layer.putalpha(scaled_mask)
        canvas = Image.alpha_composite(canvas, color_layer)

    ink_layer = Image.new("RGBA", (ss_w, ss_h), (0, 0, 0, 0))
    ink_draw = ImageDraw.Draw(ink_layer)
    for st in pen_strokes:
        scaled_pts = [(p.x * ss_scale, p.y * ss_scale, p.width * ss_scale) for p in st.points]
        _draw_round_polyline(ink_draw, scaled_pts, fill=(*st.style.rgb_tuple, 255))

    canvas = Image.alpha_composite(canvas, ink_layer)
    if supersample > 1:
        canvas = canvas.resize((out_w, out_h), Image.Resampling.LANCZOS)

    out_png_path = Path(out_png_path)
    out_png_path.parent.mkdir(parents=True, exist_ok=True)
    canvas.convert("RGB").save(out_png_path, format="PNG", optimize=True)

    return {
        "cnote_path": str(cnote_path),
        "page_key": page_key,
        "output_png": str(out_png_path),
        "dimensions_px": [out_w, out_h],
        "stroke_count": len(strokes),
        "highlighter_count": len(highlight_strokes),
        "pen_count": len(pen_strokes),
        "dark_paper": dark_paper,
    }


def render_pdf_page_to_png(
    pdf_path: Path,
    page_index: int,
    out_png_path: Path,
    dpi: int = 220,
) -> dict[str, Any]:
    """Rasterize a single page from a standard PDF into PNG."""
    out_png_path = Path(out_png_path)
    out_png_path.parent.mkdir(parents=True, exist_ok=True)
    with fitz.open(pdf_path) as doc:
        if page_index < 0 or page_index >= doc.page_count:
            raise IndexError(f"Page index {page_index} out of range (0..{doc.page_count - 1})")
        pix = doc[page_index].get_pixmap(dpi=dpi, alpha=False)
        pix.save(str(out_png_path))
        return {
            "pdf_path": str(pdf_path),
            "page_index": page_index,
            "output_png": str(out_png_path),
            "dimensions_px": [pix.width, pix.height],
        }
