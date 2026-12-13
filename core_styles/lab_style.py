"""Visual styling and geometric plotting helpers for My_notes editorial graphics.

Matches the editorial palette of Geometry_and_Physics (Common/course_notes.sty and
Common/lab_style.py) so Matplotlib figures and TikZ diagrams share a unified identity.
"""

from __future__ import annotations

import os
from pathlib import Path
from typing import Literal

import matplotlib as mpl
import matplotlib.pyplot as plt
import numpy as np
from cycler import cycler
from matplotlib.axes import Axes
from matplotlib.figure import Figure
from matplotlib.patches import Polygon

BLACK_MAIN = "#1A1A1A"
ORANGE_ACC = "#E65C00"
CREAM_BG = "#FBF8F1"
ORANGE_BG = "#FFF4EB"
GRAY_MUTED = "#7A746E"
PURE_BLACK = "#0D0D0D"
NAVY_ACC = "#1B365D"

PEACH_BG = "#F7E3D4"
SAGE_BG = "#DCE8E3"
SAGE_ACC = "#3E6E6A"
LAVENDER_BG = "#E9E3F2"
LAVENDER_ACC = "#5A4A78"
BUTTER_BG = "#F7ECC4"
WARM_RULE = "#DDD4C6"
INK_DARK_BG = "#141210"
INK_DARK_TEXT = "#F3EDE2"


THEME_PALETTES: dict[str, dict[str, str]] = {
    "paper": {
        "bg": CREAM_BG,
        "fg": BLACK_MAIN,
        "rule": WARM_RULE,
        "accent": ORANGE_ACC,
        "navy": NAVY_ACC,
        "sage": SAGE_ACC,
        "lavender": LAVENDER_ACC,
        "legend_bg": CREAM_BG,
        "grid": GRAY_MUTED,
    },
    "ink": {
        "bg": INK_DARK_BG,
        "fg": INK_DARK_TEXT,
        "rule": "#332D27",
        "accent": "#FF7A26",
        "navy": "#8FB4E8",
        "sage": "#85B8B2",
        "lavender": "#B6A6D6",
        "legend_bg": "#2B1D14",
        "grid": "#999086",
    },
    "study_blue": {
        "bg": "#F5F8FC",
        "fg": "#132033",
        "rule": "#D0DCEA",
        "accent": "#2563EB",
        "navy": "#1E3A8A",
        "sage": "#0F766E",
        "lavender": "#6D28D9",
        "legend_bg": "#FFFFFF",
        "grid": "#64748B",
    },
    "nordic_night": {
        "bg": "#141923",
        "fg": "#E6EDF7",
        "rule": "#2B364A",
        "accent": "#6CB4EE",
        "navy": "#81A1C1",
        "sage": "#8FBCBB",
        "lavender": "#B48EAD",
        "legend_bg": "#1D2432",
        "grid": "#8B9BB4",
    },
    "sage_forest": {
        "bg": "#F3F7F4",
        "fg": "#15241E",
        "rule": "#CFE0D6",
        "accent": "#2A6F56",
        "navy": "#264653",
        "sage": "#3D8B6E",
        "lavender": "#6C5B7B",
        "legend_bg": "#FAFDFB",
        "grid": "#5C7469",
    },
    "academic_sepia": {
        "bg": "#F4ECD8",
        "fg": "#2C2119",
        "rule": "#D8C9AA",
        "accent": "#8C3B24",
        "navy": "#2B4560",
        "sage": "#4A6B52",
        "lavender": "#6A4C6B",
        "legend_bg": "#FAF4E6",
        "grid": "#7A6A55",
    },
}

ThemeName = Literal[
    "paper",
    "ink",
    "study_blue",
    "nordic_night",
    "sage_forest",
    "academic_sepia",
]


