-- 1.2.1: ödüllü reklam. Sor'da hak bitince reklam izleyene +1 soru (günde en fazla 3).
-- Not: ad_rewards tablosu canlıda claude/emuastro-1.3-reklam dalındaki 006_ad_rewards.sql ile zaten vardı.
-- Ödülü yalnız admob-ssv fonksiyonu (Google'ın imzalı sunucu çağrısı) yazar.
alter table public.chat_usage add column if not exists bonus int not null default 0;

create table if not exists public.ad_rewards (
  transaction_id text primary key,
  user_id uuid not null references auth.users on delete cascade,
  day date not null default current_date,
  created_at timestamptz not null default now()
);
alter table public.ad_rewards enable row level security;
revoke all on public.ad_rewards from anon, authenticated;
grant select, insert, update, delete on public.ad_rewards to service_role;

-- Aynı işlem iki kez gelirse tek sayılır; günlük üst sınır sunucuda.
create or replace function public.grant_ad_question(p_user uuid, p_tx text, p_max int)
returns int language plpgsql security definer set search_path = public as $$
declare b int;
begin
  insert into ad_rewards(transaction_id, user_id, day) values (p_tx, p_user, current_date) on conflict do nothing;
  if not found then return -1; end if;
  insert into chat_usage(user_id, day, count, bonus) values (p_user, current_date, 0, 1)
    on conflict (user_id, day) do update set bonus = least(chat_usage.bonus + 1, p_max)
    returning bonus into b;
  return b;
end $$;
revoke execute on function public.grant_ad_question(uuid, text, int) from public, anon, authenticated;
grant execute on function public.grant_ad_question(uuid, text, int) to service_role;
