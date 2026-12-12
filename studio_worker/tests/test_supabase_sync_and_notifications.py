"""Tests for conflict-safe Supabase sync manifest (step=None) and safe macOS AppleScript escaping."""

from __future__ import annotations

from datetime import UTC, datetime
from pathlib import Path

from studio_worker.adapters.digest_notifier import escape_applescript_string
from studio_worker.adapters.supabase_client import SupabaseSyncClient
from studio_worker.adapters.vault_sqlite import VaultRepository
from studio_worker.domain.fsrs import apply_fsrs_review, create_initial_fsrs_state


def test_sync_manifest_handles_review_state_with_null_step_and_conflicts(tmp_path: Path) -> None:
    vault = VaultRepository(tmp_path / "vault")
    try:
        nb_id = vault.upsert_notebook("pdf_inbox", "/tmp/n.pdf", "Algebra", "mathematics", "en")
        c_id = vault.insert_concept(nb_id, None, "Groups", "mathematics", "en", "$G$", 0.8, [1.0, 0.0])

        t0 = datetime(2026, 12, 12, 12, 0, 0, tzinfo=UTC)
        graduated_fsrs = apply_fsrs_review(create_initial_fsrs_state(now=t0), rating=4, review_datetime=t0)
        assert graduated_fsrs["step"] is None

        card_id = vault.insert_card(
            {
                "id": "card-sync-1",
                "concept_id": c_id,
                "archetype": "oral_synthesis",
                "language": "en",
                "title": "Abelian Group",
                "prompt_latex": "Define an abelian group.",
                "formal_synthesis_latex": "Commutative group.",
                "atomic_rubric": {"propositions": []},
                "status": "active",
                "scheduled_release_date": "2026-12-12",
            },
            graduated_fsrs,
        )

        client = SupabaseSyncClient(url="https://example.supabase.co", service_role_key="k", user_id="u1")
        manifest = client.build_push_manifest(vault, target_user_id="u1")
        assert manifest["counts"]["fsrs_states"] == 1
        assert manifest["tables"]["fsrs_states"][0]["step"] is None

        # Remote ahead (reps=5 > local reps=1) -> push skips overwriting remote FSRS state
        manifest_conflict = client.build_push_manifest(
            vault,
            target_user_id="u1",
            remote_fsrs_by_card={card_id: {"card_id": card_id, "reps": 5, "last_review": "2026-12-13T00:00:00Z"}},
        )
        assert manifest_conflict["counts"]["skipped_fsrs_conflicts"] == 1
        assert manifest_conflict["counts"]["fsrs_states"] == 0
    finally:
        vault.close()


def test_escape_applescript_string_sanitizes_quotes_backslashes_and_newlines() -> None:
    raw = 'Title with "quotes"\nline2\\path\\to\\file'
    escaped = escape_applescript_string(raw)
    assert "\n" not in escaped
    assert '\\"' in escaped
    assert "\\\\" in escaped
