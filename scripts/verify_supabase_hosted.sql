-- Run as the migration owner against hosted Supabase. All fixtures and
-- transactions are rolled back. This checks database roles, not Clerk JWTs.
begin;
set local statement_timeout = '20s';
set local lock_timeout = '5s';

insert into public.profiles(id, full_name, role) values
  ('user_cloud_smoke_warga', 'Cloud smoke warga', 'warga'),
  ('user_cloud_smoke_operator', 'Cloud smoke operator', 'operator');
update public.drop_points set operator_ids = array_append(operator_ids, 'user_cloud_smoke_operator')
where id = '20000000-0000-4000-8000-000000000005';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"user_cloud_smoke_warga","role":"authenticated","app_role":"warga"}', true);
do $$
declare first_ticket jsonb; retry_ticket jsonb;
begin
  first_ticket := public.create_deposit_for_user(
    'user_cloud_smoke_warga', '20000000-0000-4000-8000-000000000005',
    '[{"category_id":"plastik_pet","estimated_weight_kg":2.4}]', 'cloud-smoke-ticket');
  retry_ticket := public.create_deposit_for_user(
    'user_cloud_smoke_warga', '20000000-0000-4000-8000-000000000005',
    '[{"category_id":"plastik_pet","estimated_weight_kg":2.4}]', 'cloud-smoke-ticket');
  if first_ticket->>'id' is distinct from retry_ticket->>'id' then
    raise exception 'Ticket retry created a duplicate';
  end if;
  perform set_config('smoke.qr', first_ticket->>'qr_token', true);
  if (select count(*) from public.profiles) <> 1 then
    raise exception 'Profile isolation failed';
  end if;
  if exists(select 1 from public.points_ledger where user_id <> 'user_cloud_smoke_warga') then
    raise exception 'Ledger isolation failed';
  end if;
end;
$$;

select set_config('request.jwt.claims', '{"sub":"user_cloud_smoke_operator","role":"authenticated","app_role":"operator"}', true);
do $$
declare ticket jsonb;
begin
  ticket := public.verify_deposit_qr(current_setting('smoke.qr'), '[{"category_id":"plastik_pet","weight_kg":2.4}]');
  if (ticket->>'total_points')::integer <> 48 or (ticket->>'total_rp')::integer <> 7200 then
    raise exception 'Server deposit pricing mismatch';
  end if;
end;
$$;

select set_config('request.jwt.claims', '{"sub":"user_cloud_smoke_warga","role":"authenticated","app_role":"warga"}', true);
do $$
declare first_reward jsonb; retry_reward jsonb;
begin
  first_reward := public.redeem_user_reward('user_cloud_smoke_warga', 'd_tanam_pohon', 'Ignored', -999, 'cloud-smoke-reward');
  retry_reward := public.redeem_user_reward('user_cloud_smoke_warga', 'd_tanam_pohon', 'Ignored', -999, 'cloud-smoke-reward');
  if first_reward->>'id' is distinct from retry_reward->>'id' or (first_reward->>'points_cost')::integer <> 30 then
    raise exception 'Reward price or idempotency failed';
  end if;
  if (select points_balance from public.v_user_impact where user_id='user_cloud_smoke_warga') <> 18 then
    raise exception 'Reward ledger balance mismatch';
  end if;
end;
$$;

reset role;
set local role service_role;
do $$
begin
  if (public.consume_ai_rate_limit('user_cloud_smoke_warga')->>'allowed')::boolean is distinct from true then
    raise exception 'Server-only AI quota failed';
  end if;
end;
$$;

reset role;
set local role anon;
do $$
begin
  if (select count(*) from public.drop_points) < 10 then raise exception 'Public catalogs failed'; end if;
  if (select count(*) from public.v_community_leaderboard) < 8 then raise exception 'Public aggregate failed'; end if;
  if has_function_privilege(current_user, 'public.create_deposit(uuid,jsonb,text)', 'execute') then
    raise exception 'Anonymous RPC access exposed';
  end if;
end;
$$;
reset role;
rollback;
select 'PASS hosted roles, ticket retry, operator pricing, reward retry, ledger, service quota, public aggregates; all fixtures rolled back' as verification;
