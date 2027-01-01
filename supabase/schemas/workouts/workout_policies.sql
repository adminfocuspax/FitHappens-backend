-- Workouts: RLS for plans, logs, presets, and schedules. Plan days/items
-- and workout entries join through their parents so no user_id can drift.
-- Depends on: schemas/workouts/workout_plans.sql, workout_sessions.sql,
-- walk_presets.sql, schedules.sql.

alter table public.workout_weeks enable row level security;
alter table public.plan_days enable row level security;
alter table public.plan_items enable row level security;
alter table public.workouts enable row level security;
alter table public.workout_entries enable row level security;
alter table public.walk_presets enable row level security;
alter table public.schedules enable row level security;

create policy owner_all on public.workout_weeks for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.workouts for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.walk_presets for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.schedules for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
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
