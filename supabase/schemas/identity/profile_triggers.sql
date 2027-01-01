-- Identity: sign-up trigger. Creates the profiles row for every new auth
-- user. Tracked by the diff only because handle_new_user lives in public:
-- never move it into the auth schema, or this trigger silently drops out of
-- generated migrations. Depends on: schemas/identity/profiles.sql.

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, name, start_weight_kg, target_weight_kg)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'name', 'New user'), 70, 65)
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();
