"""Conflict-safe bidirectional Supabase sync client (PostgREST + Storage)."""

from __future__ import annotations

import json
import os
from pathlib import Path
from typing import Any

import httpx

from studio_worker.adapters.obsidian_pdf_materializer import materialize_notebook
from studio_worker.adapters.vault_git import VaultTimeMachine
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
    def _format_pgvector(vec_json: str | None, expected_dim: int | None = 768) -> str | None:
        if not vec_json:
            return None
        try:
            arr = json.loads(vec_json)
        except Exception:
            return None
        if not isinstance(arr, list) or not arr:
            return None
        if expected_dim is not None and len(arr) != expected_dim:
            return None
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
                "folder_name": str(r.get("folder_name") or ""),
                "cover_color": str(r.get("cover_color") or "#E65C00"),
                "default_template": str(r.get("default_template") or "dot_grid"),
                "page_count": int(r.get("page_count") or 0),
                "is_excluded": False,
                "last_synced_at": r["last_synced_at"],
                "updated_at": r.get("updated_at") or r["last_synced_at"],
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
                "orientation": str(r.get("orientation") or "portrait"),
                "template": str(r.get("template") or "dot_grid"),
                "is_bookmarked": bool(r.get("is_bookmarked")),
                "page_width": float(r.get("page_width") or 816.0),
                "page_height": float(r.get("page_height") or 1056.0),
                "audio_duration_ms": int(r.get("audio_duration_ms") or 0),
                "embedding": self._format_pgvector(r.get("embedding_json")),
                "updated_at": r.get("updated_at") or r["processed_at"],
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
                "anchor_bbox_json": (
                    json.loads(str(r["anchor_bbox_json"]))
                    if isinstance(r.get("anchor_bbox_json"), str) and str(r["anchor_bbox_json"]).strip()
                    else r.get("anchor_bbox_json")
                ),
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
                    "anchor_page_id": r.get("anchor_page_id"),
                    "anchor_bbox_json": (
                        json.loads(str(r["anchor_bbox_json"]))
                        if isinstance(r.get("anchor_bbox_json"), str) and str(r["anchor_bbox_json"]).strip()
                        else r.get("anchor_bbox_json")
                    ),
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

        notebook_objects_payload = [
            {
                "id": ob["id"],
                "user_id": uid,
                "notebook_id": ob["notebook_id"],
                "page_id": ob["page_id"],
                "object_type": ob["object_type"],
                "x": float(ob["x"]),
                "y": float(ob["y"]),
                "width": float(ob["width"]),
                "height": float(ob["height"]),
                "rotation": float(ob.get("rotation") or 0.0),
                "z_index": int(ob.get("z_index") or 0),
                "data_json": json.loads(str(ob.get("data_json") or "{}")),
                "updated_at": ob["updated_at"],
            }
            for ob in snapshot.get("notebook_objects", [])
        ]

        return {
            "user_id": uid,
            "counts": {
                "notebooks": len(notebooks),
                "note_pages": len(note_pages),
                "concepts": len(concepts),
                "cards": len(cards_payload),
                "fsrs_states": len(fsrs_states),
                "review_logs": len(review_logs_payload),
                "notebook_objects": len(notebook_objects_payload),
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
                "notebook_objects": notebook_objects_payload,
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
            self._upsert_table(client, "notebook_objects", manifest["tables"]["notebook_objects"])
            self._upsert_table(client, "concepts", manifest["tables"]["concepts"])
            self._upsert_table(client, "cards", manifest["tables"]["cards"])
            self._upsert_table(client, "fsrs_states", manifest["tables"]["fsrs_states"], on_conflict="card_id")
            self._upsert_table(client, "review_logs", manifest["tables"]["review_logs"])

        return {"status": "pushed", **manifest["counts"]}

    def pull_notebook_ops(
        self,
        vault: VaultRepository,
        auto_materialize: bool = True,
    ) -> dict[str, Any]:
        """Converge notebooks, pages, and incremental delta ops synced to Supabase while Mac was offline."""
        if not self.is_configured:
            raise RuntimeError(
                "Supabase credentials incomplete. Set SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, and SUPABASE_USER_ID in .env."
            )

        with httpx.Client(timeout=30.0) as client:
            r_nbs = client.get(
                f"{self.url}/rest/v1/notebooks",
                params={"user_id": f"eq.{self.user_id}", "select": "*"},
                headers=self._headers(),
            )
            r_nbs.raise_for_status()
            remote_nbs = r_nbs.json()

            r_pages = client.get(
                f"{self.url}/rest/v1/note_pages",
                params={"user_id": f"eq.{self.user_id}", "select": "*", "order": "page_index.asc"},
                headers=self._headers(),
            )
            r_pages.raise_for_status()
            remote_pages = r_pages.json()

            r_ops = client.get(
                f"{self.url}/rest/v1/notebook_ops",
                params={"user_id": f"eq.{self.user_id}", "select": "*", "order": "op_seq.asc"},
                headers=self._headers(),
            )
            r_ops.raise_for_status()
            remote_ops = r_ops.json()

        return self.converge_remote_notebook_data(
            vault=vault,
            remote_notebooks=remote_nbs,
            remote_pages=remote_pages,
            remote_ops=remote_ops,
            auto_materialize=auto_materialize,
        )

    def converge_remote_notebook_data(
        self,
        vault: VaultRepository,
        remote_notebooks: list[dict[str, Any]],
        remote_pages: list[dict[str, Any]],
        remote_ops: list[dict[str, Any]],
        auto_materialize: bool = True,
    ) -> dict[str, Any]:
        """Apply remote Supabase notebooks, pages, and delta ops idempotently into local Mac Vault."""
        created_notebooks = 0
        for rnb in remote_notebooks:
            nb_id = str(rnb["id"])
            if vault.get_studio_notebook(nb_id) is None:
                vault.create_studio_notebook(
                    notebook_id=nb_id,
                    title=str(rnb.get("title") or "Cuaderno Cloud"),
                    subject_area=str(rnb.get("subject_area") or "mathematics"),
                    language=str(rnb.get("language") or "es"),
                    source_type=str(rnb.get("source_type") or "kandly_native"),
                    source_path=str(rnb.get("source_path") or f"kandly://{nb_id}"),
                    folder_name=str(rnb.get("folder_name") or ""),
                    cover_color=str(rnb.get("cover_color") or "#E65C00"),
                    default_template=str(rnb.get("default_template") or "dot_grid"),
                    initial_pages=0,
                )
                created_notebooks += 1

        created_pages = 0
        for rp in remote_pages:
            nb_id = str(rp["notebook_id"])
            pid = str(rp["id"])
            doc = vault.get_studio_notebook(nb_id)
            if doc is not None and not any(str(p["id"]) == pid for p in doc["pages"]):
                vault.upsert_studio_page(
                    notebook_id=nb_id,
                    page_id=pid,
                    page_index=int(rp.get("page_index") or 0),
                    orientation=str(rp.get("orientation") or "portrait"),
                    template=str(rp.get("template") or "dot_grid"),
                    is_bookmarked=bool(rp.get("is_bookmarked")),
                    ocr_markdown=str(rp.get("ocr_markdown") or ""),
                    strokes=[],
                )
                created_pages += 1

        ops_by_nb: dict[str, list[dict[str, Any]]] = {}
        for op in remote_ops:
            ops_by_nb.setdefault(str(op["notebook_id"]), []).append(
                {
                    "client_op_id": str(op["client_op_id"]),
                    "page_id": op.get("page_id"),
                    "op_type": str(op["op_type"]),
                    "payload": dict(op.get("payload") or {}),
                    "created_at": op.get("created_at"),
                }
            )

        applied_ops = 0
        skipped_ops = 0
        touched_notebooks: set[str] = set()
        for nb_id, ops_list in ops_by_nb.items():
            if vault.get_studio_notebook(nb_id) is None:
                continue
            res = vault.apply_notebook_ops(nb_id, ops_list)
            applied_ops += res["applied_count"]
            skipped_ops += res["skipped_duplicates"]
            if res["applied_count"] > 0:
                touched_notebooks.add(nb_id)

        if auto_materialize and touched_notebooks:
            for nb_id in touched_notebooks:
                materialize_notebook(vault, nb_id, generate_pdf=True)
            tm = VaultTimeMachine(vault.vault_dir)
            tm.ensure_initialized()
            tm.snapshot(
                f"sync(cloud): converged {applied_ops} op(s) across {len(touched_notebooks)} notebook(s)"
            )

        return {
            "status": "converged",
            "notebooks_created": created_notebooks,
            "pages_created": created_pages,
            "ops_applied": applied_ops,
            "ops_skipped": skipped_ops,
            "notebooks_materialized": len(touched_notebooks) if auto_materialize else 0,
        }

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
