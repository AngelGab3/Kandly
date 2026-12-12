"""Typer CLI entrypoint preserving all Kandly subcommands and flags."""

from __future__ import annotations

import json
import shutil
import zipfile
from dataclasses import asdict
from pathlib import Path
from typing import Annotated

import typer

from studio_worker.adapters.anki_exporter import export_anki_apkg
from studio_worker.adapters.collanote_reader import (
    render_cpage_to_png,
    scan_sources,
    sorted_cpage_names,
)
from studio_worker.adapters.digest_notifier import send_morning_digest
from studio_worker.adapters.graphic_compiler import (
    DVISVGM_BIN,
    PDFLATEX_BIN,
    compile_with_visual_healing,
)
from studio_worker.adapters.llm_router import ModelRouter
from studio_worker.adapters.state_store import StateStore
from studio_worker.adapters.supabase_client import SupabaseSyncClient
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import load_app_config
from studio_worker.entrypoints.api import export_openapi_schema, run_local_server
from studio_worker.graphics.showcase_templates import MPL_SHOWCASE, TIKZ_SHOWCASE
from studio_worker.services.daily_cycle import run_daily_cycle
from studio_worker.services.evaluator import evaluate_answer
from studio_worker.services.hypercorrection import resolve_pending_hypercorrections
from studio_worker.services.pencil import recognize_handwritten_math
from studio_worker.services.pipeline import process_notebook

app = typer.Typer(
    name="studio_worker",
    help="Kandly local studio worker CLI",
    no_args_is_help=True,
    add_completion=False,
)


@app.command()
def status() -> None:
    """Check local tools, CollaNote folder, and ModelRouter keys."""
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

    if not all([tools["pdflatex"], tools["dvisvgm"], tools["gs"]]):
        raise typer.Exit(code=1)


@app.command()
def scan(
    include_excluded: Annotated[bool, typer.Option("--include-excluded")] = False,
) -> None:
    """Scan CollaNote (.cnote) and inbox_pdfs/."""
    cfg = load_app_config()
    state_db = StateStore(cfg.paths.state_db)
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


@app.command("render-note")
def render_note(
    query: Annotated[str, typer.Argument(help="Substring of the .cnote notebook name")],
    page: Annotated[int | None, typer.Option("--page", help="Zero-based page index")] = None,
) -> None:
    """Render a CollaNote page to PNG preview."""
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
        raise typer.Exit(code=1)

    target = matches[0]
    with zipfile.ZipFile(target.path, "r") as zf:
        cpages = sorted_cpage_names(zf.namelist())

    if page is not None:
        key = f"{page}.cpage"
        if key not in cpages:
            print(f"Page {page} ({key}) not found. Available: {cpages}")
            raise typer.Exit(code=1)
        pages_to_render = [key]
    else:
        pages_to_render = cpages

    slug = target.path.stem.replace(" ", "_")
    out_dir = cfg.paths.vault_dir / "ingested_previews" / slug
    results = [
        render_cpage_to_png(target.path, key, out_dir / f"{key.replace('.cpage', '')}.png", scale=2.0, supersample=2)
        for key in pages_to_render
    ]
    print(json.dumps(results, indent=2, ensure_ascii=False))


@app.command("showcase-graphics")
def showcase_graphics() -> None:
    """Compile editorial TikZ and Matplotlib SVG+PNG samples."""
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
    if not (res_tikz.success and res_mpl.success):
        raise typer.Exit(code=1)


@app.command("process-note")
def process_note(
    query: Annotated[str, typer.Argument(help="Substring of the notebook or PDF name")],
    pages: Annotated[str | None, typer.Option("--pages", help="Comma-separated page indices")] = None,
    max_cards: Annotated[int | None, typer.Option("--max-cards")] = None,
    force: Annotated[bool, typer.Option("--force")] = False,
) -> None:
    """Extract concepts, author cards, and compile audited SVGs."""
    cfg = load_app_config()
    router = ModelRouter()
    vault = VaultRepository(cfg.paths.vault_dir)
    state_db = StateStore(cfg.paths.state_db)
    try:
        parsed_pages = [int(p.strip()) for p in pages.split(",") if p.strip()] if pages else None
        summary = process_notebook(
            query=query,
            cfg=cfg,
            router=router,
            vault=vault,
            state_db=state_db,
            pages=parsed_pages,
            max_cards=max_cards,
            force=force,
        )
        print(json.dumps(asdict(summary), indent=2, ensure_ascii=False))
    finally:
        vault.close()
        state_db.close()


@app.command("list-cards")
def list_cards() -> None:
    """List authored cards and FSRS status in vault/knowledge.sqlite."""
    cfg = load_app_config()
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        cards = vault.list_cards()
        print(f"Total cards in vault: {len(cards)}")
        for c in cards:
            bridge_tag = " [BRIDGE]" if c.get("bridge_concept_id") else ""
            svg_ok = "SVG:OK" if (c.get("back_svg_path") and Path(str(c["back_svg_path"])).exists()) else "SVG:NONE"
            print(
                f"  {str(c['id'])[:8]} | [{c['status']:<7}] ({c['language']}) {c['archetype']:<18} "
                f"| {c['title']}{bridge_tag} | {c.get('graphic_engine') or 'none'} ({svg_ok}) | reps={c['reps']}"
            )
    finally:
        vault.close()


