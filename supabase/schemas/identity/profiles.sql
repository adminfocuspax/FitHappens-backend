-- Identity: user profiles. One row per auth user, created by the sign-up
-- trigger in schemas/identity/profile_triggers.sql; onboarding in
-- expo/app/setup.tsx PATCHes the real values. RLS lives in
-- schemas/identity/profile_policies.sql. Frontend: Database.profile.

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null,
  goal goal_kind,
  gender gender_kind,
  start_weight_kg numeric not null check (start_weight_kg > 0),
  target_weight_kg numeric not null check (target_weight_kg > 0),
  calorie_target numeric check (calorie_target > 0),
  protein_target numeric check (protein_target > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.profiles is 'One row per auth user; patched by onboarding after sign-up.';
