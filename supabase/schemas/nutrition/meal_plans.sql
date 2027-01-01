-- Nutrition: the food plan. A day plans what to eat per meal; a meal left
-- out is not planned. Slot is a standard meal or an eating_times id.
-- RLS: schemas/nutrition/nutrition_policies.sql. Frontend: Database.mealPlans.

create table public.meal_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  slot text not null,
  food_id uuid not null references public.foods (id),
  quantity numeric not null check (quantity > 0),
  -- Weekday schedule that placed this row, if one did.
  schedule_id uuid,
  created_at timestamptz not null default now(),
  unique (user_id, date, slot, food_id)
);
create index meal_plans_user_date on public.meal_plans (user_id, date);

comment on table public.meal_plans is 'Planned food per day/slot; planned food never counts as eaten.';
