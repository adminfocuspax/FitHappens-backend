# Architecture

The backend is a Supabase Postgres database plus a few Edge Functions. The
frontend (`mobile-app-builder/`) is an independent layer: offline-first, its
AsyncStorage document stays the source of truth on the phone, and the backend
is the sync target. The two meet only through
`contracts/DATA_CONTRACT.md`.

```text
phone (AsyncStorage doc, pure-logic modules, derived figures)
  │  sync.ts: push upserts on client_id, pull on updated_at cursors
  ▼
PostgREST + RLS (owner-only) ── RPCs (completion logging, slot resolution)
Storage (private media bucket, <user_id>/ paths)
Edge Functions (quote-proxy, export-user-data)
```

Deliberate non-goals: no server-side aggregates (figures derive on render in
both layers), no Edge Functions for plain CRUD, no business logic hidden in
triggers (only `updated_at` stamps and sign-up profile creation).
