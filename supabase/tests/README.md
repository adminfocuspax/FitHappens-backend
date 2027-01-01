# Tests

- `database/` — SQL checks run against a scratch database (local `supabase
  start` or the scratch-Postgres recipe in `docs/migration-guide.md`).
- `rls/` — per-feature RLS probes: insert/select as two users, expect the
  cross-user reads to return nothing.
- `functions/` — Deno tests for Edge Functions (`deno test`).

No test here hits production. RLS tests use throwaway users and are safe to
re-run; delete the users afterwards.
