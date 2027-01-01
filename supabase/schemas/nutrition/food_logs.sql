-- Nutrition: what was eaten or skipped, kept apart from the plan and never
-- worked out from it. Eaten foods are snapshots: name, serving and figures
-- copied at log time so later library edits never alter the record.
-- RLS: schemas/nutrition/nutrition_policies.sql (foods join the log).
-- Frontend: Database.mealLog.

create table public.meal_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  date date not null,
  slot text not null,
  status meal_status not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, date, slot)
);
create index meal_logs_user_date on public.meal_logs (user_id, date);

comment on table public.meal_logs is 'One row per-day-slot outcome: consumed or skipped; a missing row is still open.';

create table public.meal_log_foods (
  id uuid primary key default gen_random_uuid(),
  meal_log_id uuid not null references public.meal_logs (id) on delete cascade,
  -- The library food, for pictures and plan matching; never for figures.
  food_id uuid references public.foods (id),
  name text not null,
  serving_qty numeric not null check (serving_qty > 0),
  serving_name text not null,
  quantity numeric not null check (quantity > 0),
  calories numeric not null check (calories >= 0),
  protein numeric check (protein is null or protein >= 0),
  carbs numeric check (carbs is null or carbs >= 0),
  fat numeric check (fat is null or fat >= 0),
  fiber numeric check (fiber is null or fiber >= 0),
  position int not null default 0
);

comment on table public.meal_log_foods is 'Snapshot figures frozen at log time; owned through the meal log.';
