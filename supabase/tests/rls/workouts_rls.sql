-- RLS probe: workouts. Same two-user setup as identity_rls.sql.
-- Expectations:
--   1. plan_days / plan_items / workout_entries of the other user are
--      invisible through the parent joins.
--   2. Inserting a plan_day under the other user's week fails.
--   3. complete_plan_day creates exactly one workout per date per user.

select count(*) as visible_weeks from public.workout_weeks;
select public.complete_plan_day(current_date, 'Probe', '[]'::jsonb) as workout_id;
select count(*) = 1 as ok_one_workout_today
from public.workouts where date = current_date;
