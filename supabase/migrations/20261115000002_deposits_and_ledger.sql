begin;

create table if not exists public.deposits (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.profiles(id),
  drop_point_id uuid not null references public.drop_points(id),
  qr_token text not null unique default (gen_random_uuid()::text || gen_random_uuid()::text),
  client_request_id text,
  status text not null default 'pending' check (status in ('pending','verified','expired','cancelled')),
  estimated_items jsonb not null default '[]',
  total_weight_kg numeric(10,2) not null default 0 check (total_weight_kg between 0 and 10000),
  total_rp integer not null default 0 check (total_rp >= 0),
  total_points integer not null default 0 check (total_points >= 0),
  total_co2e_kg numeric(14,3) not null default 0 check (total_co2e_kg between 0 and 10000000),
  scale_photo_url text,
  verified_by text references public.profiles(id),
  verified_at timestamptz,
  expires_at timestamptz not null default (now() + interval '24 hours'),
  created_at timestamptz not null default now(),
  unique(user_id, client_request_id)
);
create index if not exists deposits_user_idx on public.deposits(user_id, created_at desc);
create index if not exists deposits_drop_idx on public.deposits(drop_point_id, verified_at desc);

create table if not exists public.deposit_items (
  id uuid primary key default gen_random_uuid(),
  deposit_id uuid not null references public.deposits(id) on delete cascade,
  category_id text not null references public.emission_factors(category_id),
  weight_kg numeric(10,2) not null check (weight_kg > 0 and weight_kg <= 1000),
  rp_earned integer not null check (rp_earned >= 0),
  points_earned integer not null check (points_earned >= 0),
  co2e_saved_kg numeric(14,3) not null check (co2e_saved_kg between 0 and 1000000),
  unique(deposit_id, category_id)
);

create table if not exists public.points_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.profiles(id),
  delta integer not null,
  source text not null check (source in ('deposit','cleanup_verify','waste_report','reward_redeem','weekly_challenge','welcome_bonus')),
  reference_id text not null,
  description text not null,
  created_at timestamptz not null default now(),
  unique(user_id, source, reference_id)
);
create index if not exists points_ledger_user_idx on public.points_ledger(user_id,created_at desc);

create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.profiles(id),
  location text not null,
  latitude double precision check (latitude between -90 and 90),
  longitude double precision check (longitude between -180 and 180),
  waste_type text not null,
  amount text not null,
  image_url text,
  after_image_url text,
  verification_result jsonb,
  status text not null default 'pending' check (status in ('pending','validated','rejected')),
  client_request_id text,
  created_at timestamptz not null default now(),
  unique(user_id,client_request_id)
);

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null,
  location text not null,
  latitude double precision,
  longitude double precision,
  starts_at timestamptz not null,
  status text not null default 'upcoming' check (status in ('upcoming','ongoing','completed')),
  max_participants integer not null default 50 check (max_participants > 0),
  is_demo boolean not null default false,
  created_at timestamptz not null default now()
);
create table if not exists public.event_participants (
  event_id uuid not null references public.events(id) on delete cascade,
  user_id text not null references public.profiles(id),
  joined_at timestamptz not null default now(),
  primary key(event_id,user_id)
);

create table if not exists public.reward_catalog (
  id text primary key,
  title text not null,
  points_cost integer not null check (points_cost > 0),
  is_active boolean not null default true,
  is_simulation boolean not null default true
);
create table if not exists public.reward_redemptions (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.profiles(id),
  reward_id text not null references public.reward_catalog(id),
  reward_title text not null,
  points_cost integer not null check (points_cost > 0),
  idempotency_key text not null,
  voucher_code text not null unique,
  status text not null default 'completed',
  created_at timestamptz not null default now(),
  unique(user_id,idempotency_key)
);

create or replace function app_private.deposit_json(p_id uuid)
returns jsonb language sql stable security definer set search_path = '' as $$
  select to_jsonb(d) || jsonb_build_object(
    'user_name', p.full_name, 'drop_point_name', dp.name,
    'items', coalesce((select jsonb_agg(to_jsonb(i)) from public.deposit_items i where i.deposit_id=d.id),'[]'::jsonb))
  from public.deposits d join public.profiles p on p.id=d.user_id
  join public.drop_points dp on dp.id=d.drop_point_id where d.id=p_id
