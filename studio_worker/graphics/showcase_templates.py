"""Showcase TikZ & Matplotlib source templates extracted from the CLI."""

from __future__ import annotations

TIKZ_SHOWCASE = r"""
\begin{tikzpicture}[scale=1.0]
  % Panel (a): Transformacion Unitaria (Isometria en H)
  \begin{scope}[xshift=-4.3cm]
    \draw[axisline] (-2.1,0) -- (2.25,0) node[right, font=\scriptsize\bfseries] {$\ket{0}$};
    \draw[axisline] (0,-2.0) -- (0,2.25) node[above, font=\scriptsize\bfseries] {$\ket{1}$};
    \draw[dashedsym, opacity=0.55] (0,0) circle (1.55);

    \coordinate (psi) at (25:1.55);
    \coordinate (Upsi) at (110:1.55);

    \draw[vecaux] (0,0) -- (psi);
    \node[color=navyaccent, font=\footnotesize\bfseries, right=3pt] at (psi) {$\ket{\psi}$};

    \draw[vecmain] (0,0) -- (Upsi);
    \node[color=orangeacc, font=\footnotesize\bfseries, above left=2pt] at (Upsi) {$U\ket{\psi}$};

    \draw[-{Stealth[length=2.1mm]}, color=orangeacc, line width=0.95pt]
      (28:1.00) arc (28:106:1.00);
    \node[color=orangeacc, font=\scriptsize\bfseries, fill=creambg, inner sep=1.2pt] at (50:1.28) {$U \in \U(2)$};

    \node[font=\footnotesize\bfseries, align=center] at (0,-2.55)
      {(a) Evoluci\'on unitaria ($U^\dagger U = I$)\\[-1pt]
       \scriptsize\color{graymuted}Conserva norma $\braket{\psi}{\psi}=1$ y es reversible};
  \end{scope}

  % Panel (b): Proyeccion Ortogonal (Colapso Irreversible)
  \begin{scope}[xshift=4.3cm]
    \draw[axisline] (-2.1,0) -- (2.25,0) node[right, font=\scriptsize\bfseries] {$\ket{0}$};
    \draw[axisline] (0,-2.0) -- (0,2.25) node[above, font=\scriptsize\bfseries] {$\ket{1}$};
    \draw[dashedsym, opacity=0.4] (0,0) circle (1.55);

    \coordinate (psiB) at (38:1.55);
    \coordinate (projB) at (1.221,0);

    \draw[vecaux] (0,0) -- (psiB);
    \node[color=navyaccent, font=\footnotesize\bfseries, above right=2pt] at (psiB) {$\ket{\psi}$};

    \draw[dashed, color=graymuted, line width=0.9pt] (psiB) -- (projB);
    \draw[vecmain] (0,0) -- (projB);
    \fill[orangeacc] (projB) circle (2.2pt);
    \node[color=orangeacc, font=\footnotesize\bfseries, fill=creambg, inner sep=1.2pt, below left=5pt and -2pt] at (projB) {$P_0\ket{\psi}$};

    \node[font=\footnotesize\bfseries, align=center] at (0,-2.55)
      {(b) Medici\'on / Proyecci\'on ($P_0^2 = P_0$)\\[-1pt]
       \scriptsize\color{graymuted}Destruye componente en $\ket{1}$ y fase relativa};
  \end{scope}
\end{tikzpicture}
"""


MPL_SHOWCASE = r"""
import os
import numpy as np
import matplotlib.pyplot as plt
from lab_style import (
    BLACK_MAIN,
    CREAM_BG,
    GRAY_MUTED,
    NAVY_ACC,
    ORANGE_ACC,
    apply_course_style,
    draw_polygon2d,
    save_editorial_figure,
    setup_2d_axes,
)

apply_course_style(dpi=150)

fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(10.6, 4.7), facecolor=CREAM_BG)
fig.subplots_adjust(wspace=0.34)

q = np.linspace(-2.4, 2.4, 15)
p = np.linspace(-2.4, 2.4, 15)
Q, P = np.meshgrid(q, p)

setup_2d_axes(
    ax1,
    xlim=(-2.5, 2.5),
    ylim=(-2.5, 2.5),
    title="(a) Flujo Hamiltoniano ($\\nabla\\cdot X_H = 0$)",
    xlabel="$q$",
    ylabel="$p$",
)
ax1.quiver(Q, P, P, -Q, color=GRAY_MUTED, alpha=0.45, scale=28, width=0.004, zorder=1)
theta = np.linspace(0, 2 * np.pi, 200)
ax1.plot(1.48 * np.cos(theta), 1.48 * np.sin(theta), color=NAVY_ACC, lw=1.6, ls="--", zorder=2)

patch0 = np.array([[1.08, -0.34], [1.76, -0.34], [1.76, 0.34], [1.08, 0.34]])
ang = 1.05
rot = np.array([[np.cos(ang), -np.sin(ang)], [np.sin(ang), np.cos(ang)]])
patch1 = patch0 @ rot.T
draw_polygon2d(ax1, patch0, color=NAVY_ACC, fill_alpha=0.14, lw=1.6)
draw_polygon2d(ax1, patch1, color=ORANGE_ACC, fill_alpha=0.18, lw=1.8)
ax1.text(
    1.42,
    -0.78,
    "$\\Omega(0)$",
    color=NAVY_ACC,
    fontsize=9.5,
    fontweight="bold",
    ha="center",
    bbox=dict(boxstyle="round,pad=0.18", facecolor=CREAM_BG, edgecolor="none", alpha=0.9),
    zorder=6,
)
c1 = patch1.mean(axis=0)
ax1.text(
    c1[0] + 0.45,
    c1[1] + 0.58,
    "$\\Phi_t(\\Omega)$",
    color=ORANGE_ACC,
    fontsize=9.5,
    fontweight="bold",
    ha="center",
    bbox=dict(boxstyle="round,pad=0.18", facecolor=CREAM_BG, edgecolor="none", alpha=0.9),
    zorder=6,
)

setup_2d_axes(
    ax2,
    xlim=(-2.5, 2.5),
    ylim=(-2.5, 2.5),
    title="(b) Flujo Disipativo ($\\gamma = 0.45$)",
    xlabel="$q$",
    ylabel="$p$",
)
gamma = 0.45
ax2.quiver(Q, P, P, -Q - gamma * P, color=GRAY_MUTED, alpha=0.45, scale=28, width=0.004, zorder=1)
ts = np.linspace(0, 6.5, 220)
q_traj = 1.65 * np.exp(-0.5 * gamma * ts) * np.cos(0.97 * ts)
p_traj = -1.65 * np.exp(-0.5 * gamma * ts) * (0.5 * gamma * np.cos(0.97 * ts) + 0.97 * np.sin(0.97 * ts))
ax2.plot(q_traj, p_traj, color=ORANGE_ACC, lw=1.9, zorder=3, label="Trayectoria hacia atractor")
ax2.scatter([0.0], [0.0], color=BLACK_MAIN, s=38, zorder=5)
ax2.legend(loc="upper right")

save_editorial_figure(fig, os.environ["OUTPUT_SVG"], os.environ["OUTPUT_PNG"], dpi=220)
plt.close(fig)
"""
