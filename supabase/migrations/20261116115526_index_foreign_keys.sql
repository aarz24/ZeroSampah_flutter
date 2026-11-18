begin;
create index if not exists deposit_items_category_idx on public.deposit_items(category_id);
create index if not exists deposits_verified_by_idx on public.deposits(verified_by);
create index if not exists event_participants_user_idx on public.event_participants(user_id);
create index if not exists price_list_category_idx on public.price_list(category_id);
create index if not exists reward_redemptions_reward_idx on public.reward_redemptions(reward_id);
commit;
