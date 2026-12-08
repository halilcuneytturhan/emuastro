// EmuAstro ödüllü reklam doğrulaması (AdMob Server-Side Verification).
// AdMob, kullanıcı ödülü hak edince bu adrese imzalı GET isteği atar:
//   ?ad_network=…&ad_unit=…&custom_data=question&key_id=…&reward_amount=…&reward_item=…
//    &timestamp=…&transaction_id=…&user_id=<Supabase kullanıcı kimliği>&signature=…
// İmza, Google'ın yayımladığı ECDSA (P-256, SHA-256) açık anahtarlarıyla doğrulanır;
// geçerliyse ad_rewards tablosuna bir satır yazılır (transaction_id tekil: tekrar sayılmaz).
// JWT doğrulaması kapalı deploy edilir (--no-verify-jwt): çağıran AdMob'dur.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const KEYS_URL = "https://www.gstatic.com/admob/reward/verifier-keys.json";
let keyCache: { at: number; keys: Map<string, CryptoKey> } | null = null;

async function keys(): Promise<Map<string, CryptoKey>> {
  if (keyCache && Date.now() - keyCache.at < 6 * 3600_000) return keyCache.keys;
  const res = await fetch(KEYS_URL);
  const body = await res.json() as { keys: { keyId: number; base64: string }[] };
  const map = new Map<string, CryptoKey>();
  for (const k of body.keys) {
    const der = Uint8Array.from(atob(k.base64), (c) => c.charCodeAt(0));
    map.set(String(k.keyId), await crypto.subtle.importKey(
      "spki", der, { name: "ECDSA", namedCurve: "P-256" }, false, ["verify"]));
  }
  keyCache = { at: Date.now(), keys: map };
  return map;
}

// AdMob imzası DER kodlu; WebCrypto r||s (64 bayt) bekler.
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
  const r = read(), s = read();
  const raw = new Uint8Array(64);
  raw.set(r, 0);
  raw.set(s, 32);
  return raw;
}

function b64urlDecode(s: string): Uint8Array {
  const b = s.replace(/-/g, "+").replace(/_/g, "/") + "===".slice((s.length + 3) % 4);
  return Uint8Array.from(atob(b), (c) => c.charCodeAt(0));
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

Deno.serve(async (req) => {
  try {
    const url = new URL(req.url);
    const raw = url.search.slice(1);
    const at = raw.indexOf("&signature=");
    // AdMob panelindeki "Doğrula" düğmesi parametresiz istek atar: 200 dön.
    if (at < 0) return new Response("ok");
    const message = raw.slice(0, at);
    const p = url.searchParams;
    const keyId = p.get("key_id") ?? "";
    const signature = p.get("signature") ?? "";
    const key = (await keys()).get(keyId);
    if (!key) return new Response("unknown key", { status: 400 });
    let ok = false;
    try {
      ok = await crypto.subtle.verify(
        { name: "ECDSA", hash: "SHA-256" }, key, derToRaw(b64urlDecode(signature)),
        new TextEncoder().encode(message));
    } catch (_) { ok = false; }
    if (!ok) return new Response("bad signature", { status: 400 });

    const userId = p.get("user_id") ?? "";
    const tx = p.get("transaction_id") ?? "";
    if (!UUID.test(userId) || !tx) return new Response("ok"); // test isteği / kimliksiz: sayma
    const ts = Number(p.get("timestamp") ?? Date.now());
    const day = new Date(Number.isFinite(ts) ? ts : Date.now()).toISOString().slice(0, 10);

    const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const { error } = await admin.from("ad_rewards")
      .upsert({ transaction_id: tx, user_id: userId, day }, { onConflict: "transaction_id", ignoreDuplicates: true });
    if (error && !String(error.message).includes("foreign key")) {
      console.error(error);
      return new Response("db error", { status: 500 });
    }
    return new Response("ok");
  } catch (e) {
    console.error(e);
    return new Response("error", { status: 500 });
  }
});
