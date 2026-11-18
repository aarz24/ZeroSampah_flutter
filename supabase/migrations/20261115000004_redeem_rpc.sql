begin;
create or replace function public.redeem_user_reward(
  p_user_id text, p_reward_id text, p_reward_title text, p_points_cost integer, p_idempotency_key text
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  reward public.reward_catalog%rowtype;
  redemption public.reward_redemptions%rowtype;
  balance bigint;
begin
  if p_user_id is distinct from app_private.actor_id() or p_user_id is null then
    raise exception 'Pengguna tidak sesuai sesi.' using errcode='42501';
  end if;
  if p_idempotency_key is null or length(p_idempotency_key) not between 1 and 200 then
    raise exception 'Kunci penukaran tidak valid.';
  end if;
  perform 1 from public.profiles where id=p_user_id for update;
  if not found then raise exception 'Profil belum tersedia.'; end if;
  select * into redemption from public.reward_redemptions where user_id=p_user_id and idempotency_key=p_idempotency_key;
  if found then
    if redemption.reward_id <> p_reward_id then raise exception 'Kunci penukaran sudah dipakai untuk hadiah berbeda.'; end if;
    return to_jsonb(redemption);
  end if;
  select * into reward from public.reward_catalog where id=p_reward_id and is_active for share;
  if not found then raise exception 'Hadiah tidak tersedia.'; end if;
  -- Client title/cost are compatibility parameters, never debit authority.
  select coalesce(sum(delta),0) into balance from public.points_ledger where user_id=p_user_id;
  if balance < reward.points_cost then raise exception 'Poin tidak cukup.'; end if;
  insert into public.reward_redemptions(user_id,reward_id,reward_title,points_cost,idempotency_key,voucher_code)
    values(p_user_id,reward.id,reward.title,reward.points_cost,p_idempotency_key,
      'ZS-SIM-'||upper(replace(gen_random_uuid()::text,'-',''))) returning * into redemption;
  insert into public.points_ledger(user_id,delta,source,reference_id,description)
    values(p_user_id,-reward.points_cost,'reward_redeem',redemption.id::text,'Tukar hadiah simulasi: '||reward.title);
  return to_jsonb(redemption);
end;
$$;
revoke all on function public.redeem_user_reward(text,text,text,integer,text) from public;
grant execute on function public.redeem_user_reward(text,text,text,integer,text) to authenticated;
commit;
