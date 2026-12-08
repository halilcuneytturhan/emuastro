-- 005 (1.2): Davet ödülü artık Premium değil (Apple 3.1.1: kendi koduyla ücretli içerik açılamaz).
-- Kodu giren kişi davet edene sayılır; davet eden uygulamada "Elçi" rozeti kazanır.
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
  return 'ok';
end $$;

-- Kaç arkadaşın kodunu kullandı (Elçi rozeti için).
create or replace function public.my_invite_count() returns int
language sql security definer set search_path = public as $$
  select count(*)::int from referrals where inviter = auth.uid();
$$;

revoke all on function public.redeem_ref_code(text), public.my_invite_count() from public, anon;
grant execute on function public.redeem_ref_code(text), public.my_invite_count() to authenticated;
