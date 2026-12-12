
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

# (a) Conservative Hamiltonian flow (symplectic area preserved)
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

# Evolve a phase-space patch counterclockwise by 1.05 rad (Liouville invariant)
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

# (b) Damped dissipative flow (phase volume contracts)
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
