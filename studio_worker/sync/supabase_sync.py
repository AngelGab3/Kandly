"""Bidirectional Supabase sync client (PostgREST + Storage) with offline dry-run manifest."""

from __future__ import annotations

import json
import os
from pathlib import Path
from typing import Any

import httpx

from studio_worker.db.local_vault import LocalVault


class SupabaseSyncClient:
    """Pushes local vault records/SVGs to Supabase and pulls iPad/iOS review logs back."""

    def __init__(
        self,
        url: str | None = None,
        service_role_key: str | None = None,
        user_id: str | None = None,
    ) -> None:
        self.url = (url or os.environ.get("SUPABASE_URL", "")).strip().rstrip("/")
        self.service_role_key = (
            service_role_key or os.environ.get("SUPABASE_SERVICE_ROLE_KEY", "")
        ).strip()
        self.user_id = (user_id or os.environ.get("SUPABASE_USER_ID", "")).strip()

    @property
    def is_configured(self) -> bool:
        return bool(self.url and self.service_role_key and self.user_id)

    def _headers(self, extra: dict[str, str] | None = None) -> dict[str, str]:
        h = {
            "apikey": self.service_role_key,
            "Authorization": f"Bearer {self.service_role_key}",
            "Content-Type": "application/json",
        }
        if extra:
            h.update(extra)
        return h

    @staticmethod
    def _format_pgvector(vec_json: str | None) -> str | None:
        if not vec_json:
            return None
        arr = json.loads(vec_json)
        return "[" + ",".join(f"{float(x):.6f}" for x in arr) + "]"

    def build_push_manifest(self, vault: LocalVault, target_user_id: str | None = None) -> dict[str, Any]:
        """Build exact PostgREST payloads and Storage SVG upload list from LocalVault."""
        uid = target_user_id or self.user_id or "00000000-0000-0000-0000-000000000000"
        conn = vault._conn

        notebooks = [
            {
                "id": r["id"],
                "user_id": uid,
                "source_type": r["source_type"],
                "source_path": r["source_path"],
                "title": r["title"],
                "subject_area": r["subject_area"],
                "language": r["language"],
                "is_excluded": False,
                "last_synced_at": r["last_synced_at"],
            }
            for r in conn.execute("SELECT * FROM notebooks").fetchall()
        ]

        note_pages = [
            {
                "id": r["id"],
                "user_id": uid,
                "notebook_id": r["notebook_id"],
                "page_index": int(r["page_index"]),
                "external_page_id": r["external_page_id"],
                "content_hash": r["content_hash"],
                "stroke_count": int(r["stroke_count"]),
                "ocr_markdown": r["ocr_markdown"],
                "processed_at": r["processed_at"],
            }
            for r in conn.execute("SELECT * FROM note_pages").fetchall()
        ]

        concepts = [
            {
                "id": r["id"],
                "user_id": uid,
                "notebook_id": r["notebook_id"],
                "page_id": r["page_id"],
                "title": r["title"],
                "subject_area": r["subject_area"],
                "language": r["language"],
                "summary_latex": r["summary_latex"],
                "importance_score": float(r["importance_score"]),
                "embedding": self._format_pgvector(r["embedding_json"]),
                "created_at": r["created_at"],
            }
            for r in conn.execute("SELECT * FROM concepts").fetchall()
        ]

        cards_payload: list[dict[str, Any]] = []
        svg_uploads: list[dict[str, str]] = []
        for r in conn.execute("SELECT * FROM cards").fetchall():
            cid = r["id"]
            front_storage = None
            if r["front_svg_path"] and Path(r["front_svg_path"]).exists():
                front_storage = f"{uid}/{cid}/front.svg"
                svg_uploads.append({"local_path": r["front_svg_path"], "storage_path": front_storage})

            back_storage = None
            if r["back_svg_path"] and Path(r["back_svg_path"]).exists():
                back_storage = f"{uid}/{cid}/back.svg"
                svg_uploads.append({"local_path": r["back_svg_path"], "storage_path": back_storage})

            cards_payload.append(
                {
                    "id": cid,
                    "user_id": uid,
                    "concept_id": r["concept_id"],
                    "bridge_concept_id": r["bridge_concept_id"],
                    "archetype": r["archetype"],
                    "language": r["language"],
                    "title": r["title"],
                    "prompt_latex": r["prompt_latex"],
                    "formal_synthesis_latex": r["formal_synthesis_latex"],
                    "atomic_rubric": json.loads(r["atomic_rubric_json"]),
                    "glossary_terms": json.loads(r["glossary_terms_json"]),
                    "front_svg_path": front_storage,
                    "back_svg_path": back_storage,
                    "graphic_engine": r["graphic_engine"],
                    "graphic_source_code": r["graphic_source_code"],
                    "status": r["status"],
                    "scheduled_release_date": r["scheduled_release_date"],
                    "created_at": r["created_at"],
                }
            )

        fsrs_states = []
        for r in conn.execute("SELECT * FROM fsrs_states").fetchall():
            sj = json.loads(r["state_json"])
            fsrs_states.append(
                {
                    "card_id": r["card_id"],
                    "user_id": uid,
                    "state_json": sj,
                    "stability": r["stability"],
                    "difficulty": r["difficulty"],
                    "step": int(sj.get("step", 0)),
                    "reps": int(r["reps"]),
                    "lapses": int(r["lapses"]),
                    "state": int(sj.get("state", 1)),
                    "due": r["due"],
                    "last_review": r["last_review"],
                }
            )

        return {
            "user_id": uid,
            "counts": {
                "notebooks": len(notebooks),
                "note_pages": len(note_pages),
                "concepts": len(concepts),
                "cards": len(cards_payload),
                "fsrs_states": len(fsrs_states),
                "svg_uploads": len(svg_uploads),
            },
            "tables": {
                "notebooks": notebooks,
                "note_pages": note_pages,
                "concepts": concepts,
                "cards": cards_payload,
                "fsrs_states": fsrs_states,
            },
            "svg_uploads": svg_uploads,
        }

    def _upsert_table(
        self,
        client: httpx.Client,
        table: str,
        rows: list[dict[str, Any]],
        on_conflict: str = "id",
    ) -> int:
        if not rows:
            return 0
        resp = client.post(
            f"{self.url}/rest/v1/{table}",
            params={"on_conflict": on_conflict},
            headers=self._headers({"Prefer": "resolution=merge-duplicates,return=minimal"}),
            json=rows,
        )
        resp.raise_for_status()
        return len(rows)

    def push_all(self, vault: LocalVault) -> dict[str, Any]:
        """Upload SVGs to Storage and upsert all vault tables into Supabase."""
        if not self.is_configured:
            raise RuntimeError(
                "Supabase credentials incomplete. Set SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, and SUPABASE_USER_ID in .env."
            )

        manifest = self.build_push_manifest(vault, self.user_id)
        with httpx.Client(timeout=30.0) as client:
            for item in manifest["svg_uploads"]:
                svg_bytes = Path(item["local_path"]).read_bytes()
                r = client.post(
                    f"{self.url}/storage/v1/object/card-graphics/{item['storage_path']}",
                    headers={
                        "apikey": self.service_role_key,
                        "Authorization": f"Bearer {self.service_role_key}",
                        "Content-Type": "image/svg+xml",
                        "x-upsert": "true",
                    },
                    content=svg_bytes,
                )
                r.raise_for_status()

            self._upsert_table(client, "notebooks", manifest["tables"]["notebooks"])
            self._upsert_table(client, "note_pages", manifest["tables"]["note_pages"])
            self._upsert_table(client, "concepts", manifest["tables"]["concepts"])
            self._upsert_table(client, "cards", manifest["tables"]["cards"])
            self._upsert_table(client, "fsrs_states", manifest["tables"]["fsrs_states"], on_conflict="card_id")

        return {"status": "pushed", **manifest["counts"]}

    def pull_reviews(self, vault: LocalVault) -> dict[str, Any]:
        """Pull remote FSRS updates and review logs generated on iPad/iOS back into LocalVault."""
        if not self.is_configured:
            raise RuntimeError(
                "Supabase credentials incomplete. Set SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, and SUPABASE_USER_ID in .env."
            )

        with httpx.Client(timeout=30.0) as client:
            r_fsrs = client.get(
                f"{self.url}/rest/v1/fsrs_states",
                params={"user_id": f"eq.{self.user_id}", "select": "*"},
                headers=self._headers(),
            )
            r_fsrs.raise_for_status()
            remote_fsrs = r_fsrs.json()

            r_logs = client.get(
                f"{self.url}/rest/v1/review_logs",
                params={"user_id": f"eq.{self.user_id}", "select": "*"},
                headers=self._headers(),
            )
            r_logs.raise_for_status()
            remote_logs = r_logs.json()

        updated_states = 0
        for st in remote_fsrs:
            local_row = vault._conn.execute(
                "SELECT reps FROM fsrs_states WHERE card_id = ?", (st["card_id"],)
            ).fetchone()
            if local_row is not None and int(st.get("reps", 0)) > int(local_row["reps"]):
                vault._conn.execute(
                    """
                    UPDATE fsrs_states
                    SET state_json = ?, due = ?, stability = ?, difficulty = ?, reps = ?, lapses = ?, last_review = ?
                    WHERE card_id = ?
                    """,
                    (
                        json.dumps(st.get("state_json", {})),
                        st["due"],
                        st.get("stability"),
                        st.get("difficulty"),
                        int(st.get("reps", 0)),
                        int(st.get("lapses", 0)),
                        st.get("last_review"),
                        st["card_id"],
                    ),
                )
                updated_states += 1

        inserted_logs = 0
        for lg in remote_logs:
            exists = vault._conn.execute(
                "SELECT 1 FROM review_logs WHERE id = ?", (lg["id"],)
            ).fetchone()
            if exists is None:
                vault._conn.execute(
                    """
                    INSERT INTO review_logs (
                        id, card_id, confidence_level, rating, attempt_count,
                        transcript_text, scratchpad_latex, rubric_evaluation_json,
                        socratic_followup, hypercorrection_triggered, reviewed_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        lg["id"],
                        lg["card_id"],
                        int(lg["confidence_level"]),
                        int(lg["rating"]),
                        int(lg["attempt_count"]),
                        lg.get("transcript_text") or "",
                        lg.get("scratchpad_latex") or "",
                        json.dumps(lg.get("rubric_evaluation", {}), ensure_ascii=False),
                        lg.get("socratic_followup"),
                        1 if lg.get("hypercorrection_triggered") else 0,
                        lg["reviewed_at"],
                    ),
                )
                inserted_logs += 1

        vault._conn.commit()
        return {
            "status": "pulled",
            "fsrs_states_updated": updated_states,
            "review_logs_inserted": inserted_logs,
        }
