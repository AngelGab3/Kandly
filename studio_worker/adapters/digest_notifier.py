"""Morning editorial email digest (Resend API) and safe local macOS notification."""

from __future__ import annotations

import base64
import html
import os
import subprocess
from datetime import date
from pathlib import Path
from typing import Any

import httpx

from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import AppConfig

_SUBJECT_META: dict[str, tuple[str, str, str]] = {
    "physics": ("Física", "#F7E3D4", "#9E3C00"),
    "mathematics": ("Matemáticas", "#DCE8E3", "#1B365D"),
    "computer_science": ("Computación", "#E9E3F2", "#4E3E6B"),
    "interdisciplinary": ("Interdisciplinario", "#F7ECC4", "#735208"),
}

_ARCHETYPE_LABELS: dict[str, str] = {
    "oral_synthesis": "Síntesis Oral",
    "hypothesis_breaker": "Ruptura de Hipótesis",
    "visual_prediction": "Predicción Visual",
    "semantic_bridge": "Puente Semántico",
    "conceptual_intuition": "Intuición Conceptual",
    "formal_proof_derivation": "Derivación Formal",
    "formal_derivation": "Derivación Formal",
    "counterexample_edge_case": "Caso Límite",
    "boundary_case": "Caso Límite",
    "mathematical_physics": "Física Matemática",
}


def human_subject_meta(raw: str) -> tuple[str, str, str]:
    """Return (Spanish label, pill bg hex, pill fg hex) with zero raw slugs."""
    s = raw.strip().lower()
    if s in _SUBJECT_META:
        return _SUBJECT_META[s]
    if any(k in s for k in ("phys", "fís", "fis", "mech", "quant")):
        return _SUBJECT_META["physics"]
    if any(k in s for k in ("math", "mat", "alg", "geom", "calc")):
        return _SUBJECT_META["mathematics"]
    if any(k in s for k in ("comp", "cs", "algo", "prog", "ml")):
        return _SUBJECT_META["computer_science"]
    return _SUBJECT_META["interdisciplinary"]


def human_archetype_label(raw: str) -> str:
    """Map internal archetype slug to human-readable Spanish label."""
    key = raw.strip().lower()
    if key in _ARCHETYPE_LABELS:
        return _ARCHETYPE_LABELS[key]
    clean = key.replace("_", " ").strip()
    return clean.capitalize() if clean else "Concepto Nuclear"


def _embed_diagram_data_uri(card: dict[str, Any]) -> str | None:
    """Return an embedded data URI (PNG preferred, SVG fallback) if diagram exists on disk."""
    for field, mime in (
        ("back_png_path", "image/png"),
        ("front_png_path", "image/png"),
        ("back_svg_path", "image/svg+xml"),
        ("front_svg_path", "image/svg+xml"),
    ):
        raw_path = card.get(field)
        if not raw_path:
            continue
        p = Path(str(raw_path))
        if p.exists() and p.is_file():
            raw_bytes = p.read_bytes()
            if raw_bytes:
                b64 = base64.b64encode(raw_bytes).decode("ascii")
                return f"data:{mime};base64,{b64}"
    return None


def escape_applescript_string(raw: str) -> str:
    """Safely escape text embedded inside AppleScript double-quoted string literals."""
    single_line = raw.replace("\r", " ").replace("\n", " ")
    return single_line.replace("\\", "\\\\").replace('"', '\\"')


