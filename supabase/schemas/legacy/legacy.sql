-- Legacy compatibility: read/import only, never new writes.
-- routines_legacy keeps old Commitment.routineId references resolvable;
-- legacy_food_entries preserves pre-planner foodLog rows on first import.
-- RLS: schemas/legacy/legacy_policies.sql.

create table public.routines_legacy (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  name text not null,
  image_path text,
  exercise_refs text[] not null default '{}',
  created_at timestamptz not null default now()
);

comment on table public.routines_legacy is 'Pre-group routines; import target only.';

create table public.legacy_food_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  date date not null,
  meal text not null,
  name text not null,
  quantity numeric not null,
  calories numeric not null,
  protein numeric,
  carbs numeric,
  fat numeric,
  fiber numeric,
  created_at timestamptz not null default now()
);

comment on table public.legacy_food_entries is 'Pre-planner food entries; write-once, never read for figures.';
