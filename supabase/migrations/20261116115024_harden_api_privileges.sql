begin;

-- Hosted Supabase grants functions to anon/authenticated explicitly as well as
-- through PUBLIC. New public objects must opt into their intended API grants.
alter default privileges in schema public revoke execute on functions from public, anon, authenticated;
alter default privileges in schema public revoke all on tables from anon, authenticated;

grant usage on schema app_private to service_role;

-- Keep the existing RPC signatures, but expose only invoker wrappers. The
-- privileged implementations retain their actor/role/idempotency checks in an
-- unexposed schema. This also removes inherited anonymous EXECUTE grants.
do $$
declare
  fn record;
  allowed_role text;
  signature text;
  call_args text;
begin
  for fn in
    select p.oid, p.proname, p.proargnames, p.pronargs,
      pg_get_function_arguments(p.oid) as arguments,
      pg_get_function_identity_arguments(p.oid) as identity_arguments,
      pg_get_function_result(p.oid) as result_type,
      p.provolatile
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prosecdef and p.proname in (
      'create_deposit', 'lookup_deposit_qr', 'verify_deposit_qr',
      'redeem_user_reward', 'consume_ai_rate_limit', 'join_event',
      'review_report', 'claim_weekly_challenge', 'weekly_challenge_progress'
    )
  loop
    allowed_role := case when fn.proname = 'consume_ai_rate_limit'
      then 'service_role' else 'authenticated' end;
    signature := format('%I(%s)', fn.proname, fn.identity_arguments);
    select coalesce(string_agg(format('%I', arg), ', ' order by position), '')
      into call_args from unnest(fn.proargnames[1:fn.pronargs]) with ordinality as args(arg, position);
    execute format('alter function public.%s set schema app_private', signature);
    execute format('alter function app_private.%s set search_path = %L', signature, '');
    execute format('revoke all on function app_private.%s from public, anon, authenticated, service_role', signature);
    execute format('grant execute on function app_private.%s to %I', signature, allowed_role);
    execute format(
      'create function public.%I(%s) returns %s language sql %s security invoker set search_path = %L as %L',
      fn.proname, fn.arguments, fn.result_type,
      case fn.provolatile when 's' then 'stable' when 'i' then 'immutable' else 'volatile' end,
      '', format('select app_private.%I(%s)', fn.proname, call_args)
    );
    execute format('revoke all on function public.%s from public, anon, authenticated, service_role', signature);
    execute format('grant execute on function public.%s to %I', signature, allowed_role);
  end loop;
end;
$$;

alter function public.create_deposit_for_user(text, uuid, jsonb, text) security invoker;
revoke all on function public.create_deposit_for_user(text, uuid, jsonb, text) from public, anon, service_role;
grant execute on function public.create_deposit_for_user(text, uuid, jsonb, text) to authenticated;

-- These fixed projections deliberately publish community totals, participation
-- counts and pseudonymous rankings across accounts, never raw private records.
-- Keep their privileged query in the private schema; public views are invokers.
do $$
declare
  view_name text;
  allowed_roles text;
begin
  foreach view_name in array array[
    'v_community_leaderboard', 'v_community_weekly', 'v_event_counts', 'v_individual_leaderboard'
  ] loop
    allowed_roles := case when view_name = 'v_individual_leaderboard'
      then 'authenticated' else 'anon, authenticated' end;
    if to_regclass(format('app_private.%I', view_name)) is null then
      execute format('alter view public.%I set schema app_private', view_name);
      execute format('create view public.%I with (security_invoker = true) as select * from app_private.%I', view_name, view_name);
    end if;
    execute format('revoke all on app_private.%I from public, anon, authenticated', view_name);
    execute format('revoke all on public.%I from public, anon, authenticated', view_name);
    execute format('grant select on app_private.%I to %s', view_name, allowed_roles);
    execute format('grant select on public.%I to %s', view_name, allowed_roles);
  end loop;
end;
$$;

revoke all on public.v_user_impact from public, anon, authenticated;
grant select on public.v_user_impact to authenticated;

-- The dashboard may install this event-trigger helper. It is never a client RPC.
do $$
begin
  if to_regprocedure('public.rls_auto_enable()') is not null then
    revoke all on function public.rls_auto_enable() from public, anon, authenticated;
  end if;
end;
$$;

commit;