def render_digest_html(
    stats: dict[str, Any],
    app_url: str,
    run_summary: dict[str, Any] | None = None,
) -> str:
    """Render an editorial magazine-cover HTML morning digest with Dark Tinta support."""
    day_str = html.escape(str(stats.get("date", date.today().isoformat())))
    due_count = int(stats.get("due_count", 0))
    released_today = int(stats.get("released_today_count", 0))
    backlog_count = int(stats.get("backlog_count", 0))
    hc_resolved = len((run_summary or {}).get("hypercorrections_resolved", []))
    hc_total = hc_resolved or int(stats.get("pending_hypercorrections", 0))

    raw_cards: list[dict[str, Any]] = list(stats.get("cards", []))
    spotlight = next(
        (c for c in raw_cards if c.get("back_png_path") or c.get("back_svg_path")),
        raw_cards[0] if raw_cards else None,
    )

    spotlight_html = ""
    if spotlight is not None:
        sp_subj_lbl, sp_bg, sp_fg = human_subject_meta(str(spotlight.get("subject_area", "")))
        sp_arch = html.escape(human_archetype_label(str(spotlight.get("archetype", ""))))
        sp_title = html.escape(str(spotlight.get("title", "")))
        sp_nb = html.escape(str(spotlight.get("notebook_title") or "Cuaderno de notas"))
        sp_lang = html.escape(str(spotlight.get("language", "es")).upper())
        data_uri = _embed_diagram_data_uri(spotlight)
        img_block = (
            f"""
            <div style="margin-top:16px;padding:12px;border-radius:14px;background:#FBF8F1;border:1px solid #DDD4C6;text-align:center;" class="diagram-box">
              <img src="{data_uri}" alt="Diagrama editorial de {sp_title}" style="max-width:100%;max-height:240px;height:auto;border-radius:8px;display:inline-block;">
            </div>
            """
            if data_uri
            else ""
        )
        spotlight_html = f"""
        <tr>
          <td style="padding:20px 24px 8px 24px;">
            <div class="card-surface" style="background:#FFFDF9;border:1px solid #DDD4C6;border-radius:20px;padding:20px;">
              <div style="font-family:'JetBrains Mono',ui-monospace,monospace;font-size:11px;font-weight:600;letter-spacing:0.08em;color:#BD4B00;" class="accent-ink">
                CONCEPTO DESTACADO DE HOY
              </div>
              <div style="margin-top:10px;">
                <span style="display:inline-block;padding:4px 10px;border-radius:999px;background:{sp_bg};color:{sp_fg};font-family:'JetBrains Mono',ui-monospace,monospace;font-size:11px;font-weight:600;">
                  ● {html.escape(sp_subj_lbl.upper())}
                </span>
                <span style="display:inline-block;margin-left:6px;padding:4px 10px;border-radius:999px;background:#F3EDE1;color:#4A443E;font-family:'JetBrains Mono',ui-monospace,monospace;font-size:11px;font-weight:500;" class="chip-muted">
                  {sp_arch} · {sp_lang}
                </span>
              </div>
              <h2 style="margin:12px 0 6px 0;font-family:'Fraunces',Georgia,serif;font-size:22px;line-height:1.22;color:#1A1A1A;" class="ink-primary">
                {sp_title}
              </h2>
              <div style="font-size:13px;color:#6B655F;" class="ink-muted">
                {sp_nb}
              </div>
              {img_block}
            </div>
          </td>
        </tr>
        """

    remaining = [c for c in raw_cards if c is not spotlight][:10]
    cards_rows = []
    for c in remaining:
        title = html.escape(str(c.get("title", "")))
        subj_lbl, s_bg, s_fg = human_subject_meta(str(c.get("subject_area", "")))
        lang = html.escape(str(c.get("language", "es")).upper())
        arch = html.escape(human_archetype_label(str(c.get("archetype", ""))))
        nb = html.escape(str(c.get("notebook_title") or ""))
        svg_badge = " · Diagrama" if c.get("has_svg") or c.get("back_png_path") else ""
        cards_rows.append(
            f"""
            <tr>
              <td style="padding:14px 4px;border-bottom:1px solid #E8E1D5;" class="row-border">
                <div style="font-family:'JetBrains Mono',ui-monospace,monospace;font-size:11px;letter-spacing:0.04em;">
                  <span style="display:inline-block;padding:2px 8px;border-radius:999px;background:{s_bg};color:{s_fg};font-weight:600;">
                    {html.escape(subj_lbl.upper())}
                  </span>
                  <span style="margin-left:6px;color:#6B655F;" class="ink-muted">
                    {arch} · {lang}{svg_badge}
                  </span>
                </div>
                <div style="font-family:'Fraunces',Georgia,serif;font-size:17px;font-weight:600;color:#1A1A1A;margin-top:6px;line-height:1.3;" class="ink-primary">
                  {title}
                </div>
                <div style="font-size:12.5px;color:#6B655F;margin-top:3px;" class="ink-muted">{nb}</div>
              </td>
            </tr>
            """
        )

    cards_html = "\n".join(cards_rows) or (
        '<tr><td style="padding:16px 4px;color:#6B655F;" class="ink-muted">No hay conceptos adicionales en la edición de hoy.</td></tr>'
    )

    safe_app_url = html.escape(app_url)
    return f"""<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="utf-8">
  <meta name="color-scheme" content="light dark">
  <title>Kandly · Edición de Consolidación {day_str}</title>
  <style>
    @media (prefers-color-scheme: dark) {{
      body, .page-bg {{ background-color: #141210 !important; color: #F3EDE2 !important; }}
      .cover-shell {{ background-color: #1D1A17 !important; border-color: #332D27 !important; }}
      .masthead {{ background-color: #1D1A17 !important; border-bottom-color: #FF7A26 !important; }}
      .kpi-strip {{ background-color: #281D16 !important; border-color: #3A2C22 !important; }}
      .card-surface {{ background-color: #231F1B !important; border-color: #332D27 !important; }}
      .diagram-box {{ background-color: #FBF8F1 !important; border-color: #332D27 !important; }}
      .chip-muted {{ background-color: #2A2520 !important; color: #C7BEB4 !important; }}
      .ink-primary {{ color: #F3EDE2 !important; }}
      .ink-secondary {{ color: #C7BEB4 !important; }}
      .ink-muted {{ color: #9E968D !important; }}
      .accent-ink {{ color: #FF9652 !important; }}
      .cta-pill {{ background-color: #FF7A26 !important; color: #141210 !important; }}
      .row-border {{ border-bottom-color: #332D27 !important; }}
      .kpi-divider {{ border-right-color: #3A2C22 !important; }}
    }}
  </style>
</head>
<body class="page-bg" style="margin:0;padding:24px 14px;background-color:#FBF8F1;color:#1A1A1A;font-family:'Inter',-apple-system,BlinkMacSystemFont,'Segoe UI',sans-serif;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" class="cover-shell" style="max-width:640px;margin:0 auto;background:#FFFDF9;border:1px solid #DDD4C6;border-radius:24px;overflow:hidden;">
    <tr>
      <td class="masthead" style="padding:26px 24px 20px 24px;background:#FBF8F1;border-bottom:2px solid #E65C00;">
        <div style="font-family:'JetBrains Mono',ui-monospace,monospace;font-size:11px;font-weight:600;letter-spacing:0.08em;color:#6B655F;text-transform:uppercase;" class="ink-muted">
          EDICIÓN DIARIA · {day_str} · FSRS R=0.90
        </div>
        <h1 style="margin:10px 0 6px 0;font-family:'Fraunces',Georgia,serif;font-size:30px;line-height:1.12;letter-spacing:-0.02em;color:#1A1A1A;" class="ink-primary">
          Consolidación <span style="color:#BD4B00;font-style:italic;" class="accent-ink">en curso</span>
        </h1>
        <div style="font-size:14px;line-height:1.5;color:#4A443E;" class="ink-secondary">
          Tu selección intercalada de Física, Matemáticas y Computación está compilada y calibrada para hoy.
        </div>
      </td>
    </tr>
    <tr>
      <td style="padding:20px 24px 4px 24px;">
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0" class="kpi-strip" style="background:#F7E3D4;border:1px solid #E7D2C1;border-radius:20px;">
          <tr>
            <td width="25%" class="kpi-divider" style="padding:14px 8px;text-align:center;border-right:1px solid #DFC5B0;">
              <div style="font-family:'Fraunces',Georgia,serif;font-size:24px;font-weight:700;color:#BD4B00;" class="accent-ink">{due_count}</div>
              <div style="font-family:'JetBrains Mono',ui-monospace,monospace;font-size:10px;letter-spacing:0.05em;color:#4A443E;margin-top:4px;" class="ink-secondary">EN COLA</div>
            </td>
            <td width="25%" class="kpi-divider" style="padding:14px 8px;text-align:center;border-right:1px solid #DFC5B0;">
              <div style="font-family:'Fraunces',Georgia,serif;font-size:24px;font-weight:700;color:#1B365D;" class="ink-primary">{released_today}</div>
              <div style="font-family:'JetBrains Mono',ui-monospace,monospace;font-size:10px;letter-spacing:0.05em;color:#4A443E;margin-top:4px;" class="ink-secondary">LIBERADAS</div>
            </td>
            <td width="25%" class="kpi-divider" style="padding:14px 8px;text-align:center;border-right:1px solid #DFC5B0;">
              <div style="font-family:'Fraunces',Georgia,serif;font-size:24px;font-weight:700;color:#1A1A1A;" class="ink-primary">{backlog_count}</div>
              <div style="font-family:'JetBrains Mono',ui-monospace,monospace;font-size:10px;letter-spacing:0.05em;color:#4A443E;margin-top:4px;" class="ink-secondary">RESERVA</div>
            </td>
            <td width="25%" style="padding:14px 8px;text-align:center;">
              <div style="font-family:'Fraunces',Georgia,serif;font-size:24px;font-weight:700;color:#1A1A1A;" class="ink-primary">{hc_total}</div>
              <div style="font-family:'JetBrains Mono',ui-monospace,monospace;font-size:10px;letter-spacing:0.05em;color:#4A443E;margin-top:4px;" class="ink-secondary">CONTRAEJ.</div>
            </td>
          </tr>
        </table>
      </td>
    </tr>
    {spotlight_html}
    <tr>
      <td style="padding:16px 24px 8px 24px;">
        <div style="font-family:'JetBrains Mono',ui-monospace,monospace;font-size:11px;font-weight:600;letter-spacing:0.07em;color:#6B655F;margin-bottom:4px;" class="ink-muted">
          ÍNDICE DE LA SESIÓN
        </div>
        <table role="presentation" width="100%" cellspacing="0" cellpadding="0">
          {cards_html}
        </table>
      </td>
    </tr>
    <tr>
      <td class="masthead" style="padding:24px;text-align:center;background:#FBF8F1;">
        <a href="{safe_app_url}" class="cta-pill" style="display:inline-block;padding:13px 28px;background:#BD4B00;color:#FFFFFF;text-decoration:none;font-weight:600;border-radius:999px;font-size:14.5px;">
          Abrir sesión de consolidación →
        </a>
        <div style="margin-top:12px;font-size:12.5px;color:#6B655F;" class="ink-muted">
          Sella primero tu confianza metacognitiva [1 · 2 · 3] antes de explicar cada concepto.
        </div>
      </td>
    </tr>
  </table>
</body>
</html>
"""


