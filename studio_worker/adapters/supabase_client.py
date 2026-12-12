"""Conflict-safe bidirectional Supabase sync client (PostgREST + Storage)."""

from __future__ import annotations

import json
import os
from pathlib import Path
from typing import Any

import httpx

from studio_worker.adapters.vault_sqlite import VaultRepository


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

    @staticmethod
    def _parse_step(state_json: dict[str, Any]) -> int | None:
        raw_step = state_json.get("step")
        return int(raw_step) if raw_step is not None else None

    def build_push_manifest(
        self,
        vault: VaultRepository,
        target_user_id: str | None = None,
        remote_fsrs_by_card: dict[str, dict[str, Any]] | None = None,
    ) -> dict[str, Any]:
        """Build exact PostgREST payloads and Storage SVG upload list from VaultRepository."""
        uid = target_user_id or self.user_id or "00000000-0000-0000-0000-000000000000"
        snapshot = vault.fetch_sync_snapshot()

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
            for r in snapshot["notebooks"]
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
            for r in snapshot["note_pages"]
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
            for r in snapshot["concepts"]
        ]

        cards_payload: list[dict[str, Any]] = []
        svg_uploads: list[dict[str, str]] = []
        for r in snapshot["cards"]:
            cid = str(r["id"])
            front_storage = None
            if r["front_svg_path"] and Path(str(r["front_svg_path"])).exists():
                front_storage = f"{uid}/{cid}/front.svg"
                svg_uploads.append({"local_path": str(r["front_svg_path"]), "storage_path": front_storage})

            back_storage = None
            if r["back_svg_path"] and Path(str(r["back_svg_path"])).exists():
                back_storage = f"{uid}/{cid}/back.svg"
                svg_uploads.append({"local_path": str(r["back_svg_path"]), "storage_path": back_storage})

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
                    "atomic_rubric": json.loads(str(r["atomic_rubric_json"])),
                    "glossary_terms": json.loads(str(r["glossary_terms_json"])),
                    "front_svg_path": front_storage,
                    "back_svg_path": back_storage,
                    "graphic_engine": r["graphic_engine"],
                    "graphic_source_code": r["graphic_source_code"],
                    "status": r["status"],
                    "scheduled_release_date": r["scheduled_release_date"],
                    "created_at": r["created_at"],
                }
            )

        fsrs_states: list[dict[str, Any]] = []
        skipped_fsrs_conflicts = 0
        for r in snapshot["fsrs_states"]:
            cid = str(r["card_id"])
            local_reps = int(r["reps"])
            local_last = str(r["last_review"] or "")
            if remote_fsrs_by_card and cid in remote_fsrs_by_card:
                rem = remote_fsrs_by_card[cid]
                rem_reps = int(rem.get("reps", 0))
                rem_last = str(rem.get("last_review") or "")
                if (rem_reps > local_reps) or (rem_reps == local_reps and rem_last > local_last):
                    skipped_fsrs_conflicts += 1
                    continue

            sj = json.loads(str(r["state_json"]))
            fsrs_states.append(
                {
                    "card_id": cid,
                    "user_id": uid,
                    "state_json": sj,
                    "stability": r["stability"],
                    "difficulty": r["difficulty"],
                    "step": self._parse_step(sj),
                    "reps": local_reps,
                    "lapses": int(r["lapses"]),
                    "state": int(sj.get("state", 1)),
                    "due": r["due"],
                    "last_review": r["last_review"],
                }
            )

        review_logs_payload: list[dict[str, Any]] = []
        for lg in snapshot["review_logs"]:
            pre_fsrs_raw = lg.get("pre_review_fsrs_json")
            review_logs_payload.append(
                {
                    "id": lg["id"],
                    "user_id": uid,
                    "card_id": lg["card_id"],
                    "confidence_level": int(lg["confidence_level"]),
                    "rating": int(lg["rating"]),
                    "attempt_count": int(lg["attempt_count"]),
                    "transcript_text": lg.get("transcript_text") or "",
                    "scratchpad_latex": lg.get("scratchpad_latex") or "",
                    "rubric_evaluation": json.loads(str(lg["rubric_evaluation_json"])),
                    "socratic_followup": lg.get("socratic_followup"),
                    "hypercorrection_triggered": bool(lg.get("hypercorrection_triggered")),
                    "hypercorrection_resolved": bool(lg.get("hypercorrection_resolved")),
                    "pre_review_fsrs_json": json.loads(str(pre_fsrs_raw)) if pre_fsrs_raw else None,
                    "reviewed_at": lg["reviewed_at"],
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
                "review_logs": len(review_logs_payload),
                "svg_uploads": len(svg_uploads),
                "skipped_fsrs_conflicts": skipped_fsrs_conflicts,
            },
            "tables": {
                "notebooks": notebooks,
                "note_pages": note_pages,
                "concepts": concepts,
                "cards": cards_payload,
                "fsrs_states": fsrs_states,
                "review_logs": review_logs_payload,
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

    def push_all(self, vault: VaultRepository) -> dict[str, Any]:
        """Upload SVGs to Storage and idempotently upsert vault tables into Supabase."""
        if not self.is_configured:
            raise RuntimeError(
                "Supabase credentials incomplete. Set SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, and SUPABASE_USER_ID in .env."
            )

        with httpx.Client(timeout=30.0) as client:
            r_remote = client.get(
                f"{self.url}/rest/v1/fsrs_states",
                params={"user_id": f"eq.{self.user_id}", "select": "card_id,reps,last_review"},
                headers=self._headers(),
            )
            r_remote.raise_for_status()
            remote_map = {str(r["card_id"]): dict(r) for r in r_remote.json()}

            manifest = self.build_push_manifest(
                vault, self.user_id, remote_fsrs_by_card=remote_map
            )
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
            self._upsert_table(client, "review_logs", manifest["tables"]["review_logs"])

        return {"status": "pushed", **manifest["counts"]}

    def pull_reviews(self, vault: VaultRepository) -> dict[str, Any]:
        """Pull newer remote FSRS updates and review logs (incl. hypercorrection_resolved)."""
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
            if vault.apply_remote_fsrs_if_newer(dict(st)):
                updated_states += 1

        inserted_logs = 0
        updated_logs = 0
        for lg in remote_logs:
            res = vault.sync_remote_review_log(dict(lg))
            if res == "inserted":
                inserted_logs += 1
            elif res == "updated":
                updated_logs += 1

        return {
            "status": "pulled",
            "fsrs_states_updated": updated_states,
            "review_logs_inserted": inserted_logs,
            "review_logs_updated": updated_logs,
        }
