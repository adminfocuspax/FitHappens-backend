-- RLS probe: identity. Run as two authenticated users (set app.user to
-- each jwt via `set request.jwt.claim.sub`, or run through PostgREST with
-- two tokens). Expectations:
--   1. Each user selects exactly their own profiles row.
--   2. Updating profiles.id to the other user's id fails (WITH CHECK).
--   3. Inserting a row with another user's id fails.

-- 1: own row only
select count(*) = 1 as ok_own_profile from public.profiles;
