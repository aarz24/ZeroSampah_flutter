begin;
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


-- Public, aggregate-only weekly totals for a meaningful seven-week chart.
create or replace view public.v_community_weekly as
select p.community_id,date_trunc('week',d.verified_at at time zone 'Asia/Jakarta')::date as week_start,
  sum(i.weight_kg) as total_kg,
  sum(case when i.category_id in ('organik_sisa_makanan','organik_kebun') then i.weight_kg else 0 end) as organic_kg,
  sum(case when i.category_id in ('plastik_pet','plastik_keras','kertas_karton','logam_kaleng','kaca_botol','minyak_jelantah') then i.weight_kg else 0 end) as recyclable_kg
from public.deposits d join public.profiles p on p.id=d.user_id
join public.deposit_items i on i.deposit_id=d.id
where d.status='verified' and d.verified_at >= (date_trunc('week',now() at time zone 'Asia/Jakarta') at time zone 'Asia/Jakarta')-interval '6 weeks'
group by p.community_id,date_trunc('week',d.verified_at at time zone 'Asia/Jakarta')::date;
revoke all on public.v_community_weekly from public;
grant select on public.v_community_weekly to anon,authenticated;
commit;
