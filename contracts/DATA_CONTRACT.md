# Data contract: FitHappens-backend ↔ mobile-app-builder

Version 1. This document is the only integration surface between the two
projects. Either side may change internally; changes that cross this boundary
require a contract version bump.

## Principles

1. The backend owns identity, ownership, and durability. The frontend owns
   behavior, derived figures, and offline UX.
2. Derived figures (rep totals, charts, streaks, nutrition totals) are never
   stored and never served precomputed, on either side. The frontend keeps
   deriving them on render (`expo/lib/stats.ts`, `expo/lib/food.ts`).
3. The local AsyncStorage document (`lifeos.database.v1`) stays the offline
   source of truth on the phone. The backend is the sync target and second
   device's source, never a live query layer for screens.
4. The backend never parses frontend id formats. The frontend's short string
   ids (`newId()`) travel verbatim in `client_id`; server keys are `uuid`.

## Authentication

- Supabase Auth (email + Apple/Google via `auth.external.*` in
  `supabase/config.toml`). All API calls carry the user's JWT.
- First sign-in creates a `profiles` row via `handle_new_user`; onboarding in
  `expo/app/setup.tsx` PATCHes the real values.
- `darkTheme` and `language` stay local-only preferences, never synced.

## Sync protocol

- Transport: PostgREST (`/rest/v1/<table>`) with the JWT; RLS restricts every
  row to `user_id = auth.uid()`.
- Idempotent upsert key: `client_id`, unique per `(user_id, client_id)` on
  every synced table. Push uses `POST .../rest/v1/<table>?on_conflict=user_id,client_id`
  with `Prefer: resolution=merge-duplicates`.
- Pull: `GET .../<table>?user_id=eq.<uuid>&updated_at=gt.<cursor>&order=updated_at`.
  The client keeps one cursor per table. Deleted foods / eating times arrive
  with `deleted_at` set and stay resolvable, matching `foodById` semantics.
- First sync is an import: every local record is POSTed with its existing
  short id in `client_id`. `foodLog` (legacy) goes to `legacy_food_entries`
  once, write-only. `routines` go to `routines_legacy`, read-only.
- Conflict rule: last writer wins on scalar fields; log tables
  (`workout_entries`, `meal_log_foods`, `commitment_logs`, `day_records`)
  are append/merge, never overwritten. The client never deletes server rows
  except through the app's own delete/archive actions.

## RPCs

| Function | Purpose | Replaces |
|---|---|---|
| `resolve_day_slots()` | Standard meals + user's eating times (archived included) | `mealsOn` slot listing |
| `complete_plan_day(p_date, p_title, p_entries)` | Idempotent tick-tile → `plan:<date>` workout + entries | `toggleExercise` log path |

## Edge Functions (JWT required)

| Function | Method | Purpose |
|---|---|---|
| `quote-proxy` | `GET` | Daily quote; built-in line when upstream is down (roadmap: replace dead quote service) |
| `export-user-data` | `GET` | Full user JSON export (roadmap: Backup export; import replays through sync upserts) |

## Media

- Private `media` bucket, object paths `<user_id>/<uuid>.<ext>`.
- The frontend keeps storing file names only (`mediaUri()` resolution);
  after upload the name is the storage path. Unreferenced-file sweep stays
  client-side (`sweepMedia`); the server never deletes media.
- `Attachment.kind = 'link'` stores the URL in `ref`, never uploaded.

## Record shape rules (enforced server-side)

- Planned food (`meal_plans`) never counts as eaten; eaten food is a snapshot
  in `meal_log_foods` whose figures are frozen at log time.
- Nothing done is stored in the plan: completions are `workouts` /
  `walk_sessions` rows (`client_id = plan:<date>` / `plan:<item id>`).
- Schedules are rules only; applied days carry `schedule_id` on each item.
- Quantities are positive; servings allow fractions. Dates are local-calendar
  `YYYY-MM-DD`; datetimes are `timestamptz`.

## Error format

PostgREST errors (`4xx` with `code`, `message`) and RPC errors pass through
unchanged. The client treats `401` as sign-in required and retries sync later;
`409` on `client_id` conflict resolves by pull-then-merge, never by dropping
local data.

## Versioning

Additive changes (new tables, nullable columns, new RPC params with defaults)
do not bump this version. Breaking changes (renames, new required fields,
changed conflict rules) require `Version 2` here plus a migration that keeps
`Version 1` clients reading.
