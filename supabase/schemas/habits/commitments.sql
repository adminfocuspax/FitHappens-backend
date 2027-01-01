-- Habits: commitments and their daily logs. One model covers workouts on
-- set days, daily habits, challenges, and counters; reminders are derived
-- from the same three time fields and stay on-device. RLS:
-- schemas/habits/habit_policies.sql. Frontend:
-- Database.commitments/commitmentLogs.

create table public.commitments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  title text not null check (char_length(title) > 0),
  kind commitment_kind not null,
  -- Legacy routine reference, kept resolvable via routines_legacy.
  routine_id uuid,
  -- In the person's own words: "4.5 L", "250 ml", "Before 9 AM".
  target text,
  -- 1 is Monday, 7 is Sunday; all seven for every day.
  days_of_week int[] not null,
  start_date date not null,
  duration_weeks int check (duration_weeks is null or duration_weeks > 0),
  -- Alone, the one time of the day; with end_time, the last time.
  start_time text check (start_time is null or start_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  end_time text check (end_time is null or end_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  interval_minutes int check (interval_minutes is null or interval_minutes > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (coalesce(array_length(days_of_week, 1), 0) between 1 and 7)
);
create unique index commitments_user_client on public.commitments (user_id, client_id)
  where client_id is not null;

comment on table public.commitments is 'Workout/habit/counter commitments; notification times derive from the same row.';

create table public.commitment_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  commitment_id uuid not null references public.commitments (id) on delete cascade,
  status text not null default 'not_recorded'
    check (status in ('completed', 'skipped', 'not_recorded')),
  count int not null default 0 check (count >= 0),
  skip_reason text,
  later_at text check (later_at is null or later_at ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  created_at timestamptz not null default now(),
  unique (user_id, date, commitment_id)
);
create index commitment_logs_user_date on public.commitment_logs (user_id, date);

comment on table public.commitment_logs is 'One row per commitment per day, written only when the person acts.';
