-- TASK-06: shared catalog and Clerk identities. Run as the migration owner.
begin;

create schema if not exists app_private;
revoke all on schema app_private from public;
grant usage on schema app_private to anon, authenticated;

create or replace function app_private.actor_id()
returns text language sql stable set search_path = ''
as $$ select nullif(auth.jwt()->>'sub', '') $$;

create or replace function app_private.actor_app_role()
returns text language sql stable set search_path = ''
as $$
  select case when auth.jwt()->>'app_role' in ('operator', 'admin')
    then auth.jwt()->>'app_role' else 'warga' end
$$;
revoke all on function app_private.actor_id() from public;
revoke all on function app_private.actor_app_role() from public;
grant execute on function app_private.actor_id() to anon, authenticated;
grant execute on function app_private.actor_app_role() to authenticated;

create table if not exists public.communities (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(btrim(name)) between 1 and 200),
  type text not null check (type in ('rt_rw', 'kelurahan', 'kampus', 'sekolah')),
  kecamatan text not null default 'Purwokerto',
  population_estimate integer not null default 100 check (population_estimate > 0),
  is_demo boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.profiles (
  id text primary key check (length(id) between 1 and 200),
  full_name text not null check (length(btrim(full_name)) between 1 and 200),
  email text,
  avatar_url text,
  role text not null default 'warga' check (role in ('warga', 'operator', 'admin')),
  community_id uuid references public.communities(id),
  is_demo boolean not null default false,
  created_at timestamptz not null default now()
);

-- Keeps the existing client upsert usable, but never accepts its role as proof.
-- app_role must be a signed custom Clerk session claim from public metadata.
create or replace function app_private.protect_profile()
returns trigger language plpgsql set search_path = '' as $$
begin
  if current_user in ('anon', 'authenticated') then
    if new.id is distinct from app_private.actor_id() then
      raise exception 'Profil tidak sesuai sesi.' using errcode = '42501';
    end if;
    new.role := app_private.actor_app_role();
    new.is_demo := false;
    if tg_op = 'UPDATE' then
      new.created_at := old.created_at;
    else
      new.created_at := now();
    end if;
  end if;
  return new;
end;
$$;
revoke all on function app_private.protect_profile() from public;
drop trigger if exists protect_profile on public.profiles;
create trigger protect_profile before insert or update on public.profiles
for each row execute function app_private.protect_profile();

create table if not exists public.emission_factors (
  category_id text primary key check (category_id in (
    'organik_sisa_makanan', 'organik_kebun', 'plastik_pet', 'plastik_keras',
    'kertas_karton', 'logam_kaleng', 'kaca_botol', 'minyak_jelantah',
    'b3_elektronik', 'residu_sachet')),
  label text not null,
  kg_co2e_per_kg numeric(14,10) not null check (
    kg_co2e_per_kg between 0 and 1000 and kg_co2e_per_kg <> 'NaN'::numeric),
  source text,
  methodology_note text not null,
  is_estimate boolean not null default true,
  updated_at timestamptz not null default now()
);

create table if not exists public.drop_points (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  type text not null check (type in ('bank_sampah', 'ksm', 'tpst', 'pdu')),
  address text not null,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  opening_hours text not null default '08:00 - 16:00',
  accepted_categories text[] not null check (cardinality(accepted_categories) > 0),
  phone text,
  operator_ids text[] not null default '{}',
  is_active boolean not null default true,
  is_demo boolean not null default false,
  source_note text
);
create index if not exists drop_points_location_idx
on public.drop_points(latitude, longitude);
create index if not exists profiles_community_idx on public.profiles(community_id);

create table if not exists public.price_list (
  id uuid primary key default gen_random_uuid(),
  drop_point_id uuid not null references public.drop_points(id) on delete cascade,
  category_id text not null references public.emission_factors(category_id),
  rp_per_kg integer not null check (rp_per_kg between 0 and 10000000),
  points_per_kg integer not null check (points_per_kg between 0 and 100000),
  updated_at timestamptz not null default now(),
  unique(drop_point_id, category_id)
);

create or replace function app_private.is_operator_for(p_drop_point_id uuid)
returns boolean language sql stable set search_path = '' as $$
  select app_private.actor_app_role() in ('operator', 'admin') and exists (
    select 1 from public.drop_points d where d.id = p_drop_point_id
      and d.is_active and app_private.actor_id() = any(d.operator_ids)
  )
$$;
revoke all on function app_private.is_operator_for(uuid) from public;
grant execute on function app_private.is_operator_for(uuid) to authenticated;

alter table public.communities enable row level security;
alter table public.profiles enable row level security;
alter table public.drop_points enable row level security;
alter table public.price_list enable row level security;
alter table public.emission_factors enable row level security;

revoke all on public.communities, public.profiles, public.drop_points,
  public.price_list, public.emission_factors from anon, authenticated;
grant select on public.communities, public.drop_points, public.price_list,
  public.emission_factors to anon, authenticated;
grant select, insert, update on public.profiles to authenticated;
grant update(rp_per_kg, updated_at) on public.price_list to authenticated;

drop policy if exists communities_read on public.communities;
create policy communities_read on public.communities for select to anon, authenticated using (true);
drop policy if exists drop_points_read on public.drop_points;
create policy drop_points_read on public.drop_points for select to anon, authenticated using (true);
drop policy if exists prices_read on public.price_list;
create policy prices_read on public.price_list for select to anon, authenticated using (true);
drop policy if exists emission_factors_read on public.emission_factors;
create policy emission_factors_read on public.emission_factors for select to anon, authenticated using (true);
drop policy if exists profiles_read_self on public.profiles;
create policy profiles_read_self on public.profiles for select to authenticated
  using (id = (select app_private.actor_id()));
drop policy if exists profiles_insert_self on public.profiles;
create policy profiles_insert_self on public.profiles for insert to authenticated
  with check (id = (select app_private.actor_id()));
drop policy if exists profiles_update_self on public.profiles;
create policy profiles_update_self on public.profiles for update to authenticated
  using (id = (select app_private.actor_id()))
  with check (id = (select app_private.actor_id()));
drop policy if exists prices_update_operator on public.price_list;
create policy prices_update_operator on public.price_list for update to authenticated
  using (app_private.is_operator_for(drop_point_id))
  with check (app_private.is_operator_for(drop_point_id));

commit;
