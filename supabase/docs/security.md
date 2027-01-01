# Security

- Auth: Supabase Auth (email + Apple/Google). First sign-in creates a
  `profiles` row via the trigger in `schemas/identity/profile_triggers.sql`.
- RLS: deny-by-default, enabled on every user table. One `FOR ALL` owner
  policy per table covers SELECT, INSERT, UPDATE and DELETE; the
  `WITH CHECK (user_id = auth.uid())` clause means a user can neither read
  another user's rows nor reassign `user_id` to someone else. Child tables
  without their own `user_id` join through the parent in both `USING` and
  `WITH CHECK`, so no ownership column can drift.
- No public reference data exists yet: everything is private user data. If
  shared catalogues arrive later, they get their own tables with read-only
  policies, separate from user rows.
- Storage: private `media` bucket, one `<user_id>/` folder per user enforced
  by `schemas/storage/media_policies.sql`. The server never deletes media;
  the client sweeps unreferenced files.
- Secrets: `service_role` is never used in app code. Edge Functions run with
  the caller's JWT (`verify_jwt = true`); `export-user-data` re-checks the
  user before exporting.
- Probes: `supabase/tests/rls/` holds the two-user checks to re-run after
  any policy change.
