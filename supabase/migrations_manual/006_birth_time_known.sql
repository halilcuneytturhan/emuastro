-- 006 (1.2): Doğum saati bilinmiyor bilgisi. Saat bilinmiyorsa birth_local öğlen 12:00
-- saklanır; bu sütun false olur ve Yükselen/evler hiçbir yerde hesaplanmamalıdır.
-- Supabase SQL Editor'da bir kez çalıştırılır. Çalıştırılmasa da uygulama bozulmaz
-- (istemci bu sütunu ayrı ve hatası yutulan bir çağrıyla yazar).
alter table public.profiles add column if not exists birth_time_known boolean not null default true;
grant insert (birth_time_known) on public.profiles to authenticated;
grant update (birth_time_known) on public.profiles to authenticated;
