-- 1.2 Arkadaşına öner: davet kodu. Kodu giren yeni kullanıcı olunca
-- davet eden 24 saat Premium (bonus_until) kazanır. RevenueCat webhook'u
-- premium_until'i yazar; bonus ayrı sütunda tutulur, birbirini ezmez.
alter table public.profiles add column if not exists bonus_until timestamptz;
alter table public.profiles add column if not exists ref_code text unique;
revoke update (bonus_until, ref_code) on public.profiles from authenticated, anon;

create table if not exists public.referrals (
  invitee uuid primary key references auth.users on delete cascade,
  inviter uuid not null references auth.users on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.referrals enable row level security;
revoke all on public.referrals from anon, authenticated;

-- Kullanıcının davet kodu (yoksa üretir). Örn. EA7K3QX9
create or replace function public.my_ref_code() returns text
language plpgsql security definer set search_path = public, extensions as $$
declare c text;
begin
  if auth.uid() is null then raise exception 'auth'; end if;
  select ref_code into c from profiles where id = auth.uid();
  if c is not null then return c; end if;
  loop
    c := 'EA' || upper(substr(translate(encode(gen_random_bytes(8), 'base64'), '+/=0O1IL', ''), 1, 6));
    exit when length(c) = 8 and not exists (select 1 from profiles where ref_code = c);
  end loop;
  update profiles set ref_code = c where id = auth.uid();
  if not found then raise exception 'profile_missing'; end if;
  return c;
end $$;

-- Davet kodunu kullan. Her kullanıcı bir kez, kendi kodunu kullanamaz,
-- yalnız hesabı 7 günden yeni olanlar kullanabilir.
create or replace function public.redeem_ref_code(code text) returns text
language plpgsql security definer set search_path = public as $$
declare inv uuid; me uuid := auth.uid(); created timestamptz;
begin
  if me is null then return 'auth'; end if;
  select id into inv from profiles where ref_code = upper(trim(code));
  if inv is null then return 'invalid'; end if;
  if inv = me then return 'self'; end if;
  if exists (select 1 from referrals where invitee = me) then return 'used'; end if;
  select u.created_at into created from auth.users u where u.id = me;
  if created < now() - interval '7 days' then return 'old'; end if;
  insert into referrals(invitee, inviter) values (me, inv);
  update profiles set bonus_until = greatest(coalesce(bonus_until, now()), now()) + interval '24 hours'
    where id = inv;
  return 'ok';
end $$;

revoke all on function public.my_ref_code(), public.redeem_ref_code(text) from public, anon;
grant execute on function public.my_ref_code(), public.redeem_ref_code(text) to authenticated;
