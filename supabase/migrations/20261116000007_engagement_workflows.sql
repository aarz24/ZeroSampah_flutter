begin;
create or replace view public.v_event_counts as
select e.id as event_id,count(p.user_id) as participant_count
from public.events e left join public.event_participants p on p.event_id=e.id group by e.id;
revoke all on public.v_event_counts from public;
grant select on public.v_event_counts to anon,authenticated;

revoke insert on public.event_participants from authenticated;
create or replace function public.join_event(p_event_id uuid)
returns void language plpgsql security definer set search_path='' as $$
declare e public.events%rowtype; actor text:=app_private.actor_id();
begin
  if actor is null or not exists(select 1 from public.profiles where id=actor) then
    raise exception 'Masuk terlebih dahulu.' using errcode='42501';
  end if;
  select * into e from public.events where id=p_event_id for update;
  if not found then raise exception 'Kegiatan tidak ditemukan.'; end if;
  if exists(select 1 from public.event_participants where event_id=e.id and user_id=actor) then return; end if;
  if e.status='completed' or e.starts_at+interval '4 hours'<=now() then raise exception 'Kegiatan sudah selesai.'; end if;
  if (select count(*) from public.event_participants where event_id=e.id)>=e.max_participants then
    raise exception 'Kuota kegiatan penuh.';
  end if;
  insert into public.event_participants(event_id,user_id) values(e.id,actor);
end;
$$;
revoke all on function public.join_event(uuid) from public;
grant execute on function public.join_event(uuid) to authenticated;

-- Evidence and AI output submitted by a client are never sufficient to mint
-- points. An administrator with a signed app_role claim must review the report.
drop policy if exists reports_insert_self on public.reports;
create policy reports_insert_self on public.reports for insert to authenticated
  with check(user_id=(select app_private.actor_id()) and status='pending');
create or replace function public.review_report(p_report_id uuid,p_approved boolean)
returns void language plpgsql security definer set search_path='' as $$
declare r public.reports%rowtype; source_key text; reward integer;
begin
  if app_private.actor_app_role()<>'admin' then
    raise exception 'Hanya pengelola yang dapat memvalidasi laporan.' using errcode='42501';
  end if;
  select * into r from public.reports where id=p_report_id for update;
  if not found then raise exception 'Laporan tidak ditemukan.'; end if;
  if r.status<>'pending' then return; end if;
  update public.reports set status=case when p_approved then 'validated' else 'rejected' end where id=r.id;
  if p_approved then
    perform 1 from public.profiles where id=r.user_id for update;
    source_key:=case when r.after_image_url is null then 'waste_report' else 'cleanup_verify' end;
    reward:=case when r.after_image_url is null then 10 else 30 end;
    insert into public.points_ledger(user_id,delta,source,reference_id,description)
      values(r.user_id,reward,source_key,r.id::text,'Laporan telah divalidasi pengelola')
      on conflict(user_id,source,reference_id) do nothing;
  end if;
end;
$$;
revoke all on function public.review_report(uuid,boolean) from public;
grant execute on function public.review_report(uuid,boolean) to authenticated;
-- Supabase supplies this publication; local PostgreSQL tests do not.
do $$
declare target text;
begin
  if exists(select 1 from pg_publication where pubname='supabase_realtime') then
    foreach target in array array['deposits','points_ledger'] loop
      if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename=target) then
        execute format('alter publication supabase_realtime add table public.%I',target);
      end if;
    end loop;
  end if;
end;
$$;
commit;
