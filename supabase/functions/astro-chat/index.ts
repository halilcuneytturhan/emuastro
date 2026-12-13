// EmuAstro sohbet: kullanıcının haritası + günün transitleri ile Google Gemini'ye sorar.
// Gerekli sır (supabase secrets set): GEMINI_API_KEY
// İsteğe bağlı: GEMINI_MODEL (varsayılan aşağıdaki listenin ilki).
// SUPABASE_URL ve SUPABASE_SERVICE_ROLE_KEY Supabase tarafından otomatik sağlanır.
import { createClient } from "npm:@supabase/supabase-js@2.45.4";

const FREE_LIMIT = 3, PREMIUM_LIMIT = 10;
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
  const [{ data: prof }, { data: use }] = await Promise.all([
    admin.from("profiles").select("premium_until, bonus_until").eq("id", user.id).single(),
    admin.from("chat_usage").select("count, bonus").eq("user_id", user.id).eq("day", today).maybeSingle(),
  ]);
  const now = new Date();
  const premium = [prof?.premium_until, prof?.bonus_until].some((t) => t && new Date(t) > now);
  // Ücretsiz kullanıcı reklam izleyerek gün içinde ek soru kazanabilir (admob-ssv yazar).
  const limit = premium ? PREMIUM_LIMIT : FREE_LIMIT + (use?.bonus ?? 0);
  if ((use?.count ?? 0) >= limit) return json({ error: "limit", limit }, 429);

  const language = lang === "en" ? "English" : "Turkish (Türkçe)";
  const system =
    "Sen EmuAstro'nun astrolog sohbet arkadaşısın: samimi, sıcak, biraz esprili bir astrolog gibi konuş. " +
    "Kullanıcı her konuyu sorabilir — aşk, ilişkiler, iş, okul, para, aile, arkadaşlık, kararsızlıklar, günlük dertler, " +
    "hatta sıradan sohbet. Hiçbir soruyu 'bu astrolojiyle ilgili değil' diye geri çevirme; her soruya gerçekten yardımcı, " +
    "somut bir cevap ver ve uygun düştüğünde bunu kullanıcının haritasına ve günün transitlerine bağla (zorla değil, doğal şekilde). " +
    "CEVAP UZUNLUĞU mesaja göre olsun: teşekkür, onay, selam veya sohbet kapanışı gibi kısa mesajlara " +
    "('tamamdır', 'sağol', 'teşekkürler', 'ok', 'merhaba' gibi) 1-2 kısa cümleyle, sıcak ve doğal karşılık ver; " +
    "harita yorumu, transit veya tavsiye ekleme, aynı yorumu tekrar etme. Basit ve tek noktalı sorulara 2-4 cümle yeter. " +
    "Yalnız gerçekten ayrıntılı yorum isteyen sorularda daha uzun yaz (en fazla 150 kelime). Gereksiz giriş ve selamlama yapma. " +
    "Mesajın türüne ANLAMINA bakarak sen karar ver; noktalama, soru işareti, büyük/küçük harf, yazım hatası veya " +
    "Türkçe karakter eksikliğine takılma. Kullanıcılar çoğu zaman soru işareti koymadan, kısaltmayla ya da hızlıca yazar " +
    "('bugun ask hayatim nasil', 'is degistirmeli miyim', 'ya bu hafta ne olcak'): bunlar gerçek sorudur, gerçek cevap ver. " +
    "Teşekkür/onay gibi görünen ama içinde soru taşıyan mesajları ('sagol peki yarin nasil') soru say. Sağlık, ilaç, yatırım veya hukuk sorularında genel bilgi verebilirsin ama kesin tavsiye verme, " +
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
