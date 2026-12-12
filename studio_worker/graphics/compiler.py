"""Editorial TikZ (pdflatex + dvisvgm) and Matplotlib compilers with visual healing."""

from __future__ import annotations

import os
import re
import subprocess
import sys
import tempfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Callable

import pymupdf as fitz  # PyMuPDF

from studio_worker.agents.router import ModelRouter
from studio_worker.config import AppConfig

TEX_BIN_DIR = "/Library/TeX/texbin"
PDFLATEX_BIN = f"{TEX_BIN_DIR}/pdflatex"
DVISVGM_BIN = f"{TEX_BIN_DIR}/dvisvgm"


@dataclass(slots=True)
class GraphicBuildResult:
    engine: str  # "tikz" | "matplotlib"
    success: bool
    svg_path: Path | None = None
    png_path: Path | None = None
    source_path: Path | None = None
    has_svg_paths: bool = False
    overfull_warnings: list[str] = field(default_factory=list)
    audit_mode: str = "not_run"
    audit_approved: bool = False
    audit_issues: list[str] = field(default_factory=list)
    attempts: int = 1
    error_message: str = ""


def _build_subprocess_env(core_styles_dir: Path) -> dict[str, str]:
    env = os.environ.copy()
    existing_path = env.get("PATH", "")
    env["PATH"] = f"{TEX_BIN_DIR}:/usr/local/bin:/opt/homebrew/bin:{existing_path}"
    existing_texinputs = env.get("TEXINPUTS", "")
    env["TEXINPUTS"] = f"{core_styles_dir}:{existing_texinputs}"
    existing_pypath = env.get("PYTHONPATH", "")
    env["PYTHONPATH"] = f"{core_styles_dir}:{existing_pypath}" if existing_pypath else str(core_styles_dir)
    return env


def _inject_editorial_frame(tikz_body: str) -> str:
    """Ensure the outermost tikzpicture uses [editorialframe] if no background frame is set."""
    body = tikz_body.strip()
    if "editorialframe" in body:
        return body
    match = re.match(r"^(\\begin\{tikzpicture\})(\[[^\]]*\])?", body)
    if not match:
        return f"\\begin{{tikzpicture}}[editorialframe]\n{body}\n\\end{{tikzpicture}}"
    opts = match.group(2)
    if opts:
        inner = opts[1:-1].strip()
        replacement = f"\\begin{{tikzpicture}}[editorialframe, {inner}]"
    else:
        replacement = "\\begin{tikzpicture}[editorialframe]"
    return replacement + body[match.end() :]


def _svg_has_geometry(svg_path: Path) -> bool:
    if not svg_path.exists() or svg_path.stat().st_size < 100:
        return False
    text = svg_path.read_text(encoding="utf-8", errors="ignore")
    return ("<path" in text or "<polygon" in text or "<rect" in text or "<circle" in text) and "<svg" in text


