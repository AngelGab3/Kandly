-- My_notes Neurocognitive Study System — Initial Supabase Schema
-- Compatible with PostgreSQL 15+ + pgvector (Supabase Free Tier)

create extension if not exists vector;
create extension if not exists pgcrypto;

-- 1. Notebooks synced from CollaNote (.cnote) or inbox_pdfs/
create table if not exists public.notebooks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  source_type text not null check (source_type in ('collanote', 'pdf_inbox')),
  source_path text not null,
  title text not null,
  subject_area text not null check (subject_area in ('physics', 'mathematics', 'computer_science', 'interdisciplinary')),
  language char(2) not null check (language in ('es', 'en')),
  is_excluded boolean not null default false,
  last_synced_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  unique (user_id, source_path)
);

-- 2. Individual note pages (.cpage or PDF page) for incremental hashing
create table if not exists public.note_pages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  notebook_id uuid not null references public.notebooks(id) on delete cascade,
  page_index int not null,
  external_page_id text not null,
  content_hash text not null,
  stroke_count int not null default 0,
  ocr_markdown text,
  processed_at timestamptz not null default now(),
  unique (notebook_id, external_page_id)
);

-- 3. Distilled structural concepts & 768-dim multilingual embeddings
create table if not exists public.concepts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  notebook_id uuid not null references public.notebooks(id) on delete cascade,
  page_id uuid references public.note_pages(id) on delete set null,
  title text not null,
  subject_area text not null,
  language char(2) not null check (language in ('es', 'en')),
  summary_latex text not null,
  importance_score real not null default 0.5,
  embedding vector(768),
  created_at timestamptz not null default now()
);

create index if not exists concepts_embedding_hnsw_idx
  on public.concepts using hnsw (embedding vector_cosine_ops);

-- 4. Neurocognitive flashcards & audited editorial SVG metadata
create table if not exists public.cards (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  concept_id uuid not null references public.concepts(id) on delete cascade,
  bridge_concept_id uuid references public.concepts(id) on delete set null,
  archetype text not null check (archetype in ('oral_synthesis', 'hypothesis_breaker', 'visual_prediction', 'semantic_bridge')),
  language char(2) not null check (language in ('es', 'en')),
  title text not null,
  prompt_latex text not null,
  formal_synthesis_latex text not null,
  atomic_rubric jsonb not null,
  glossary_terms text[] not null default '{}',
  front_svg_path text,
  back_svg_path text,
  graphic_engine text check (graphic_engine in ('tikz', 'matplotlib')),
  graphic_source_code text,
  status text not null default 'active' check (status in ('backlog', 'active', 'suspended', 'archived')),
  scheduled_release_date date not null default current_date,
  created_at timestamptz not null default now()
);

-- 5. FSRS state per card (parity with LocalVault state_json + indexed columns)
create table if not exists public.fsrs_states (
  card_id uuid primary key references public.cards(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  state_json jsonb not null default '{}'::jsonb,
  stability real,
  difficulty real,
  step int not null default 0,
  elapsed_days int not null default 0,
  scheduled_days int not null default 0,
  reps int not null default 0,
  lapses int not null default 0,
  state smallint not null default 1, -- 1=Learning, 2=Review, 3=Relearning
  due timestamptz not null default now(),
  last_review timestamptz
);

create index if not exists fsrs_states_due_idx
  on public.fsrs_states (user_id, due);

-- 6. Review logs, confidence calibration & hypercorrection tracking
create table if not exists public.review_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  card_id uuid not null references public.cards(id) on delete cascade,
  confidence_level smallint not null check (confidence_level between 1 and 3),
  rating smallint not null check (rating between 1 and 4), -- 1=Again, 2=Hard, 3=Good, 4=Easy
  attempt_count smallint not null default 1 check (attempt_count in (1, 2)),
  transcript_text text,
  scratchpad_latex text,
  rubric_evaluation jsonb not null,
  socratic_followup text,
  hypercorrection_triggered boolean not null default false,
  hypercorrection_resolved boolean not null default false,
  reviewed_at timestamptz not null default now()
);

-- 7. Bridge table for Apple Pencil strokes (MVP: MathScratchpad; Phase 2: Live Notebooks)
create table if not exists public.stroke_documents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('review_scratchpad', 'live_notebook_page')),
  card_id uuid references public.cards(id) on delete set null,
  notebook_id uuid references public.notebooks(id) on delete set null,
  pk_drawing_b64 text,
  strokes_json jsonb,
  recognized_latex text,
  updated_at timestamptz not null default now()
);

-- RPC: Cross-subject / cross-language interleaving bridge search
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
  where c.user_id = auth.uid()
    and c.embedding is not null
    and (exclude_nb_id is null or c.notebook_id <> exclude_nb_id)
    and (1 - (c.embedding <=> query_embedding)) between min_sim and max_sim
  order by c.embedding <=> query_embedding asc
  limit match_limit;
$$;

-- Row-Level Security on all tables
alter table public.notebooks enable row level security;
alter table public.note_pages enable row level security;
alter table public.concepts enable row level security;
alter table public.cards enable row level security;
alter table public.fsrs_states enable row level security;
alter table public.review_logs enable row level security;
alter table public.stroke_documents enable row level security;

drop policy if exists "owner_all_notebooks" on public.notebooks;
create policy "owner_all_notebooks" on public.notebooks
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "owner_all_note_pages" on public.note_pages;
create policy "owner_all_note_pages" on public.note_pages
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "owner_all_concepts" on public.concepts;
create policy "owner_all_concepts" on public.concepts
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "owner_all_cards" on public.cards;
create policy "owner_all_cards" on public.cards
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "owner_all_fsrs_states" on public.fsrs_states;
create policy "owner_all_fsrs_states" on public.fsrs_states
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "owner_all_review_logs" on public.review_logs;
create policy "owner_all_review_logs" on public.review_logs
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "owner_all_stroke_documents" on public.stroke_documents;
create policy "owner_all_stroke_documents" on public.stroke_documents
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Private Storage bucket for SVG card graphics
insert into storage.buckets (id, name, public)
values ('card-graphics', 'card-graphics', false)
on conflict (id) do nothing;

drop policy if exists "owner_read_card_graphics" on storage.objects;
create policy "owner_read_card_graphics" on storage.objects
  for select using (
    bucket_id = 'card-graphics'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "owner_write_card_graphics" on storage.objects;
create policy "owner_write_card_graphics" on storage.objects
  for insert with check (
    bucket_id = 'card-graphics'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "owner_update_card_graphics" on storage.objects;
create policy "owner_update_card_graphics" on storage.objects
  for update using (
    bucket_id = 'card-graphics'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "owner_delete_card_graphics" on storage.objects;
create policy "owner_delete_card_graphics" on storage.objects
  for delete using (
    bucket_id = 'card-graphics'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
