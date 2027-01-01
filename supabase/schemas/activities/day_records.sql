-- Activities: one row per touched day. Weight plus the gym/walk activity
-- records; a day with nothing recorded has no row. Weight tracking and the
-- Today activity toggles share this table because the frontend reads them as
-- one DayRecord. RLS: schemas/activities/activity_policies.sql.
-- Frontend: Database.days.

create table public.day_records (
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  weight_kg numeric check (weight_kg is null or weight_kg > 0),
  gym_status activity_status,
  gym_reason text,
  -- 'log' when the status came from a logged workout or session.
  gym_source activity_source,
  walk_status activity_status,
  walk_reason text,
  walk_source activity_source,
  updated_at timestamptz not null default now(),
  primary key (user_id, date)
);

comment on table public.day_records is 'Daily weight and activity state; absent row means not recorded.';
