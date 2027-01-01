-- Nutrition: the person's own eating times beside breakfast/lunch/snack/
-- dinner. Archived times stay resolvable so past days still show them.
-- RLS: schemas/nutrition/nutrition_policies.sql.
-- Frontend: Database.mealTimes.

create table public.eating_times (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  name text not null,
  -- "HH:mm"; sets where the eating time sits among the meals of the day.
  time text not null check (time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'),
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index eating_times_user_client on public.eating_times (user_id, client_id)
  where client_id is not null;

comment on table public.eating_times is 'Custom eating times; archived rows stay resolvable for past days.';
