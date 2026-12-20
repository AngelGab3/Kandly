"""Typer CLI entrypoint preserving all Kandly subcommands and flags."""

from __future__ import annotations

import json
import shutil
import socket
import subprocess
import sys
import zipfile
from dataclasses import asdict
from pathlib import Path
from typing import Annotated

import typer

from studio_worker.adapters.anki_exporter import export_anki_apkg
from studio_worker.adapters.collanote_importer import (
    import_cnote_to_studio,
    import_pdf_to_studio,
)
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
from studio_worker.adapters.obsidian_pdf_materializer import materialize_notebook
from studio_worker.adapters.state_store import StateStore
from studio_worker.adapters.supabase_client import SupabaseSyncClient
from studio_worker.adapters.terminal_qr import (
    build_kandly_connect_uri,
    get_lan_ipv4,
    render_qr_terminal,
)
from studio_worker.adapters.vault_git import VaultTimeMachine
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import load_app_config
from studio_worker.entrypoints.api import (
    DesktopRuntimeState,
    export_openapi_schema,
    run_local_server,
)
from studio_worker.graphics.showcase_templates import MPL_SHOWCASE, TIKZ_SHOWCASE
from studio_worker.services.daily_cycle import run_daily_cycle
from studio_worker.services.evaluator import evaluate_answer
from studio_worker.services.hypercorrection import resolve_pending_hypercorrections
from studio_worker.services.pencil import recognize_handwritten_math
from studio_worker.services.pencil_bridge import get_or_create_bridge_token
from studio_worker.services.pipeline import process_notebook
from studio_worker.services.semantic_search import (
    reindex_all_notebooks,
    search_notebooks_semantic,
)
from studio_worker.services.vault_daemon import (
    materialize_all_notebooks,
    run_vault_daemon,
    scan_and_ingest_readings_once,
)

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
            res_reviews = sync_client.pull_reviews(vault)
            res_nb = sync_client.pull_notebook_ops(vault)
            print(json.dumps({"reviews": res_reviews, "notebooks": res_nb}, indent=2, ensure_ascii=False))
            return
        nb_pull_res = sync_client.pull_notebook_ops(vault)
        push_res = sync_client.push_all(vault)
        pull_res = sync_client.pull_reviews(vault)
        print(
            json.dumps(
                {"pull_notebooks": nb_pull_res, "push": push_res, "pull_reviews": pull_res},
                indent=2,
                ensure_ascii=False,
            )
        )
    finally:
        vault.close()


