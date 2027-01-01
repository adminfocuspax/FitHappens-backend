# Model map: frontend `Database` → backend tables

Source of truth for the frontend: `mobile-app-builder/expo/lib/logic.ts`
(`Database`, `emptyDatabase`, `parseDatabase`) and
`mobile-app-builder/docs/ai-context/04-database-and-storage.md`.
Every row below preserves an existing behavior named in `AGENTS.md`.

## Table map

| Frontend (`Database` field) | Backend table(s) | Notes |
|---|---|---|
| `profile` | `profiles` | `id` = auth user id; `name/goal/gender/weights/targets` map 1:1 |
| `darkTheme`, `language` | — (local only) | Preferences, never synced |
| `days` | `day_records` | Key `(user_id, date)`; `gym`/`walk` records split into `*_status/reason/source` columns |
| `categories` | `categories` | `string[]` normalized to rows, `unique(user_id, name)` |
| `exercises` | `exercises` + `exercise_attachments` | `attachments[]` split out; `ref` = storage path or link URL |
| `routines` | `routines_legacy` | Legacy, read-only; groups superseded them |
| `groups` | `exercise_groups` + `exercise_group_items` | `GroupItem.walk` stored as `jsonb` |
| `walkPresets` | `walk_presets` | `WalkTarget` flattened to columns |
| `weeks` | `workout_weeks` + `plan_days` + `plan_items` | Key `(user_id, monday)`; day index 0–6; `previous` kept as `jsonb` |
| `workouts` | `workouts` + `workout_entries` | `setLog` stored as `jsonb`; ticked tiles keep `client_id = plan:<date>` |
| `walks` | `walk_sessions` | `intervals` as `jsonb`; walk-plan items keep `client_id = plan:<item id>` |
| `foods` | `foods` | `archivedAt` → `deleted_at`; archived rows stay resolvable |
| `mealGroups` | `meal_groups` + `meal_group_items` | `photo` → `photo_path` (storage) |
| `mealTimes` | `eating_times` | `archivedAt` → `deleted_at`; custom slots stay resolvable via `resolve_day_slots()` |
| `mealPlans` | `meal_plans` | Key `(user_id, date, slot, food_id)`; slot = standard meal or eating-time id |
| `mealLog` | `meal_logs` + `meal_log_foods` | Snapshot figures frozen at log time |
| `foodLog` | `legacy_food_entries` | One-time import, write-only; never read for figures |
| `foodReady` | — (derived) | Unlock latch recomputed from `foods` count, not synced |
| `commitments` | `commitments` | `daysOfWeek` as `int[]`; `routineId` → `routine_id` (legacy ref) |
| `commitmentLogs` | `commitment_logs` | Key `(user_id, date, commitment_id)` |
| `reminders`, `remindersOn` | — (local only) | Legacy scheduler; notifications stay derived on-device (`plannedReminders`) |
| `schedules` | `schedules` | Rule-only; applied days carry `schedule_id` |

## Required frontend changes (nothing else changes)

1. **Auth session**: Supabase sign-in + onboarding patch of `profiles`
   (`expo/app/setup.tsx`). No screen logic changes.
2. **Ownership + ids**: every synced record gains `user_id` (from session)
   and keeps its short id in `client_id`; server `uuid`s are stored alongside
   after first push, never shown. `newId()` output format is unchanged.
3. **Sync layer** (new `expo/lib/sync.ts`): push with
   `on_conflict=user_id,client_id`, pull with per-table `updated_at` cursors,
   offline queue. All existing pure-logic modules (`fitness`, `plan`, `food`,
   `meals`, `commitments`, `schedule`, `stats`) are untouched.
4. **Timestamps**: entities that lack them (exercises, workouts, walks, plans)
   gain `updatedAt` for cursor sync; foods/meal groups already have them.
5. **Media upload**: `media.ts` uploads to `media/<user_id>/...` after copying
   locally; file-name-only storage convention is unchanged.
6. **One-time import**: on first sign-in, POST the whole local document
   through the sync upserts (`foodLog` → `legacy_food_entries`,
   `routines` → `routines_legacy`). Local data is never wiped or restructured.

## Explicitly not changed

- Single JSON document + `StoreProvider`/`update()` persistence.
- Pure-function rules and `bun test` coverage.
- Derived-on-render figures; no stored totals.
- Plan-vs-log separation, snapshot eaten food, archive-not-delete,
  schedule-as-rule, one-picker, poster, i18n and media-sweep conventions
  (`AGENTS.md` rules 1–18 all hold).
