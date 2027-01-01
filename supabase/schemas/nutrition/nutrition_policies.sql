-- Nutrition: RLS for library, groups, times, plans, and logs. Group items
-- and log foods join through their parents so no user_id can drift.
-- Depends on: schemas/nutrition/food_library.sql, meal_groups.sql,
-- eating_times.sql, meal_plans.sql, food_logs.sql.

alter table public.foods enable row level security;
alter table public.meal_groups enable row level security;
alter table public.meal_group_items enable row level security;
alter table public.eating_times enable row level security;
alter table public.meal_plans enable row level security;
alter table public.meal_logs enable row level security;
alter table public.meal_log_foods enable row level security;

create policy owner_all on public.foods for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.meal_groups for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.eating_times for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.meal_plans for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.meal_logs for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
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
