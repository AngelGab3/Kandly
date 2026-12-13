"""Visual styling and geometric plotting helpers for My_notes editorial graphics.

Matches the editorial palette of Geometry_and_Physics (Common/course_notes.sty and
Common/lab_style.py) so Matplotlib figures and TikZ diagrams share a unified identity.
"""

from __future__ import annotations

from pathlib import Path
from typing import Literal

import matplotlib as mpl
import matplotlib.pyplot as plt
import numpy as np
from cycler import cycler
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


def apply_course_style(
    dpi: int = 120,
    theme: Literal["paper", "ink"] = "paper",
) -> None:
    """Configure Matplotlib rcParams matching the editorial Papel Claro or Tinta Oscura theme."""
    is_ink = theme == "ink"
    bg = INK_DARK_BG if is_ink else CREAM_BG
    fg = INK_DARK_TEXT if is_ink else BLACK_MAIN
    rule = "#332D27" if is_ink else WARM_RULE
    accent = "#FF7A26" if is_ink else ORANGE_ACC
    navy = "#8FB4E8" if is_ink else NAVY_ACC
    sage = "#85B8B2" if is_ink else SAGE_ACC
    lavender = "#B6A6D6" if is_ink else LAVENDER_ACC
    legend_bg = "#2B1D14" if is_ink else CREAM_BG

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
        "grid.color": GRAY_MUTED,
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
    ax: plt.Axes | None = None,
    xlim: tuple[float, float] = (-3.0, 3.0),
    ylim: tuple[float, float] = (-3.0, 3.0),
    title: str = "",
    xlabel: str = "$x$",
    ylabel: str = "$y$",
) -> plt.Axes:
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
    ax: plt.Axes,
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
        arrowprops=dict(
            arrowstyle="-|>,head_length=0.55,head_width=0.32",
            color=color,
            lw=lw,
            ls=ls,
            shrinkA=0,
            shrinkB=0,
        ),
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
    ax: plt.Axes,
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
                color=BLACK_MAIN,
                fontsize=9.5,
                fontweight="bold",
                ha="center",
                va="center",
                zorder=5,
            )


def draw_1form_stack(
    ax: plt.Axes,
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
    fig: plt.Figure,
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
