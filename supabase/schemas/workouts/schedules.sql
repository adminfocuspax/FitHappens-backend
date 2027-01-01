-- Workouts: weekday schedules. A schedule is a rule only; applying it writes
-- plan items (or meal plan rows) carrying schedule_id, each pointing back
-- here. Changing or deleting one touches today and later, never done work.
-- RLS: schemas/workouts/workout_policies.sql. Frontend: Database.schedules.

create table public.schedules (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  kind schedule_kind not null,
  -- Exercise-group or meal-group uuid, per kind.
  group_id uuid not null,
  weekdays int[] not null,
  start_date date not null,
  end_date date not null,
  mode schedule_mode not null,
  -- Food groups only: the meal slot the group is planned for.
  meal_slot text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (coalesce(array_length(weekdays, 1), 0) between 1 and 7),
  check (end_date >= start_date),
  check ((kind = 'food_group' and meal_slot is not null)
      or (kind = 'exercise_group' and meal_slot is null))
);
create unique index schedules_user_client on public.schedules (user_id, client_id)
  where client_id is not null;

comment on table public.schedules is 'Repeat rules for groups; the board never reads the rule, only the materialised days.';
