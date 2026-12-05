// EmuAstro hesap silme: oturumdaki kullanıcıyı ve ona bağlı tüm satırları kalıcı siler
// (profiles, chat_usage, push_tokens, gift_codes -> auth.users "on delete cascade").
// SUPABASE_URL ve SUPABASE_SERVICE_ROLE_KEY Supabase tarafından otomatik sağlanır.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  try {
    if (req.method !== "POST") return json({ error: "POST gerekli" }, 405);
    const auth = req.headers.get("Authorization") ?? "";
    const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const { data: { user } } = await admin.auth.getUser(auth.replace("Bearer ", ""));
    if (!user) return json({ error: "Giriş gerekli" }, 401);
    const { error } = await admin.auth.admin.deleteUser(user.id);
    if (error) { console.error(error); return json({ error: "Silinemedi", detail: error.message }, 500); }
    return json({ deleted: true });
  } catch (e) {
    console.error(e);
    return json({ error: "Sunucu hatası", detail: String(e) }, 500);
  }
});

const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, x-client-info, apikey, content-type",
  "access-control-allow-methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...CORS, "content-type": "application/json" } });
