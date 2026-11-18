begin;
-- Pseudonyms avoid publishing Clerk IDs, emails, avatars, or real full names.
create or replace view public.v_individual_leaderboard as
select case when p.is_demo then p.full_name else 'Warga '||substr(md5(p.id),1,8) end as display_name,
  p.is_demo,coalesce(sum(l.delta),0) as points_balance
from public.profiles p left join public.points_ledger l on l.user_id=p.id group by p.id,p.full_name,p.is_demo;
revoke all on public.v_individual_leaderboard from public;
grant select on public.v_individual_leaderboard to authenticated;

-- Only the authenticated AI Edge Function can record a successful scan. A
-- client must not invent categories to earn challenge rewards.
create table if not exists public.scan_records (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.profiles(id) on delete cascade,
  category_ids text[] not null check(cardinality(category_ids) between 1 and 10
    and category_ids <@ array['organik_sisa_makanan','organik_kebun','plastik_pet','plastik_keras',
      'kertas_karton','logam_kaleng','kaca_botol','minyak_jelantah','b3_elektronik','residu_sachet']::text[]),
  created_at timestamptz not null default now()
);
create index if not exists scan_records_user_week on public.scan_records(user_id,created_at desc);
alter table public.scan_records enable row level security;
revoke all on public.scan_records from public,anon,authenticated;
grant select on public.scan_records to authenticated;
grant insert on public.scan_records to service_role;
drop policy if exists scans_read_self on public.scan_records;
create policy scans_read_self on public.scan_records for select to authenticated
  using(user_id=(select app_private.actor_id()));
drop policy if exists scans_server_insert on public.scan_records;
create policy scans_server_insert on public.scan_records for insert to service_role with check(true);

create or replace function public.claim_weekly_challenge(p_challenge_id text)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare
  actor text:=app_private.actor_id();
  starts timestamptz:=date_trunc('week',now() at time zone 'Asia/Jakarta') at time zone 'Asia/Jakarta';
  ref_id text;
  earned integer;
  progress numeric;
  entry public.points_ledger%rowtype;
begin
  if actor is null then raise exception 'Masuk terlebih dahulu'; end if;
  if p_challenge_id is null or p_challenge_id not in ('food','packaging','community') then
    raise exception 'Tantangan tidak tersedia';
  end if;
  -- Same lock as redemption serializes all balance mutations and repeated claims.
  perform 1 from public.profiles where id=actor for update;
  if not found then raise exception 'Profil belum tersedia'; end if;
  ref_id:=p_challenge_id||':'||to_char(starts at time zone 'Asia/Jakarta','YYYY-MM-DD');
  select * into entry from public.points_ledger
    where user_id=actor and source='weekly_challenge' and reference_id=ref_id;
  if found then return to_jsonb(entry); end if;
  if p_challenge_id='food' then
    select coalesce(sum(i.weight_kg),0) into progress
      from public.deposits d join public.deposit_items i on i.deposit_id=d.id
      where d.user_id=actor and d.status='verified' and d.verified_at>=starts
        and d.verified_at<starts+interval '7 days' and i.category_id='organik_sisa_makanan';
    if progress<2 then raise exception 'Target sisa makanan belum tercapai'; end if;
    earned:=50;
  elsif p_challenge_id='packaging' then
    select count(distinct category) into progress from public.scan_records s
      cross join lateral unnest(s.category_ids) as category
      where s.user_id=actor and s.created_at>=starts and s.created_at<starts+interval '7 days'
        and category in ('plastik_pet','plastik_keras','kertas_karton','logam_kaleng','kaca_botol');
    if progress<3 then raise exception 'Target bahan daur ulang belum tercapai'; end if;
    earned:=40;
  else
    if not exists(select 1 from public.deposits where user_id=actor and status='verified'
      and verified_at>=starts and verified_at<starts+interval '7 days') then
      raise exception 'Belum ada setoran terverifikasi minggu ini';
    end if;
    earned:=30;
  end if;
  insert into public.points_ledger(user_id,delta,source,reference_id,description)
    values(actor,earned,'weekly_challenge',ref_id,'Bonus tantangan mingguan: '||p_challenge_id)
    returning * into entry;
  return to_jsonb(entry);
end $$;
revoke all on function public.claim_weekly_challenge(text) from public,anon;
grant execute on function public.claim_weekly_challenge(text) to authenticated;

-- Aggregates cover all activity, independently of client history pagination.
create or replace function public.weekly_challenge_progress()
returns jsonb language sql stable security definer set search_path=public,pg_temp as $$
  with scope as (
    select app_private.actor_id() as actor,
      date_trunc('week',now() at time zone 'Asia/Jakarta') at time zone 'Asia/Jakarta' as starts
  ), tickets as (
    select d.* from public.deposits d,scope s where d.user_id=s.actor and d.status='verified'
      and d.verified_at>=s.starts and d.verified_at<s.starts+interval '7 days'
  )
  select jsonb_build_object(
    'food',coalesce((select sum(i.weight_kg) from tickets d join public.deposit_items i on i.deposit_id=d.id
      where i.category_id='organik_sisa_makanan'),0),
    'community',(select count(*) from tickets),
    'packaging',(select count(distinct category) from public.scan_records r
      cross join lateral unnest(r.category_ids) as category,scope s
      where r.user_id=s.actor and r.created_at>=s.starts and r.created_at<s.starts+interval '7 days'
        and category in ('plastik_pet','plastik_keras','kertas_karton','logam_kaleng','kaca_botol')),
    'claimed',coalesce((select jsonb_agg(split_part(l.reference_id,':',1)) from public.points_ledger l,scope s
      where l.user_id=s.actor and l.source='weekly_challenge'
        and split_part(l.reference_id,':',2)=to_char(s.starts at time zone 'Asia/Jakarta','YYYY-MM-DD')),'[]'::jsonb)
  );
$$;
revoke all on function public.weekly_challenge_progress() from public,anon;
grant execute on function public.weekly_challenge_progress() to authenticated;
commit;
