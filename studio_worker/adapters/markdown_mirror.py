"""Human-readable Markdown mirrors for ingested notes and authored flashcards."""

from __future__ import annotations

import re
from datetime import date
from pathlib import Path
from typing import Any


def _slugify(text: str) -> str:
    cleaned = re.sub(r"[^a-zA-Z0-9_-]+", "_", text.strip())
    return cleaned.strip("_") or "notebook"


def write_page_markdown(
    vault_dir: Path,
    notebook_title: str,
    page_index: int,
    language: str,
    subject_area: str,
    clean_md: str,
) -> Path:
    slug = _slugify(notebook_title)
    out_path = vault_dir / "notes" / slug / f"page_{page_index}.md"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    content = (
        f"---\n"
        f"notebook: {notebook_title}\n"
        f"page_index: {page_index}\n"
        f"language: {language}\n"
        f"subject_area: {subject_area}\n"
        f"---\n\n"
        f"{clean_md.strip()}\n"
    )
    out_path.write_text(content, encoding="utf-8")
    return out_path


def write_card_markdown(vault_dir: Path, card: dict[str, Any]) -> Path:
    day = card.get("scheduled_release_date") or date.today().isoformat()
    out_path = vault_dir / "cards" / str(day) / f"{card['id']}.md"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    propositions = (card.get("atomic_rubric") or {}).get("propositions", [])
    rubric_lines = "\n".join(
        f"- [{'required' if p.get('required') else 'optional'}] {p['statement']}"
        for p in propositions
    )
    svg_rel = card.get("back_svg_path") or "none"
    content = (
        f"---\n"
        f"id: {card['id']}\n"
        f"archetype: {card['archetype']}\n"
        f"language: {card['language']}\n"
        f"status: {card.get('status', 'active')}\n"
        f"graphic_engine: {card.get('graphic_engine') or 'none'}\n"
        f"back_svg: {svg_rel}\n"
        f"---\n\n"
        f"# {card['title']}\n\n"
        f"## Prompt\n{card['prompt_latex']}\n\n"
        f"## Formal Synthesis\n{card['formal_synthesis_latex']}\n\n"
        f"## Atomic Rubric\n{rubric_lines}\n"
    )
    out_path.write_text(content, encoding="utf-8")
    return out_path
