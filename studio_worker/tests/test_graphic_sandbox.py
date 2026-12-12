"""Security and safety tests for the Matplotlib AST sandbox & secret-stripped environment."""

from __future__ import annotations

from pathlib import Path

import pytest
from studio_worker.adapters.graphic_compiler import (
    UnsafeGraphicCodeError,
    build_sandboxed_matplotlib_env,
    build_tikz_env,
    validate_matplotlib_ast,
)


def test_validate_matplotlib_ast_allows_safe_scientific_script() -> None:
    code = """
import os
import math
import numpy as np
import matplotlib.pyplot as plt
from lab_style import apply_course_style, save_editorial_figure

apply_course_style(dpi=150)
fig, ax = plt.subplots()
x = np.linspace(0, math.pi, 10)
ax.plot(x, np.sin(x))
save_editorial_figure(fig, os.environ["OUTPUT_SVG"], os.environ["OUTPUT_PNG"])
"""
    validate_matplotlib_ast(code)


@pytest.mark.parametrize(
    "malicious_code",
    [
        "import subprocess\nsubprocess.run(['ls'])",
        "import urllib.request\nurllib.request.urlopen('https://evil.example')",
        "import os\nos.system('env')",
        "eval('1+1')",
        "open('/etc/passwd').read()",
        "__import__('os').environ",
    ],
)
def test_validate_matplotlib_ast_blocks_dangerous_code(malicious_code: str) -> None:
    with pytest.raises(UnsafeGraphicCodeError):
        validate_matplotlib_ast(malicious_code)


def test_subprocess_envs_never_expose_api_secrets(monkeypatch: pytest.MonkeyPatch, tmp_path: Path) -> None:
    monkeypatch.setenv("GEMINI_API_KEY", "secret-gemini")
    monkeypatch.setenv("SUPABASE_SERVICE_ROLE_KEY", "secret-supabase")
    monkeypatch.setenv("GROQ_API_KEY", "secret-groq")
    monkeypatch.setenv("RESEND_API_KEY", "secret-resend")
    monkeypatch.setenv("NVIDIA_API_KEY", "secret-nvidia")

    mpl_env = build_sandboxed_matplotlib_env(
        core_styles_dir=tmp_path / "core_styles",
        svg_out=tmp_path / "out.svg",
        png_out=tmp_path / "out.png",
        mpl_config_dir=tmp_path / "mpl",
    )
    tikz_env = build_tikz_env(tmp_path / "core_styles")

    for secret_key in (
        "GEMINI_API_KEY",
        "SUPABASE_SERVICE_ROLE_KEY",
        "GROQ_API_KEY",
        "RESEND_API_KEY",
        "NVIDIA_API_KEY",
    ):
        assert secret_key not in mpl_env
        assert secret_key not in tikz_env
