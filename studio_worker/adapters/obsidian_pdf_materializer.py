"""Smart Mac Vault materializer: Vector US Letter PDF, Obsidian Wiki Markdown, LaTeX, and .knote.json.

Materializes every Kandly Studio notebook into:
  vault/notebooks/<Subject>/<Notebook>/
    ├── notebook.knote.json
    ├── <Notebook>.pdf   (Vector US Letter 612×792 pt PDF with backgrounds, templates, ink, SVGs)
    ├── <Notebook>.md    (Obsidian YAML frontmatter, $$/$$, callouts, ![[...svg]], [[Concept]] links)
    └── <Notebook>.tex   (Clean academic LaTeX compilation source)
Plus atomic concept backlink notes in:
  vault/concepts/<Concept>.md
"""

from __future__ import annotations

import base64
import contextlib
import json
import re
from pathlib import Path
from typing import TYPE_CHECKING, Any

if TYPE_CHECKING:
    import pymupdf as fitz

from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.domain.notebook_models import (
    LETTER_PORTRAIT_HEIGHT,
    LETTER_PORTRAIT_WIDTH,
)

# US Letter in PDF points (72 pt/in)
PDF_LETTER_W = 612.0
PDF_LETTER_H = 792.0

SUBJECT_FOLDER_MAP: dict[str, str] = {
    "physics": "Physics",
    "mathematics": "Mathematics",
    "computer_science": "Computer_Science",
    "interdisciplinary": "Interdisciplinary",
}

CREAM_PDF_RGB = (251 / 255.0, 248 / 255.0, 241 / 255.0)
GRID_PDF_RGB = (0.86, 0.83, 0.78)
CORNELL_ACCENT_RGB = (230 / 255.0, 92 / 255.0, 0.0)
NAVY_PDF_RGB = (27 / 255.0, 54 / 255.0, 93 / 255.0)
INK_PDF_RGB = (26 / 255.0, 24 / 255.0, 22 / 255.0)


def safe_fs_name(raw: str, fallback: str = "Untitled") -> str:
    cleaned = re.sub(r'[\\/:*?"<>|]+', "_", raw.strip())
    cleaned = re.sub(r"\s+", " ", cleaned).strip(" ._")
    return cleaned[:96] or fallback


def notebook_vault_dir(vault_dir: Path, subject_area: str, title: str) -> Path:
    subject_dir = SUBJECT_FOLDER_MAP.get(subject_area, safe_fs_name(subject_area, "General"))
    nb_dir = safe_fs_name(title, "Notebook")
    return vault_dir / "notebooks" / subject_dir / nb_dir


def _argb_to_rgb_alpha(argb: int, opacity_override: float = 1.0) -> tuple[tuple[float, float, float], float]:
    a = ((argb >> 24) & 0xFF) / 255.0
    r = ((argb >> 16) & 0xFF) / 255.0
    g = ((argb >> 8) & 0xFF) / 255.0
    b = (argb & 0xFF) / 255.0
    return (r, g, b), max(0.05, min(1.0, a * opacity_override))


