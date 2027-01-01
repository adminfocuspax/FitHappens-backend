-- Workouts: walk/run targets saved as reusable templates, added to any
-- group or day in one tap. RLS: schemas/workouts/workout_policies.sql.
-- Frontend: Database.walkPresets.

create table public.walk_presets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  name text not null,
  kind walk_kind not null,
  duration_min numeric check (duration_min is null or duration_min > 0),
  distance_km numeric check (distance_km is null or distance_km > 0),
  steps int check (steps is null or steps > 0),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index walk_presets_user_client on public.walk_presets (user_id, client_id)
  where client_id is not null;

comment on table public.walk_presets is 'Saved walk/run targets reused across groups and days.';
