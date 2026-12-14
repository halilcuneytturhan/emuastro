-- 15 Aralık: TestFlight'ta reklam izlendi ama Google SSV çağrısı hiç gelmedi (ad_rewards boş).
-- 1) Uygulama reklam bitince ad-claim fonksiyonuyla ödülü kendisi ister (günlük üst sınır yine sunucuda, 3).
-- 2) admob-ssv'ye gelen her çağrı kaydedilir; SSV'nin neden gelmediği buradan izlenir.
create table if not exists public.ad_ssv_log (
  id bigint generated always as identity primary key,
  at timestamptz not null default now(),
  status int not null,
  note text
);
alter table public.ad_ssv_log enable row level security;
revoke all on public.ad_ssv_log from anon, authenticated;
grant select, insert on public.ad_ssv_log to service_role;
