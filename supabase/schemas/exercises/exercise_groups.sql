-- Exercises: named groups that fill a plan day in one tap. GroupItem.walk
-- holds a WalkTarget as jsonb when the item is a walk/run, not an exercise.
-- RLS: schemas/exercises/exercise_policies.sql (ownership joins the parent).
-- Frontend: Database.groups.

create table public.exercise_groups (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  name text not null,
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index exercise_groups_user_client on public.exercise_groups (user_id, client_id)
  where client_id is not null;

comment on table public.exercise_groups is 'Reusable named exercise sets, e.g. Chest Heavy.';

create table public.exercise_group_items (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.exercise_groups (id) on delete cascade,
  -- Exercise uuid as text, or walk key "walk:<client id>".
  exercise_ref text not null,
  sets int check (sets is null or sets > 0),
  reps int check (reps is null or reps > 0),
  duration_min numeric check (duration_min is null or duration_min > 0),
  track_weight boolean,
  walk jsonb,
  position int not null default 0
);

comment on table public.exercise_group_items is 'Ordered items of a group; no user_id, owned through the group.';