def _draw_pdf_template(
    page: fitz.Page,
    template: str,
    width: float,
    height: float,
) -> None:
    import pymupdf as fitz

    shape = page.new_shape()
    if template in ("grid_fine", "grid_medium"):
        step = 18.0 if template == "grid_fine" else 28.0
        x = step
        while x < width:
            shape.draw_line(fitz.Point(x, 0), fitz.Point(x, height))
            x += step
        y = step
        while y < height:
            shape.draw_line(fitz.Point(0, y), fitz.Point(width, y))
            y += step
        shape.finish(color=GRID_PDF_RGB, width=0.45)
        shape.commit()
    elif template == "dot_grid":
        step = 24.0
        y = step
        while y < height:
            x = step
            while x < width:
                shape.draw_circle(fitz.Point(x, y), 0.7)
                x += step
            y += step
        shape.finish(color=GRID_PDF_RGB, fill=GRID_PDF_RGB, width=0.2)
        shape.commit()
    elif template == "ruled":
        y = 72.0
        while y < height - 36.0:
            shape.draw_line(fitz.Point(36.0, y), fitz.Point(width - 36.0, y))
            y += 24.0
        shape.finish(color=GRID_PDF_RGB, width=0.55)
        shape.commit()
    elif template == "cornell":
        # Top header rule, left cue column, bottom summary rule
        cue_x = width * 0.28
        header_y = 76.0
        summary_y = height - 115.0
        shape.draw_line(fitz.Point(0, header_y), fitz.Point(width, header_y))
        shape.draw_line(fitz.Point(cue_x, header_y), fitz.Point(cue_x, summary_y))
        shape.draw_line(fitz.Point(0, summary_y), fitz.Point(width, summary_y))
        shape.finish(color=CORNELL_ACCENT_RGB, width=0.9)
        shape.commit()
        lines = page.new_shape()
        y = header_y + 24.0
        while y < summary_y - 8.0:
            lines.draw_line(fitz.Point(cue_x + 12.0, y), fitz.Point(width - 24.0, y))
            y += 24.0
        lines.finish(color=GRID_PDF_RGB, width=0.45)
        lines.commit()
    elif template == "axes":
        cx, cy = width * 0.5, height * 0.5
        step = 24.0
        x = step
        while x < width:
            shape.draw_line(fitz.Point(x, 0), fitz.Point(x, height))
            x += step
        y = step
        while y < height:
            shape.draw_line(fitz.Point(0, y), fitz.Point(width, y))
            y += step
        shape.finish(color=GRID_PDF_RGB, width=0.35)
        shape.commit()

        axes = page.new_shape()
        axes.draw_line(fitz.Point(36.0, cy), fitz.Point(width - 36.0, cy))
        axes.draw_line(fitz.Point(cx, 36.0), fitz.Point(cx, height - 36.0))
        axes.finish(color=NAVY_PDF_RGB, width=1.1)
        axes.commit()


def _draw_vector_stroke_on_pdf(
    page: fitz.Page,
    stroke: dict[str, Any],
    scale_x: float,
    scale_y: float,
) -> None:
    import pymupdf as fitz

    pts = stroke.get("points") or []
    if not pts:
        return
    tool = str(stroke.get("tool", "fountain_pen"))
    color_int = int(stroke.get("color", 0xFF1A1816))
    base_w = float(stroke.get("base_width", 2.4))
    opacity = float(stroke.get("opacity", 1.0))
    if tool == "highlighter":
        opacity = min(opacity, 0.35)

    rgb, alpha = _argb_to_rgb_alpha(color_int, opacity)
    avg_scale = (scale_x + scale_y) * 0.5

    if len(pts) == 1:
        shape = page.new_shape()
        p = pts[0]
        r = max(0.5, base_w * float(p.get("p", 1.0)) * 0.5 * avg_scale)
        shape.draw_circle(fitz.Point(float(p["x"]) * scale_x, float(p["y"]) * scale_y), r)
        shape.finish(color=rgb, fill=rgb, stroke_opacity=alpha, fill_opacity=alpha)
        shape.commit()
        return

    if len(pts) == 2 or stroke.get("is_straight_line"):
        shape = page.new_shape()
        p0, p1 = pts[0], pts[-1]
        shape.draw_line(
            fitz.Point(float(p0["x"]) * scale_x, float(p0["y"]) * scale_y),
            fitz.Point(float(p1["x"]) * scale_x, float(p1["y"]) * scale_y),
        )
        shape.finish(
            color=rgb,
            width=max(0.5, base_w * avg_scale),
            stroke_opacity=alpha,
            lineCap=1,
            lineJoin=1,
        )
        shape.commit()
        return

    # Uniform-width tools (highlighter, technical_pen, auto_shape) batch into ONE PDF path
    # (prevents translucent round-cap overlap dots on highlighters and shrinks PDF size dramatically).
    if tool in ("highlighter", "technical_pen", "auto_shape"):
        shape = page.new_shape()
        for i in range(len(pts) - 1):
            p0 = pts[0] if i == 0 else pts[i - 1]
            p1 = pts[i]
            p2 = pts[i + 1]
            p3 = pts[i + 2] if i + 2 < len(pts) else pts[-1]

            x1, y1 = float(p1["x"]) * scale_x, float(p1["y"]) * scale_y
            x2, y2 = float(p2["x"]) * scale_x, float(p2["y"]) * scale_y
            x0, y0 = float(p0["x"]) * scale_x, float(p0["y"]) * scale_y
            x3, y3 = float(p3["x"]) * scale_x, float(p3["y"]) * scale_y

            c1 = fitz.Point(x1 + (x2 - x0) / 6.0, y1 + (y2 - y0) / 6.0)
            c2 = fitz.Point(x2 - (x3 - x1) / 6.0, y2 - (y3 - y1) / 6.0)
            shape.draw_bezier(fitz.Point(x1, y1), c1, c2, fitz.Point(x2, y2))
        eff_w = base_w * (3.8 if tool == "highlighter" else 1.0) * avg_scale
        shape.finish(
            color=rgb,
            width=max(0.45, eff_w),
            stroke_opacity=alpha,
            lineCap=1,
            lineJoin=1,
        )
        shape.commit()
        return

    # Variable-pressure Catmull-Rom to cubic Bezier segments (quantized width batching)
    shape = page.new_shape()
    current_w: float | None = None
    for i in range(len(pts) - 1):
        p0 = pts[0] if i == 0 else pts[i - 1]
        p1 = pts[i]
        p2 = pts[i + 1]
        p3 = pts[i + 2] if i + 2 < len(pts) else pts[-1]

        x1, y1 = float(p1["x"]) * scale_x, float(p1["y"]) * scale_y
        x2, y2 = float(p2["x"]) * scale_x, float(p2["y"]) * scale_y
        x0, y0 = float(p0["x"]) * scale_x, float(p0["y"]) * scale_y
        x3, y3 = float(p3["x"]) * scale_x, float(p3["y"]) * scale_y

        p_avg = (float(p1.get("p", 1.0)) + float(p2.get("p", 1.0))) * 0.5
        seg_w = round(max(0.45, base_w * p_avg * avg_scale), 1)
        if current_w is not None and abs(seg_w - current_w) >= 0.2:
            shape.finish(color=rgb, width=current_w, stroke_opacity=alpha, lineCap=1, lineJoin=1)
            shape.commit()
            shape = page.new_shape()
        current_w = seg_w

        c1 = fitz.Point(x1 + (x2 - x0) / 6.0, y1 + (y2 - y0) / 6.0)
        c2 = fitz.Point(x2 - (x3 - x1) / 6.0, y2 - (y3 - y1) / 6.0)
        shape.draw_bezier(fitz.Point(x1, y1), c1, c2, fitz.Point(x2, y2))

    if current_w is not None:
        shape.finish(color=rgb, width=current_w, stroke_opacity=alpha, lineCap=1, lineJoin=1)
        shape.commit()