def apply_course_style(
    dpi: int = 120,
    theme: ThemeName | str | None = None,
) -> None:
    """Configure Matplotlib rcParams matching any of the 6 Kandly Studio editorial themes.

    When ``theme`` is omitted, reads ``KANDLY_GRAPHIC_THEME`` from the environment
    (defaulting to ``"paper"``) so sandboxed compiler runs inherit the user's palette automatically.
    """
    resolved_theme = theme if theme is not None else os.environ.get("KANDLY_GRAPHIC_THEME", "paper")
    pal = THEME_PALETTES.get(str(resolved_theme), THEME_PALETTES["paper"])
    bg = pal["bg"]
    fg = pal["fg"]
    rule = pal["rule"]
    accent = pal["accent"]
    navy = pal["navy"]
    sage = pal["sage"]
    lavender = pal["lavender"]
    legend_bg = pal["legend_bg"]
    grid_color = pal["grid"]

    mpl.rcParams.update({
        "figure.facecolor": bg,
        "figure.dpi": dpi,
        "axes.facecolor": bg,
        "axes.edgecolor": rule,
        "axes.linewidth": 0.9,
        "axes.labelcolor": fg,
        "axes.titlecolor": fg,
        "axes.titleweight": "semibold",
        "axes.titlesize": 12,
        "axes.labelsize": 10.5,
        "axes.spines.top": False,
        "axes.spines.right": False,
        "axes.grid": True,
        "axes.prop_cycle": cycler(color=[accent, navy, sage, lavender, fg]),
        "grid.color": grid_color,
        "grid.linestyle": ":",
        "grid.linewidth": 0.7,
        "grid.alpha": 0.25,
        "xtick.color": fg,
        "ytick.color": fg,
        "xtick.labelsize": 9.5,
        "ytick.labelsize": 9.5,
        "text.color": fg,
        "legend.frameon": True,
        "legend.facecolor": legend_bg,
        "legend.edgecolor": rule,
        "legend.fontsize": 9.5,
        "svg.fonttype": "path",
    })


def setup_2d_axes(
    ax: Axes | None = None,
    xlim: tuple[float, float] = (-3.0, 3.0),
    ylim: tuple[float, float] = (-3.0, 3.0),
    title: str = "",
    xlabel: str = "$x$",
    ylabel: str = "$y$",
) -> Axes:
    """Create or format equal-aspect 2D Cartesian axes with subtle origin crosshairs."""
    if ax is None:
        _, ax = plt.subplots(figsize=(5.2, 5.2))
    ax.set_xlim(*xlim)
    ax.set_ylim(*ylim)
    ax.set_aspect("equal", adjustable="box")
    ax.axhline(0.0, color=GRAY_MUTED, lw=0.9, alpha=0.55, zorder=1)
    ax.axvline(0.0, color=GRAY_MUTED, lw=0.9, alpha=0.55, zorder=1)
    ax.set_xlabel(xlabel)
    ax.set_ylabel(ylabel)
    if title:
        ax.set_title(title, pad=12)
    return ax


def draw_vec2d(
    ax: Axes,
    v: np.ndarray | tuple[float, float] | list[float],
    origin: tuple[float, float] = (0.0, 0.0),
    color: str = ORANGE_ACC,
    label: str | None = None,
    lw: float = 2.2,
    ls: str = "-",
) -> None:
    """Draw a 2D geometric vector arrow from `origin` with optional label."""
    vx, vy = float(v[0]), float(v[1])
    ox, oy = float(origin[0]), float(origin[1])
    ax.annotate(
        "",
        xy=(ox + vx, oy + vy),
        xytext=(ox, oy),
        arrowprops={
            "arrowstyle": "-|>,head_length=0.55,head_width=0.32",
            "color": color,
            "lw": lw,
            "ls": ls,
            "shrinkA": 0,
            "shrinkB": 0,
        },
        zorder=4,
    )
    if label:
        ax.text(
            ox + vx * 1.06,
            oy + vy * 1.06,
            label,
            color=color,
            fontsize=10.5,
            fontweight="bold",
            ha="center",
            va="center",
            zorder=5,
        )


