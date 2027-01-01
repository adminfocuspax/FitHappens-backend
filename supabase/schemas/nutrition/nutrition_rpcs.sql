-- Nutrition: slot resolution.
--
-- resolve_day_slots()
--   Purpose: effective meal slots for a day, exactly like the frontend's
--     mealsOn: the four standard meals plus the user's eating times, with
--     archived times included so past days still resolve them.
--   Input: none (reads auth.uid()).
--   Returns: rows of (slot, name, time, archived); slot is a standard meal
--     name or an eating_times id. Standard meals sort first (null time),
--     then custom times in time order.
--   Security: security definer with fixed search_path; the eating_times
--     RLS policy restricts rows to auth.uid().
--   Validation: none needed; archived flag is derived from deleted_at.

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
