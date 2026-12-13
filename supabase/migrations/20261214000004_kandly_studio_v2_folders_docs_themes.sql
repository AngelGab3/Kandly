-- Kandly Studio v2 Migration:
-- 1. User-creatable folders (`notebook_folders`) with cover color, subject tag, and `include_in_flashcards` toggle.
-- 2. Folder linkage, cover style, `include_in_flashcards`, and `structured_doc_markdown` on `notebooks` & `note_pages`.
-- 3. Strict RLS on `notebook_folders` (`TO authenticated` + initplan `(select auth.uid()) = user_id`).

-- 1. Real user folders for organizing notebooks & controlling flashcard generation scope
create table if not exists public.notebook_folders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 140),
  subject_area text not null default 'interdisciplinary' check (
    subject_area in ('physics', 'mathematics', 'computer_science', 'interdisciplinary')
  ),
  cover_color text not null default '#3B82C4',
  include_in_flashcards boolean not null default true,
  sort_order int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists notebook_folders_user_order_idx
  on public.notebook_folders (user_id, sort_order, updated_at desc);

alter table public.notebook_folders enable row level security;

drop policy if exists "owner_all_notebook_folders" on public.notebook_folders;
create policy "owner_all_notebook_folders" on public.notebook_folders
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- 2. Extend public.notebooks with folder_id, cover_style, include_in_flashcards, and structured_doc_markdown
alter table public.notebooks
  add column if not exists folder_id uuid references public.notebook_folders(id) on delete set null,
  add column if not exists include_in_flashcards boolean not null default true,
  add column if not exists cover_style text not null default 'classic',
  add column if not exists structured_doc_markdown text not null default '';

alter table public.notebooks
  drop constraint if exists notebooks_cover_style_check;

alter table public.notebooks
  add constraint notebooks_cover_style_check
  check (cover_style in ('classic', 'geometric', 'minimal', 'editorial'));

create index if not exists notebooks_user_folder_idx
  on public.notebooks (user_id, folder_id);

-- 3. Extend public.note_pages with per-page structured editorial document markdown
alter table public.note_pages
  add column if not exists structured_doc_markdown text not null default '';
