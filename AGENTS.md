# Project rules (backend)

## Organize by feature, not by file type

A developer opens one folder and understands one feature. Everything the
diff tracks lives under one path, `supabase/schemas/`, grouped by business
functionality — that single path is a hard tool constraint (see below), so
separation by object kind happens through per-feature files, not top-level
trees:

- `supabase/schemas/<feature>/` — one file per table or small group of
  tightly related tables (`workout_plans.sql`, `food_logs.sql`): columns,
  keys, checks, defaults, required indexes, table and column comments.
- `supabase/schemas/<feature>/*_policies.sql` — RLS, one file per feature
  (`workout_policies.sql`), never one file per policy.
- `supabase/schemas/<feature>/*_rpcs.sql` — RPC functions, one file per
  feature; split by responsibility when a file grows
  (`workout_session_rpcs.sql`), never by size alone. Every function header
  comments purpose, parameters, return shape, security context, and
  validation.
- `supabase/schemas/<feature>/*_triggers.sql` plus `05_updated_at.sql` —
  reusable functions and triggers, with dependencies in the header.
- `supabase/functions/` — Edge Functions with business-meaning names
  (`export-user-data/`, `quote-proxy/`). Each folder has `index.ts` plus a
  README; shared code in `functions/_shared/`. Flat, not nested: the CLI
  maps config entries and deploy names 1:1 to direct children, so nesting
  breaks `supabase start`.
- `supabase/tests/{database,rls,functions}/` — probes and Deno tests.
- `supabase/docs/` — backend-internal docs. The cross-project contract
  stays in `contracts/` (see below).

Current features: `identity`, `exercises`, `workouts`, `nutrition`,
`activities`, `habits`, `legacy`, `storage`. Achievements need no tables
(posters derive client-side); sync needs none yet (cursors are client-side).

## RLS rules

- RLS enabled on every user-owned table, with a policy file per feature.
- One `FOR ALL` owner policy per table covers SELECT, INSERT, UPDATE and
  DELETE; `WITH CHECK (user_id = auth.uid())` stops `user_id` reassignment.
  Child tables without `user_id` join through the parent in both clauses.
- No public reference data exists yet; if it arrives, it gets separate
  tables with read-only policies, never mixed into user data.
- Re-run `supabase/tests/rls/` after any policy change.

## RPC rules

- RPCs stay out of table files. Naming is `<verb>_<object>`
  (`complete_plan_day`, `resolve_day_slots`); `security definer` always sets
  a fixed `search_path`, and row access still flows through the caller's RLS.
- Never use a bare reserved word (`time`, `user`, etc.) as a `RETURNS TABLE`
  parameter or alias — quote it (`"time"`) even when the same word is legal
  as a table column. The baseline migration applies cleanly only if the
  whole tree parses, and this fails it.

## Edge Function rules

- No Edge Function for plain CRUD — PostgREST+RLS covers it. Validate input
  first, require JWT, answer errors as `{ error }` JSON with status.

## Declarative schema is the source of truth

- Make schema changes by editing `supabase/schemas/`, never through Studio,
  the SQL editor, or `psql`, and never in a sibling tree: the diff reads
  ONLY that one path (subfolders included) against migration history, not
  the live database. Files outside it — a `policies/`, `rpcs/`, or
  `triggers/` tree next to `schemas/` — are invisible, and the generated
  migration will drop everything they declare. Direct database edits are
  silently dropped the same way.
- Generate, review, apply:
  `supabase db schema declarative sync -f <change_name> --no-apply`, review
  `supabase/migrations/<timestamp>_<change_name>.sql`, then
  `supabase migration up`. Deploy with `supabase db push --remote`.
- Never use `supabase db diff` here (ignores the trees), never
  `--use-migra`, never disable `pg-delta`. Append new columns and enum
  values last. Review every generated migration; never reset a pushed one.
- DML (`insert`/`update`/`delete`, including `storage.buckets` rows) is an
  error inside a schema file — keep it in versioned migrations or seeds.
- RLS policies on `storage.objects` and the trigger on `auth.users` ARE
  tracked: the trigger counts only because `handle_new_user` lives in
  `public`, so never move it. Nothing else of ours may live in `auth` or
  `storage`. Untracked kinds (casts, operators, text search configs,
  parameter ACLs) go through versioned migrations only.
- A new table needs its file, its RLS enable + policy, and its `updated_at`
  trigger binding in `triggers/common/updated_at.sql` when it has the column.

## Backend conventions (do not break these)

- `snake_case`, `timestamptz`, `uuid` PKs, `user_id` ownership on every table.
- Frontend short string ids travel verbatim in `client_id` (unique per
  user); the backend never parses them. Server keys are always `uuid`.
- `updated_at` is trigger-maintained; sync reads it as a cursor.
- Soft delete via `deleted_at` where the frontend keeps deleted rows
  resolvable (foods, eating times). Derived figures are never stored.
- No `service_role` bypass in app code.
- The frontend (`mobile-app-builder/`) is an independent layer. Backend and
  frontend meet only through `contracts/DATA_CONTRACT.md`; crossing changes
  need a contract version bump, documented in `contracts/MODEL_MAP.md`.
