-- Activities: RLS for walk/run sessions and day records.
-- Depends on: schemas/activities/walk_sessions.sql, day_records.sql.

alter table public.walk_sessions enable row level security;
alter table public.day_records enable row level security;

create policy owner_all on public.walk_sessions for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.day_records for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
