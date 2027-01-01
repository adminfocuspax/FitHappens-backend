-- Identity: RLS lives with the feature, not the table file. One FOR ALL
-- owner policy per table covers SELECT, INSERT, UPDATE and DELETE, and the
-- WITH CHECK clause pins user_id so a user can never adopt another id.
-- Depends on: schemas/identity/profiles.sql.

alter table public.profiles enable row level security;

create policy owner_all on public.profiles for all
  using (id = auth.uid()) with check (id = auth.uid());