$$;
revoke all on function app_private.deposit_json(uuid) from public;

create or replace function public.create_deposit(
  p_drop_point_id uuid, p_estimated_items jsonb, p_client_request_id text default null
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  actor text := app_private.actor_id();
  point public.drop_points%rowtype;
  deposit_id uuid;
  item jsonb;
  category text;
  weight numeric;
  normalized jsonb := '[]'::jsonb;
  seen text[] := '{}';
begin
  if actor is null or not exists(select 1 from public.profiles where id=actor) then
    raise exception 'Masuk sebelum membuat tiket.' using errcode='42501';
  end if;
  -- A per-user lock serializes idempotent offline retries.
  perform 1 from public.profiles where id=actor for update;
  if p_client_request_id is not null then
    select id into deposit_id from public.deposits where user_id=actor and client_request_id=p_client_request_id;
  end if;
  select * into point from public.drop_points where id=p_drop_point_id and is_active;
  if not found then raise exception 'Drop-point tidak tersedia.'; end if;
  if jsonb_typeof(p_estimated_items) is distinct from 'array' then raise exception 'Daftar kategori tidak valid.'; end if;
  if jsonb_array_length(p_estimated_items) not between 1 and 10 then raise exception 'Pilih 1–10 kategori.'; end if;
  for item in select value from jsonb_array_elements(p_estimated_items) loop
    category := item->>'category_id';
    weight := round(coalesce(item->>'estimated_weight_kg',item->>'weight_kg')::numeric,2);
    if category is null or not(category=any(point.accepted_categories)) or category=any(seen) then
      raise exception 'Kategori tidak diterima atau duplikat.';
    end if;
    if weight is null or not(weight > 0 and weight <= 1000) then raise exception 'Berat harus 0,01–1000 kg.'; end if;
    if not exists(select 1 from public.price_list where drop_point_id=point.id and category_id=category) then
      raise exception 'Harga kategori belum tersedia.';
    end if;
    seen := array_append(seen,category);
    normalized := normalized || jsonb_build_array(jsonb_build_object('category_id',category,'estimated_weight_kg',weight));
  end loop;
  if deposit_id is not null then
    if not exists(select 1 from public.deposits where id=deposit_id
      and drop_point_id=p_drop_point_id and estimated_items=normalized) then
      raise exception 'Kunci permintaan sudah digunakan untuk tiket berbeda.';
    end if;
    return app_private.deposit_json(deposit_id);
  end if;
  insert into public.deposits(user_id,drop_point_id,estimated_items,client_request_id)
    values(actor,point.id,normalized,p_client_request_id) returning id into deposit_id;
  return app_private.deposit_json(deposit_id);
end;
$$;

create or replace function public.lookup_deposit_qr(p_qr_token text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare d public.deposits%rowtype;
begin
  select * into d from public.deposits where qr_token=p_qr_token;
  if not found then raise exception 'Tiket tidak ditemukan.'; end if;
  if d.user_id is distinct from app_private.actor_id() and not app_private.is_operator_for(d.drop_point_id) then
    raise exception 'Tidak berwenang membuka tiket ini.' using errcode='42501';
  end if;
  return app_private.deposit_json(d.id);
end;
$$;

create or replace function public.verify_deposit_qr(
  p_qr_token text, p_items jsonb, p_scale_photo_url text default null
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  d public.deposits%rowtype;
  item jsonb;
  category text;
  weight numeric;
  rate public.price_list%rowtype;
  factor numeric;
  seen text[] := '{}';
begin
  select * into d from public.deposits where qr_token=p_qr_token for update;
  if not found then raise exception 'Tiket tidak ditemukan.'; end if;
  if not app_private.is_operator_for(d.drop_point_id) then
    raise exception 'Hanya operator drop-point tujuan yang boleh memverifikasi.' using errcode='42501';
  end if;
  if d.status <> 'pending' then raise exception 'QR sudah digunakan atau dibatalkan.'; end if;
  if d.expires_at <= clock_timestamp() then raise exception 'QR sudah kedaluwarsa.'; end if;
  if jsonb_typeof(p_items) is distinct from 'array' then raise exception 'Daftar timbangan tidak valid.'; end if;
  if jsonb_array_length(p_items) not between 1 and 10 then raise exception 'Isi 1–10 kategori.'; end if;
  perform 1 from public.profiles where id=d.user_id for update;
  for item in select value from jsonb_array_elements(p_items) loop
    category := item->>'category_id';
    weight := round((item->>'weight_kg')::numeric,2);
    if category is null or category=any(seen) or not exists(
      select 1 from public.drop_points where id=d.drop_point_id and category=any(accepted_categories)
    ) then raise exception 'Kategori tidak diterima atau duplikat.'; end if;
    if weight is null or not(weight > 0 and weight <= 1000) then raise exception 'Berat harus 0,01–1000 kg.'; end if;
    select * into rate from public.price_list where drop_point_id=d.drop_point_id and category_id=category for share;
    if not found then raise exception 'Harga kategori belum tersedia.'; end if;
    select kg_co2e_per_kg into strict factor from public.emission_factors where category_id=category;
    insert into public.deposit_items(deposit_id,category_id,weight_kg,rp_earned,points_earned,co2e_saved_kg)
      values(d.id,category,weight,round(weight*rate.rp_per_kg)::int,round(weight*rate.points_per_kg)::int,round(weight*factor,3));
    seen := array_append(seen,category);
  end loop;
  update public.deposits set status='verified', verified_by=app_private.actor_id(), verified_at=clock_timestamp(),
    scale_photo_url=p_scale_photo_url,
    total_weight_kg=(select sum(weight_kg) from public.deposit_items where deposit_id=d.id),
    total_rp=(select sum(rp_earned) from public.deposit_items where deposit_id=d.id),
    total_points=(select sum(points_earned) from public.deposit_items where deposit_id=d.id),
    total_co2e_kg=(select sum(co2e_saved_kg) from public.deposit_items where deposit_id=d.id)
    where id=d.id returning * into d;
  insert into public.points_ledger(user_id,delta,source,reference_id,description)
    values(d.user_id,d.total_points,'deposit',d.id::text,'Setoran QR terverifikasi');
  return app_private.deposit_json(d.id);
end;
$$;

alter table public.deposits enable row level security;
alter table public.deposit_items enable row level security;
alter table public.points_ledger enable row level security;
alter table public.reports enable row level security;
alter table public.events enable row level security;
alter table public.event_participants enable row level security;
alter table public.reward_catalog enable row level security;
alter table public.reward_redemptions enable row level security;
revoke all on public.deposits,public.deposit_items,public.points_ledger,public.reports,
  public.events,public.event_participants,public.reward_catalog,public.reward_redemptions from anon,authenticated;
grant select on public.deposits,public.deposit_items,public.points_ledger,public.reports,public.reward_redemptions to authenticated;
grant select on public.events,public.reward_catalog to anon,authenticated;
grant select,insert,delete on public.event_participants to authenticated;
grant insert(user_id,location,latitude,longitude,waste_type,amount,image_url,after_image_url,verification_result,client_request_id)
  on public.reports to authenticated;

drop policy if exists deposits_read on public.deposits;
create policy deposits_read on public.deposits for select to authenticated using (
  user_id=(select app_private.actor_id()) or app_private.is_operator_for(drop_point_id));
drop policy if exists deposit_items_read on public.deposit_items;
create policy deposit_items_read on public.deposit_items for select to authenticated using (
  exists(select 1 from public.deposits d where d.id=deposit_id));
drop policy if exists ledger_read_self on public.points_ledger;
create policy ledger_read_self on public.points_ledger for select to authenticated using(user_id=(select app_private.actor_id()));
drop policy if exists reports_read on public.reports;
create policy reports_read on public.reports for select to authenticated using(user_id=(select app_private.actor_id()) or status='validated');
drop policy if exists reports_insert_self on public.reports;
create policy reports_insert_self on public.reports for insert to authenticated with check(user_id=(select app_private.actor_id()));
drop policy if exists events_read on public.events;
create policy events_read on public.events for select to anon,authenticated using(true);
drop policy if exists participants_self on public.event_participants;
create policy participants_self on public.event_participants for all to authenticated
  using(user_id=(select app_private.actor_id())) with check(user_id=(select app_private.actor_id()));
drop policy if exists rewards_read on public.reward_catalog;
create policy rewards_read on public.reward_catalog for select to anon,authenticated using(is_active);
drop policy if exists redemptions_read_self on public.reward_redemptions;
create policy redemptions_read_self on public.reward_redemptions for select to authenticated using(user_id=(select app_private.actor_id()));

create or replace view public.v_user_impact with (security_invoker=true) as
select p.id as user_id,
  coalesce(d.total_weight_kg,0) as total_weight_kg,
  coalesce(d.total_co2e_kg,0) as total_co2e_kg,
  coalesce(d.total_rp,0) as total_rp,
  coalesce(d.deposits_count,0) as deposits_count,
  coalesce(l.points_balance,0) as points_balance,
  coalesce(i.organik_weight_kg,0) as organik_weight_kg,
  coalesce((select sum(x.weight_kg) from public.deposit_items x join public.deposits t on t.id=x.deposit_id
    where t.user_id=p.id and t.status='verified' and x.category_id in
    ('plastik_pet','plastik_keras','kertas_karton','logam_kaleng','kaca_botol','minyak_jelantah')),0) as recyclable_weight_kg,
  (select count(*) from public.reports r where r.user_id=p.id) as reports_count,
  (select count(*) from public.reports r where r.user_id=p.id and r.status='validated' and r.after_image_url is not null) as verified_cleanups_count
from public.profiles p
left join (select user_id,sum(total_weight_kg) total_weight_kg,sum(total_co2e_kg) total_co2e_kg,
  sum(total_rp) total_rp,count(*) deposits_count from public.deposits where status='verified' group by user_id) d on d.user_id=p.id
left join (select user_id,sum(delta) points_balance from public.points_ledger group by user_id) l on l.user_id=p.id
left join (select d.user_id,sum(i.weight_kg) organik_weight_kg from public.deposit_items i join public.deposits d on d.id=i.deposit_id
  where d.status='verified' and i.category_id in ('organik_sisa_makanan','organik_kebun') group by d.user_id) i on i.user_id=p.id;
grant select on public.v_user_impact to authenticated;


-- Only aggregated community data is published; individual identities stay private.
create or replace view public.v_community_leaderboard as
select c.id as community_id,c.name,c.population_estimate,c.is_demo,
  coalesce(sum(d.total_weight_kg),0) as total_weight_kg,
  coalesce(sum(d.total_co2e_kg),0) as total_co2e_kg,
  coalesce(sum(d.total_rp),0) as total_rp,
  count(distinct d.user_id) as active_depositors,
  coalesce(sum(d.total_weight_kg),0)*100/c.population_estimate as kg_per_100,
  coalesce(sum((select coalesce(sum(i.weight_kg),0) from public.deposit_items i where i.deposit_id=d.id
    and i.category_id in ('organik_sisa_makanan','organik_kebun'))),0) as organik_weight_kg
from public.communities c left join public.profiles p on p.community_id=c.id
left join public.deposits d on d.user_id=p.id and d.status='verified'
group by c.id,c.name,c.population_estimate,c.is_demo;
revoke all on public.v_community_leaderboard from public;
grant select on public.v_community_leaderboard to anon,authenticated;

revoke all on function public.create_deposit(uuid,jsonb,text) from public;
revoke all on function public.lookup_deposit_qr(text) from public;
revoke all on function public.verify_deposit_qr(text,jsonb,text) from public;
grant execute on function public.create_deposit(uuid,jsonb,text) to authenticated;
grant execute on function public.lookup_deposit_qr(text) to authenticated;
grant execute on function public.verify_deposit_qr(text,jsonb,text) to authenticated;
commit;
