// RevenueCat webhook → profiles.premium_until.
// Sırlar (supabase secrets set):
//   REVENUECAT_WEBHOOK_AUTH   RevenueCat panelindeki webhook "Authorization" değeri
//   REVENUECAT_SECRET_API_KEY RevenueCat gizli anahtarı (sk_…), aboneyi doğrulamak için
// RevenueCat app_user_id = Supabase kullanıcı kimliği (uygulama böyle yapılandırır).
// Olayın içeriğine güvenilmez: hak her seferinde RevenueCat API'den yeniden okunur.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const ENTITLEMENT = "premium";

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });
}

function safeEqual(a: string, b: string) {
  const x = new TextEncoder().encode(a), y = new TextEncoder().encode(b);
  if (x.length !== y.length) return false;
  let d = 0;
  for (let i = 0; i < x.length; i++) d |= x[i] ^ y[i];
  return d === 0;
}

Deno.serve(async (req) => {
  const expected = Deno.env.get("REVENUECAT_WEBHOOK_AUTH");
  const secret = Deno.env.get("REVENUECAT_SECRET_API_KEY");
  if (!expected || !secret) return json({ error: "not_configured" }, 503);
  if (!safeEqual(req.headers.get("Authorization") ?? "", expected)) return json({ error: "unauthorized" }, 401);

  const ev = (await req.json()).event ?? {};
  // Paneldeki "Send test event": kimlik doğrulaması geçtiyse yeterli.
  if (ev.type === "TEST") return json({ ok: true, test: true });
  const eventId = String(ev.id ?? "");
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  const { data: seen } = await db.from("rc_events").select("event_id").eq("event_id", eventId).maybeSingle();
  if (seen) return json({ ok: true, duplicate: true });

  // Transfer olayında yeni sahibi de güncelle.
  const ids: string[] = [ev.app_user_id, ...(ev.transferred_to ?? []), ...(ev.transferred_from ?? [])]
    .filter((id: unknown): id is string => typeof id === "string" && /^[0-9a-f-]{36}$/.test(id));
  const eventAt = new Date(Number(ev.event_timestamp_ms) || Date.now()).toISOString();

  for (const userId of new Set(ids)) {
    const res = await fetch(`https://api.revenuecat.com/v1/subscribers/${encodeURIComponent(userId)}`, {
      headers: { Authorization: `Bearer ${secret}` },
    });
    if (res.status === 404) continue; // RevenueCat bu kullanıcıyı tanımıyor
    if (!res.ok) return json({ error: `rc_${res.status}` }, 500); // RevenueCat yeniden dener
    const ent = (await res.json()).subscriber?.entitlements?.[ENTITLEMENT];
    // Ödeme sorunu ek süresi varsa onu da hak say.
    const until = ent ? (ent.grace_period_expires_date ?? ent.expires_date) : null;
    const { data: rows, error } = await db.from("profiles")
      .update({ premium_until: until, premium_product: ent?.product_identifier ?? null, premium_event_at: eventAt })
      .eq("id", userId).select("id");
    if (error) return json({ error: "db" }, 500);
    // Profil satırı henüz yoksa (uygulama senkronize etmeden olay geldiyse) RevenueCat sonra yeniden dener.
    if (!rows?.length && userId === ev.app_user_id) return json({ error: "profile_missing" }, 500);
  }

  await db.from("rc_events").insert({ event_id: eventId, user_id: ids[0] ?? null, type: ev.type ?? null });
  return json({ ok: true, users: ids.length });
});
