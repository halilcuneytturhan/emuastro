-- 001: Tablo yetkileri. Yeni Supabase projelerinde SQL ile açılan tablolara
-- anon/authenticated/service_role için otomatik okuma-yazma yetkisi verilmiyor;
-- bu dosya gerekenleri açıkça verir. Sütun bazlı yetki: kullanıcı premium_until'a yazamaz.

revoke all on public.profiles, public.gift_codes, public.chat_usage, public.push_tokens from anon, authenticated;

grant select on public.profiles to authenticated;
grant insert (id, name, username, birth_local, birth_place, phone_hash) on public.profiles to authenticated;
-- id: PostgREST upsert, ON CONFLICT DO UPDATE içinde id'yi de yazar; RLS id = auth.uid() şartını korur.
grant update (id, name, username, birth_local, birth_place, phone_hash) on public.profiles to authenticated;

grant select on public.gift_codes to authenticated;
grant select on public.chat_usage to authenticated;
grant select, insert, update, delete on public.push_tokens to authenticated;

grant select, insert, update, delete on public.profiles, public.gift_codes, public.chat_usage, public.push_tokens to service_role;

-- Hesap silinince, kullandığı hediye kodu silmeyi engellemesin.
alter table public.gift_codes drop constraint if exists gift_codes_redeemed_by_fkey;
alter table public.gift_codes add constraint gift_codes_redeemed_by_fkey
  foreign key (redeemed_by) references auth.users on delete set null;

-- Kullanıcı adı arama yalnız giriş yapmış kullanıcılara.
revoke all on function public.find_user(text) from public, anon;
grant execute on function public.find_user(text) to authenticated;
