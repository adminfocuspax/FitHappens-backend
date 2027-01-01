# FitHappens-backend

Greenfield Supabase backend for FitHappensAI. The Supabase project is fresh:
no legacy database, schema, auth, or backend code is preserved. This repo is the
single source of truth for the backend, managed declaratively through
Supabase migrations.

The frontend (`mobile-app-builder/`, React Native / Expo, offline-first,
single JSON document in AsyncStorage) already exists and keeps working unchanged.
The backend never dictates frontend structure. The two layers meet only through
the documented contract in [contracts/DATA_CONTRACT.md](contracts/DATA_CONTRACT.md).

## Layout

```text
supabase/
  config.toml            # local Supabase CLI config (pg-delta diff engine)
  schemas/<feature>/     # tables, policies, RPCs, triggers (source of truth)
  functions/             # Edge Functions: quote-proxy, export-user-data
  tests/                 # database/, rls/, functions/
  docs/                  # backend-internal docs (architecture, security, catalogs)
  migrations/            # versioned history; generated from schemas/, plus DML
  functions/
    _shared/cors.ts
    quote-proxy/         # daily quote with built-in fallback
    export-user-data/    # full user data export (JSON)
contracts/
  DATA_CONTRACT.md       # the only backend↔frontend integration surface
  MODEL_MAP.md           # frontend model → backend table map + required frontend changes
```

## Conventions

- `snake_case` tables/columns; `timestamptz` for all timestamps.
- Every row is owned: `user_id uuid NOT NULL REFERENCES auth.users(id)`.
- Server primary keys are `uuid`; the frontend's short string ids travel in
  `client_id` (unique per user) for idempotent sync. The backend never parses them.
- `updated_at` is maintained by trigger; sync reads `updated_at` cursors.
- Soft delete via `deleted_at` where the frontend keeps records resolvable
  after delete (foods → `archivedAt`, eating times → `archivedAt`).
- RLS is deny-by-default: owner-only policies on every table and the
  `media` storage bucket. No `service_role` bypass in app code.
- Derived figures (totals, streaks, charts) are **not** stored. The frontend
  derives them on render today; the backend preserves that rule.

## Quickstart

```bash
supabase link --project-ref <project-ref>
supabase db push --remote   # applies supabase/migrations
supabase functions deploy quote-proxy export-user-data
```

## Changing the schema (declarative workflow)

`supabase/schemas/` is the source of truth. Never edit the database through
Studio, the SQL editor, or `psql`: the diff reads the schema files against
migration history, not the live database, so direct changes are silently
dropped. `supabase db diff` is not used here either; it ignores the schema
files.

```bash
# 1. Edit the feature files (append new columns last)
# 2. Generate, review, apply:
supabase db schema declarative sync -f <change_name> --no-apply
# 3. Review supabase/migrations/<timestamp>_<change_name>.sql, then:
supabase migration up
```

DML (including `storage.buckets` rows) never belongs in a schema file; keep it
in versioned migrations or seeds. Details and edge cases live in [AGENTS.md](AGENTS.md).

Local: `supabase start`, then `supabase db reset` to replay migrations + seed.
