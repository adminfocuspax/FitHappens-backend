-- Exercises: RLS for library, groups, and attachments. Child rows
-- (group items) join through their parent so no user_id column can drift.
-- Depends on: schemas/exercises/exercise_library.sql, exercise_groups.sql.

alter table public.categories enable row level security;
alter table public.exercises enable row level security;
alter table public.exercise_attachments enable row level security;
alter table public.exercise_groups enable row level security;
alter table public.exercise_group_items enable row level security;

create policy owner_all on public.categories for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.exercises for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.exercise_attachments for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.exercise_groups for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy owner_all on public.exercise_group_items for all using (
  exists (select 1 from public.exercise_groups g where g.id = group_id and g.user_id = auth.uid())
) with check (
  exists (select 1 from public.exercise_groups g where g.id = group_id and g.user_id = auth.uid())
);
