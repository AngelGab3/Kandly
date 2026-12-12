"""Export active cards and SVG graphics from VaultRepository into an Anki .apkg deck."""

from __future__ import annotations

import html
import re
import shutil
import tempfile
from pathlib import Path
from typing import Any

import genanki

from studio_worker.adapters.vault_sqlite import VaultRepository

ANKI_MODEL_ID = 1849203715
ANKI_DECK_ID = 1849203716

EDITORIAL_CSS = """
.card {
  font-family: "Latin Modern Roman", Georgia, serif;
  font-size: 17px;
  line-height: 1.5;
  color: #1A1A1A;
  background-color: #FBF8F1;
  padding: 18px;
}
.meta {
  font-family: -apple-system, BlinkMacSystemFont, sans-serif;
  font-size: 11px;
  font-weight: 700;
  letter-spacing: 0.06em;
  text-transform: uppercase;
  color: #E65C00;
  margin-bottom: 6px;
}
.title {
  font-size: 20px;
  font-weight: 700;
  color: #1A1A1A;
  border-bottom: 1.5px solid #E65C00;
  padding-bottom: 6px;
  margin-bottom: 12px;
}
.box {
  background: #FFF4EB;
  border-left: 3px solid #E65C00;
  padding: 10px 12px;
  border-radius: 4px;
  margin-top: 10px;
}
.rubric {
  background: #FFFFFF;
  border: 1px solid #7A746E44;
  padding: 10px 12px;
  border-radius: 4px;
  margin-top: 10px;
  font-size: 14px;
}
.graphic img {
  max-width: 100%;
  height: auto;
  margin-top: 12px;
  border-radius: 4px;
}
"""


def _latex_dollars_to_mathjax(text: str) -> str:
    """Convert $$...$$ and $...$ into Anki MathJax \\[...\\] and \\(...\\) delimiters."""
    escaped = html.escape(text or "")
    escaped = re.sub(r"\$\$([\s\S]+?)\$\$", r"\\[\1\\]", escaped)
    escaped = re.sub(r"(?<!\\)\$([^$\n]+?)\$", r"\\(\1\\)", escaped)
    return escaped.replace("\n", "<br>")


def export_anki_apkg(vault: VaultRepository, output_path: Path) -> dict[str, Any]:
    """Package all active cards and their SVG graphics into an Anki .apkg file."""
    cards = vault.list_cards(status="active")
    out_p = Path(output_path)
    out_p.parent.mkdir(parents=True, exist_ok=True)

    model = genanki.Model(
        ANKI_MODEL_ID,
        "Kandly Editorial Physics/Math/CS",
        fields=[
            {"name": "Meta"},
            {"name": "Title"},
            {"name": "Prompt"},
            {"name": "FrontGraphic"},
            {"name": "FormalSynthesis"},
            {"name": "AtomicRubric"},
            {"name": "BackGraphic"},
        ],
        templates=[
            {
                "name": "Editorial Card",
                "qfmt": (
                    '<div class="meta">{{Meta}}</div>'
                    '<div class="title">{{Title}}</div>'
                    '<div>{{Prompt}}</div>'
                    '<div class="graphic">{{FrontGraphic}}</div>'
                ),
                "afmt": (
                    '{{FrontSide}}<hr id="answer">'
                    '<div class="box">{{FormalSynthesis}}</div>'
                    '<div class="rubric"><strong>Atomic Rubric</strong><br>{{AtomicRubric}}</div>'
                    '<div class="graphic">{{BackGraphic}}</div>'
                ),
            }
        ],
        css=EDITORIAL_CSS,
    )

    deck = genanki.Deck(ANKI_DECK_ID, "Kandly :: Physics, Math & CS")

    with tempfile.TemporaryDirectory(prefix="anki_media_") as tmp:
        tmp_dir = Path(tmp)
        media_files: list[str] = []

        for c in cards:
            short_id = str(c["id"])[:8]
            front_img_html = ""
            if c.get("front_svg_path") and Path(str(c["front_svg_path"])).exists():
                media_name = f"kandly_{short_id}_front.svg"
                staged = tmp_dir / media_name
                shutil.copy2(c["front_svg_path"], staged)
                media_files.append(str(staged))
                front_img_html = f'<img src="{media_name}">'

            back_img_html = ""
            if c.get("back_svg_path") and Path(str(c["back_svg_path"])).exists():
                media_name = f"kandly_{short_id}_back.svg"
                staged = tmp_dir / media_name
                shutil.copy2(c["back_svg_path"], staged)
                media_files.append(str(staged))
                back_img_html = f'<img src="{media_name}">'

            rubric_items = []
            for p in c["atomic_rubric"].get("propositions", []):
                tag = "[req]" if p.get("required") else "[opt]"
                rubric_items.append(f"{tag} {_latex_dollars_to_mathjax(p['statement'])}")
            rubric_html = "<br>".join(rubric_items)

            meta_label = f"{c['subject_area']} · {c['archetype']} · {c['language']}"
            note = genanki.Note(
                model=model,
                guid=c["id"],
                fields=[
                    html.escape(meta_label),
                    _latex_dollars_to_mathjax(str(c["title"])),
                    _latex_dollars_to_mathjax(str(c["prompt_latex"])),
                    front_img_html,
                    _latex_dollars_to_mathjax(str(c["formal_synthesis_latex"])),
                    rubric_html,
                    back_img_html,
                ],
                tags=[c["subject_area"], c["archetype"], f"lang_{c['language']}"],
            )
            deck.add_note(note)

        pkg = genanki.Package(deck)
        pkg.media_files = media_files
        pkg.write_to_file(str(out_p))

    return {
        "output_apkg": str(out_p),
        "cards_exported": len(cards),
        "media_files_count": len(media_files),
        "size_bytes": out_p.stat().st_size,
    }