def render_notebook_to_vector_pdf(
    doc: dict[str, Any],
    out_pdf_path: Path,
    vault_dir: Path,
) -> Path:
    """Compile a Kandly Studio notebook into a crisp vector US Letter PDF."""
    import pymupdf as fitz

    out_pdf_path.parent.mkdir(parents=True, exist_ok=True)
    pdf = fitz.open()
    open_bg_docs: dict[str, fitz.Document] = {}

    try:
        pages = list(doc.get("pages") or [])
        if not pages:
            page = pdf.new_page(width=PDF_LETTER_W, height=PDF_LETTER_H)
            page.draw_rect(page.rect, color=CREAM_PDF_RGB, fill=CREAM_PDF_RGB)
        for pdata in pages:
            orientation = str(pdata.get("orientation", "portrait"))
            pdf_w = PDF_LETTER_H if orientation == "landscape" else PDF_LETTER_W
            pdf_h = PDF_LETTER_W if orientation == "landscape" else PDF_LETTER_H
            logical_w = float(pdata.get("page_width") or LETTER_PORTRAIT_WIDTH)
            logical_h = float(pdata.get("page_height") or LETTER_PORTRAIT_HEIGHT)
            sx = pdf_w / max(1.0, logical_w)
            sy = pdf_h / max(1.0, logical_h)

            page = pdf.new_page(width=pdf_w, height=pdf_h)
            pdf_bg_rel = pdata.get("pdf_asset_path")
            pdf_bg_idx = pdata.get("pdf_page_index")
            has_bg_pdf = False

            if pdf_bg_rel and pdf_bg_idx is not None:
                bg_path = Path(str(pdf_bg_rel))
                if not bg_path.is_absolute():
                    bg_path = (vault_dir / bg_path).resolve()
                else:
                    bg_path = bg_path.resolve()
                if bg_path.is_relative_to(vault_dir.resolve()) and bg_path.exists():
                    key = str(bg_path)
                    if key not in open_bg_docs:
                        open_bg_docs[key] = fitz.open(bg_path)
                    src_doc = open_bg_docs[key]
                    idx_int = int(pdf_bg_idx)
                    if 0 <= idx_int < src_doc.page_count:
                        page.show_pdf_page(page.rect, src_doc, idx_int, keep_proportion=True)
                        has_bg_pdf = True

            if not has_bg_pdf:
                page.draw_rect(page.rect, color=CREAM_PDF_RGB, fill=CREAM_PDF_RGB)
                _draw_pdf_template(page, str(pdata.get("template", "dot_grid")), pdf_w, pdf_h)

            strokes = list(pdata.get("strokes") or [])
            highlighters = [s for s in strokes if str(s.get("tool")) == "highlighter"]
            inks = [s for s in strokes if str(s.get("tool")) != "highlighter"]

            # Highlighters always beneath ink
            for st in highlighters:
                _draw_vector_stroke_on_pdf(page, st, sx, sy)
            for st in inks:
                _draw_vector_stroke_on_pdf(page, st, sx, sy)

            # Canvas objects (text, LaTeX, SVG graphics, images, Socratic marginal notes)
            for ob in sorted(pdata.get("objects") or [], key=lambda o: int(o.get("z_index", 0))):
                ox = float(ob.get("x", 0.0)) * sx
                oy = float(ob.get("y", 0.0)) * sy
                ow = max(24.0, float(ob.get("width", 140.0)) * sx)
                oh = max(18.0, float(ob.get("height", 40.0)) * sy)
                rect = fitz.Rect(ox, oy, ox + ow, oy + oh)
                otype = str(ob.get("object_type", "text"))
                odata = dict(ob.get("data") or {})

                if otype == "text":
                    text_val = str(odata.get("text", "")).strip()
                    if text_val:
                        page.insert_textbox(rect, text_val, fontsize=11, color=INK_PDF_RGB)
                elif otype == "latex":
                    latex_val = str(odata.get("latex", "")).strip()
                    if latex_val:
                        page.draw_rect(rect, color=CORNELL_ACCENT_RGB, fill=(1.0, 0.99, 0.97), width=0.5)
                        page.insert_textbox(rect, f"${latex_val}$", fontsize=10, color=NAVY_PDF_RGB)
                elif otype == "socratic_note":
                    note_txt = str(odata.get("marginal_note") or odata.get("socratic_question") or "").strip()
                    if note_txt:
                        page.draw_rect(rect, color=CORNELL_ACCENT_RGB, fill=(1.0, 0.96, 0.92), width=0.7)
                        page.insert_textbox(rect, f"[Tutor] {note_txt}", fontsize=9, color=INK_PDF_RGB)
                elif otype == "svg_graphic":
                    svg_str = str(odata.get("svg_content", "")).strip()
                    svg_path_val = odata.get("asset_path")
                    if not svg_str and svg_path_val:
                        cand = Path(str(svg_path_val))
                        if not cand.is_absolute():
                            cand = vault_dir / cand
                        if cand.exists():
                            svg_str = cand.read_text(encoding="utf-8")
                    if svg_str:
                        try:
                            svg_doc = fitz.open(stream=svg_str.encode("utf-8"), filetype="svg")
                            pdf_bytes = svg_doc.convert_to_pdf()
                            svg_doc.close()
                            vec_pdf = fitz.open(stream=pdf_bytes, filetype="pdf")
                            page.show_pdf_page(rect, vec_pdf, 0, keep_proportion=True)
                            vec_pdf.close()
                        except Exception:
                            page.draw_rect(rect, color=NAVY_PDF_RGB, width=0.6)
                elif otype == "image":
                    img_b64 = odata.get("image_base64")
                    if isinstance(img_b64, str) and img_b64:
                        with contextlib.suppress(Exception):
                            page.insert_image(rect, stream=base64.b64decode(img_b64), keep_proportion=True)

        pdf.save(str(out_pdf_path), deflate=True, garbage=3)
    finally:
        for d in open_bg_docs.values():
            d.close()
        pdf.close()

    return out_pdf_path


