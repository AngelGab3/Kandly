"""CLI entrypoint for studio_worker (Hito M1 verification and operations)."""

from __future__ import annotations

import argparse
import json
import shutil
from dataclasses import asdict
from pathlib import Path

from studio_worker.agents.daily_run import run_daily_cycle
from studio_worker.agents.evaluator import evaluate_answer
from studio_worker.agents.hypercorrection import resolve_pending_hypercorrections
from studio_worker.agents.pencil import recognize_handwritten_math
from studio_worker.agents.pipeline import process_notebook
from studio_worker.agents.router import ModelRouter
from studio_worker.api_server import run_local_server
from studio_worker.config import load_app_config
from studio_worker.db.local_vault import LocalVault
from studio_worker.export.anki_exporter import export_anki_apkg
from studio_worker.sync.notifier import send_morning_digest
from studio_worker.sync.supabase_sync import SupabaseSyncClient
from studio_worker.graphics.compiler import (
    DVISVGM_BIN,
    PDFLATEX_BIN,
    compile_with_visual_healing,
)
from studio_worker.ingest.collanote import (
    _sorted_cpage_names,
    render_cpage_to_png,
    render_pdf_page_to_png,
    scan_sources,
)
from studio_worker.ingest.state_db import StateDB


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
"""


def cmd_status() -> int:
    cfg = load_app_config()
    router = ModelRouter()

    tools = {
        "pdflatex": Path(PDFLATEX_BIN).exists(),
        "dvisvgm": Path(DVISVGM_BIN).exists(),
        "gs": shutil.which("gs") is not None or Path("/usr/local/bin/gs").exists(),
        "flutter": shutil.which("flutter") is not None or Path("/opt/homebrew/bin/flutter").exists(),
        "collanote_dir": cfg.sources.collanote_dir.exists(),
        "inbox_pdfs_dir": cfg.sources.inbox_pdfs_dir.exists(),
    }

    print("=== Environment & Tools ===")
    for k, v in tools.items():
        print(f"  {k:<16}: {'OK' if v else 'MISSING'}")

    print("\n=== ModelRouter Roles (models.yaml) ===")
    for st in router.check_configured_roles():
        p_state = "READY" if st.primary_ready else "NO_KEY"
        fb = f" | fallback={st.fallback_model} ({'READY' if st.fallback_ready else 'NO_KEY'})" if st.fallback_model else ""
        print(f"  {st.role:<22}: {st.primary_model} [{p_state}]{fb}")

    return 0 if all([tools["pdflatex"], tools["dvisvgm"], tools["gs"]]) else 1


def cmd_scan(include_excluded: bool) -> int:
    cfg = load_app_config()
    state_db = StateDB(cfg.paths.state_db)
    try:
        items = scan_sources(cfg, state_db=state_db, include_excluded=include_excluded)
    finally:
        state_db.close()

    print(f"Scanned {len(items)} source(s) from CollaNote & inbox_pdfs:")
    for it in items:
        changed_info = f", changed={len(it.changed_pages)}" if it.status == "local_ready" else ""
        print(
            f"  [{it.status:<13}] ({it.source_type}) {it.relative_name} "
            f"| pages={it.page_count}, strokes={it.total_strokes}{changed_info}"
        )
    return 0


def cmd_render_note(query: str, page: int | None) -> int:
    cfg = load_app_config()
    items = scan_sources(cfg, state_db=None, include_excluded=False)
    matches = [
        it
        for it in items
        if it.source_type == "collanote"
        and it.status == "local_ready"
        and query.lower() in it.relative_name.lower()
    ]
    if not matches:
        print(f"No local_ready CollaNote notebook matching '{query}'.")
        return 1

    target = matches[0]
    import zipfile

    with zipfile.ZipFile(target.path, "r") as zf:
        cpages = _sorted_cpage_names(zf.namelist())

    if page is not None:
        key = f"{page}.cpage"
        if key not in cpages:
            print(f"Page {page} ({key}) not found. Available: {cpages}")
            return 1
        pages_to_render = [key]
    else:
        pages_to_render = cpages

    slug = target.path.stem.replace(" ", "_")
    out_dir = cfg.paths.vault_dir / "ingested_previews" / slug
    results = []
    for key in pages_to_render:
        out_png = out_dir / f"{key.replace('.cpage', '')}.png"
        meta = render_cpage_to_png(target.path, key, out_png, scale=2.0, supersample=2)
        results.append(meta)

    print(json.dumps(results, indent=2, ensure_ascii=False))
    return 0


def cmd_showcase_graphics() -> int:
    cfg = load_app_config()
    router = ModelRouter()
    out_dir = cfg.paths.vault_dir / "graphics" / "showcase"

    res_tikz = compile_with_visual_healing(
        engine="tikz",
        initial_code=TIKZ_SHOWCASE,
        output_dir=out_dir,
        stem="tikz_quantum_isometry",
        cfg=cfg,
        router=router,
    )
    res_mpl = compile_with_visual_healing(
        engine="matplotlib",
        initial_code=MPL_SHOWCASE,
        output_dir=out_dir,
        stem="mpl_hamiltonian_flow",
        cfg=cfg,
        router=router,
    )

    summary = [
        {
            "stem": "tikz_quantum_isometry",
            "success": res_tikz.success,
            "svg": str(res_tikz.svg_path),
            "png": str(res_tikz.png_path),
            "has_svg_paths": res_tikz.has_svg_paths,
            "overfull_warnings": res_tikz.overfull_warnings,
            "audit_mode": res_tikz.audit_mode,
            "audit_approved": res_tikz.audit_approved,
            "error": res_tikz.error_message,
        },
        {
            "stem": "mpl_hamiltonian_flow",
            "success": res_mpl.success,
            "svg": str(res_mpl.svg_path),
            "png": str(res_mpl.png_path),
            "has_svg_paths": res_mpl.has_svg_paths,
            "overfull_warnings": res_mpl.overfull_warnings,
            "audit_mode": res_mpl.audit_mode,
            "audit_approved": res_mpl.audit_approved,
            "error": res_mpl.error_message,
        },
    ]
    print(json.dumps(summary, indent=2, ensure_ascii=False))
    return 0 if (res_tikz.success and res_mpl.success) else 1


def cmd_process_note(query: str, pages_raw: str | None, max_cards: int | None, force: bool) -> int:
    cfg = load_app_config()
    router = ModelRouter()
    vault = LocalVault(cfg.paths.vault_dir)
    state_db = StateDB(cfg.paths.state_db)
    try:
        pages = [int(p.strip()) for p in pages_raw.split(",") if p.strip()] if pages_raw else None
        summary = process_notebook(
            query=query,
            cfg=cfg,
            router=router,
            vault=vault,
            state_db=state_db,
            pages=pages,
            max_cards=max_cards,
            force=force,
        )
        print(json.dumps(asdict(summary), indent=2, ensure_ascii=False))
        return 0
    finally:
        vault.close()
        state_db.close()


def cmd_list_cards() -> int:
    cfg = load_app_config()
    vault = LocalVault(cfg.paths.vault_dir)
    try:
        cards = vault.list_cards()
        print(f"Total cards in vault: {len(cards)}")
        for c in cards:
            bridge_tag = " [BRIDGE]" if c.get("bridge_concept_id") else ""
            svg_ok = "SVG:OK" if (c.get("back_svg_path") and Path(c["back_svg_path"]).exists()) else "SVG:NONE"
            print(
                f"  {c['id'][:8]} | [{c['status']:<7}] ({c['language']}) {c['archetype']:<18} "
                f"| {c['title']}{bridge_tag} | {c.get('graphic_engine') or 'none'} ({svg_ok}) | reps={c['reps']}"
            )
        return 0
    finally:
        vault.close()


def cmd_evaluate(
    card_prefix: str,
    confidence: int,
    text: str,
    latex: str,
    audio: str | None,
    attempt: int,
    prior_question: str | None,
) -> int:
    cfg = load_app_config()
    router = ModelRouter()
    vault = LocalVault(cfg.paths.vault_dir)
    try:
        card = vault.get_card_by_prefix(card_prefix)
        if card is None:
            print(f"No card found matching prefix '{card_prefix}'.")
            return 1
        result = evaluate_answer(
            card=card,
            confidence_level=confidence,
            attempt_count=attempt,
            router=router,
            vault=vault,
            student_text=text,
            scratchpad_latex=latex,
            audio_path=Path(audio) if audio else None,
            prior_socratic_question=prior_question,
            desired_retention=cfg.study.target_retention,
        )
        print(json.dumps(result, indent=2, ensure_ascii=False))
        return 0
    finally:
        vault.close()


def cmd_export_anki(output: str | None) -> int:
    cfg = load_app_config()
    vault = LocalVault(cfg.paths.vault_dir)
    try:
        out_path = Path(output) if output else (cfg.paths.vault_dir / "exports" / "kandly_study.apkg")
        res = export_anki_apkg(vault, out_path)
        print(json.dumps(res, indent=2, ensure_ascii=False))
        return 0
    finally:
        vault.close()


def cmd_pencil_to_latex(image_path: str, hint: str) -> int:
    load_app_config()
    router = ModelRouter()
    res = recognize_handwritten_math(Path(image_path), router, context_hint=hint)
    print(json.dumps(res, indent=2, ensure_ascii=False))
    return 0


def cmd_sync_supabase(dry_run: bool, pull_only: bool) -> int:
    cfg = load_app_config()
    vault = LocalVault(cfg.paths.vault_dir)
    sync_client = SupabaseSyncClient()
    try:
        if dry_run:
            manifest = sync_client.build_push_manifest(vault)
            print(json.dumps({"dry_run": True, "counts": manifest["counts"], "svg_uploads": manifest["svg_uploads"]}, indent=2, ensure_ascii=False))
            return 0
        if pull_only:
            res = sync_client.pull_reviews(vault)
            print(json.dumps(res, indent=2, ensure_ascii=False))
            return 0
        push_res = sync_client.push_all(vault)
        pull_res = sync_client.pull_reviews(vault)
        print(json.dumps({"push": push_res, "pull": pull_res}, indent=2, ensure_ascii=False))
        return 0
    finally:
        vault.close()


def cmd_serve_local(host: str, port: int) -> int:
    run_local_server(host=host, port=port)
    return 0


def cmd_resolve_hypercorrections(limit: int) -> int:
    cfg = load_app_config()
    router = ModelRouter()
    vault = LocalVault(cfg.paths.vault_dir)
    try:
        res = resolve_pending_hypercorrections(cfg=cfg, router=router, vault=vault, limit=limit)
        print(json.dumps({"resolved_count": len(res), "cards": res}, indent=2, ensure_ascii=False))
        return 0
    finally:
        vault.close()


def cmd_send_digest(dry_run: bool) -> int:
    cfg = load_app_config()
    vault = LocalVault(cfg.paths.vault_dir)
    try:
        res = send_morning_digest(cfg=cfg, vault=vault, dry_run=dry_run)
        print(json.dumps(res, indent=2, ensure_ascii=False))
        return 0
    finally:
        vault.close()


def cmd_daily_run(skip_ingest: bool, dry_run_email: bool, skip_sync: bool) -> int:
    cfg = load_app_config()
    router = ModelRouter()
    vault = LocalVault(cfg.paths.vault_dir)
    state_db = StateDB(cfg.paths.state_db)
    try:
        res = run_daily_cycle(
            cfg=cfg,
            router=router,
            vault=vault,
            state_db=state_db,
            skip_ingest=skip_ingest,
            dry_run_email=dry_run_email,
            skip_sync=skip_sync,
        )
        print(json.dumps(res, indent=2, ensure_ascii=False))
        return 0
    finally:
        vault.close()
        state_db.close()


def main() -> int:
    parser = argparse.ArgumentParser(prog="studio_worker", description="Kandly local studio worker")
    sub = parser.add_subparsers(dest="command", required=True)

    sub.add_parser("status", help="Check local tools, CollaNote folder, and ModelRouter keys")

    p_scan = sub.add_parser("scan", help="Scan CollaNote (.cnote) and inbox_pdfs/")
    p_scan.add_argument("--include-excluded", action="store_true")

    p_render = sub.add_parser("render-note", help="Render a CollaNote page to PNG preview")
    p_render.add_argument("query", help="Substring of the .cnote notebook name")
    p_render.add_argument("--page", type=int, default=None, help="Zero-based page index")

    sub.add_parser("showcase-graphics", help="Compile editorial TikZ and Matplotlib SVG+PNG samples")

    p_proc = sub.add_parser("process-note", help="Extract concepts, author cards, and compile audited SVGs")
    p_proc.add_argument("query", help="Substring of the notebook or PDF name")
    p_proc.add_argument("--pages", type=str, default=None, help="Comma-separated zero-based page indices, e.g. 0,1")
    p_proc.add_argument("--max-cards", type=int, default=None, help="Maximum new cards to author in this run")
    p_proc.add_argument("--force", action="store_true", help="Reprocess pages even if hash unchanged")

    sub.add_parser("list-cards", help="List authored cards and FSRS status in vault/knowledge.sqlite")

    p_eval = sub.add_parser("evaluate", help="Evaluate student answer against atomic rubric (bilingual)")
    p_eval.add_argument("card_prefix", help="Card ID prefix (e.g. first 8 chars)")
    p_eval.add_argument("--confidence", type=int, required=True, choices=[1, 2, 3])
    p_eval.add_argument("--text", type=str, default="")
    p_eval.add_argument("--latex", type=str, default="")
    p_eval.add_argument("--audio", type=str, default=None)
    p_eval.add_argument("--attempt", type=int, default=1, choices=[1, 2])
    p_eval.add_argument("--prior-question", type=str, default=None)

    p_anki = sub.add_parser("export-anki", help="Export active cards and SVGs to an Anki .apkg deck")
    p_anki.add_argument("--output", type=str, default=None)

    p_pencil = sub.add_parser("pencil-to-latex", help="Convert handwritten math image to clean LaTeX")
    p_pencil.add_argument("image_path", help="Path to PNG/JPEG image of handwritten math")
    p_pencil.add_argument("--hint", type=str, default="")

    p_sync = sub.add_parser("sync-supabase", help="Sync LocalVault and SVGs with Supabase Cloud")
    p_sync.add_argument("--dry-run", action="store_true", help="Inspect push manifest without network calls")
    p_sync.add_argument("--pull-only", action="store_true", help="Pull remote iPad reviews only")

    p_srv = sub.add_parser("serve-local", help="Run local mirror HTTP API for study_app")
    p_srv.add_argument("--host", type=str, default="127.0.0.1")
    p_srv.add_argument("--port", type=int, default=8765)

    p_hc = sub.add_parser(
        "resolve-hypercorrections",
        help="Generate counterexample cards for unresolved high-confidence errors",
    )
    p_hc.add_argument("--limit", type=int, default=3)

    p_dig = sub.add_parser("send-digest", help="Generate and send morning editorial HTML digest")
    p_dig.add_argument("--dry-run", action="store_true")

    p_daily = sub.add_parser("daily-run", help="Run unified daily sync -> ingest -> hypercorrection -> digest cycle")
    p_daily.add_argument("--skip-ingest", action="store_true")
    p_daily.add_argument("--dry-run-email", action="store_true")
    p_daily.add_argument("--skip-sync", action="store_true")

    args = parser.parse_args()
    if args.command == "status":
        return cmd_status()
    if args.command == "scan":
        return cmd_scan(include_excluded=args.include_excluded)
    if args.command == "render-note":
        return cmd_render_note(query=args.query, page=args.page)
    if args.command == "showcase-graphics":
        return cmd_showcase_graphics()
    if args.command == "process-note":
        return cmd_process_note(args.query, args.pages, args.max_cards, args.force)
    if args.command == "list-cards":
        return cmd_list_cards()
    if args.command == "evaluate":
        return cmd_evaluate(
            args.card_prefix,
            args.confidence,
            args.text,
            args.latex,
            args.audio,
            args.attempt,
            args.prior_question,
        )
    if args.command == "export-anki":
        return cmd_export_anki(args.output)
    if args.command == "pencil-to-latex":
        return cmd_pencil_to_latex(args.image_path, args.hint)
    if args.command == "sync-supabase":
        return cmd_sync_supabase(args.dry_run, args.pull_only)
    if args.command == "serve-local":
        return cmd_serve_local(args.host, args.port)
    if args.command == "resolve-hypercorrections":
        return cmd_resolve_hypercorrections(args.limit)
    if args.command == "send-digest":
        return cmd_send_digest(args.dry_run)
    if args.command == "daily-run":
        return cmd_daily_run(args.skip_ingest, args.dry_run_email, args.skip_sync)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
