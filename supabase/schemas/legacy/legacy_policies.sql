-- Legacy: RLS for import-only tables. Same owner rule; nothing here is
-- ever written by app code after the first import.
-- Depends on: schemas/legacy/legacy.sql.

alter table public.routines_legacy enable row level security;
alter table public.legacy_food_entries enable row level security;

create policy owner_all on public.routines_legacy for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.legacy_food_entries for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
