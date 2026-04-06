-- X Learning Loop schema for Supabase/Postgres

create extension if not exists pgcrypto;

do $$
begin
  if not exists (select 1 from pg_type where typname = 'capture_device') then
    create type capture_device as enum ('mac', 'iphone', 'shortcut', 'browser', 'unknown');
  end if;

  if not exists (select 1 from pg_type where typname = 'source_status') then
    create type source_status as enum ('captured', 'processing', 'processed', 'needs_edit', 'failed');
  end if;

  if not exists (select 1 from pg_type where typname = 'job_status') then
    create type job_status as enum ('queued', 'running', 'completed', 'failed');
  end if;

  if not exists (select 1 from pg_type where typname = 'card_type') then
    create type card_type as enum ('concept', 'tradeoff', 'scenario');
  end if;

  if not exists (select 1 from pg_type where typname = 'review_rating') then
    create type review_rating as enum ('again', 'hard', 'good', 'easy');
  end if;
end $$;

create table if not exists source_items (
  id uuid primary key default gen_random_uuid(),
  source_url text,
  raw_text text,
  user_note text,
  capture_device capture_device not null default 'unknown',
  status source_status not null default 'captured',
  captured_at timestamptz not null default now()
);

create table if not exists processing_jobs (
  id uuid primary key default gen_random_uuid(),
  source_item_id uuid not null references source_items(id) on delete cascade,
  provider text not null,
  status job_status not null default 'queued',
  attempt_count integer not null default 0 check (attempt_count >= 0),
  error_message text,
  queued_at timestamptz not null default now(),
  processed_at timestamptz
);

create table if not exists knowledge_notes (
  id uuid primary key default gen_random_uuid(),
  source_item_id uuid not null unique references source_items(id) on delete cascade,
  title text not null,
  question_type text not null,
  chain_explanation jsonb not null default '[]'::jsonb,
  short_answer text not null,
  tags jsonb not null default '[]'::jsonb,
  why_it_matters text not null,
  confidence_score double precision not null check (confidence_score >= 0 and confidence_score <= 1),
  needs_edit boolean not null default false,
  created_at timestamptz not null default now(),
  check (jsonb_typeof(chain_explanation) = 'array'),
  check (jsonb_typeof(tags) = 'array')
);

create table if not exists flashcards (
  id uuid primary key default gen_random_uuid(),
  knowledge_note_id uuid not null references knowledge_notes(id) on delete cascade,
  prompt text not null,
  answer text not null,
  card_type card_type not null,
  due_at timestamptz not null,
  "interval" integer not null default 0 check ("interval" >= 0),
  ease double precision not null default 2.5 check (ease > 0),
  created_at timestamptz not null default now()
);

create table if not exists review_events (
  id uuid primary key default gen_random_uuid(),
  flashcard_id uuid not null references flashcards(id) on delete cascade,
  reviewed_at timestamptz not null default now(),
  rating review_rating not null
);

create index if not exists idx_source_items_status_captured_at
  on source_items (status, captured_at desc);

create index if not exists idx_processing_jobs_status_queued_at
  on processing_jobs (status, queued_at desc);

create index if not exists idx_processing_jobs_source_item_id
  on processing_jobs (source_item_id);

create index if not exists idx_knowledge_notes_created_at
  on knowledge_notes (created_at desc);

create index if not exists idx_knowledge_notes_needs_edit
  on knowledge_notes (needs_edit)
  where needs_edit = true;

create index if not exists idx_flashcards_due_at
  on flashcards (due_at asc);

create index if not exists idx_flashcards_knowledge_note_id
  on flashcards (knowledge_note_id);

create index if not exists idx_review_events_flashcard_id_reviewed_at
  on review_events (flashcard_id, reviewed_at desc);
