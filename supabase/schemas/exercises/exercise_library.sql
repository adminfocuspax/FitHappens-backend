-- Exercises: the personal library. Attachments are split out of Exercise;
-- ref is a storage path (user_id/...) for photo/video, a URL for link.
-- RLS: schemas/exercises/exercise_policies.sql.
-- Frontend: Database.exercises/categories.

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  position int not null default 0,
  created_at timestamptz not null default now(),
  unique (user_id, name)
);

comment on table public.categories is 'Person''s own exercise categories; replaces the old single-category field.';

create table public.exercises (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  -- Frontend short id, verbatim. Never parsed server-side; sync upsert key.
  client_id text,
  -- "movekit:589" when saved from the MoveKit catalogue.
  source_id text,
  name text not null,
  categories text[] not null default '{}',
  auto_tagged boolean not null default false,
  description text,
  muscle text,
  equipment text,
  sets int check (sets is null or sets > 0),
  reps int check (reps is null or reps > 0),
  weight_kg numeric check (weight_kg is null or weight_kg >= 0),
  -- Unset follows the equipment; see tracksWeight in the frontend.
  track_weight boolean,
  duration_min numeric check (duration_min is null or duration_min > 0),
  notes text,
  difficulty int check (difficulty is null or (difficulty between 1 and 5)),
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index exercises_user_client on public.exercises (user_id, client_id)
  where client_id is not null;
create index exercises_user_name on public.exercises (user_id, name);

comment on table public.exercises is 'Personal exercise library. Rows are never hard-deleted while logs reference them by name.';

create table public.exercise_attachments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  exercise_id uuid not null references public.exercises (id) on delete cascade,
  client_id text,
  kind attachment_kind not null,
  ref text not null,
  created_at timestamptz not null default now()
);
create unique index exercise_attachments_user_client
  on public.exercise_attachments (user_id, client_id) where client_id is not null;

comment on table public.exercise_attachments is 'Photos/videos (storage paths) and links (URLs) on an exercise.';