@app.command()
def evaluate(
    card_prefix: Annotated[str, typer.Argument(help="Card ID prefix")],
    confidence: Annotated[int, typer.Option("--confidence", min=1, max=3)],
    text: Annotated[str, typer.Option("--text")] = "",
    latex: Annotated[str, typer.Option("--latex")] = "",
    audio: Annotated[str | None, typer.Option("--audio")] = None,
    attempt: Annotated[int, typer.Option("--attempt", min=1, max=2)] = 1,
    prior_question: Annotated[str | None, typer.Option("--prior-question")] = None,
) -> None:
    """Evaluate student answer against atomic rubric (bilingual)."""
    cfg = load_app_config()
    router = ModelRouter()
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        card = vault.get_card_by_prefix(card_prefix)
        if card is None:
            print(f"No card found matching prefix '{card_prefix}'.")
            raise typer.Exit(code=1)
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
    finally:
        vault.close()


@app.command("export-anki")
def export_anki(
    output: Annotated[str | None, typer.Option("--output")] = None,
) -> None:
    """Export active cards and SVGs to an Anki .apkg deck."""
    cfg = load_app_config()
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        out_path = Path(output) if output else (cfg.paths.vault_dir / "exports" / "kandly_study.apkg")
        res = export_anki_apkg(vault, out_path)
        print(json.dumps(res, indent=2, ensure_ascii=False))
    finally:
        vault.close()


@app.command("pencil-to-latex")
def pencil_to_latex(
    image_path: Annotated[str, typer.Argument(help="Path to PNG/JPEG image")],
    hint: Annotated[str, typer.Option("--hint")] = "",
) -> None:
    """Convert handwritten math image to clean LaTeX."""
    load_app_config()
    router = ModelRouter()
    res = recognize_handwritten_math(Path(image_path), router, context_hint=hint)
    print(json.dumps(res, indent=2, ensure_ascii=False))


@app.command("sync-supabase")
def sync_supabase(
    dry_run: Annotated[bool, typer.Option("--dry-run")] = False,
    pull_only: Annotated[bool, typer.Option("--pull-only")] = False,
) -> None:
    """Sync LocalVault and SVGs with Supabase Cloud."""
    cfg = load_app_config()
    vault = VaultRepository(cfg.paths.vault_dir)
    sync_client = SupabaseSyncClient()
    try:
        if dry_run:
            manifest = sync_client.build_push_manifest(vault)
            print(
                json.dumps(
                    {"dry_run": True, "counts": manifest["counts"], "svg_uploads": manifest["svg_uploads"]},
                    indent=2,
                    ensure_ascii=False,
                )
            )
            return
        if pull_only:
            res = sync_client.pull_reviews(vault)
            print(json.dumps(res, indent=2, ensure_ascii=False))
            return
        push_res = sync_client.push_all(vault)
        pull_res = sync_client.pull_reviews(vault)
        print(json.dumps({"push": push_res, "pull": pull_res}, indent=2, ensure_ascii=False))
    finally:
        vault.close()


@app.command("serve-local")
def serve_local(
    host: Annotated[str, typer.Option("--host")] = "127.0.0.1",
    port: Annotated[int, typer.Option("--port")] = 8765,
) -> None:
    """Run local mirror FastAPI HTTP server for study_app."""
    run_local_server(host=host, port=port)


@app.command("export-openapi")
def export_openapi(
    output: Annotated[str | None, typer.Option("--output")] = None,
) -> None:
    """Export FastAPI OpenAPI 3.1 JSON schema."""
    cfg = load_app_config()
    out_path = Path(output) if output else (cfg.repo_root / "studio_worker" / "openapi.json")
    exported = export_openapi_schema(out_path, cfg=cfg)
    print(json.dumps({"openapi_json": str(exported)}, indent=2))


@app.command("resolve-hypercorrections")
def resolve_hypercorrections(
    limit: Annotated[int, typer.Option("--limit")] = 3,
) -> None:
    """Generate counterexample cards for unresolved high-confidence errors."""
    cfg = load_app_config()
    router = ModelRouter()
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        res = resolve_pending_hypercorrections(cfg=cfg, router=router, vault=vault, limit=limit)
        print(json.dumps({"resolved_count": len(res), "cards": res}, indent=2, ensure_ascii=False))
    finally:
        vault.close()


@app.command("send-digest")
def send_digest(
    dry_run: Annotated[bool, typer.Option("--dry-run")] = False,
) -> None:
    """Generate and send morning editorial HTML digest."""
    cfg = load_app_config()
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        res = send_morning_digest(cfg=cfg, vault=vault, dry_run=dry_run)
        print(json.dumps(res, indent=2, ensure_ascii=False))
    finally:
        vault.close()


@app.command("daily-run")
def daily_run(
    skip_ingest: Annotated[bool, typer.Option("--skip-ingest")] = False,
    dry_run_email: Annotated[bool, typer.Option("--dry-run-email")] = False,
    skip_sync: Annotated[bool, typer.Option("--skip-sync")] = False,
) -> None:
    """Run unified daily sync -> ingest -> hypercorrection -> digest cycle."""
    cfg = load_app_config()
    router = ModelRouter()
    vault = VaultRepository(cfg.paths.vault_dir)
    state_db = StateStore(cfg.paths.state_db)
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
    finally:
        vault.close()
        state_db.close()


def main() -> int:
    app()
    return 0
