# RPC catalog

RPCs live beside their feature's tables in `supabase/schemas/<feature>/`, one file per
feature, split further when responsibilities diverge
(`workout_session_rpcs.sql`, not one giant file). Each function header
comments purpose, parameters, return shape, security context, and validation.

| Function | File | Purpose |
|---|---|---|
| `resolve_day_slots()` | `schemas/nutrition/nutrition_rpcs.sql` | Standard meals + user's eating times (archived included) |
| `complete_plan_day(date, title, entries)` | `schemas/workouts/workout_rpcs.sql` | Idempotent tick-tile → `plan:<date>` workout + entries |

Naming: `<verb>_<object>` (`complete_plan_day`, `resolve_day_slots`).
Security: `security definer` with fixed `search_path = public`; row access
still flows through the caller's RLS policies (`auth.uid()`).
