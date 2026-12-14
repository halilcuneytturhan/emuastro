// AdMob ödüllü reklam sunucu doğrulaması (SSV).
// Google, kullanıcı reklamı sonuna kadar izleyince bu adrese imzalı GET isteği atar.
// İmza Google'ın açık anahtarlarıyla doğrulanır; geçerliyse o güne +1 soru yazılır (günde en fazla MAX).
// user_id = Supabase kullanıcı kimliği (uygulama ServerSideVerificationOptions ile gönderir).
// Deploy: npx supabase functions deploy admob-ssv --use-api --no-verify-jwt
// AdMob panelinde ödüllü reklam biriminin "Server-side verification" adresi bu fonksiyonun URL'si olmalı.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const MAX_PER_DAY = 3;
const KEYS_URL = "https://www.gstatic.com/admob/reward/verifier-keys.json";
let keyCache: { at: number; keys: Map<string, CryptoKey> } | null = null;

Deno.serve(async (req) => {
  const res = await handle(req);
  // Her çağrıyı kaydet (SSV gelmiyor mu, imza mı tutmuyor: ad_ssv_log'dan bakılır).
  try {
    const u = new URL(req.url);
    const note = `${await res.clone().text()} | unit=${u.searchParams.get("ad_unit") ?? "-"} user=${u.searchParams.get("user_id") ? "var" : "yok"}`;
    await createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!)
      .from("ad_ssv_log").insert({ status: res.status, note: note.slice(0, 300) });
  } catch (_) { /* kayıt başarısızsa yanıtı etkilemesin */ }
  return res;
});

async function handle(req: Request): Promise<Response> {
  try {
    const url = new URL(req.url);
    const q = url.search.slice(1);
    const at = q.indexOf("&signature=");
    // Paneldeki "Verify URL" testi parametresiz gelir.
    if (at < 0) return new Response("ok");
    const p = url.searchParams;
    const keyId = p.get("key_id"), sig = p.get("signature");
    if (!keyId || !sig) return new Response("bad request", { status: 400 });

    const key = await getKey(keyId);
    if (!key) return new Response("unknown key", { status: 400 });
    let ok = false;
    try {
      ok = await crypto.subtle.verify(
        { name: "ECDSA", hash: "SHA-256" }, key, derToRaw(b64url(sig)), new TextEncoder().encode(q.slice(0, at)),
      );
    } catch { /* bozuk imza */ }
    if (!ok) return new Response("bad signature", { status: 401 });

    const user = p.get("user_id"), tx = p.get("transaction_id");
    // İmzalı ama kullanıcısız istek (panel testi): onayla, bir şey yazma.
    if (!user || !tx || !/^[0-9a-f-]{36}$/i.test(user)) return new Response("ok");

    const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const { error } = await admin.rpc("grant_ad_question", { p_user: user, p_tx: tx, p_max: MAX_PER_DAY });
    if (error) { console.error(error); return new Response("db error", { status: 500 }); }
    return new Response("ok");
  } catch (e) {
    console.error(e);
    return new Response("error", { status: 500 });
  }
}

async function getKey(id: string): Promise<CryptoKey | undefined> {
  if (!keyCache || Date.now() - keyCache.at > 6 * 3600e3 || !keyCache.keys.has(id)) {
    const r = await fetch(KEYS_URL);
    const j = await r.json() as { keys: { keyId: number; base64: string }[] };
    const keys = new Map<string, CryptoKey>();
    for (const k of j.keys) {
      keys.set(String(k.keyId), await crypto.subtle.importKey(
        "spki", b64(k.base64), { name: "ECDSA", namedCurve: "P-256" }, false, ["verify"],
      ));
    }
    keyCache = { at: Date.now(), keys };
  }
  return keyCache.keys.get(id);
}

function b64(s: string): Uint8Array {
  return Uint8Array.from(atob(s), (c) => c.charCodeAt(0));
}
function b64url(s: string): Uint8Array {
  const t = s.replace(/-/g, "+").replace(/_/g, "/");
  return b64(t + "=".repeat((4 - t.length % 4) % 4));
}

// Google imzası DER; WebCrypto r||s (64 bayt) ister.
function derToRaw(der: Uint8Array): Uint8Array {
  let i = 2;
  if (der[1] & 0x80) i += der[1] & 0x7f;
  const read = () => {
    if (der[i++] !== 0x02) throw new Error("DER");
    const len = der[i++];
    let v = der.slice(i, i + len);
    i += len;
    while (v.length > 32 && v[0] === 0) v = v.slice(1);
    const out = new Uint8Array(32);
    out.set(v, 32 - v.length);
    return out;
  };
  const raw = new Uint8Array(64);
  raw.set(read(), 0);
  raw.set(read(), 32);
  return raw;
}