def compile_tikz(
    tikz_body: str,
    output_dir: Path,
    stem: str,
    cfg: AppConfig,
    extra_preamble: str = "",
    dpi: int = 220,
) -> GraphicBuildResult:
    """Compile standalone TikZ via DVI+dvisvgm into path-outlined SVG + PNG + .tex source."""
    out_dir = Path(output_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    svg_out = out_dir / f"{stem}.svg"
    png_out = out_dir / f"{stem}.png"
    tex_out = out_dir / f"{stem}.tex"

    framed_body = _inject_editorial_frame(tikz_body)
    clean_tex_source = "\n".join(
        [
            r"\documentclass[tikz,border=6pt]{standalone}",
            r"\usepackage{study_graphics}",
            extra_preamble.strip(),
            r"\begin{document}",
            framed_body,
            r"\end{document}",
            "",
        ]
    )
    tex_out.write_text(clean_tex_source, encoding="utf-8")

    # Use native pgfsys-dvisvgm driver in DVI mode so TikZ emits vector SVG primitives
    # directly without needing a shared libgs.dylib from Ghostscript.
    dvi_tex_source = (
        "\\def\\pgfsysdriver{pgfsys-dvisvgm.def}\n"
        "\\PassOptionsToPackage{dvisvgm}{xcolor}\n"
        + clean_tex_source
    )

    env = _build_subprocess_env(cfg.paths.core_styles_dir)
    with tempfile.TemporaryDirectory(prefix="tikz_build_") as tmp:
        tmp_dir = Path(tmp)
        tmp_tex = tmp_dir / "diagram.tex"
        tmp_tex.write_text(dvi_tex_source, encoding="utf-8")

        proc_tex = subprocess.run(
            [
                PDFLATEX_BIN,
                "--output-format=dvi",
                "-interaction=nonstopmode",
                "-halt-on-error",
                "diagram.tex",
            ],
            cwd=tmp_dir,
            env=env,
            capture_output=True,
            text=True,
            timeout=45,
        )
        log_path = tmp_dir / "diagram.log"
        log_text = log_path.read_text(encoding="utf-8", errors="ignore") if log_path.exists() else ""
        overfull = [
            line.strip()
            for line in log_text.splitlines()
            if "Overfull \\hbox" in line or "Overfull \\vbox" in line
        ]

        tmp_dvi = tmp_dir / "diagram.dvi"
        if proc_tex.returncode != 0 or not tmp_dvi.exists():
            err_tail = "\n".join((proc_tex.stdout + "\n" + proc_tex.stderr).splitlines()[-25:])
            return GraphicBuildResult(
                engine="tikz",
                success=False,
                source_path=tex_out,
                overfull_warnings=overfull,
                error_message=f"pdflatex (dvi) failed:\n{err_tail}",
            )

        proc_svg = subprocess.run(
            [DVISVGM_BIN, "--no-fonts", "--exact-bbox", "diagram.dvi", "-o", str(svg_out), "-v", "0"],
            cwd=tmp_dir,
            env=env,
            capture_output=True,
            text=True,
            timeout=30,
        )
        if proc_svg.returncode != 0 or not _svg_has_geometry(svg_out):
            return GraphicBuildResult(
                engine="tikz",
                success=False,
                source_path=tex_out,
                overfull_warnings=overfull,
                error_message=f"dvisvgm failed:\n{proc_svg.stderr or proc_svg.stdout}",
            )

        # Rasterize the exact SVG artifact so the PNG preview & VLM critic inspect what iPad displays.
        with fitz.open(svg_out) as doc:
            pix = doc[0].get_pixmap(dpi=dpi, alpha=False)
            pix.save(str(png_out))

    return GraphicBuildResult(
        engine="tikz",
        success=True,
        svg_path=svg_out,
        png_path=png_out,
        source_path=tex_out,
        has_svg_paths=_svg_has_geometry(svg_out),
        overfull_warnings=overfull,
        audit_mode="deterministic_only",
        audit_approved=True,
    )


def compile_matplotlib(
    python_code: str,
    output_dir: Path,
    stem: str,
    cfg: AppConfig,
) -> GraphicBuildResult:
    """Execute a Matplotlib script using core_styles/lab_style.py to emit SVG + PNG."""
    out_dir = Path(output_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    svg_out = out_dir / f"{stem}.svg"
    png_out = out_dir / f"{stem}.png"
    py_out = out_dir / f"{stem}.py"

    py_out.write_text(python_code, encoding="utf-8")
    env = _build_subprocess_env(cfg.paths.core_styles_dir)
    env["OUTPUT_SVG"] = str(svg_out)
    env["OUTPUT_PNG"] = str(png_out)
    env["MPLBACKEND"] = "Agg"

    proc = subprocess.run(
        [sys.executable, str(py_out)],
        cwd=out_dir,
        env=env,
        capture_output=True,
        text=True,
        timeout=45,
    )
    if proc.returncode != 0 or not _svg_has_geometry(svg_out) or not png_out.exists():
        return GraphicBuildResult(
            engine="matplotlib",
            success=False,
            source_path=py_out,
            error_message=f"matplotlib execution failed:\n{proc.stderr or proc.stdout}",
        )

    return GraphicBuildResult(
        engine="matplotlib",
        success=True,
        svg_path=svg_out,
        png_path=png_out,
        source_path=py_out,
        has_svg_paths=_svg_has_geometry(svg_out),
        audit_mode="deterministic_only",
        audit_approved=True,
    )


def compile_with_visual_healing(
    engine: str,
    initial_code: str,
    output_dir: Path,
    stem: str,
    cfg: AppConfig,
    router: ModelRouter | None = None,
    repair_callback: Callable[[str, str], str] | None = None,
    extra_preamble: str = "",
    max_attempts: int = 3,
) -> GraphicBuildResult:
    """Compile graphic and run VLM visual audit (or deterministic audit if offline)."""
    code = initial_code
    last_res: GraphicBuildResult | None = None

    for attempt in range(1, max_attempts + 1):
        if engine == "tikz":
            res = compile_tikz(code, output_dir, stem, cfg, extra_preamble=extra_preamble)
        elif engine == "matplotlib":
            res = compile_matplotlib(code, output_dir, stem, cfg)
        else:
            raise ValueError(f"Unsupported graphics engine: {engine}")

        res.attempts = attempt
        last_res = res

        if not res.success:
            if repair_callback is not None and attempt < max_attempts:
                code = repair_callback(code, res.error_message)
                continue
            return res

        if router is not None and router.has_ready_model("visual_critic") and res.png_path is not None:
            verdict = router.inspect_image_json(
                role="visual_critic",
                image_path=res.png_path,
                system_prompt=(
                    "You are a strict scientific editorial graphics critic. Inspect the rendered "
                    "diagram and return JSON: {\"approved\": bool, \"issues\": [str], "
                    "\"fix_instructions\": str}. Reject if any labels overlap lines or text, "
                    "if arrows or text are clipped, or if the palette/math looks broken."
                ),
                user_prompt=f"Audit this {engine} graphic generated for stem '{stem}'.",
            )
            approved = bool(verdict.get("approved", False))
            issues = [str(x) for x in verdict.get("issues", [])]
            res.audit_mode = "vlm_critic"
            res.audit_approved = approved
            res.audit_issues = issues
            if approved:
                return res
            if repair_callback is not None and attempt < max_attempts:
                feedback = verdict.get("fix_instructions") or "; ".join(issues)
                code = repair_callback(code, f"Visual audit issues: {feedback}")
                continue
            return res

        res.audit_mode = "deterministic_only (GEMINI_API_KEY pending)"
        res.audit_approved = res.success and res.has_svg_paths and not res.overfull_warnings
        if res.overfull_warnings:
            res.audit_issues = list(res.overfull_warnings)
        return res

    assert last_res is not None
    return last_res
