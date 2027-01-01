# Edge Functions

Organized by business responsibility under `supabase/functions/`; shared
helpers in `supabase/functions/_shared/`. Each function folder holds
`index.ts` plus a README. No function exists for plain CRUD — PostgREST+RLS
covers that.

| Function | Folder | Purpose |
|---|---|---|
| `quote-proxy` | `functions/quote-proxy/` | Daily quote with built-in fallback |
| `export-user-data` | `functions/export-user-data/` | Full user JSON export (Backup) |

Planned, not built: `account/delete-account` (hard-erases one user's data;
destructive, needs its own review) and `synchronization/sync-user-data`
(only if sync outgrows PostgREST upserts). Conventions: input validation at
the top, JWT required, errors as `{ error }` JSON with matching status.
