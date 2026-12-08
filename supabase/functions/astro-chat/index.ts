// EmuAstro sohbet: kullanıcının haritası + günün transitleri ile Google Gemini'ye sorar.
// Gerekli sır (supabase secrets set): GEMINI_API_KEY
// İsteğe bağlı: GEMINI_MODEL (varsayılan aşağıdaki listenin ilki).
// SUPABASE_URL ve SUPABASE_SERVICE_ROLE_KEY Supabase tarafından otomatik sağlanır.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const FREE_LIMIT = 3, PREMIUM_LIMIT = 10, AD_LIMIT = 3;
// İlk model kota/erişim hatası verirse sıradakine geçilir.
const MODELS = [Deno.env.get("GEMINI_MODEL"), "gemini-3.5-flash-lite", "gemini-3.6-flash"]
  .filter((m): m is string => !!m);

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  try { return await handle(req); } catch (e) { console.error(e); return json({ error: "Sunucu hatası", detail: String(e) }, 500); }
});

async function handle(req: Request) {
  const auth = req.headers.get("Authorization") ?? "";
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const { data: { user } } = await admin.auth.getUser(auth.replace("Bearer ", ""));
  if (!user) return json({ error: "Giriş gerekli" }, 401);

  const { question, chartSummary, lang } = await req.json();
  if (typeof question !== "string" || !question.trim() || question.length > 500) return json({ error: "Soru geçersiz" }, 400);

  const today = new Date().toISOString().slice(0, 10);
  // profil ve günlük sayaç aynı anda okunur
  const [{ data: prof }, { data: use }, { count: ads }] = await Promise.all([
    admin.from("profiles").select("premium_until, bonus_until").eq("id", user.id).single(),
    admin.from("chat_usage").select("count").eq("user_id", user.id).eq("day", today).maybeSingle(),
    // 1.3 ödüllü reklam: bugün izlenen reklam başına +1 soru (en fazla AD_LIMIT). Tablo yoksa 0.
    admin.from("ad_rewards").select("transaction_id", { count: "exact", head: true }).eq("user_id", user.id).eq("day", today),
  ]);
  const now = new Date();
  const premium = [prof?.premium_until, prof?.bonus_until].some((t) => t && new Date(t) > now);
  const adBonus = premium ? 0 : Math.min(ads ?? 0, AD_LIMIT);
  const limit = (premium ? PREMIUM_LIMIT : FREE_LIMIT) + adBonus;
  if ((use?.count ?? 0) >= limit) return json({ error: "limit", limit }, 429);

  const language = lang === "en" ? "English" : "Turkish (Türkçe)";
  const system =
    "Sen EmuAstro'nun astrolog sohbet arkadaşısın: samimi, sıcak, biraz esprili bir astrolog gibi konuş. " +
    "Kullanıcı her konuyu sorabilir — aşk, ilişkiler, iş, okul, para, aile, arkadaşlık, kararsızlıklar, günlük dertler, " +
    "hatta sıradan sohbet. Hiçbir soruyu 'bu astrolojiyle ilgili değil' diye geri çevirme; her soruya gerçekten yardımcı, " +
    "somut bir cevap ver ve uygun düştüğünde bunu kullanıcının haritasına ve günün transitlerine bağla (zorla değil, doğal şekilde). " +
    "Kısa yaz (en fazla 150 kelime). Sağlık, ilaç, yatırım veya hukuk sorularında genel bilgi verebilirsin ama kesin tavsiye verme, " +
    "uzmana yönlendir. Kendine veya başkasına zarar verme düşüncesi sezersen şefkatle destek ol ve Türkiye'de 112'yi aramasını öner. " +
    "Kesin gelecek iddiasında bulunma. Markdown başlık veya liste kullanma, düz metin yaz. " +
    "ASTROLOJİK DOĞRULUK: Aşağıdaki veride DOĞUM HARİTASI kişinin değişmez haritasıdır; BUGÜNÜN GÖKYÜZÜ gerçek transitlerdir. " +
    "Bir gezegenin şu an hangi burçta olduğunu söylerken yalnız BUGÜNÜN GÖKYÜZÜ listesini kullan; doğum konumunu asla transit gibi anlatma. " +
    "Listede olmayan bir konum, açı, retro veya tarih uydurma; emin değilsen genel konuş. " +
    "Gelecek günler/haftalar sorulursa bugünün verisinden yola çıktığını belirt, belirli tarihli olay icat etme. " +
    `Yanıt dili: ${language}.\nKullanıcının haritası ve günün transitleri:\n` +
    String(chartSummary ?? "").slice(0, 3000);

  const answer = await askGemini(system, question);
  if (!answer) return json({ error: "Yanıt alınamadı" }, 502);

  await admin.from("chat_usage").upsert({ user_id: user.id, day: today, count: (use?.count ?? 0) + 1 });
  return json({ answer, remaining: limit - (use?.count ?? 0) - 1, meta: lastMeta });
}

let lastMeta = "";
async function askGemini(system: string, question: string): Promise<string | null> {
  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) { console.error("GEMINI_API_KEY tanımlı değil"); return null; }
  for (const model of MODELS) {
    // Düşünme (thinking) kapalı: yanıt süresinin çoğu buradan gelir.
    const call = (fast: boolean) =>
      fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
        method: "POST",
        headers: { "x-goog-api-key": key, "content-type": "application/json" },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: system }] },
          contents: [{ role: "user", parts: [{ text: question }] }],
          generationConfig: {
            maxOutputTokens: 700,
            temperature: 0.8,
            ...(fast ? { thinkingConfig: { thinkingLevel: "minimal" } } : {}),
          },
        }),
      });
    const t0 = Date.now();
    let r = await call(true);
    console.log(model, "ilk yanıt", r.status, Date.now() - t0, "ms");
    if (r.status === 400) { console.error(model, "thinkingLevel desteklenmiyor", await r.text()); r = await call(false); }
    if (!r.ok) { console.error(model, r.status, await r.text()); continue; }
    const out = await r.json();
    const parts: { text?: string; thought?: boolean }[] = out.candidates?.[0]?.content?.parts ?? [];
    const text = parts.filter((p) => !p.thought && p.text).map((p) => p.text).join("").trim();
    if (text) { console.log(model, "toplam", Date.now() - t0, "ms"); lastMeta = `${model} ${Date.now() - t0}ms`; return text; }
    console.error(model, "boş yanıt", JSON.stringify(out).slice(0, 500));
  }
  return null;
}

const CORS = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, x-client-info, apikey, content-type",
  "access-control-allow-methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...CORS, "content-type": "application/json" } });