@app.command("serve-local")
def serve_local(
    host: Annotated[str, typer.Option("--host")] = "0.0.0.0",
    port: Annotated[int, typer.Option("--port")] = 8765,
    qr: Annotated[bool, typer.Option("--qr/--no-qr")] = True,
    bonjour: Annotated[bool, typer.Option("--bonjour/--no-bonjour")] = True,
) -> None:
    """Run local mirror FastAPI HTTP server for study_app with QR & Bonjour."""
    lan_ip = get_lan_ipv4(None if host in ("0.0.0.0", "127.0.0.1", "::") else host)
    display_host = "127.0.0.1" if host in ("127.0.0.1", "localhost") else lan_ip
    bridge_token = get_or_create_bridge_token()
    connect_uri = build_kandly_connect_uri(display_host, port, token=bridge_token)

    dns_sd_proc: subprocess.Popen[bytes] | None = None
    service_name: str | None = None
    if bonjour and sys.platform == "darwin" and shutil.which("dns-sd"):
        service_name = f"Kandly ({socket.gethostname().split('.')[0]})"
        try:
            dns_sd_proc = subprocess.Popen(
                [
                    "dns-sd",
                    "-R",
                    service_name,
                    "_kandly._tcp",
                    "local",
                    str(port),
                    f"url=http://{display_host}:{port}",
                    "path=/",
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
        except OSError:
            dns_sd_proc = None

    runtime_state = DesktopRuntimeState(
        host=host,
        port=port,
        bonjour_active=(dns_sd_proc is not None),
        bonjour_service_name=service_name if dns_sd_proc is not None else None,
    )

    if qr:
        print("\n" + "=" * 54)
        print("  Kandly Local Sync — Conecta tu iPad en el mismo Wi-Fi")
        print(f"  URL local : http://{display_host}:{port}")
        if dns_sd_proc is not None:
            print("  Bonjour   : activo (_kandly._tcp)")
        print("  Escanea este QR desde Kandly -> Ajustes:")
        print("=" * 54)
        try:
            print(render_qr_terminal(connect_uri))
        except Exception as exc:  # pragma: no cover - fallback only
            print(f"  (No se pudo dibujar QR: {exc})")
        print(f"  Enlace QR : {connect_uri}")
        print("=" * 54 + "\n", flush=True)

    try:
        run_local_server(host=host, port=port, runtime_state=runtime_state)
    finally:
        if dns_sd_proc is not None and dns_sd_proc.poll() is None:
            dns_sd_proc.terminate()
            try:
                dns_sd_proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                dns_sd_proc.kill()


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


@app.command("import-cnote")
def import_cnote(
    cnote_path: Annotated[str, typer.Argument(help="Path to a .cnote file")],
    title: Annotated[str | None, typer.Option("--title")] = None,
    subject: Annotated[str | None, typer.Option("--subject")] = None,
    language: Annotated[str | None, typer.Option("--language")] = None,
) -> None:
    """Import a CollaNote (.cnote) notebook into a native US Letter Kandly Studio notebook."""
    cfg = load_app_config()
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        res = import_cnote_to_studio(
            Path(cnote_path).expanduser(),
            vault,
            title=title,
            subject_area=subject,
            language=language,
        )
        print(
            json.dumps(
                {
                    "notebook_id": res["notebook"]["id"],
                    "title": res["notebook"]["title"],
                    "imported_pages": res["imported_pages"],
                    "imported_strokes": res["imported_strokes"],
                    "has_pdf_background": res["has_pdf_background"],
                    "materialized": res["materialized"],
                    "snapshot_commit": res["snapshot_commit"],
                },
                indent=2,
                ensure_ascii=False,
            )
        )
    finally:
        vault.close()


@app.command("import-pdf")
def import_pdf(
    pdf_path: Annotated[str, typer.Argument(help="Path to a PDF file")],
    title: Annotated[str | None, typer.Option("--title")] = None,
    subject: Annotated[str | None, typer.Option("--subject")] = None,
    notebook_id: Annotated[str | None, typer.Option("--notebook-id")] = None,
) -> None:
    """Import a PDF as a native Kandly notebook or insert its pages into an existing notebook."""
    cfg = load_app_config()
    router = ModelRouter()
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        res = import_pdf_to_studio(
            Path(pdf_path).expanduser(),
            vault,
            title=title,
            subject_area=subject,
            target_notebook_id=notebook_id,
            router=router,
        )
        print(
            json.dumps(
                {
                    "notebook_id": res["notebook"]["id"],
                    "title": res["notebook"]["title"],
                    "imported_pages": res["imported_pages"],
                    "materialized": res.get("materialized"),
                    "snapshot_commit": res.get("snapshot_commit"),
                },
                indent=2,
                ensure_ascii=False,
            )
        )
    finally:
        vault.close()


@app.command("materialize-vault")
def materialize_vault(
    notebook_id: Annotated[str | None, typer.Option("--notebook-id")] = None,
    no_pdf: Annotated[bool, typer.Option("--no-pdf")] = False,
) -> None:
    """Materialize Kandly Studio notebooks into Finder/Obsidian (.knote.json, .pdf, .md, .tex)."""
    cfg = load_app_config()
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        if notebook_id:
            res: object = materialize_notebook(vault, notebook_id, generate_pdf=not no_pdf)
        else:
            res = materialize_all_notebooks(cfg, vault, generate_pdf=not no_pdf)
        print(json.dumps(res, indent=2, ensure_ascii=False))
    finally:
        vault.close()


@app.command("watch-vault")
def watch_vault(
    once: Annotated[bool, typer.Option("--once", help="Run a single scan sweep and exit")] = False,
) -> None:
    """Watch Finder readings/ and inbox_pdfs/ for PDFs and keep Obsidian/PDF/Git vault synced."""
    cfg = load_app_config()
    router = ModelRouter()
    if once:
        vault = VaultRepository(cfg.paths.vault_dir)
        try:
            res = scan_and_ingest_readings_once(cfg, vault, router=router)
            print(json.dumps(res, indent=2, ensure_ascii=False))
        finally:
            vault.close()
        return
    run_vault_daemon(cfg, router=router)


@app.command("search-notes")
def search_notes(
    query: Annotated[str, typer.Argument(help="Semantic or mathematical search query")],
    limit: Annotated[int, typer.Option("--limit")] = 10,
) -> None:
    """Search handwritten notebooks and anchored concepts semantically."""
    cfg = load_app_config()
    router = ModelRouter()
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        hits = search_notebooks_semantic(query, vault=vault, router=router, limit=limit)
        print(json.dumps([h.model_dump() for h in hits], indent=2, ensure_ascii=False))
    finally:
        vault.close()


@app.command("index-notebooks")
def index_notebooks(
    notebook_id: Annotated[str | None, typer.Option("--notebook-id", help="Optional notebook ID to reindex")] = None,
) -> None:
    """Backfill or refresh semantic search embeddings across notebook pages and concepts in the vault."""
    cfg = load_app_config()
    router = ModelRouter()
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        res = reindex_all_notebooks(vault=vault, router=router, notebook_id=notebook_id)
        print(json.dumps(res, indent=2, ensure_ascii=False))
    finally:
        vault.close()


@app.command("vault-history")
def vault_history(
    limit: Annotated[int, typer.Option("--limit")] = 20,
    path: Annotated[str | None, typer.Option("--path", help="Optional relative path filter inside vault/")] = None,
) -> None:
    """Inspect isolated Git Time Machine commit history inside vault/."""
    cfg = load_app_config()
    tm = VaultTimeMachine(cfg.paths.vault_dir)
    commits = tm.list_history(limit=limit, path_filter=path)
    print(json.dumps([asdict(c) for c in commits], indent=2, ensure_ascii=False))


@app.command("vault-restore")
def vault_restore(
    commit: Annotated[str, typer.Argument(help="Git commit hash inside vault/")],
    notebook_rel_dir: Annotated[str, typer.Argument(help="Relative notebook folder under vault/ (e.g. notebooks/Physics/Quantum)")],
    page_index: Annotated[int | None, typer.Option("--page-index", help="Restore only a single page index")] = None,
) -> None:
    """Safely restore a notebook or single page from vault Git Time Machine (takes backup snapshot first)."""
    cfg = load_app_config()
    tm = VaultTimeMachine(cfg.paths.vault_dir)
    vault = VaultRepository(cfg.paths.vault_dir)
    try:
        res = tm.restore_notebook_from_commit(
            commit_hash=commit,
            notebook_rel_dir=notebook_rel_dir,
            page_index=page_index,
            auto_commit=False,
        )
        doc = res["document"]
        vault.restore_notebook_document(doc, page_index_only=page_index)
        materialize_notebook(vault, str(doc["id"]), generate_pdf=True)
        after = tm.snapshot(
            f"restore(time-machine): {notebook_rel_dir}"
            + (f" page {page_index}" if page_index is not None else "")
            + f" from {commit[:8]}"
        )
        print(
            json.dumps(
                {
                    "ok": True,
                    "backup_commit": res["backup_commit"],
                    "restored_commit": after.commit_hash if after else res["restored_commit"],
                    "notebook_id": doc["id"],
                    "page_index": page_index,
                    "restored_files": res["restored_files"],
                },
                indent=2,
                ensure_ascii=False,
            )
        )
    finally:
        vault.close()


def main() -> int:
    app()
    return 0
