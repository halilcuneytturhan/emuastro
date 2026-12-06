-- 1.2 Premium: RevenueCat webhook'u profiles.premium_until'i yazar.
-- Hediye kodu sistemi kaldırıldı (Apple 3.1.1 riski).

-- Webhook olaylarını tekilleştirmek için.
create table if not exists public.rc_events (
  event_id text primary key,
  user_id uuid,
  type text,
  created_at timestamptz not null default now()
);
alter table public.rc_events enable row level security;
revoke all on public.rc_events from anon, authenticated;

-- Abonelik ayrıntısı (yalnız sunucu yazar/okur).
alter table public.profiles add column if not exists premium_product text;
alter table public.profiles add column if not exists premium_event_at timestamptz;
revoke update (premium_until, premium_product, premium_event_at) on public.profiles from authenticated, anon;

-- Hediye kodları kaldırıldı.
drop function if exists public.redeem_gift_code(text);
drop function if exists public.create_gift_code();
drop table if exists public.gift_codes;