def _send_macos_notification(title: str, subtitle: str, body: str) -> bool:
    script = (
        f'display notification "{escape_applescript_string(body)}" '
        f'with title "{escape_applescript_string(title)}" '
        f'subtitle "{escape_applescript_string(subtitle)}"'
    )
    try:
        subprocess.run(["osascript", "-e", script], capture_output=True, text=True, timeout=5, check=False)
        return True
    except Exception:
        return False


def send_morning_digest(
    cfg: AppConfig,
    vault: VaultRepository,
    run_summary: dict[str, Any] | None = None,
    dry_run: bool = False,
) -> dict[str, Any]:
    """Save HTML digest locally, send via Resend if configured, and notify on macOS."""
    stats = vault.get_daily_digest_stats()
    html_body = render_digest_html(stats, cfg.notifications.app_url, run_summary=run_summary)

    digests_dir = cfg.paths.vault_dir / "digests"
    digests_dir.mkdir(parents=True, exist_ok=True)
    digest_path = digests_dir / f"digest_{stats['date']}.html"
    digest_path.write_text(html_body, encoding="utf-8")

    resend_key = os.environ.get("RESEND_API_KEY", "").strip()
    email_to = os.environ.get("NOTIFY_EMAIL_TO", "").strip()
    email_from = os.environ.get("NOTIFY_EMAIL_FROM", "Kandly <onboarding@resend.dev>").strip()

    email_status = "saved_local_only"
    resend_id: str | None = None

    if not dry_run and resend_key and email_to:
        resp = httpx.post(
            "https://api.resend.com/emails",
            headers={
                "Authorization": f"Bearer {resend_key}",
                "Content-Type": "application/json",
            },
            json={
                "from": email_from,
                "to": [email_to],
                "subject": f"Kandly · {stats['due_count']} tarjetas listas para hoy ({stats['date']})",
                "html": html_body,
            },
            timeout=20.0,
        )
        if 200 <= resp.status_code < 300:
            email_status = "sent_via_resend"
            resend_id = resp.json().get("id")
        else:
            email_status = f"resend_error_{resp.status_code}"

    macos_notified = False
    if not dry_run and cfg.notifications.macos_notification:
        macos_notified = _send_macos_notification(
            "Kandly",
            f"{stats['due_count']} tarjetas listas para hoy",
            f"Nuevas hoy: {stats['released_today_count']} · Backlog: {stats['backlog_count']}",
        )

    return {
        "digest_html_path": str(digest_path),
        "email_status": email_status,
        "resend_id": resend_id,
        "macos_notified": macos_notified,
        "due_count": stats["due_count"],
        "released_today_count": stats["released_today_count"],
    }
