"""Tests for zero-dependency terminal QR code and LAN connection URI helpers."""

from __future__ import annotations

import ipaddress

import pytest
from typer.testing import CliRunner

from studio_worker.adapters.terminal_qr import (
    build_kandly_connect_uri,
    build_qr_matrix,
    get_lan_ipv4,
    render_qr_terminal,
)
from studio_worker.entrypoints.cli import app


def _has_finder_pattern(matrix: list[list[bool]], top: int, left: int) -> bool:
    for r in range(7):
        for c in range(7):
            expected = (
                r in (0, 6)
                or c in (0, 6)
                or (2 <= r <= 4 and 2 <= c <= 4)
            )
            if matrix[top + r][left + c] != expected:
                return False
    return True


def test_build_qr_matrix_dimensions_and_finders() -> None:
    uri = build_kandly_connect_uri("192.168.1.42", 8765)
    assert uri == "kandly://connect?url=http://192.168.1.42:8765"
    matrix = build_qr_matrix(uri)
    n = len(matrix)
    assert n in (21, 25, 29, 33, 37, 41)
    assert all(len(row) == n for row in matrix)
    assert _has_finder_pattern(matrix, 0, 0)
    assert _has_finder_pattern(matrix, 0, n - 7)
    assert _has_finder_pattern(matrix, n - 7, 0)
    # Dark module (4*V + 9, 8) = (n - 8, 8)
    assert matrix[n - 8][8] is True


def test_render_qr_terminal_uses_half_blocks() -> None:
    uri = build_kandly_connect_uri("192.168.1.42", 8765)
    rendered = render_qr_terminal(uri)
    lines = rendered.splitlines()
    assert len(lines) >= 12
    assert any(ch in rendered for ch in ("█", "▀", "▄"))


def test_get_lan_ipv4_returns_valid_ipv4() -> None:
    assert get_lan_ipv4("192.168.50.10") == "192.168.50.10"
    detected = get_lan_ipv4()
    parsed = ipaddress.ip_address(detected)
    assert parsed.version == 4


def test_build_qr_matrix_rejects_oversized_payload() -> None:
    with pytest.raises(ValueError, match="Payload too long"):
        build_qr_matrix("x" * 200)


def test_serve_local_cli_help_shows_qr_and_bonjour_flags() -> None:
    runner = CliRunner()
    res = runner.invoke(app, ["serve-local", "--help"])
    assert res.exit_code == 0
    assert "--qr" in res.stdout
    assert "--no-qr" in res.stdout
    assert "--bonjour" in res.stdout
    assert "--no-bonjour" in res.stdout