def _inject_wiki_links(text: str, concept_titles: list[str]) -> str:
    """Link known concept titles as Obsidian [[Concept]] wiki-links cleanly without double-linking."""
    result = text
    for title in sorted(set(concept_titles), key=len, reverse=True):
        clean = title.strip()
        if len(clean) < 4:
            continue
        pattern = re.compile(rf"(?<!\[\[)\b({re.escape(clean)})\b(?!\]\])", flags=re.IGNORECASE)
        result = pattern.sub(r"[[\1]]", result, count=2)
    return result


def _ensure_obsidian_config(vault_dir: Path) -> None:
    obs_dir = vault_dir / ".obsidian"
    obs_dir.mkdir(parents=True, exist_ok=True)
    app_json = obs_dir / "app.json"
    if not app_json.exists():
        app_json.write_text(
            json.dumps(
                {
                    "useMarkdownLinks": False,
                    "newLinkFormat": "shortest",
                    "attachmentFolderPath": "graphics",
                    "showUnsupportedFiles": True,
                },
                indent=2,
            )
            + "\n",
            encoding="utf-8",
        )


def materialize_notebook(
    vault: VaultRepository,
    notebook_id: str,
    generate_pdf: bool = True,
) -> dict[str, str]:
    """Materialize a notebook into Finder/Obsidian hierarchy: .knote.json, .pdf, .md, .tex, and concepts."""
    doc = vault.get_studio_notebook(notebook_id)
    if doc is None:
        raise LookupError(f"Notebook '{notebook_id}' not found")

    vault_dir = vault.vault_dir
    _ensure_obsidian_config(vault_dir)

    nb_dir = notebook_vault_dir(vault_dir, doc["subject_area"], doc["title"])
    nb_dir.mkdir(parents=True, exist_ok=True)
    stem = safe_fs_name(doc["title"], "Notebook")

    # 1. Open vector source: notebook.knote.json
    knote_path = nb_dir / "notebook.knote.json"
    knote_path.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    # 2. Vector US Letter PDF
    pdf_path = nb_dir / f"{stem}.pdf"
    if generate_pdf:
        render_notebook_to_vector_pdf(doc, pdf_path, vault_dir)

    # 3. Collect all concepts across the vault for automatic bidirectional [[WikiLinks]]
    all_concepts = vault.list_concepts_for_notebook(None)
    nb_concepts = [c for c in all_concepts if str(c["notebook_id"]) == notebook_id]
    all_titles = [str(c["title"]) for c in all_concepts]
    anchors = vault.list_notebook_anchors(notebook_id)
    anchors_by_page: dict[int, list[dict[str, Any]]] = {}
    for anc in anchors:
        anchors_by_page.setdefault(int(anc["page_index"]), []).append(anc)

    # 4. Obsidian Markdown (<Notebook>.md) + clean LaTeX (<Notebook>.tex)
    md_lines: list[str] = [
        "---",
        f'id: "{doc["id"]}"',
        f'title: "{doc["title"]}"',
        f'subject: "{doc["subject_area"]}"',
        f'language: "{doc["language"]}"',
        f'source_type: "{doc["source_type"]}"',
        f'page_count: {doc["page_count"]}',
        f'pdf: "[[{stem}.pdf]]"',
        "tags:",
        "  - kandly",
        f"  - {doc['subject_area']}",
        "---",
        "",
        f"# {doc['title']}",
        "",
        f"> [!info] Cuaderno Kandly Studio · Tamaño Carta ({doc['page_count']} páginas)",
        f"> PDF vectorial: [[{stem}.pdf]]",
        "",
    ]

    if nb_concepts:
        md_lines.append("## Conceptos Destilados")
        for c in nb_concepts:
            ctitle = str(c["title"])
            md_lines.append(f"- [[{ctitle}]]")
        md_lines.append("")

    tex_body: list[str] = [
        r"\documentclass[letterpaper,11pt]{article}",
        r"\usepackage[utf8]{inputenc}",
        r"\usepackage{amsmath,amssymb,amsthm}",
        r"\usepackage[margin=1in]{geometry}",
        f"\\title{{{doc['title']}}}",
        r"\date{}",
        r"\begin{document}",
        r"\maketitle",
        "",
    ]

    for page in doc["pages"]:
        pidx = int(page["page_index"])
        pnum = pidx + 1
        md_lines.append(f"## Página {pnum}")
        tex_body.append(f"\\section*{{Página {pnum}}}")

        ocr_text = str(page.get("ocr_markdown") or "").strip()
        if ocr_text:
            linked_ocr = _inject_wiki_links(ocr_text, all_titles)
            md_lines.append(linked_ocr)
            md_lines.append("")
            tex_body.append(ocr_text)
            tex_body.append("")

        for ob in page.get("objects") or []:
            otype = str(ob.get("object_type", ""))
            odata = dict(ob.get("data") or {})
            if otype == "latex" and odata.get("latex"):
                eq = str(odata["latex"]).strip()
                md_lines.append(f"$$\n{eq}\n$$")
                md_lines.append("")
                tex_body.append(f"\\[\n{eq}\n\\]")
            elif otype == "text" and odata.get("text"):
                txt = str(odata["text"]).strip()
                if txt.lower().startswith("definici") or txt.lower().startswith("definition"):
                    md_lines.append(f"> [!note] Definición\n> {_inject_wiki_links(txt, all_titles)}")
                elif txt.lower().startswith("teorema") or txt.lower().startswith("theorem"):
                    md_lines.append(f"> [!important] Teorema\n> {_inject_wiki_links(txt, all_titles)}")
                else:
                    md_lines.append(_inject_wiki_links(txt, all_titles))
                md_lines.append("")
                tex_body.append(txt)
            elif otype == "svg_graphic":
                svg_name = safe_fs_name(str(odata.get("filename") or f"{ob['id']}.svg"), f"{ob['id']}.svg")
                if not svg_name.endswith(".svg"):
                    svg_name = f"{svg_name}.svg"
                if odata.get("svg_content"):
                    svg_out = nb_dir / svg_name
                    svg_out.write_text(str(odata["svg_content"]), encoding="utf-8")
                md_lines.append(f"![[{svg_name}]]")
                md_lines.append("")
            elif otype == "socratic_note" and odata.get("marginal_note"):
                md_lines.append(f"> [!tip] Nota Socrática\n> {odata['marginal_note']}")
                md_lines.append("")

        page_anchors = anchors_by_page.get(pidx, [])
        if page_anchors:
            md_lines.append("> [!abstract] Tarjetas FSRS Ancladas")
            for anc in page_anchors:
                r_pct = int(round(float(anc.get("retrievability", 0.0)) * 100))
                cid = str(anc.get("card_id") or "")
                card_link = f" · [[{cid}|Tarjeta]]" if cid else ""
                md_lines.append(
                    f"> - [[{anc['title']}]]{card_link} (`{anc['archetype']}`, R≈{r_pct}%)"
                )
            md_lines.append("")

    tex_body.append(r"\end{document}")

    md_path = nb_dir / f"{stem}.md"
    md_path.write_text("\n".join(md_lines).strip() + "\n", encoding="utf-8")

    tex_path = nb_dir / f"{stem}.tex"
    tex_path.write_text("\n".join(tex_body).strip() + "\n", encoding="utf-8")

    # 5. Atomic Obsidian concept notes in vault/concepts/<Concept>.md with backlinks!
    concepts_dir = vault_dir / "concepts"
    concepts_dir.mkdir(parents=True, exist_ok=True)
    for c in nb_concepts:
        c_title = str(c["title"])
        c_file = concepts_dir / f"{safe_fs_name(c_title, str(c['id']))}.md"
        related = [
            f"- [[{other['title']}]]"
            for other in all_concepts
            if str(other["id"]) != str(c["id"]) and str(other["subject_area"]) == str(c["subject_area"])
        ][:8]
        rel_block = "\n".join(related) if related else "- *(Sin enlaces relacionados aún)*"
        p_idx = c.get("page_index")
        page_ref = f" (Página {int(p_idx) + 1})" if p_idx is not None else ""
        c_md = (
            f"---\n"
            f'id: "{c["id"]}"\n'
            f'subject: "{c["subject_area"]}"\n'
            f'language: "{c["language"]}"\n'
            f'notebook: "[[{stem}]]"\n'
            f"tags:\n"
            f"  - concept\n"
            f"  - {c['subject_area']}\n"
            f"---\n\n"
            f"# {c_title}\n\n"
            f"> [!note] Definición / Invariante\n"
            f"> {str(c.get('summary_latex') or '').strip()}\n\n"
            f"## Origen en Cuaderno\n"
            f"- [[{stem}]]{page_ref}\n\n"
            f"## Grafo Semántico Relacionado\n"
            f"{rel_block}\n"
        )
        c_file.write_text(c_md, encoding="utf-8")

    return {
        "notebook_dir": str(nb_dir),
        "rel_dir": str(nb_dir.relative_to(vault_dir)),
        "knote_json": str(knote_path),
        "pdf": str(pdf_path),
        "markdown": str(md_path),
        "latex": str(tex_path),
    }
