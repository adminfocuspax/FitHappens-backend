-- Workouts: the logs. Ticked plan tiles land here with client_id
-- 'plan:<date>'; walk/run plan items land in walk_sessions with
-- client_id 'plan:<item id>'. Use schemas/workouts/workout_rpcs.sql to log a
-- completed day idempotently. RLS: schemas/workouts/workout_policies.sql.
-- Frontend: Database.workouts.

create table public.workouts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  date date not null,
  title text not null,
  -- Legacy routine reference, kept resolvable via routines_legacy.
  routine_id uuid,
  notes text,
  result workout_result,
  score int check (score is null or (score between 0 and 100)),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index workouts_user_client on public.workouts (user_id, client_id)
  where client_id is not null;
create index workouts_user_date on public.workouts (user_id, date);

comment on table public.workouts is 'Logged sessions; a ticked plan day is one row with client_id plan:<date>.';

create table public.workout_entries (
  id uuid primary key default gen_random_uuid(),
  workout_id uuid not null references public.workouts (id) on delete cascade,
  client_id text,
  exercise_ref text not null,
  -- Kept with the entry so the log reads after rename or delete.
  name text not null,
  status activity_status,
  reason text,
  sets int check (sets is null or sets > 0),
  reps int check (reps is null or reps > 0),
  weight_kg numeric check (weight_kg is null or weight_kg >= 0),
  -- Per-set log; replaces sets/reps/weight_kg when present.
  set_log jsonb,
  track_weight boolean,
  duration_min numeric check (duration_min is null or duration_min > 0),
  notes text,
  -- The plan item this entry answers, when ticked off the board.
  plan_item_id uuid
);

comment on table public.workout_entries is 'One logged exercise per row; owned through the workout.';
