-- 006 (1.3): Ödüllü reklam. AdMob SSV bildirimi (admob-reward Edge Function) her izlenen reklam için
-- bir satır yazar; astro-chat günlük sınıra bugünkü satır sayısını (en fazla 3) ekler.
create table if not exists public.ad_rewards (
  transaction_id text primary key,
  user_id uuid not null references auth.users on delete cascade,
  day date not null,
  created_at timestamptz not null default now()
);
create index if not exists ad_rewards_user_day on public.ad_rewards (user_id, day);
alter table public.ad_rewards enable row level security;
revoke all on public.ad_rewards from anon, authenticated;
grant select, insert, update, delete on public.ad_rewards to service_role;
