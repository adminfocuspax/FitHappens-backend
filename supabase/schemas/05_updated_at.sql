-- Identity: reusable trigger machinery. Only the updated_at function lives
-- here; per-table bindings sit beside it so every trigger on a managed
-- table is visible in one place. Depends on: any table with an updated_at
-- column. Never hide business logic in triggers; this one only stamps rows.

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end $$;

create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();
create trigger exercises_updated_at before update on public.exercises
  for each row execute function public.set_updated_at();
create trigger exercise_groups_updated_at before update on public.exercise_groups
  for each row execute function public.set_updated_at();
create trigger walk_presets_updated_at before update on public.walk_presets
  for each row execute function public.set_updated_at();
create trigger workouts_updated_at before update on public.workouts
  for each row execute function public.set_updated_at();
create trigger walk_sessions_updated_at before update on public.walk_sessions
  for each row execute function public.set_updated_at();
create trigger day_records_updated_at before update on public.day_records
  for each row execute function public.set_updated_at();
create trigger foods_updated_at before update on public.foods
  for each row execute function public.set_updated_at();
create trigger meal_groups_updated_at before update on public.meal_groups
  for each row execute function public.set_updated_at();
create trigger eating_times_updated_at before update on public.eating_times
  for each row execute function public.set_updated_at();
create trigger meal_logs_updated_at before update on public.meal_logs
  for each row execute function public.set_updated_at();
create trigger commitments_updated_at before update on public.commitments
  for each row execute function public.set_updated_at();
create trigger schedules_updated_at before update on public.schedules
  for each row execute function public.set_updated_at();
