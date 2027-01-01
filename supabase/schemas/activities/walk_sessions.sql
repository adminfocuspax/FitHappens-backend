-- Activities: walk/run sessions. One table covers both kinds: intervals
-- holds per-interval rows when logged interval by interval, and the totals
-- are their sums. Split into run_sessions only when runs grow fields walks
-- never need. RLS: schemas/activities/activity_policies.sql.
-- Frontend: Database.walks.

create table public.walk_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  -- Walk/run plan items log here with client_id 'plan:<item id>'.
  client_id text,
  date date not null,
  intervals jsonb,
  walk_min numeric not null default 0,
  run_min numeric not null default 0,
  distance_km numeric check (distance_km is null or distance_km > 0),
  steps int check (steps is null or steps > 0),
  pace_min_per_km numeric check (pace_min_per_km is null or pace_min_per_km > 0),
  calories numeric check (calories is null or calories >= 0),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index walk_sessions_user_client on public.walk_sessions (user_id, client_id)
  where client_id is not null;
create index walk_sessions_user_date on public.walk_sessions (user_id, date);

comment on table public.walk_sessions is 'Logged walks and runs; plan items arrive with client_id plan:<item id>.';
