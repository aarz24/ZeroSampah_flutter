begin;
-- Queued writes retain their original Clerk account even if sign-in changes
-- between a local ownership check and token retrieval by the HTTP client.
create or replace function public.create_deposit_for_user(
  p_user_id text,p_drop_point_id uuid,p_estimated_items jsonb,p_client_request_id text
) returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
begin
  if p_user_id is null or p_user_id is distinct from app_private.actor_id() then
    raise exception 'Akun antrean berbeda dari sesi aktif';
  end if;
  return public.create_deposit(p_drop_point_id,p_estimated_items,p_client_request_id);
end $$;
revoke all on function public.create_deposit_for_user(text,uuid,jsonb,text) from public,anon;
grant execute on function public.create_deposit_for_user(text,uuid,jsonb,text) to authenticated;
commit;
