-- TASK-12: shared quota consumed only after the Edge Function verifies Clerk.
begin;

create table if not exists app_private.ai_rate_limits (
  user_id text not null check (length(user_id) between 1 and 200),
  period text not null check (period in ('minute', 'day')),
  bucket_started_at timestamptz not null,
  requests integer not null check (requests between 1 and 100),
  primary key (user_id, period, bucket_started_at)
);
create index if not exists ai_rate_limits_expiry_idx
on app_private.ai_rate_limits(bucket_started_at);
alter table app_private.ai_rate_limits enable row level security;
revoke all on app_private.ai_rate_limits from public, anon, authenticated;

create or replace function public.consume_ai_rate_limit(p_user_id text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  current_time_utc timestamptz := clock_timestamp();
  minute_start timestamptz;
  day_start timestamptz;
  count_now integer;
begin
  -- This identity comes from verified JWT sub in the Edge Function. Only the
  -- service_role may execute this RPC; a mobile client cannot choose a user.
  if p_user_id is null or p_user_id !~ '^user_[A-Za-z0-9_-]{1,150}$' then
    raise exception 'Identitas tidak valid.' using errcode = '22023';
  end if;
  minute_start := date_trunc('minute', current_time_utc);
  day_start := date_trunc('day', current_time_utc at time zone 'UTC') at time zone 'UTC';

  delete from app_private.ai_rate_limits
    where bucket_started_at < current_time_utc - interval '2 days';

  insert into app_private.ai_rate_limits(user_id,period,bucket_started_at,requests)
    values(p_user_id,'minute',minute_start,1)
    on conflict(user_id,period,bucket_started_at) do update
      set requests = app_private.ai_rate_limits.requests + 1
      where app_private.ai_rate_limits.requests < 10
    returning requests into count_now;
  if not found then
    return jsonb_build_object('allowed',false,'retry_after_seconds',
      greatest(1,ceil(extract(epoch from minute_start + interval '1 minute' - current_time_utc))));
  end if;

  insert into app_private.ai_rate_limits(user_id,period,bucket_started_at,requests)
    values(p_user_id,'day',day_start,1)
    on conflict(user_id,period,bucket_started_at) do update
      set requests = app_private.ai_rate_limits.requests + 1
      where app_private.ai_rate_limits.requests < 100
    returning requests into count_now;
  if not found then
    return jsonb_build_object('allowed',false,'retry_after_seconds',
      greatest(1,ceil(extract(epoch from day_start + interval '1 day' - current_time_utc))));
  end if;
  return jsonb_build_object('allowed',true,'retry_after_seconds',0);
end;
$$;
revoke all on function public.consume_ai_rate_limit(text) from public, anon, authenticated;
grant execute on function public.consume_ai_rate_limit(text) to service_role;

commit;
