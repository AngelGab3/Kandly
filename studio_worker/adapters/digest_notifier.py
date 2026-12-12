"""Morning editorial email digest (Resend API) and safe local macOS notification."""

from __future__ import annotations

import html
import os
import subprocess
from datetime import date
from typing import Any

import httpx

from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.config import AppConfig


def escape_applescript_string(raw: str) -> str:
    """Safely escape text embedded inside AppleScript double-quoted string literals."""
    single_line = raw.replace("\r", " ").replace("\n", " ")
    return single_line.replace("\\", "\\\\").replace('"', '\\"')


def render_digest_html(
    stats: dict[str, Any],
    app_url: str,
    run_summary: dict[str, Any] | None = None,
) -> str:
    """Render editorial HTML digest (magazine-cover redesign lands in Phase F5)."""
    day_str = html.escape(str(stats.get("date", date.today().isoformat())))
    due_count = int(stats.get("due_count", 0))
    released_today = int(stats.get("released_today_count", 0))
    backlog_count = int(stats.get("backlog_count", 0))
    hc_resolved = len((run_summary or {}).get("hypercorrections_resolved", []))

    cards_rows = []
    for c in stats.get("cards", [])[:12]:
        title = html.escape(str(c["title"]))
        subj = html.escape(str(c["subject_area"]).upper())
        lang = html.escape(str(c["language"]).upper())
        arch = html.escape(str(c["archetype"]))
        nb = html.escape(str(c.get("notebook_title") or ""))
        svg_badge = " · Diagrama SVG" if c.get("has_svg") else ""
        cards_rows.append(
            f"""
            <tr>
              <td style="padding:12px 14px;border-bottom:1px solid #E6E0D4;">
                <div style="font-size:11px;font-weight:700;color:#E65C00;letter-spacing:0.05em;">
                  {subj} · {lang} · {arch}{svg_badge}
                </div>
                <div style="font-family:Georgia,serif;font-size:16px;font-weight:700;color:#1A1A1A;margin-top:3px;">
                  {title}
                </div>
                <div style="font-size:12px;color:#7A746E;margin-top:2px;">{nb}</div>
              </td>
            </tr>
            """
        )

    cards_html = "\n".join(cards_rows) or (
        '<tr><td style="padding:14px;color:#7A746E;">Sin tarjetas activas aún.</td></tr>'
    )

    return f"""<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="utf-8">
  <title>Kandly · Consolidación {day_str}</title>
</head>
<body style="margin:0;padding:24px;background-color:#FBF8F1;color:#1A1A1A;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',sans-serif;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:620px;margin:0 auto;background:#FFFFFF;border:1px solid #E65C0055;border-radius:12px;overflow:hidden;">
    <tr>
      <td style="padding:20px 24px;border-bottom:2px solid #E65C00;background:#FBF8F1;">
        <div style="font-size:11px;font-weight:700;letter-spacing:0.08em;color:#E65C00;text-transform:uppercase;">
          KANDLY · CONSOLIDACIÓN NEUROCOGNITIVA
        </div>
        <h1 style="margin:6px 0 0 0;font-family:Georgia,serif;font-size:24px;color:#1A1A1A;">
          Tu sesión de estudio está lista ({day_str})
        </h1>
      </td>
    </tr>
    <tr>
      <td style="padding:18px 24px;background:#FFF4EB;">
        <table width="100%" cellspacing="0" cellpadding="0">
          <tr>
            <td style="text-align:center;padding:6px;">
              <div style="font-size:22px;font-weight:700;color:#E65C00;">{due_count}</div>
              <div style="font-size:11px;color:#7A746E;">Pendientes hoy (FSRS)</div>
            </td>
            <td style="text-align:center;padding:6px;">
              <div style="font-size:22px;font-weight:700;color:#1B365D;">{released_today}</div>
              <div style="font-size:11px;color:#7A746E;">Nuevas hoy</div>
            </td>
            <td style="text-align:center;padding:6px;">
              <div style="font-size:22px;font-weight:700;color:#1A1A1A;">{hc_resolved}</div>
              <div style="font-size:11px;color:#7A746E;">Contraejemplos creados</div>
            </td>
            <td style="text-align:center;padding:6px;">
              <div style="font-size:22px;font-weight:700;color:#7A746E;">{backlog_count}</div>
              <div style="font-size:11px;color:#7A746E;">En backlog</div>
            </td>
          </tr>
        </table>
      </td>
    </tr>
    <tr>
      <td style="padding:8px 10px;">
        <table width="100%" cellspacing="0" cellpadding="0">
          {cards_html}
        </table>
      </td>
    </tr>
    <tr>
      <td style="padding:20px 24px;text-align:center;background:#FBF8F1;">
        <a href="{html.escape(app_url)}" style="display:inline-block;padding:12px 24px;background:#E65C00;color:#FFFFFF;text-decoration:none;font-weight:700;border-radius:8px;font-size:14px;">
          Abrir Kandly
        </a>
        <div style="margin-top:10px;font-size:12px;color:#7A746E;">
          Recuerda seleccionar tu nivel de Confianza [1 · 2 · 3] antes de responder cada tarjeta.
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
