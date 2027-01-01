-- FitHappensAI baseline migration. Greenfield: no legacy objects are referenced.
-- This file is history, not source of truth: supabase/schemas/ declares the
-- wanted state, and `supabase db schema declarative sync` generates every
-- migration after this one by diffing the schema files against this history.
-- The only statement that must stay migration-only is the storage bucket
-- INSERT below: bucket rows are DML, which schema diffs never capture, and a
-- DML statement inside a schema file is an error.

-- ============ Extensions ============
create extension if not exists "pgcrypto";

-- ============ Enums ============
create type goal_kind as enum ('fat_loss', 'muscle_gain', 'strength', 'general');
create type gender_kind as enum ('male', 'female', 'other', 'skip');
create type activity_status as enum ('completed', 'skipped');
create type activity_source as enum ('log');
create type commitment_kind as enum ('workout', 'habit', 'counter');
create type schedule_kind as enum ('exercise_group', 'food_group');
create type schedule_mode as enum ('replace', 'add');
create type attachment_kind as enum ('photo', 'video', 'link');
create type walk_kind as enum ('walk', 'run');
create type meal_status as enum ('consumed', 'skipped');
create type workout_result as enum ('success', 'failure');

-- ============ Helpers ============
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name, start_weight_kg, target_weight_kg)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'name', 'New user'), 70, 65)
  on conflict (id) do nothing;
  return new;
end $$;

-- ============ Profiles (one row per auth user) ============
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null,
  goal goal_kind,
  gender gender_kind,
  start_weight_kg numeric not null check (start_weight_kg > 0),
  target_weight_kg numeric not null check (target_weight_kg > 0),
  calorie_target numeric check (calorie_target > 0),
  protein_target numeric check (protein_target > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();

-- ============ Exercise library ============
create table public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  position int not null default 0,
  created_at timestamptz not null default now(),
  unique (user_id, name)
);

create table public.exercises (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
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
create trigger exercises_updated_at before update on public.exercises
  for each row execute function public.set_updated_at();

create table public.exercise_attachments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  exercise_id uuid not null references public.exercises (id) on delete cascade,
  client_id text,
  kind attachment_kind not null,
  -- Storage object path (user_id/...) for photo/video, URL for link.
  ref text not null,
  created_at timestamptz not null default now()
);
create unique index exercise_attachments_user_client
  on public.exercise_attachments (user_id, client_id) where client_id is not null;

-- ============ Exercise groups ============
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
create trigger exercise_groups_updated_at before update on public.exercise_groups
  for each row execute function public.set_updated_at();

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

-- ============ Walk presets ============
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
create trigger walk_presets_updated_at before update on public.walk_presets
  for each row execute function public.set_updated_at();

-- ============ Weekly plan (weeks keyed by Monday; logs stay in workouts) ============
create table public.workout_weeks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  monday date not null,
  created_at timestamptz not null default now(),
  unique (user_id, monday)
);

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
  schedule_id uuid,
  position int not null default 0
);

-- ============ Workout logs ============
create table public.workouts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  -- Ticked tiles log here with client_id 'plan:<date>' / walks 'plan:<item id>'.
  client_id text,
  date date not null,
  title text not null,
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
create trigger workouts_updated_at before update on public.workouts
  for each row execute function public.set_updated_at();

create table public.workout_entries (
  id uuid primary key default gen_random_uuid(),
  workout_id uuid not null references public.workouts (id) on delete cascade,
  client_id text,
  exercise_ref text not null,
  name text not null,
  status activity_status,
  reason text,
  sets int check (sets is null or sets > 0),
  reps int check (reps is null or reps > 0),
  weight_kg numeric check (weight_kg is null or weight_kg >= 0),
  set_log jsonb,
  track_weight boolean,
  duration_min numeric check (duration_min is null or duration_min > 0),
  notes text,
  plan_item_id uuid
);

create table public.walk_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  date date not null,
  intervals jsonb,
  walk_min numeric not null default 0,
  run_min numeric not null default 0,
  distance_km numeric check (distance_km is null or distance_km > 0),
  steps int check (steps is null or steps > 0),
  pace_min_per_km numeric check (pace_min_per_km is null or pace_min_per_km > 0),
  calories numeric check (calories is null or calories >= 0),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index walk_sessions_user_client on public.walk_sessions (user_id, client_id)
  where client_id is not null;
create index walk_sessions_user_date on public.walk_sessions (user_id, date);
create trigger walk_sessions_updated_at before update on public.walk_sessions
  for each row execute function public.set_updated_at();

