"""Sandboxed editorial TikZ (pdflatex -no-shell-escape + dvisvgm) and Matplotlib compilers."""

from __future__ import annotations

import ast
import os
import re
import subprocess
import sys
import tempfile
from collections.abc import Callable
from dataclasses import dataclass, field
from pathlib import Path

import pymupdf as fitz  # PyMuPDF

from studio_worker.adapters.llm_router import LlmPort
from studio_worker.config import AppConfig

TEX_BIN_DIR = "/Library/TeX/texbin"
PDFLATEX_BIN = f"{TEX_BIN_DIR}/pdflatex"
DVISVGM_BIN = f"{TEX_BIN_DIR}/dvisvgm"

_ALLOWED_IMPORTS = frozenset({"os", "math", "numpy", "matplotlib", "lab_style"})
_FORBIDDEN_CALLS = frozenset({"eval", "exec", "compile", "__import__", "open"})
_FORBIDDEN_ATTRS = frozenset({"system", "popen", "spawnl", "spawnlp", "execv", "execve", "fork"})


class UnsafeGraphicCodeError(ValueError):
    """Raised when LLM-generated Matplotlib code fails static AST sandbox checks."""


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


def validate_matplotlib_ast(python_code: str) -> None:
    """Validate LLM-generated Matplotlib code against strict import and syscall allowlists."""
    try:
        tree = ast.parse(python_code)
    except SyntaxError as exc:
        raise UnsafeGraphicCodeError(f"SyntaxError in Matplotlib code: {exc}") from exc

    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for alias in node.names:
                top_pkg = alias.name.split(".")[0]
                if top_pkg not in _ALLOWED_IMPORTS:
                    raise UnsafeGraphicCodeError(f"Disallowed import: '{alias.name}'")
        elif isinstance(node, ast.ImportFrom):
            if node.module is None:
                raise UnsafeGraphicCodeError("Relative imports are disallowed in Matplotlib scripts")
            top_pkg = node.module.split(".")[0]
            if top_pkg not in _ALLOWED_IMPORTS:
                raise UnsafeGraphicCodeError(f"Disallowed import from: '{node.module}'")
        elif isinstance(node, ast.Call):
            if isinstance(node.func, ast.Name) and node.func.id in _FORBIDDEN_CALLS:
                raise UnsafeGraphicCodeError(f"Disallowed built-in call: '{node.func.id}'")
            if isinstance(node.func, ast.Attribute) and node.func.attr in _FORBIDDEN_ATTRS:
                raise UnsafeGraphicCodeError(f"Disallowed attribute call: '{node.func.attr}'")


def build_tikz_env(core_styles_dir: Path) -> dict[str, str]:
    env = {
        "PATH": f"{TEX_BIN_DIR}:/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin",
        "TEXINPUTS": f"{core_styles_dir}:",
    }
    if "HOME" in os.environ:
        env["HOME"] = os.environ["HOME"]
    if "TMPDIR" in os.environ:
        env["TMPDIR"] = os.environ["TMPDIR"]
    return env


def tikz_theme_preamble(theme_mode: str = "paper") -> str:
    """Return the study_graphics.sty theme switcher macro for the selected editorial theme."""
    mapping = {
        "ink": r"\kandlysetthemeink",
        "study_blue": r"\kandlysetthemestudyblue",
        "nordic_night": r"\kandlysetthemenordicnight",
        "sage_forest": r"\kandlysetthemesageforest",
        "academic_sepia": r"\kandlysetthemeacademicsepia",
    }
    return mapping.get(str(theme_mode), "")


def build_sandboxed_matplotlib_env(
    core_styles_dir: Path,
    svg_out: Path,
    png_out: Path,
    mpl_config_dir: Path,
    theme_mode: str = "paper",
) -> dict[str, str]:
    """Build a minimal environment with zero API keys/secrets exposed to child Python processes."""
    env = {
        "PATH": "/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin",
        "PYTHONPATH": str(core_styles_dir),
        "OUTPUT_SVG": str(svg_out),
        "OUTPUT_PNG": str(png_out),
        "KANDLY_GRAPHIC_THEME": str(theme_mode),
        "MPLBACKEND": "Agg",
        "MPLCONFIGDIR": str(mpl_config_dir),
    }
    if "TMPDIR" in os.environ:
        env["TMPDIR"] = os.environ["TMPDIR"]
    return env


def _inject_editorial_frame(tikz_body: str) -> str:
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
    """Compile standalone TikZ via DVI (-no-shell-escape) + dvisvgm into vector SVG + PNG."""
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

    dvi_tex_source = (
        "\\def\\pgfsysdriver{pgfsys-dvisvgm.def}\n"
        "\\PassOptionsToPackage{dvisvgm}{xcolor}\n"
        + clean_tex_source
    )

    env = build_tikz_env(cfg.paths.core_styles_dir)
    with tempfile.TemporaryDirectory(prefix="tikz_build_") as tmp:
        tmp_dir = Path(tmp)
        tmp_tex = tmp_dir / "diagram.tex"
        tmp_tex.write_text(dvi_tex_source, encoding="utf-8")

        proc_tex = subprocess.run(
            [
                PDFLATEX_BIN,
                "-no-shell-escape",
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
    theme_mode: str = "paper",
) -> GraphicBuildResult:
    """Validate AST and execute a Matplotlib script in a stripped secret-free environment."""
    out_dir = Path(output_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    svg_out = out_dir / f"{stem}.svg"
    png_out = out_dir / f"{stem}.png"
    py_out = out_dir / f"{stem}.py"

    py_out.write_text(python_code, encoding="utf-8")
    try:
        validate_matplotlib_ast(python_code)
    except UnsafeGraphicCodeError as exc:
        return GraphicBuildResult(
            engine="matplotlib",
            success=False,
            source_path=py_out,
            error_message=f"Sandbox rejected Matplotlib script: {exc}",
        )

    with tempfile.TemporaryDirectory(prefix="mpl_cfg_") as mpl_tmp:
        env = build_sandboxed_matplotlib_env(
            cfg.paths.core_styles_dir, svg_out, png_out, Path(mpl_tmp), theme_mode=theme_mode
        )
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
    router: LlmPort | None = None,
    repair_callback: Callable[[str, str], str] | None = None,
    extra_preamble: str = "",
    max_attempts: int = 3,
    theme_mode: str = "paper",
) -> GraphicBuildResult:
    """Compile graphic and run VLM visual audit (or deterministic audit if offline)."""
    code = initial_code
    last_res: GraphicBuildResult | None = None
    theme_cmd = tikz_theme_preamble(theme_mode)
    combined_preamble = "\n".join(p for p in [theme_cmd, extra_preamble.strip()] if p)

    for attempt in range(1, max_attempts + 1):
        if engine == "tikz":
            res = compile_tikz(code, output_dir, stem, cfg, extra_preamble=combined_preamble)
        elif engine == "matplotlib":
            res = compile_matplotlib(code, output_dir, stem, cfg, theme_mode=theme_mode)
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
                feedback = str(verdict.get("fix_instructions") or "; ".join(issues))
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
