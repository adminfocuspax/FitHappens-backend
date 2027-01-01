-- Nutrition: reusable meals built from the library, each item with its own
-- quantity. RLS: schemas/nutrition/nutrition_policies.sql (items join the
-- parent). Frontend: Database.mealGroups.

create table public.meal_groups (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  client_id text,
  name text not null,
  description text,
  photo_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index meal_groups_user_client on public.meal_groups (user_id, client_id)
  where client_id is not null;

comment on table public.meal_groups is 'Reusable meals; each keeps its own per-food quantities.';

create table public.meal_group_items (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.meal_groups (id) on delete cascade,
  food_id uuid not null references public.foods (id),
  quantity numeric not null check (quantity > 0),
  position int not null default 0
);

comment on table public.meal_group_items is 'Foods of a meal group; owned through the group.';