-- ============ Day records (weight + gym/walk activity) ============
create table public.day_records (
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  weight_kg numeric check (weight_kg is null or weight_kg > 0),
  gym_status activity_status,
  gym_reason text,
  gym_source activity_source,
  walk_status activity_status,
  walk_reason text,
  walk_source activity_source,
  updated_at timestamptz not null default now(),
  primary key (user_id, date)
);
create trigger day_records_updated_at before update on public.day_records
  for each row execute function public.set_updated_at();

-- ============ Food library, meal groups, plans, logs ============
create table public.foods (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  name text not null,
  serving_qty numeric not null check (serving_qty > 0),
  serving_name text not null,
  calories numeric not null check (calories >= 0),
  category text,
  protein numeric check (protein is null or protein >= 0),
  carbs numeric check (carbs is null or carbs >= 0),
  fat numeric check (fat is null or fat >= 0),
  fiber numeric check (fiber is null or fiber >= 0),
  notes text,
  photo_path text,
  source_id text,
  -- Frontend archivedAt: stays resolvable, leaves the library.
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index foods_user_client on public.foods (user_id, client_id)
  where client_id is not null;
create index foods_user_name on public.foods (user_id, name);
create trigger foods_updated_at before update on public.foods
  for each row execute function public.set_updated_at();

create table public.meal_groups (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  name text not null,
  description text,
  photo_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index meal_groups_user_client on public.meal_groups (user_id, client_id)
  where client_id is not null;
create trigger meal_groups_updated_at before update on public.meal_groups
  for each row execute function public.set_updated_at();

create table public.meal_group_items (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.meal_groups (id) on delete cascade,
  food_id uuid not null references public.foods (id),
  quantity numeric not null check (quantity > 0),
  position int not null default 0
);

-- Custom eating times beside breakfast/lunch/snack/dinner; archived stays resolvable.
create table public.eating_times (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  name text not null,
  time text not null check (time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index eating_times_user_client on public.eating_times (user_id, client_id)
  where client_id is not null;
create trigger eating_times_updated_at before update on public.eating_times
  for each row execute function public.set_updated_at();

-- Planned food per day/slot. Slot is a standard meal or an eating_times id.
create table public.meal_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  slot text not null,
  food_id uuid not null references public.foods (id),
  quantity numeric not null check (quantity > 0),
  schedule_id uuid,
  created_at timestamptz not null default now(),
  unique (user_id, date, slot, food_id)
);
create index meal_plans_user_date on public.meal_plans (user_id, date);

-- What became of a meal: eaten or skipped. Never derived from the plan.
create table public.meal_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  slot text not null,
  status meal_status not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, date, slot)
);
create index meal_logs_user_date on public.meal_logs (user_id, date);
create trigger meal_logs_updated_at before update on public.meal_logs
  for each row execute function public.set_updated_at();

-- Eaten-food snapshots: figures copied at log time, never re-read from foods.
create table public.meal_log_foods (
  id uuid primary key default gen_random_uuid(),
  meal_log_id uuid not null references public.meal_logs (id) on delete cascade,
  food_id uuid references public.foods (id),
  name text not null,
  serving_qty numeric not null check (serving_qty > 0),
  serving_name text not null,
  quantity numeric not null check (quantity > 0),
  calories numeric not null check (calories >= 0),
  protein numeric check (protein is null or protein >= 0),
  carbs numeric check (carbs is null or carbs >= 0),
  fat numeric check (fat is null or fat >= 0),
  fiber numeric check (fiber is null or fiber >= 0),
  position int not null default 0
);

-- ============ Commitments ============
create table public.commitments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  title text not null check (char_length(title) > 0),
  kind commitment_kind not null,
  routine_id uuid,
  target text,
  days_of_week int[] not null,
  start_date date not null,
  duration_weeks int check (duration_weeks is null or duration_weeks > 0),
  start_time text check (start_time is null or start_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  end_time text check (end_time is null or end_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  interval_minutes int check (interval_minutes is null or interval_minutes > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (coalesce(array_length(days_of_week, 1), 0) between 1 and 7)
);
create unique index commitments_user_client on public.commitments (user_id, client_id)
  where client_id is not null;
create trigger commitments_updated_at before update on public.commitments
  for each row execute function public.set_updated_at();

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

-- ============ Schedules (rules; days are materialised in plans) ============
create table public.schedules (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  kind schedule_kind not null,
  -- Exercise-group or meal-group uuid as text, per kind.
  group_id uuid not null,
  weekdays int[] not null,
  start_date date not null,
  end_date date not null,
  mode schedule_mode not null,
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
create trigger schedules_updated_at before update on public.schedules
  for each row execute function public.set_updated_at();

-- ============ Legacy compatibility (read/import only, never new writes) ============
-- Pre-group routines: kept so old Commitment.routineId references resolve.
create table public.routines_legacy (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  name text not null,
  image_path text,
  exercise_refs text[] not null default '{}',
  created_at timestamptz not null default now()
);
-- Pre-planner food entries: preserved on first import, never read for figures.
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

-- ============ Table documentation (mirrors the feature files) ============
comment on table public.profiles is 'One row per auth user; patched by onboarding after sign-up.';
comment on table public.categories is 'Person''s own exercise categories; replaces the old single-category field.';
comment on table public.exercises is 'Personal exercise library. Rows are never hard-deleted while logs reference them by name.';
comment on table public.exercise_attachments is 'Photos/videos (storage paths) and links (URLs) on an exercise.';
comment on table public.exercise_groups is 'Reusable named exercise sets, e.g. Chest Heavy.';
comment on table public.exercise_group_items is 'Ordered items of a group; no user_id, owned through the group.';
comment on table public.workout_weeks is 'Planned weeks, one row per Monday per user.';
comment on table public.plan_days is 'Seven rows per week; an empty items list is a rest day.';
comment on table public.plan_items is 'One planned exercise or walk/run per row; name is kept so the plan reads after deletion.';
comment on table public.workouts is 'Logged sessions; a ticked plan day is one row with client_id plan:<date>.';
comment on table public.workout_entries is 'One logged exercise per row; owned through the workout.';
comment on table public.walk_presets is 'Saved walk/run targets reused across groups and days.';
comment on table public.walk_sessions is 'Logged walks and runs; plan items arrive with client_id plan:<item id>.';
comment on table public.day_records is 'Daily weight and activity state; absent row means not recorded.';
comment on table public.foods is 'Personal food library, archived rows included for record resolution.';
comment on table public.meal_groups is 'Reusable meals; each keeps its own per-food quantities.';
comment on table public.meal_group_items is 'Foods of a meal group; owned through the group.';
comment on table public.eating_times is 'Custom eating times; archived rows stay resolvable for past days.';
comment on table public.meal_plans is 'Planned food per day/slot; planned food never counts as eaten.';
comment on table public.meal_logs is 'One row per-day-slot outcome: consumed or skipped; a missing row is still open.';
comment on table public.meal_log_foods is 'Snapshot figures frozen at log time; owned through the meal log.';
comment on table public.commitments is 'Workout/habit/counter commitments; notification times derive from the same row.';
comment on table public.commitment_logs is 'One row per commitment per day, written only when the person acts.';
comment on table public.schedules is 'Repeat rules for groups; the board never reads the rule, only the materialised days.';
comment on table public.routines_legacy is 'Pre-group routines; import target only.';
comment on table public.legacy_food_entries is 'Pre-planner food entries; write-once, never read for figures.';

-- ============ RLS: deny by default, owner-only everywhere ============
alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.exercises enable row level security;
alter table public.exercise_attachments enable row level security;
alter table public.exercise_groups enable row level security;
alter table public.exercise_group_items enable row level security;
alter table public.walk_presets enable row level security;
alter table public.workout_weeks enable row level security;
alter table public.plan_days enable row level security;
alter table public.plan_items enable row level security;
alter table public.workouts enable row level security;
alter table public.workout_entries enable row level security;
alter table public.walk_sessions enable row level security;
alter table public.day_records enable row level security;
alter table public.foods enable row level security;
alter table public.meal_groups enable row level security;
alter table public.meal_group_items enable row level security;
alter table public.eating_times enable row level security;
alter table public.meal_plans enable row level security;
alter table public.meal_logs enable row level security;
alter table public.meal_log_foods enable row level security;
alter table public.commitments enable row level security;
alter table public.commitment_logs enable row level security;
alter table public.schedules enable row level security;
alter table public.routines_legacy enable row level security;
alter table public.legacy_food_entries enable row level security;

-- Direct ownership.
create policy owner_all on public.profiles for all using (id = auth.uid()) with check (id = auth.uid());
create policy owner_all on public.categories for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.exercises for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.exercise_attachments for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.exercise_groups for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.walk_presets for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.workout_weeks for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.workouts for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.walk_sessions for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.day_records for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.foods for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.meal_groups for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.eating_times for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.meal_plans for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.meal_logs for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.commitments for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.commitment_logs for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.schedules for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.routines_legacy for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.legacy_food_entries for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Ownership through the parent (join, no extra user_id column to drift).
create policy owner_all on public.exercise_group_items for all using (
  exists (select 1 from public.exercise_groups g where g.id = group_id and g.user_id = auth.uid())
) with check (
  exists (select 1 from public.exercise_groups g where g.id = group_id and g.user_id = auth.uid())
);
create policy owner_all on public.plan_days for all using (
  exists (select 1 from public.workout_weeks w where w.id = week_id and w.user_id = auth.uid())
) with check (
  exists (select 1 from public.workout_weeks w where w.id = week_id and w.user_id = auth.uid())
);
create policy owner_all on public.plan_items for all using (
  exists (select 1 from public.plan_days d
    join public.workout_weeks w on w.id = d.week_id
    where d.id = day_id and w.user_id = auth.uid())
) with check (
  exists (select 1 from public.plan_days d
    join public.workout_weeks w on w.id = d.week_id
    where d.id = day_id and w.user_id = auth.uid())
);
create policy owner_all on public.workout_entries for all using (
  exists (select 1 from public.workouts w where w.id = workout_id and w.user_id = auth.uid())
) with check (
  exists (select 1 from public.workouts w where w.id = workout_id and w.user_id = auth.uid())
);
create policy owner_all on public.meal_group_items for all using (
  exists (select 1 from public.meal_groups g where g.id = group_id and g.user_id = auth.uid())
) with check (
  exists (select 1 from public.meal_groups g where g.id = group_id and g.user_id = auth.uid())
);
create policy owner_all on public.meal_log_foods for all using (
  exists (select 1 from public.meal_logs l where l.id = meal_log_id and l.user_id = auth.uid())
) with check (
  exists (select 1 from public.meal_logs l where l.id = meal_log_id and l.user_id = auth.uid())
);

-- New sign-ups get a profile row; the frontend patches real values on onboarding.
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ============ Storage: private media bucket, owner-folder access ============
insert into storage.buckets (id, name, public) values ('media', 'media', false)
  on conflict (id) do nothing;

create policy media_owner_all on storage.objects for all using (
  bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text
) with check (
  bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text
);

-- ============ RPCs ============
-- Effective meal slots for a day: the four standard meals plus the user's
-- eating times (archived ones stay resolvable, exactly like mealsOn).
create or replace function public.resolve_day_slots()
returns table (slot text, name text, "time" text, archived boolean)
language sql security definer set search_path = public as $$
  select * from (values
    ('breakfast', 'Breakfast', null::text, false),
    ('lunch', 'Lunch', null::text, false),
    ('snack', 'Snack', null::text, false),
    ('dinner', 'Dinner', null::text, false)
  ) as s (slot, name, "time", archived)
  union all
  select e.id::text, e.name, e.time, e.deleted_at is not null
  from public.eating_times e where e.user_id = auth.uid()
  order by 3 nulls first, 2;
$$;

-- Log a completed plan day as one workout + entries, idempotently.
-- Mirrors the frontend rule: a ticked tile is a 'plan:<date>' workout, and a
-- walk/run plan item is a 'plan:<item id>' walk session, never stored in the plan.
create or replace function public.complete_plan_day(
  p_date date, p_title text, p_entries jsonb default '[]'::jsonb
) returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_workout uuid;
begin
  insert into public.workouts (user_id, client_id, date, title)
  values (auth.uid(), 'plan:' || p_date::text, p_date, p_title)
  on conflict (user_id, client_id) where client_id is not null
  do update set title = excluded.title, updated_at = now()
  returning id into v_workout;

  delete from public.workout_entries where workout_id = v_workout;

  insert into public.workout_entries (
    workout_id, client_id, exercise_ref, name, status, sets, reps,
    weight_kg, set_log, track_weight, duration_min, notes, plan_item_id
  )
  select v_workout,
    ('plan:' || p_date::text || ':' || (x ->> 'exercise_ref')),
    x ->> 'exercise_ref', x ->> 'name',
    nullif(x ->> 'status', '')::activity_status,
    nullif(x ->> 'sets', '')::int, nullif(x ->> 'reps', '')::int,
    nullif(x ->> 'weight_kg', '')::numeric,
    x -> 'set_log',
    (x ->> 'track_weight')::boolean,
    nullif(x ->> 'duration_min', '')::numeric,
    x ->> 'notes', nullif(x ->> 'plan_item_id', '')::uuid
  from jsonb_array_elements(p_entries) as x;

  return v_workout;
end $$;
