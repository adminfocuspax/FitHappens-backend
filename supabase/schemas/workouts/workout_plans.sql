-- Workouts: the weekly plan. Weeks are keyed by Monday; what was done is
-- never stored here, it is read from the logs. Rest days keep a previous
-- buffer for one-tap restore. RLS: schemas/workouts/workout_policies.sql.
-- Frontend: Database.weeks.

create table public.workout_weeks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  monday date not null,
  created_at timestamptz not null default now(),
  unique (user_id, monday)
);

comment on table public.workout_weeks is 'Planned weeks, one row per Monday per user.';

create table public.plan_days (
  id uuid primary key default gen_random_uuid(),
  week_id uuid not null references public.workout_weeks (id) on delete cascade,
  day_index int not null check (day_index between 0 and 6),
  focus text,
  note text,
  -- Rest-day restore buffer: { focus, items } as previously saved.
  previous jsonb,
  unique (week_id, day_index)
);

comment on table public.plan_days is 'Seven rows per week; an empty items list is a rest day.';

create table public.plan_items (
  id uuid primary key default gen_random_uuid(),
  day_id uuid not null references public.plan_days (id) on delete cascade,
  client_id text,
  exercise_ref text not null,
  name text not null,
  sets int check (sets is null or sets > 0),
  reps int check (reps is null or reps > 0),
  duration_min numeric check (duration_min is null or duration_min > 0),
  track_weight boolean,
  walk jsonb,
  -- Weekday schedule that placed this item, if one did; hand-added items have none.
  schedule_id uuid,
  position int not null default 0
);

comment on table public.plan_items is 'One planned exercise or walk/run per row; name is kept so the plan reads after deletion.';
