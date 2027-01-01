# Migration guide

Source of truth is `supabase/schemas/` and ONLY that path. The diff engine
reads that whole tree — subfolders included — but nothing beside it: a
sibling `policies/`, `rpcs/`, or `triggers/` tree is invisible to the diff,
and the generated migration will drop everything it declares (we hit
exactly this: a teardown migration dropping all policies, triggers, and
functions). Keep policies, RPCs, and triggers as per-feature files inside
`schemas/<feature>/`.
orders statements by dependency, and diffs against migration history, never
the live database.

## Normal change

1. Edit the feature files (append new columns last, new enum values last).
2. `supabase db schema declarative sync -f <change_name> --no-apply`
3. Review `supabase/migrations/<timestamp>_<change_name>.sql`, then
   `supabase migration up`. Deploy with `supabase db push --remote`.
4. Never reset a version already pushed to production.

## What goes where

- Schema structure → the feature trees. RLS policies on `storage.objects`
  and the trigger on `auth.users` are tracked and live there too.
- DML (seed rows, `storage.buckets` rows) → hand-written versioned
  migrations or seeds. A DML statement inside a schema file is an error.
- Anything created inside `auth`/`storage` beyond our tracked
  customizations, and untracked kinds (casts, operators, text search
  configs, parameter ACLs) → versioned migrations, with `depends_on` order
  before the generated migration that needs them.

## First verification (fresh project)

After `supabase link`, run `sync` with no edits: it must report no schema
changes, proving the tree matches the baseline migration. If it emits a
migration, the tree drifted — do not apply it blindly, port the difference
back into the feature files.

## Local scratch check (no Docker)

`supabase start` needs Docker. Without it, concatenate the schema trees in
dependency order against throwaway Postgres with stub `auth.users` and
`storage` schemas to catch syntax errors before pushing.
