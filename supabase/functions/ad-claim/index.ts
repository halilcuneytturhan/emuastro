// Ödüllü reklam bitince uygulamanın çağırdığı yedek ödül yolu (Google SSV gecikir/gelmezse).
// Giriş zorunlu (JWT). Günlük üst sınır grant_ad_question'da: en fazla 3 ek soru.
// Aynı reklam (ad_id) iki kez sayılmaz. SSV de gelirse toplam yine 3'ü geçmez.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const MAX_PER_DAY = 3;
const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...CORS, "content-type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  try {
    const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const auth = req.headers.get("Authorization") ?? "";
    const { data: { user } } = await admin.auth.getUser(auth.replace("Bearer ", ""));
    if (!user) return json({ error: "Giriş gerekli" }, 401);
    const { adId } = await req.json().catch(() => ({}));
    const id = typeof adId === "string" && adId ? adId.slice(0, 120) : crypto.randomUUID();
    const { data, error } = await admin.rpc("grant_ad_question", { p_user: user.id, p_tx: `app:${id}`, p_max: MAX_PER_DAY });
    if (error) { console.error(error); return json({ error: "db" }, 500); }
    return json({ bonus: data });
  } catch (e) {
    console.error(e);
    return json({ error: "Sunucu hatası" }, 500);
  }
});
