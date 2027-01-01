-- Nutrition: the personal food library. Deleted foods are archived
-- (deleted_at), never removed: later records still resolve them, while
-- library listings exclude them. RLS: schemas/nutrition/nutrition_policies.sql.
-- Frontend: Database.foods.

create table public.foods (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  name text not null,
  serving_qty numeric not null check (serving_qty > 0),
  serving_name text not null,
  calories numeric not null check (calories >= 0),
  category text,
  protein numeric check (protein is null or protein >= 0),
  carbs numeric check (carbs is null or carbs >= 0),
  fat numeric check (fat is null or fat >= 0),
  fiber numeric check (fiber is null or fiber >= 0),
  notes text,
  -- Storage path of the food photo.
  photo_path text,
  -- Set once a nutrition database offers this food; hand-typed foods have none.
  source_id text,
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index foods_user_client on public.foods (user_id, client_id)
  where client_id is not null;
create index foods_user_name on public.foods (user_id, name);

comment on table public.foods is 'Personal food library, archived rows included for record resolution.';
