-- Habits: RLS for commitments and their logs.
-- Depends on: schemas/habits/commitments.sql.

alter table public.commitments enable row level security;
alter table public.commitment_logs enable row level security;

create policy owner_all on public.commitments for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.commitment_logs for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
