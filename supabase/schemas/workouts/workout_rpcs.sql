-- Workouts: completion logging.
--
-- complete_plan_day(p_date, p_title, p_entries)
--   Purpose: log a ticked plan day as one workout plus its entries,
--     idempotently. Mirrors the frontend rule that a ticked tile is a
--     'plan:<date>' workout and nothing done is stored in the plan.
--   Input: p_date (the plan day), p_title (workout title), p_entries
--     (jsonb array of { exercise_ref, name, status, sets, reps, weight_kg,
--     set_log, track_weight, duration_min, notes, plan_item_id }).
--   Returns: the workout uuid. Re-calling with the same date replaces the
--     entries, so edits to a completed day converge instead of duplicating.
--   Security: security definer with fixed search_path; the workouts RLS
--     policy restricts rows to auth.uid(), and client_id pins the upsert to
--     one row per user per date.
--   Validation: enum casts reject bad statuses; uuid casts reject bad
--     plan_item references. Empty-string numerics are treated as absent.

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
