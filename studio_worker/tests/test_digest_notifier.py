"""Unit tests for the editorial Morning Digest renderer and AppleScript escaping."""

from __future__ import annotations

from pathlib import Path

from studio_worker.adapters.digest_notifier import escape_applescript_string, render_digest_html


def test_render_digest_editorial_cover_has_no_raw_slugs_and_embeds_diagram(tmp_path: Path) -> None:
    svg_file = tmp_path / "back.svg"
    svg_file.write_text('<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40"><circle cx="20" cy="20" r="10"/></svg>', encoding="utf-8")

    stats = {
        "date": "2026-12-12",
        "due_count": 5,
        "released_today_count": 2,
        "backlog_count": 3,
        "pending_hypercorrections": 1,
        "cards": [
            {
                "id": "c1",
                "title": "Invariancia Métrica <script>alert(1)</script>",
                "archetype": "hypothesis_breaker",
                "language": "es",
                "subject_area": "mathematics",
                "notebook_title": "Geometría Diferencial",
                "has_svg": True,
                "back_svg_path": str(svg_file),
            },
            {
                "id": "c2",
                "title": "Teorema de No-Clonación",
                "archetype": "oral_synthesis",
                "language": "es",
                "subject_area": "physics",
                "notebook_title": "Cuántica",
                "has_svg": False,
            },
            {
                "id": "c3",
                "title": "Complejidad de Circuitos",
                "archetype": "semantic_bridge",
                "language": "en",
                "subject_area": "computer_science",
                "notebook_title": "Algoritmos",
                "has_svg": False,
            },
        ],
    }

    rendered = render_digest_html(stats, "http://127.0.0.1:8765/?tab=hoy", run_summary={"hypercorrections_resolved": ["hc-1"]})

    # Zero raw internal slugs exposed to reader
    for raw_slug in ("hypothesis_breaker", "oral_synthesis", "semantic_bridge", "computer_science"):
        assert raw_slug not in rendered

    # Localized editorial badges & cover KPIs
    assert "MATEMÁTICAS" in rendered
    assert "FÍSICA" in rendered
    assert "COMPUTACIÓN" in rendered
    assert "Ruptura de Hipótesis" in rendered
    assert "Síntesis Oral" in rendered
    assert "Puente Semántico" in rendered
    assert "@media (prefers-color-scheme: dark)" in rendered
    assert "#141210" in rendered
    assert "data:image/svg+xml;base64," in rendered

    # XSS/HTML escaping preserved
    assert "<script>" not in rendered
    assert "&lt;script&gt;alert(1)&lt;/script&gt;" in rendered
    assert "http://127.0.0.1:8765/?tab=hoy" in rendered


def test_escape_applescript_string_neutralizes_quotes_and_newlines() -> None:
    escaped = escape_applescript_string('Line 1\n"Quote" \\ Slash')
    assert "\n" not in escaped
    assert escaped == 'Line 1 \\"Quote\\" \\\\ Slash'