def draw_polygon2d(
    ax: Axes,
    vertices: np.ndarray | list[tuple[float, float]],
    color: str = NAVY_ACC,
    fill_alpha: float = 0.10,
    vertex_labels: list[str] | None = None,
    lw: float = 1.8,
) -> None:
    """Draw a 2D polygon and optionally annotate its vertices."""
    pts = np.asarray(vertices, dtype=float)
    patch = Polygon(
        pts,
        closed=True,
        facecolor=color,
        alpha=fill_alpha,
        edgecolor="none",
        zorder=2,
    )
    ax.add_patch(patch)
    closed = np.vstack([pts, pts[0]])
    ax.plot(closed[:, 0], closed[:, 1], color=color, lw=lw, zorder=3)
    ax.scatter(pts[:, 0], pts[:, 1], color=color, s=28, zorder=4)
    if vertex_labels is not None:
        centroid = pts.mean(axis=0)
        for pt, lbl in zip(pts, vertex_labels):
            direction = pt - centroid
            norm = np.linalg.norm(direction)
            offset = (direction / norm * 0.22) if norm > 1e-9 else np.array([0.15, 0.15])
            ax.text(
                pt[0] + offset[0],
                pt[1] + offset[1],
                lbl,
                color=str(mpl.rcParams.get("text.color", BLACK_MAIN)),
                fontsize=9.5,
                fontweight="bold",
                ha="center",
                va="center",
                zorder=5,
            )


def draw_1form_stack(
    ax: Axes,
    covector: tuple[float, float] | list[float] | np.ndarray,
    xlim: tuple[float, float] = (-3.0, 3.0),
    ylim: tuple[float, float] = (-3.0, 3.0),
    levels: range | list[float] | np.ndarray = range(-4, 5),
    color: str = NAVY_ACC,
    lw: float = 1.1,
    alpha: float = 0.65,
) -> None:
    """Plot parallel level lines w_x * x + w_y * y = c representing a 1-form in R^2."""
    wx, wy = float(covector[0]), float(covector[1])
    if abs(wx) < 1e-12 and abs(wy) < 1e-12:
        return
    xs = np.linspace(xlim[0], xlim[1], 200)
    ys = np.linspace(ylim[0], ylim[1], 200)
    for c in levels:
        c_val = float(c)
        if abs(wy) >= abs(wx):
            y_vals = (c_val - wx * xs) / wy
            mask = (y_vals >= ylim[0]) & (y_vals <= ylim[1])
            if np.any(mask):
                ax.plot(xs[mask], y_vals[mask], color=color, lw=lw, alpha=alpha, zorder=2)
        else:
            x_vals = (c_val - wy * ys) / wx
            mask = (x_vals >= xlim[0]) & (x_vals <= xlim[1])
            if np.any(mask):
                ax.plot(x_vals[mask], ys[mask], color=color, lw=lw, alpha=alpha, zorder=2)


def save_editorial_figure(
    fig: Figure,
    svg_path: str | Path,
    png_path: str | Path | None = None,
    dpi: int = 220,
) -> None:
    """Export a Matplotlib figure to path-outlined SVG (and optional PNG) matching figure facecolor."""
    mpl.rcParams["svg.fonttype"] = "path"
    bg = fig.get_facecolor()
    svg_p = Path(svg_path)
    svg_p.parent.mkdir(parents=True, exist_ok=True)
    fig.savefig(svg_p, format="svg", facecolor=bg, bbox_inches="tight", pad_inches=0.14)
    if png_path is not None:
        png_p = Path(png_path)
        png_p.parent.mkdir(parents=True, exist_ok=True)
        fig.savefig(png_p, format="png", dpi=dpi, facecolor=bg, bbox_inches="tight", pad_inches=0.14)
