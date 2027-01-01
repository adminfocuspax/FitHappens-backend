# Database overview

Tables by feature; each feature's tables, policies, RPCs, and triggers live
in one folder under `supabase/schemas/` (the diff reads only that path).

| Feature | Tables | Folder |
|---|---|---|
| Identity | `profiles` (+ shared `enums`) | `schemas/identity/` |
| Exercise library | `categories`, `exercises`, `exercise_attachments` | `schemas/exercises/` |
| Exercise groups | `exercise_groups`, `exercise_group_items` | `schemas/exercises/` |
| Workout plans | `workout_weeks`, `plan_days`, `plan_items` | `schemas/workouts/` |
| Workout logs | `workouts`, `workout_entries` | `schemas/workouts/` |
| Walk presets | `walk_presets` | `schemas/workouts/` |
| Schedules | `schedules` | `schemas/workouts/` |
| Food library | `foods` | `schemas/nutrition/` |
| Meal groups | `meal_groups`, `meal_group_items` | `schemas/nutrition/` |
| Eating times | `eating_times` | `schemas/nutrition/` |
| Meal plans | `meal_plans` | `schemas/nutrition/` |
| Food logs | `meal_logs`, `meal_log_foods` | `schemas/nutrition/` |
| Activities | `walk_sessions`, `day_records` | `schemas/activities/` |
| Habits | `commitments`, `commitment_logs` | `schemas/habits/` |
| Legacy import | `routines_legacy`, `legacy_food_entries` | `schemas/legacy/` |

Conventions: `snake_case`, `timestamptz`, `uuid` PKs, `user_id` on owned
rows, frontend ids verbatim in `client_id` (unique per user, the sync upsert
key), `deleted_at` where the app keeps deleted rows resolvable, child rows
owned through parent joins. Achievements need no tables: posters derive
client-side from the logs.
