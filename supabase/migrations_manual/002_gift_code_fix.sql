-- 002: pgcrypto Supabase'de "extensions" şemasında; create_gift_code onu bulamıyordu.
create or replace function public.create_gift_code()
returns text language plpgsql security definer set search_path = public, extensions as $$
declare c text; n int;
begin
  select count(*) into n from gift_codes where sender = auth.uid();
  if n >= 3 then raise exception 'Hediye hakkın kalmadı'; end if;
  c := 'EMU-' || upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 6)) || '-'
       || upper(substr(encode(gen_random_bytes(1), 'hex'), 1, 1));
  insert into gift_codes(code, sender) values (c, auth.uid());
  return c;
end $$;
revoke all on function public.create_gift_code() from public, anon;
grant execute on function public.create_gift_code() to authenticated;
