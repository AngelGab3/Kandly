-- Kandly Hardening Migration:
-- 1. Drop NOT NULL on fsrs_states.step for Review state parity (step = null in FSRS v6).
-- 2. Add pre_review_fsrs_json snapshot column to review_logs for atomic override_rating.
-- 3. Add missing CHECK constraints (subject_area, fsrs_states.state).
-- 4. Add FK, query, and partial hypercorrection indexes.
-- 5. Upgrade RLS policies to TO authenticated with (select auth.uid()) initplan optimization
--    and explicit WITH CHECK on storage.objects UPDATE.

-- 1. FSRS parity schema alignment
alter table public.fsrs_states
  alter column step drop not null;

alter table public.fsrs_states
  drop constraint if exists fsrs_states_state_check;

alter table public.fsrs_states
  add constraint fsrs_states_state_check check (state in (0, 1, 2, 3));

-- 2. Snapshot prior to review for clean rating overrides
alter table public.review_logs
  add column if not exists pre_review_fsrs_json jsonb;

-- 3. Disciplinary subject constraint on concepts (matches notebooks)
alter table public.concepts
  drop constraint if exists concepts_subject_area_check;

alter table public.concepts
  add constraint concepts_subject_area_check
  check (subject_area in ('physics', 'mathematics', 'computer_science', 'interdisciplinary'));

-- 4. Performance & FK indexes
create index if not exists cards_user_status_release_idx
  on public.cards (user_id, status, scheduled_release_date, created_at desc);

create index if not exists cards_concept_id_idx
  on public.cards (concept_id);

create index if not exists cards_bridge_concept_id_idx
  on public.cards (bridge_concept_id)
  where bridge_concept_id is not null;

create index if not exists concepts_user_notebook_idx
  on public.concepts (user_id, notebook_id);

create index if not exists review_logs_user_card_reviewed_idx
  on public.review_logs (user_id, card_id, reviewed_at desc);

create index if not exists review_logs_hc_pending_idx
  on public.review_logs (user_id, reviewed_at desc)
  where hypercorrection_triggered = true and hypercorrection_resolved = false;

-- 5. Optimize match_interleaving_concepts auth.uid() evaluation
create or replace function public.match_interleaving_concepts(
  query_embedding vector(768),
  exclude_nb_id uuid default null,
  min_sim float default 0.62,
  max_sim float default 0.89,
  match_limit int default 5
)
returns table (
  id uuid,
  notebook_id uuid,
  title text,
  subject_area text,
  language char(2),
  summary_latex text,
  similarity float
)
language sql
security invoker
set search_path = public
as $$
  select
    c.id,
    c.notebook_id,
    c.title,
    c.subject_area,
    c.language,
    c.summary_latex,
    (1 - (c.embedding <=> query_embedding))::float as similarity
  from public.concepts c
  where c.user_id = (select auth.uid())
    and c.embedding is not null
    and (exclude_nb_id is null or c.notebook_id <> exclude_nb_id)
    and (1 - (c.embedding <=> query_embedding)) between min_sim and max_sim
  order by c.embedding <=> query_embedding asc
  limit match_limit;
$$;

-- 6. Recreate RLS policies with (select auth.uid()) and TO authenticated
drop policy if exists "owner_all_notebooks" on public.notebooks;
create policy "owner_all_notebooks" on public.notebooks
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "owner_all_note_pages" on public.note_pages;
create policy "owner_all_note_pages" on public.note_pages
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "owner_all_concepts" on public.concepts;
create policy "owner_all_concepts" on public.concepts
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "owner_all_cards" on public.cards;
create policy "owner_all_cards" on public.cards
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "owner_all_fsrs_states" on public.fsrs_states;
create policy "owner_all_fsrs_states" on public.fsrs_states
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "owner_all_review_logs" on public.review_logs;
create policy "owner_all_review_logs" on public.review_logs
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "owner_all_stroke_documents" on public.stroke_documents;
create policy "owner_all_stroke_documents" on public.stroke_documents
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- 7. Harden private Storage policies (TO authenticated + WITH CHECK on UPDATE)
drop policy if exists "owner_read_card_graphics" on storage.objects;
create policy "owner_read_card_graphics" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'card-graphics'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "owner_write_card_graphics" on storage.objects;
create policy "owner_write_card_graphics" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'card-graphics'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "owner_update_card_graphics" on storage.objects;
create policy "owner_update_card_graphics" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'card-graphics'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'card-graphics'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "owner_delete_card_graphics" on storage.objects;
create policy "owner_delete_card_graphics" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'card-graphics'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
