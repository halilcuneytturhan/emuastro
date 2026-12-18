# EmuAstro — Devam Notu

Son güncelleme: **18 Aralık 2026**. Yeni Claude oturumu SADECE bu "BURADAN BAŞLA" bölümünü okuyarak devam edebilmeli;
altındaki bölümler ayrıntılı geçmiş kaydıdır.

## >>> BURADAN BAŞLA (18 Aralık 2026)

### Kullanıcı ve kurallar
- Türkçe, samimi konuş ("kral"). Kullanıcı yazılımcı değil: her şeyi **adım adım, hangi menü → hangi düğme** diye net anlat;
  emin olmadığın ekranı uydurma, ekran görüntüsü iste.
- Yarım / "yakında" özellik yok. **Commit + push yalnız kullanıcı onay verince.** Paket (pubspec) değişikliği için önce sor.
- Secret/anahtar değerlerini kullanıcı kendisi girer (GitHub/Codemagic/RevenueCat). İstisna: kullanıcı değeri açıkça yapıştırıp
  "sen ekle" derse `gh secret set` ile eklenebilir (`printf '%s'` ile, satır sonu olmadan).
- **Commit'ten önce her zaman `git checkout -- pubspec.lock`** (yerel Flutter 3.50.3 kilidi bozuyor; CI 3.47.8 kullanıyor).
- Repo: GitHub `halilcuneytturhan/emuastro`, çalışma dalı = varsayılan dal `claude/emuastro-astrology-app-5ndtcu`.
  Yerel klasör: `C:\Users\cavus\Desktop\Emu Technologies\emuastro`.

### Şu an nerede kaldık
- **Yayında: 1.2.1** (16 Aralık'ta onaylandı). Bu sürümde Premium ekranı planları göstermiyor ("Planlar yükleniyor…").
- **1.2.2 incelemede** (16 Aralık gönderildi). Sadece bu düzeltmeyi içeriyor; "Automatically release" açık, onaylanınca kendisi yayınlanır.
  - Sebep: GitHub secret `REVENUECAT_IOS_KEY` bozuktu. Kullanıcı RevenueCat → EmuAstro projesinden yeniden kopyalayıp girdi.
  - 1.2.2 TestFlight'ta denendi: aylık/yıllık planlar görünüyor ($ olarak, normal).
- **Sıradaki işler:**
  1. 1.2.2 onayını bekle. Ret gelirse Apple mesajını birlikte oku.
  2. Onaydan sonra kullanıcıya: telefondan TestFlight sürümünü silip App Store'dan indirsin → Premium ekranında
     **₺449,99 yıllık / ₺49,99 aylık** görmeli; Sor'da hak bitince reklam butonu çalışmalı (+1 soru).
     Reklam ödülünü sunucudan doğrulamak için: `ad_rewards`, `chat_usage.bonus`, `ad_ssv_log` tabloları.
  3. Açık, kullanıcıya sorulacak işler: eski `admob-reward` Edge Function'ı silmek; EmuFit iOS workflow'una aynı 3 CI düzeltmesini
     taşımak; AB Digital Services Act "trader" beyanı (App Compliance sayfası; yapmazsa AB'de satış kısıtlanabilir — kullanıcının kararı).

### Fiyatlar (doğrulandı, dokunma)
- Taban ülke Türkiye: yıllık ₺449,99, aylık ₺49,99. Apple diğer ülkeleri türetiyor (ABD $6,99 / $0,99).
- TestFlight'ta $ görünmesi test hesabının ABD bölgesinden; hata değil. Uygulama "X ay bizden" metnini fiyatlardan kendisi hesaplar
  (TR'de 3 ay, ABD'de 5 ay).
- RevenueCat: offering `default` (current), 2 paket: `emuastro_premium_monthly`, `emuastro_premium_yearly`, entitlement `premium`.

### iOS build = GitHub Actions (ücretsiz, Mac yok)
- Başlat: `gh workflow run ios-testflight.yml -R halilcuneytturhan/emuastro --ref claude/emuastro-astrology-app-5ndtcu`
- Takip: `gh run list -R halilcuneytturhan/emuastro -w ios-testflight.yml -L 1`, hata: `gh run view <id> -R halilcuneytturhan/emuastro --log-failed`
- ~13-15 dk; sonunda TestFlight'a kendisi yükler. Build no = 100 + run sayısı. Sürüm adı `pubspec.yaml` `version:` satırından
  (şu an `1.2.2+9`; yeni App Store sürümü için önce bunu artır).
- 8 secret: ADMOB_APP_ID_IOS, ADMOB_INTERSTITIAL_IOS, ADMOB_REWARDED_IOS, APPLE_TEAM_ID, ASC_ISSUER_ID, ASC_KEY_ID, ASC_KEY_P8, REVENUECAT_IOS_KEY.
- Workflow'un kritik adımları: "Kimlikleri temizle" (secret'lardaki boşluk/görünmez karakter; logda "X → Y karakter" yazar),
  "API anahtarını Apple'a sına", imzasız arşiv + `-exportArchive` bulut imzalama, yüklemeden önce framework imzalarını silme.
- Apple'ın ITMS-90725 (iOS 27 SDK, Nisan 2027) maili sadece uyarı.
- Codemagic (`codemagic.yaml`) yedek olarak duruyor; artık kullanılmıyor.

### App Store Connect bilgileri (1.2.1'de yapıldı, yeni sürümlere kopyalanır)
- Görseller: `store_assets/v1.2.1_gorseller/iphone_6.3` (1206×2622) → "iPhone with Dynamic Island (medium display)" bölümü.
  Diğer boyut klasörleri yedek. iPad yok (uygulama yalnız iPhone).
- App Privacy'ye reklam verileri eklendi; yaş derecelendirmesinde Advertising = Yes; Çin satışta kapalı.
- İnceleme notunda reklam açıklaması + "1.2.2: Fixes subscription plans not loading…" var.
- Yeni sürüm gönderme adımları: iOS App yanındaki **+** → sürüm no → Build ekle (şifreleme: None of the algorithms…) →
  What's New → (gerekirse) Notes → Save → Add for Review → Submit for Review.

### Backend (Supabase, ref `kdetlfanhyoezdjpyfli`)
- CLI: `npx supabase ...` (bağlı değilse kullanıcı `npx supabase login` + `link` yapar). SQL: `npx supabase db query --linked "..."`.
- Edge Functions: `astro-chat` (Gemini; limit = 3 ücretsiz + reklam bonusu, Premium 10), `ad-claim`, `admob-ssv`, `delete-account`, eski `admob-reward` (kullanılmıyor).

## >>> 15 Aralık 2026 durumu

**Nerede kaldık:** 1.2.1 (build **107**) TestFlight'a yüklendi. Kullanıcı App Store Connect'te 1.2.1 sürüm sayfasını
dolduruyor; görselleri yüklüyordu. Sıradaki iş: **incelemeye gönderme** (aşağıdaki kontrol listesi).

### 1.2.1'de neler var (hepsi kodda, push edildi)
- Sor'da ödüllü reklam: ücretsiz kullanıcı günlük 3 soruyu bitirince reklam izleyip +1 soru (günde en fazla 3).
  Kişiselleştirilmemiş reklam, ATT izni istenmiyor. Sunucu: `ad-claim` (uygulama çağırır) + `admob-ssv` (Google SSV),
  `grant_ad_question` SQL fonksiyonu, `ad_rewards`/`ad_ssv_log` tabloları, `chat_usage.bonus`. `astro-chat` limit = 3 + bonus.
- Dışarı paylaşımda kısa geçiş reklamı (yalnız görsel, video KAPALI; Premium'a yok; 3 dakikada en fazla 1).
  Tüm paylaşım görsellerinin altında "EmuAstro · Astroloji ve Harita · App Store" şeridi.
- Doğum saati bulucu sonucu Premium. Yeniay/olay detay sayfası yeniden tasarlandı. Yıl özeti kartı (eski tasarım, nizami satırlar).
- "Bugün uzak dur" artık seçili dile göre. Bugünün pusulası geçişi yumuşak. Sor'da klavye açılınca alt menü gizleniyor.
- Reklam kimlikleri koda gömülü değil; build sırasında secret'lardan gelir (ADMOB_*). app-ads.txt zaten yayında
  (halilcuneytturhan.github.io/app-ads.txt).

### iOS build artık GitHub Actions'ta (ücretsiz, Mac gerekmez)
- Workflow: `.github/workflows/ios-testflight.yml`. Başlatma: `gh workflow run ios-testflight.yml -R halilcuneytturhan/emuastro --ref claude/emuastro-astrology-app-5ndtcu`
  Hata okuma: `gh run view <id> -R halilcuneytturhan/emuastro --log-failed`. ~15 dk, sonunda TestFlight'a otomatik yükler.
- Build numarası = 100 + GitHub run numarası (107 = 7. çalıştırma).
- Secret'lar (8 adet, kullanıcı girdi; değerleri Claude'a verilmez): ADMOB_APP_ID_IOS, ADMOB_INTERSTITIAL_IOS, ADMOB_REWARDED_IOS,
  APPLE_TEAM_ID, ASC_ISSUER_ID, ASC_KEY_ID, ASC_KEY_P8, REVENUECAT_IOS_KEY.
- Çözülen tuzaklar (EmuFit'teki aynı workflow'a da uygulanmalı; orada hiç başarılı olmadı):
  1. ASC_ISSUER_ID'de fazladan karakter → 401. Şimdi "Kimlikleri temizle" adımı boşluk/görünmez karakteri atıyor, "API anahtarını Apple'a sına" adımı önceden test ediyor.
  2. Arşiv İMZASIZ alınıyor (hesapta kayıtlı cihaz yok, geliştirme profili üretilemiyor); dağıtım imzasını `-exportArchive` bulut imzalama atıyor.
  3. Yüklemeden önce Frameworks içindeki hazır imzalar siliniyor (GoogleMobileAds "Invalid Signature").
- Apple uyarısı ITMS-90725 (iOS 27 SDK Nisan 2027'den itibaren zorunlu) sadece uyarı; workflow en yeni kararlı Xcode'u seçtiği için kendiliğinden çözülecek.
- Codemagic (`codemagic.yaml`) hâlâ duruyor, yedek. Codemagic Flutter 3.47.8; yerel Flutter 3.50.3 `pubspec.lock`'u bozar
  → **commit'ten önce her zaman `git checkout -- pubspec.lock`**.

### App Store gönderim kontrol listesi (kullanıcı yapıyor, Claude adım adım anlatır)
1. Build: 1.2.1 (107) seç; şifreleme sorusu → "None of the algorithms…".
2. What's New: `store_assets/yenilikler_1.2.1.md`.
3. Görseller: **YENİ** set `store_assets/v1.2.1_gorseller/`. App Store Connect'te tek bölüm var:
   "iPhone with Dynamic Island (medium display)" → **`iphone_6.3` klasörü (1206×2622)** yüklenir. 1320×2868 o bölümde REDDEDİLİR.
   (6.9 ve 6.5 klasörleri de var, gerekirse.) iPad görseli GEREKMEZ: uygulama yalnız iPhone (TARGETED_DEVICE_FAMILY = 1).
   Görseller gerçek uygulamadan "Elif" test profiliyle alındı (web build + headless Edge, 440×956 @3x), üstte başlık.
4. App Privacy: Device ID, Product Interaction, Advertising Data → Third-Party Advertising, bağlı değil, takip yok.
5. Yaş derecelendirmesi: reklam = Evet.
6. Abonelik açıklaması: `store_assets/abonelik_aciklamasi.md`.
7. İnceleme notuna reklam açıklaması (ödüllü reklam Sor'da, paylaşımda kısa geçiş reklamı, Premium'da reklam yok, kişiselleştirilmemiş).
8. Add for Review → Submit for Review.
- Göndermeden önce TestFlight'ta denenmesi önerildi (henüz denenmedi): reklamla +1 soru geliyor mu
  (Supabase'de `ad_rewards`, `chat_usage.bonus`, `ad_ssv_log`), paylaşım reklamı + marka şeridi, klavye, Türkçe günlük metinler.

### Açık işler / kararlar
- Kullanılmayan eski `admob-reward` Edge Function canlıda duruyor; silmek için kullanıcıya sor.
- EmuFit'in iOS workflow'una yukarıdaki 3 düzeltme taşınmadı (ayrı iş).
- Takvim görselinde geçmiş olaylar (22 Kasım, 8 Aralık) görünüyor; ileride yenilenebilir.
- Kurallar: push yalnız kullanıcı deyince; paket değişikliği için sor; secret değerleri kullanıcı girer (bir kez Issuer ID'yi kullanıcı
  açıkça yapıştırıp "sen ekle" dedi, `gh secret set` ile eklendi); yarım özellik yok.

## Yeni oturuma hızlı başlangıç

- Kullanıcı başka bir Claude hesabından devam ediyor; bu dosya tek bilgi kaynağı.
- Supabase CLI: `npx supabase projects list` ile `emuastro` (ref `kdetlfanhyoezdjpyfli`) bağlı mı kontrol et;
  değilse kullanıcı `npx supabase login` + `npx supabase link --project-ref kdetlfanhyoezdjpyfli` yapmalı.
- SQL çalıştırma: `npx supabase db query --linked "..."` veya `-f dosya.sql`. Fonksiyon deploy: `npx supabase functions deploy <ad> --use-api`.
- Web önizleme: `flutter build web --release --no-web-resources-cdn --dart-define-from-file=supabase_config.json`
  (bulut oturumunda CDN kapalı olduğu için `--no-web-resources-cdn` gerekli); örnek fiyatlar için
  `--dart-define=PREVIEW_PRICES=true` ekle. Sonra `build/web` içinde `python3 -m http.server`. Ekran görüntüleri `ekran/`.
- (Eski kayıt) Güncel sürüm durumu için en üstteki BURADAN BAŞLA bölümüne bak.

Kullanıcıyla Türkçe, samimi konuşulur ("kral"). Kullanıcı App Store'a yayın hedefliyor:
yarım/"yakında" özellik kabul edilmez, her özellik ya tam çalışmalı ya hiç olmamalı.

## Proje

- Flutter/Dart Türkçe astroloji uygulaması (iOS + Android), ~8.500 satır. Ayrıntı: `README.md`.
- Konum: `C:\Users\cavus\Desktop\emuastro` (GitHub: kullanıcının hesabındaki `emuastro` reposu).
- Windows'ta uzun dosya yolları için repoda `core.longpaths=true` açık.

## Yapılanlar

1. **Repo indirildi**, masaüstüne klonlandı.
2. **Dart SDK uyumu:** Bilgisayardaki Dart 3.13.7 olduğu için `pubspec.yaml` içinde `sdk: ^3.14.0` → `^3.13.0` yapıldı.
   `flutter pub get` ve `flutter analyze` hatasız. Uygulama Chrome'da açılıyor (kullanıcı doğruladı).
3. **Supabase backend kuruldu** (kullanıcının yeni Supabase hesabı):
   - Proje: `emuastro`, ref `kdetlfanhyoezdjpyfli`, bölge Frankfurt (eu-central-1).
   - Repo CLI ile projeye bağlı (`npx supabase link` yapıldı; CLI yüklü değil, `npx supabase ...` ile çalışılıyor).
   - Anonim giriş açık, test edildi, çalışıyor.
   - `supabase/schema.sql` yüklendi: `profiles`, `gift_codes`, `chat_usage`, `push_tokens` tabloları + `match_contacts`,
     `find_user`, `create_gift_code`, `redeem_gift_code` fonksiyonları. Hepsi RLS'li.
   - `astro-chat` Edge Function yüklendi (`npx supabase functions deploy astro-chat --use-api`).
     Fonksiyona try/catch eklendi; hata olursa `{error, detail}` JSON döner.
4. **Uygulama ayarı:** `supabase_config.json` (URL + publishable anon key; gizli değil). Çalıştırma:
   `flutter run -d chrome --dart-define-from-file=supabase_config.json`
5. **KVKK/gizlilik metni** (`lib/screens/legal.dart` + İngilizcesi `lib/l10n.dart`):
   - "Saklama yeri" artık Supabase AB sunucularını anlatıyor.
   - Yeni "Yapay zekâ sohbeti" bölümü eklendi — şu an **Anthropic** yazıyor (aşağıya bakın, Gemini'ye göre değişecek).

Bu değişikliklerin hiçbiri commit/push edilmedi.

## 30 Kasım 2026 — 2. oturumda yapılanlar

- **Sohbet Gemini'ye çevrildi** ve deploy edildi (`gemini-3.6-flash`, olmazsa `gemini-3.5-flash-lite`; `GEMINI_MODEL` sırrıyla değiştirilebilir).
  İstemci `lang` gönderiyor. KVKK metni Google (Gemini) olarak güncellendi. **GEMINI_API_KEY henüz kayıtlı değil.**
- **Büyük hata düzeltildi:** tablolarda hiç GRANT yoktu → profil yazılamıyor, uygulama backend'i kapatıyordu, sohbet kotası işlemiyordu.
  `supabase/migrations_manual/001_grants.sql` uygulandı (sütun bazlı; `premium_until` istemciden yazılamaz — test edildi). `schema.sql`'e de eklendi.
- `create_gift_code` pgcrypto'yu bulamıyordu → `002_gift_code_fix.sql` (search_path'e `extensions`). Üret/kullan test edildi.
- **Hesap silme:** `delete-account` Edge Function (auth kullanıcısını siler, cascade). Ayarlar > "Hesabı ve tüm verileri sil" sunucuyu da siler,
  başarısızsa yerelde hiçbir şey silinmez; sonra tanıtım ekranına döner. Tarayıcıda uçtan uca test edildi.
- Profil artık tanıtım bitince ve profil düzenlenince eşitleniyor (eskiden yalnız açılışta, örnek "buket" profili gidiyordu).
- Kullanıcı adı sunucuda benzersiz kontrol ediliyor ("alınmış" hatası gösteriliyor).
- Yerel (sahte üretilebilir) hediye kodu yedeği kaldırıldı; kod yalnız sunucuyla.
- Backend URL/publishable key varsayılan olarak koda gömüldü (dart-define unutulursa uygulama yerel kalmasın).
- Onboarding 4/4 metni ("yalnızca bu cihazda") ve rehber/numara izin metinleri gerçeğe uygun yapıldı.
- Paywall'a Kullanım Koşulları (Apple standart EULA) + Gizlilik bağlantıları eklendi (`url_launcher`).
- Android: release manifest'e INTERNET izni eklendi. iOS: yalnız iPhone (TARGETED_DEVICE_FAMILY=1), yalnız dikey,
  `ITSAppUsesNonExemptEncryption=false`, `CFBundleLocalizations` tr/en. Uygulama dikey kilitli.
- Edge Function'lara CORS eklendi (web önizleme için).
- `flutter analyze` (lib) temiz, `flutter test` 5/5 geçiyor. `.claude/launch.json`: `flutter build web` sonrası build/web'i 8099'da sunar.

## 30 Kasım 2026 — 3. oturumda yapılanlar

- **GEMINI_API_KEY kaydedildi** (kullanıcı ilk önce yanlışlıkla Emuprompt projesine bakıyordu; emuastro'ya eklendi). Sohbet uçtan uca çalışıyor:
  sunucu testi + uygulama içinden test edildi.
- Sohbet talimatı genişletildi: astrolog kimliğiyle **her konuda** cevap veriyor (aşk, iş, günlük dertler…), hiçbir soruyu geri çevirmiyor,
  uygun yerde haritaya bağlıyor; sağlık/hukuk/yatırımda uzmana yönlendirir, kriz durumunda 112 önerir.
- **İlk sürümde Premium ve hediye kodu gizlendi** (kullanıcı kararı; güncellemeyle gelecek). Tek bayrak: `lib/data/sample.dart` →
  `kPaidFeatures = false`. Kapalıyken `premium` her zaman true (tüm rapor/araçlar açık), satın alma ekranına giriş yok,
  Ayarlar'da Premium satırı, İlişkiler'de hediye bölümü, sohbetteki "Premium/Ücretsiz plan" etiketi, profil kartındaki Premium metni,
  ana sayfadaki kilit simgesi ve 7 günlük seri ödülündeki "24 saat Premium" gizli. Onboarding/numara metinlerinden "hediye" çıkarıldı.
- Sohbet sınırı herkes için **günde 3** (`kFreeDailyQuestions`; sunucuda `FREE_LIMIT = 3`, deploy edildi).
- Hata düzeltildi: sunucu üzerinden sorulan sorularda yerel sayaç artmıyordu ("3 hakkın kaldı" sabit kalıyordu).
- Testler güncellendi (5/5 geçiyor), `flutter analyze lib` hata yok.
- Premium'u geri açmak için: satın alma doğrulamasını kur → `kPaidFeatures = true` yap → sunucuda limitleri gözden geçir.

## 30 Kasım 2026 — 3. oturum (devam): yayın hazırlığı

- `codemagic.yaml` diğer Emu uygulamalarıyla aynı düzende: Codemagic'te kayıtlı **"EmuFit ASC"** anahtarı, `$BUILD_NUMBER`,
  Flutter 3.47.8, obfuscate, TestFlight'a gönderim. `docs/privacy.html` + `docs/index.html` (GitHub Pages için).
- `ios/Runner/PrivacyInfo.xcprivacy` eklendi (ad, kullanıcı id, telefon hash, sohbet içeriği, doğum bilgisi; tracking yok; UserDefaults CA92.1).
- İzin metni İngilizce/Türkçe: `ios/Runner/{en,tr}.lproj/InfoPlist.strings` (pbxproj'a eklendi, knownRegions'a `tr`).
- Supabase'deki 12 anonim test kullanıcısı silindi (cascade ile profiller/kota temiz), eski `ANTHROPIC_API_KEY` silindi.
- Eski `emuastro/` alt klasörü silindi. Doğum saati seçici 24 saat; profil düzenleme hata mesajı çevrildi.
- Hepsi GitHub'a push edildi (dal `claude/emuastro-astrology-app-5ndtcu`).
- Kullanıcıda kalan: App Store Connect kaydı (paket `com.emuastro.app`), Codemagic'te profil getirme + repo ekleme, GitHub Pages.

## 1 Aralık 2026 — App Store'a gönderildi

- Paket kimliği `com.emuastro.app`. Codemagic (EmuFit ASC) ile derlendi, TestFlight'a yüklendi.
- App Store Connect: App Information (ad "EmuAstro: Astroloji ve Harita", Lifestyle/Entertainment, yaş 13+ override),
  ücretsiz, App Privacy yayınlandı (Name, Phone, Other User Content, User ID, Other Data; takip yok),
  açıklama/anahtar kelime/destek URL, 7 ekran görüntüsü (`store_assets/iphone_6.3`, `iphone_6.9`; 1.2.1 için yenilendi), review notu.
- **Waiting for Review.** Manuel yayın seçili: onay gelince "Release This Version".
- Sonraki: ret gelirse düzelt; v1.1'de Premium (RevenueCat → `kPaidFeatures = true`), Android imza + Play Store.

## 5 Aralık 2026 — v1.1.0 güncellemesi (yayındaki uygulamaya güncelleme)

- **Açılış (splash) EmuEzan ile aynı dil:** `lib/screens/intro.dart`. Logo üç katmana ayrıldı (`assets/brand/layer_emu|arc|word.png`):
  önce EMU harfleri, sonra altın yay soldan sağa çizilir, en son "Astro"; altta ince yükleme çubuğu. Native açılış rengi `#3D1E5E`
  (Android `launch_background.xml`, iOS `LaunchScreen.storyboard`).
- **Saat seçici Apple Alarm tarzı:** `lib/widgets/pickers.dart` → `pickTime` (sonsuz dönen 24 saat/dakika tekerleği, seçim bandı).
- **Takvim premium + Türkçe/İngilizce:** `pickDate` (noktalı büyük tarih kartı, ay gezintisi/kaydırma, yıl ızgarası). Tüm
  `showDatePicker/showTimePicker` kullanımları bunlarla değişti.
- **Kartlar basılabilir:** `Pressable` (basınca küçülme + titreşim) ve `showCardSheet` (`lib/widgets/common.dart`). Uzak dur kartı,
  ritim destesi (öndeki → detay, arkadaki → öne), pusula dosyaları, yıldız kardeşleri, Ay kartı, haftalık sütunlar, koleksiyon rozetleri,
  doğum kaydı.
- Renkler önce tek aileye (mor) çevrildi, kullanıcı beğenmedi → **eski renklere geri dönüldü** (kırmızı, altın, yeşil, mavi kartlar; pembe kutu).
- **Kutu açılınca** kapak açılır, öneri kartı kutunun İÇİNDEN yükselir (alt kısmı ön yüzün arkasında); üstte yer ayrılır, başlığa taşmaz; karta dokununca tüm öneriler.
- Sürüm `1.1.0` (build numarası Codemagic `$BUILD_NUMBER`). Kullanıcı verisi anahtarları değişmedi (güncellemede veri korunur).
- Uzak daldaki 3. oturum işleriyle birleştirildi (kPaidFeatures=false, Gemini sohbet, App Review düzeltmeleri korundu).

## 5 Aralık 2026 (devam) — Günün kartları (kutu açılışı)

- Kullanıcı referans videosu gönderdi (kutu → kapalı kartlar → tek tek çevirme → desteye koyma). Aynısı değil, benzer ve daha zengin
  sürüm yapıldı: `lib/screens/daily_cards.dart`.
  - Profil'deki kutuya ya da Ana Sayfa'daki "Günün 5 kartı seni bekliyor" bandına dokununca açılır (Shell'in en üst katmanı,
    `dailyCardsOpen` ValueNotifier; ayrı rota değil).
  - Yıldızlı gece arka planı (parıldayan yıldızlar), kutu büyür ve kapak katlanır, 5 kart üst ağızdan çıkıp **yelpaze** şeklinde dizilir.
  - Kart sırtı EmuAstro'ya özel (altın zodyak çarkı, yıldız, takımyıldız noktaları, noktalı numara).
  - Karta dokun → 3B çevrilir ve büyür: kategori, skor, etiket, **yorum cümlesi** (`cardInsight`), 7 günlük eğilim. Tekrar dokun → yerine.
  - 5/5 → "Destene ekle"; `app.openBox()` ile gün kaydedilir; o gün tekrar açılınca kartlar açık gelir.
- Skor kategorileri 3'ten 5'e çıktı: Şans ve akış, Zihin ve odak, Enerji ve beden, **Duygusal denge**, **Aşk ve bağ**
  (`_scoreCatsTr`, İngilizcesi de var). Ana Sayfa destesi 5 kartlı.
- Web'de görülen "ekran kayboluyor" hatası: Stack'teki tüm çocuklar konumlu olunca Stack 0×0'a küçülüp her şeyi kırpıyordu →
  `StackFit.expand`. Kutu kapağı artık negatif ölçeğe girmiyor.
- Renkler eski hâlinde (kullanıcı tek renk ailesini istemedi).
- **Desteye kayarak gelme:** "Destene ekle" → kartlar toplanır, ekran kapanır, `deckArrival` artar → Shell Ana Sayfa'ya geçer,
  ritim destesine kaydırılır (`Scrollable.ensureVisible`), kartlar arkadakiler önce olmak üzere yukarıdan dönerek süzülüp oturur (`_arrival`).
- Sonra kullanıcı isteğiyle taş renkleri: kırmızılar **bordo**, yeşiller **zümrüt**, yeni **oniks** (siyah inci) paleti; altın ve safir (navy) kaldı.
  Günün kartları/ritim destesi: altın, safir, zümrüt, oniks, bordo. Pusula: zümrüt, altın, bordo, oniks.

## 5 Aralık 2026 (devam) — v1.1 özellik paketi (Premium kilidi KAPALI, yolu hazır)

Kullanıcı kararı: tüm yeni özellikler şimdilik herkese açık; Premium bir sonraki güncellemede.
- **Premium yolu:** `lib/data/sample.dart` → `enum PremiumFeature` + `app.can(feature)` (kPaidFeatures=false iken hep true).
  Girişler zaten `app.can(...)` ile korunuyor; false dönerse `openPremium`. Önerilen Premium listesi: tam rapor, uygun gün, 12 ay,
  ayrıntılı uyum, PDF, saatlik plan, ay ritüelleri, retro rehberi, partnerle günlük uyum, haftalık bülten, doğum saati, kart sırtı temaları.
  Sohbet önerisi: ücretsiz 3 / Premium 20 (karar bekleniyor). Satın alma: RevenueCat + webhook → `premium_until`; hediye yerine Apple Offer Codes.
- **Yeni motor** `lib/astro/extra.dart`: gezegen saatleri + gün doğumu/batımı (`hourlyPlan`), ay döngüleri (`lunations`, `lunationRitual`),
  retro dönemleri (`retroPeriods`, `retroAdvice`, `ongoing`), partnerle günlük uyum (`partnerToday`), haftalık özet (`weekly`),
  doğum saati düzeltici (`rectifyQuestions`, `rectify`), davet kodu (`inviteCode`/`decodeInvite`, "EA-…" base64url).
- **Yeni ekranlar** `lib/screens/sky_tools.dart`: Saat saat günün, Ay takvimi ve ritüeller, Retro rehberi, Haftalık bülten, Doğum saatini bul.
  Profil > Araçlar'da 9 bant; Ana Sayfa'da haftalık şeridin altında "Saat saat bugün" ve "Haftalık bülten" düğmeleri.
- İlişki raporunda **"Bugün aranız"** kartı (her gün yenilenir).
- **Bildirimler:** pazartesi 09:30 haftalık bülten, dolunay/yeniay akşamı 20:00 ritüel, retrodan 2 gün önce 10:00 (+ eskiler).
- **Kart sırtı temaları:** Gece, Zümrüt, Oniks, Bordo (Ayarlar > Kart sırtı; `app.cardBack`).
- **Seri ödülleri:** 7'nin katları + 30 ve 100 gün özel rozet.
- **Davet kodu:** Hızlı uyum testi > "Kodumu paylaş / Kod gir" (doğum saati ve yeriyle tam uyum).
- **Hikâyede paylaş:** Günün kartlarında açık kart yıldızlı arka planla dikey görsel olarak paylaşılır.
- Testler: `test/extra_test.dart` (saatlik plan, 24 Kasım İkizler dolunayı, retro sırası, davet kodu, doğum saati) — toplam 13 test geçiyor.
- Yapılmayan: ana ekran widget'ı (yerel iOS/Android kodu; cihazda test gerekir).

## Yapılacaklar (sırayla)

1. ~~GEMINI_API_KEY~~ ✅ tamam. Eski `ANTHROPIC_API_KEY` sırrı silinebilir.
2. **Premium satın alma (v1'de gizli, güncellemeyle gelecek — artık yayın engeli değil):** Satın alan kullanıcı sunucuda premium değil (sohbet 1/gün kalır) ve abonelik bitince
   uygulamada premium kapanmıyor (`purchased` hiç false olmuyor). Öneri: RevenueCat + webhook Edge Function → `premium_until`. Kullanıcı kararı bekleniyor.
3. **Hediye kodu → Apple 3.1.1 riski:** Kendi kod sistemiyle premium açmak reddedilme sebebi olabilir. Seçenek: v1'de kaldır ya da Apple Offer Codes. Karar bekleniyor.
4. Gizlilik politikası için herkese açık bir URL gerekli (App Store Connect zorunlu) — ör. GitHub Pages.
5. iOS derleme için Mac/Xcode veya bulut CI (Codemagic vb.) + Apple Developer hesabı (yıllık 99$). Android için release imza anahtarı (şu an debug).
6. Temizlik: eski klon `emuastro/` alt klasörü (analizde hata üretiyor) silinmeli — kullanıcı onayı bekleniyor. `supabase/.temp/` gitignore.
   Auth'ta 9 anonim test kullanıcısı + 1 test profili ("t2") var; silinebilir.
7. Küçükler: Info.plist izin metni yalnız Türkçe; onboarding saat seçici web'de 12 saat (AM/PM) gösteriyor; `updateProfile` hata mesajı çevrilmemiş.
8. Değişiklikler commit edilmedi.

## Notlar

- Supabase CLI eski bir hesapta da oturum açmıştı; şu an yeni hesapta (projeler listesinde yalnız `emuastro` var).
  Yanlış projeye işlem yapmamak için `npx supabase projects list` ile kontrol et.
- KVKK metni taslak; yayından önce hukukçu bakmalı.

## Son durum (4 Aralık 2026)

- 1.0, 2.1 "Information Needed" ile reddedildi. İlk ekran kaydı PREMIUM yazıları gösterdiği için kullanılamıyor.
- Push edilenler: okunurluk düzeltmeleri (20be52d), sohbet bekleme balonu ve çift gönderim engeli, ana sayfa desteleri parmağı izliyor (6d673f2).
- Sıradaki: Codemagic'te yeni build → TestFlight → uygulamayı silip yeniden kur → ekran kaydı (açılıştan hesap silmeye kadar) → video Downloads'a.
  Sonra videoyu sıkıştır (ffmpeg 720p crf26), karelerde ücretli ifade ara. ASC'de build'i değiştir, Notes ve video ekle, Resubmit.

## Yayında (5 Aralık 2026)

- EmuAstro 1.0 App Store'da onaylandı ve yayına alındı (ikinci gönderimde, ekran kaydı + 6 maddelik not + Resolution Center cevabı ile).
- Sıradaki (1.1): Premium (RevenueCat + sunucuda premium_until), hediye kodu kararı, Android imza + Play Store. Çin anakarası kapalı tutulmalı (AIGC/güvenlik belgesi gerekir).

## Saat/tarih seçiciler EmuFit gibi (05.12.2026)
- `lib/widgets/pickers.dart` yeniden yazıldı: EmuFit `EmufitWheelTimePicker` dili — koyu buzlu cam panel, ✕/✓ yuvarlak düğmeler, ortalanmış başlık, ListWheel tekerlekler + mor bant.
- `pickTime`: saat|dakika sonsuz tekerlek. `pickDate`: gün|ay adı|yıl tekerlekleri (gün sayısı aya göre). İmzalar aynı, çağrı yerleri değişmedi.

## 1.1 yayında, 1.2 Premium yazıldı (7 Aralık 2026)

### Yayın durumu
- 1.1 (v1.1 özellik paketi, tekerlek seçiciler, PDF şablonu) onaylandı ve yayına alındı.
- Sonraki gönderimlerde ASC'de "Version Release → Automatically release after approval" seçilsin.
- Çin anakarası Pricing and Availability'den kapalı tutulmalı (AIGC/güvenlik belgesi istiyor).
- `test/extra_test.dart` ay döngüsü testi Türkiye saatinde kırılır (dolunay 25'ine düşüyor), UTC'de (Codemagic) geçer. Kod hatası değil.

### Premium (commit fc21fb1): kod hazır, kurulum yapılmadı
Kullanıcı kararları: aylık + yıllık + 3 gün deneme; sohbet ücretsiz 3 / Premium 10; hediye kodu kaldırıldı.
- `kPaidFeatures = true`, `kPremiumDailyQuestions = 10` (lib/data/sample.dart).
- `lib/screens/premium.dart`: `Store` sınıfı (purchases_flutter 12). app_user_id = Supabase kullanıcı kimliği.
  Entitlement kimliği `premium`. Offering `current` içinde `monthly` ve `annual` paketleri okunur.
  Deneme metni ürünün introductoryPrice'ından gelir.
- Sohbet hakkı yalnız gerçek abonelikle (`purchased`) artar; seri ödülü (24 saat) sohbet hakkını artırmaz.
- Hediye kodu istemciden ve testten silindi; sunucuda `003_premium.sql` RPC'leri ve tabloyu düşürür.
- Sunucu: `supabase/functions/revenuecat-webhook` (RevenueCat API'den aboneyi doğrular, `profiles.premium_until` yazar),
  `astro-chat` sınırı 3/10, `supabase/migrations_manual/003_premium.sql`.
- Gizlilik: docs/privacy.html ve uygulama içi metne "Satın almalar" + RevenueCat eklendi.
- Web'de denendi: kilitli araç satın alma ekranını açıyor. Planlar yalnız iPhone'da görülebilir.

### Yapılacaklar (sırayla)
1. **App Store Connect → EmuAstro → Subscriptions:** abonelik grubu "EmuAstro Premium",
   iki ürün: `emuastro_premium_monthly` (1 ay) ve `emuastro_premium_yearly` (1 yıl). Fiyat, TR/EN ad ve açıklama,
   inceleme ekran görüntüsü. Yıllığa (istenirse aylığa da) Introductory Offer: Free, 3 days.
   Paid Apps Agreement imzalı ve banka/vergi bilgisi tamam olmalı.
2. **RevenueCat:** yeni proje "EmuAstro", iOS uygulaması `com.emuastro.app` + App Store Connect In-App Purchase anahtarı
   (diğer Emu uygulamalarındakiyle aynı yöntem). Ürünleri içe aktar, entitlement `premium` oluştur ve iki ürünü bağla,
   Offering `default` (current) içine Monthly ve Annual paketleri.
3. **Codemagic:** EmuAstro uygulaması → Environment variables → grup `emuastro_yayin`,
   `REVENUECAT_IOS_KEY` = RevenueCat public iOS anahtarı (`appl_…`, sk_ değil), Secure. Grup yoksa build "Yayın ayarları" adımında durur.
4. **Supabase (proje kdetlfanhyoezdjpyfli):** CLI şu an başka hesaba (EmuYuva) bağlı; EmuAstro hesabıyla `npx supabase login`, sonra `npx supabase link --project-ref kdetlfanhyoezdjpyfli`.
   - `npx supabase db query --linked -f supabase/migrations_manual/003_premium.sql`
   - Sırlar (kullanıcı kendisi girer, Claude görmez): `REVENUECAT_WEBHOOK_AUTH` (rastgele uzun bir değer), `REVENUECAT_SECRET_API_KEY` (RevenueCat sk_ anahtarı).
   - `npx supabase functions deploy revenuecat-webhook --use-api --no-verify-jwt` ve `npx supabase functions deploy astro-chat --use-api`
5. **RevenueCat → Integrations → Webhooks:** URL `https://kdetlfanhyoezdjpyfli.supabase.co/functions/v1/revenuecat-webhook`,
   Authorization başlığı = `REVENUECAT_WEBHOOK_AUTH` ile aynı değer. Test olayı gönder, 200 dönmeli
   (app_user_id UUID değilse 200 + users:0 döner, normal).
6. pubspec sürümünü 1.2.0 yap, push, Codemagic build.
7. TestFlight'ta Sandbox hesabıyla: planlar ve fiyat görünüyor mu, deneme metni, satın alma, geri yükleme, iptal sonrası,
   sohbet 10 soru (sunucu premium_until ile), hesap silip yeniden açınca geri yükleme.
8. ASC 1.2: aboneliklerin ikisini de sürüme ekle ("In-App Purchases and Subscriptions" bölümü), Notes'a satın alma akışı ve
   Sandbox ile test edilebildiği bilgisini ekle, ekran kaydına satın alma ekranını koy (2.1 dersleri için memory'ye bak).

## 7 Aralık 2026 — Çocuk, davet ödülü, hızlı açılış
- İlişkiler: 3 sekme (Arkadaşlar · Ruh Eşi · Çocuk), segment taşması düzeldi. `Friend.child`; çocuk raporu `childSections` (tools.dart).
- Arkadaşına öner: `lib/screens/referral.dart`, sunucu `004_referral.sql` (uygulandı): `profiles.ref_code`, `bonus_until`,
  `referrals`, RPC `my_ref_code` / `redeem_ref_code` (bir kez, kendi kodu olmaz, hesap ≤7 gün). Davet eden +24 saat (`bonus_until`,
  webhook'un `premium_until`'ini ezmez). `astro-chat` bonus_until'i de Premium sayar (deploy v13). Web'de uçtan uca test edildi.
- Eski doğum bilgisi kodu "Uyum kodu" oldu (karışmasın).
- Açılış: Backend/Notifications/profil eşitleme artık runApp'i beklemiyor; splash 2,6 sn → 1,5 sn. Uygulamaya dönünce profil eşitlenir.
- Bekleyen: "hediye coin" ve "raporları geliştirme" için kullanıcıdan ayrıntı.

## 8 Aralık 2026 — Arayüz cilası, yıldız haritası, hızlı sohbet (YAPILDI, COMMIT EDİLMEDİ)
Kural: uygulamanın dışına çıkma; renk/font değiştirme, mevcut `C.*`, `T.*`, `Pearl`, `Sprite` ile çalış. Önizleme her zaman
telefon boyutu (375×812). Web önizleme: `flutter build web --release`, sonra `.claude/launch.json` "emuastro-web" (port 8099).
Tarayıcı eski main.dart.js'i önbellekten açabiliyor: sayfada `fetch('/main.dart.js',{cache:'reload'})` sonra yenile.

Yapılanlar (hepsi web'de telefon görünümünde kontrol edildi):
- Ortak alt sayfa parçaları `lib/widgets/common.dart`: `EmuSheet`, `SheetGroup`, `SheetRow`, `SheetButton`; `showCardSheet` yenilendi
  (kapat düğmesi, tarih, bölümler panel kartlarında) — "Bugün uzak dur" ve diğer kart detayları bunu kullanır.
- Sor: "Bugün için X soru hakkın var." (önceden sayı en fazla 9 gösteriyordu, düzeldi).
- astro-chat (`supabase/functions/astro-chat/index.ts`): Gemini düşünme kapalı (`thinkingLevel: minimal`, 400 dönerse onsuz tekrar),
  maxOutputTokens 700, profil + günlük sayaç paralel okunuyor. **SUNUCUYA DEPLOY EDİLMEDİ** (aşağıya bak).
- İlişkiler: segment çubuğu yukarı alındı, başlığın üstüne binmiyor.
- Arkadaş/partner/çocuk ekle formu (`birthForm`, friends.dart) yeni tasarım; parametreler: sprite, kicker, subtitle, warning, birthLocked.
- Profil düzenle: "ayda bir kez değiştirilebilir" uyarısı; hak dolduysa tarih/saat/yer kilitli, sonraki tarih yazıyor.
  Profil > Doğum kaydım kartında da aynı uyarı; etiketler "DOĞUM SAATİ / DOĞUM YERİ".
- Arkadaşına öner (referral.dart) yeni tasarım: kod kartı, Paylaş/Kopyala, "Nasıl çalışır?" 3 adım, kod girme alanı.
- Bildirimler (home.dart `_notificationsSheet`): Bugün (ritim, uzak dur) + Gökyüzü takvimi, dokununca olay açılır.
- Haftalık bülten (sky_tools.dart WeeklyScreen): tema kartı + 7 günlük grafik, en iyi günler, gökyüzü olayları.
- Yıldız haritası (yeni `lib/screens/star_map.dart`): büyük üçlü, çark, element dengesi, gezegen tablosu (burç/derece/ev/R), açılar.
  Girişler: Ana sayfadaki "Yıldız haritan" kartı ve Profil'deki büyütme ikonu. (`wheel.dart` içindeki `planetSprite` artık public.)
- Kart desteleri (Günün ritmi, Bugünün pusulası): arkadaki kartların yazısı da çiziliyor; hangi yöne kaydırılırsa kaydırılsın
  önün hemen arkasında görünen kart (sıradaki) gelir; yazılar büyütüldü.
- Günün kartları (daily_cards.dart): kartlar `Builder(key: ValueKey('cardB$i'))` ile anahtarlandı — keskin geçişin asıl sebebi buydu;
  animasyon 0,7–0,8 sn; açık kart varken başka karta basınca yer değiştirir; yazılar büyük.
- Doğum Dosyan: sağ üstte "Dosyayı aç ›", noktalar yerine ilerleme çubuğu, basınca içe gömülür.
- Önümüzdeki 12 ay (tools.dart YearForecast): üstte 3 sayı (destekleyici/zorlayıcı/sakin ay), her ay tam genişlik kart + ton etiketi.
- Kişisel haritan / Tüm rapor (detail.dart): mor başlık kartı (büyük üçlü, X/15 çubuğu), bölümler önizlemeli açılır paneller, Premium kartı.
- Profil > Ayarlar: liste kartı (Premium, Bildirimler, Dil, Görünüm, Hesap ve gizlilik) + "Tümü".
- Dil/tema değişince uygulama yeniden başlamıyor (main.dart: MaterialApp key kaldırıldı, tüm elementler yeniden çiziliyor); aynı sayfada kalır.
- Metin: Premium kartında "günde 10 soru"; "AYARLAR" İngilizce'de "SETTINGS".

Testler: `flutter test` → yalnız eski ay testi (extra_test.dart, Türkiye saatinde) kırmızı, değişikliklerle ilgisi yok. `flutter analyze` hatasız.

## SIRADAKİ ADIMLAR
1. **Supabase giriş:** CLI 403 veriyor (EmuAstro'ya yetkisiz hesap). `npx supabase login` (EmuAstro hesabı), sonra
   `npx supabase link --project-ref kdetlfanhyoezdjpyfli` ve `npx supabase functions deploy astro-chat --use-api`.
   Ardından bir soru sorup yanıt süresini ölç; Gemini `thinkingLevel` hatası loglarda var mı bak (Supabase > Functions > Logs).
2. Kullanıcı isterse commit + push (sadece "Push et" deyince). Sonra Codemagic build (sürüm 1.2.0+3; yeni build için +4 yap).
3. TestFlight'ta 1.2 kontrolleri: Sandbox satın alma, deneme metni, geri yükleme, sohbet 10 soru, yeni ekranlar telefonda
   (özellikle harita çarkındaki burç simgeleri — web'de kutu görünüyor, yazı tipi kaynaklı olabilir).
4. ASC 1.2 gönderimi: abonelikleri sürüme ekle, Notes (satın alma akışı + Sandbox), satın alma ekranlı ekran kaydı, otomatik yayın.
5. YAPILDI: Profil üstündeki Premium kartı Premium aktifken "PREMIUM AKTİF · Tüm raporun açık" yazıyor. pubspec 1.2.0+4.
6. Sonra: 1.3'te ödüllü reklam; Android/Play Store.
## 8 Aralık 2026 (devam) — Supabase deploy + sohbet hızlandı
- Supabase CLI artık EmuAstro hesabında, proje bağlı. 003_premium.sql, revenuecat-webhook ve sırlar (REVENUECAT_*) zaten kuruluymuş.
- **astro-chat deploy edildi.** Ölçüm: süre neredeyse tamamen Gemini'den geliyordu (gemini-3.6-flash 5–14 sn).
  Model sırası `gemini-3.5-flash-lite` → `gemini-3.6-flash` yapıldı: **~1,5 sn**, cevap kalitesi iyi. Yanıtta `meta` (model + ms) alanı ve loglarda süre var.
- Sohbet: "Önceki sorular ve cevapları" paneli (chat.dart) — ekranda yalnız bu oturumun soruları. COMMIT EDİLMEDİ.
- Soru hakkı istemcide sunucuyla aynı: `purchased || bonusActive` → 10, değilse 3 (seri ödülü 24 saat hakkı artırmaz).
- Sıradaki: commit + push (kullanıcı isterse), Codemagic build 1.2.0+4, TestFlight Sandbox kontrolleri, ASC 1.2 gönderimi.
- **Sohbet doğruluğu:** `chatSummary` (lib/services/backend.dart) artık 3 bölüm gönderiyor: DOĞUM HARİTASI, BUGÜNÜN GÖKYÜZÜ
  (günün gerçek gezegen konumları + kişinin hangi evinden geçtiği, Ay evresi), BUGÜN HARİTAYA ETKİLER (transitHits ilk 6) + 5 skor.
  astro-chat talimatına "transiti yalnız BUGÜNÜN GÖKYÜZÜ'nden söyle, uydurma" kuralı eklendi, deploy edildi. Test: Güneş Yay/4. ev,
  Satürn Koç retro/7. ev doğru söyleniyor. (Eskiden transit gönderilmiyordu, model doğum Güneşi'ni transit sanıyordu.) COMMIT EDİLMEDİ.

## 8 Aralık 2026 (devam) — 1.2 ret riskleri düzeltildi
- **Davet ödülü artık Premium değil (Apple 3.1.1):** davet eden "Elçi" rozeti kazanır (`badges` içinde `elci`, `app.invites`),
  Premium/24 saat yazıları referral.dart ve relations.dart'tan kalktı. Sunucu: `005_referral_badge.sql`
  (redeem_ref_code artık bonus_until yazmaz, yeni RPC `my_invite_count`). **005 sunucuya uygulandı ve test edildi** (kod kullanılınca sayaç 1 oldu, bonus/premium verilmedi; tekrar ve kendi kodu reddedildi).
- **Yapay zekâ onayı (Apple 5.1.2(i)):** Sor'da ilk soruda bir kez onay penceresi (chat.dart `_askConsent`, `app.aiConsent`):
  Google Gemini'ye soru + harita özeti gider, isim/telefon gitmez, Google kullanabilir, hatalı olabilir. Web'de denendi.
- Web önizleme portu 8123'e alındı (8099'da eski bir süreç takılı).
- ASC 1.2 gönderiminde: iki aboneliği sürüme ekle, App Privacy'ye Purchase History ekle, ekran kaydında satın alma + onay penceresi görünsün.

## 9 Aralık 2026 — 1.2.0 ret (3.1.2) ve yeniden gönderim
- 1.2.0 (build 15) otomatik ret: açıklamada EULA bağlantısı yoktu. Kod değişmedi.
- Türkçe açıklamanın sonuna abonelik bilgisi + Kullanım Koşulları (Apple standart EULA) + Gizlilik
  (https://halilcuneytturhan.github.io/emuastro/privacy.html) eklendi. Uygulamanın tek dili Türkçe.
- Apple'a cevap yazıldı, Update Review → Resubmit yapıldı. **İncelemede bekleniyor.**

## 10 Aralık 2026 — Onboarding yenilendi, doğum saati bilinmeyenler için dürüst harita (1.2.0+6)
- **Onboarding (lib/screens/onboarding.dart):** adım geçiş animasyonu, üstte geri oku + ilerleme çubuğu + 1/5 sayacı,
  ikonlu başlıklar, isimde canlı selamlama, tarihte canlı Güneş burcu kartı, gizlilikte 3 güven maddesi + onay kartı,
  tam genişlik buton. Sonunda "Haritan hazırlanıyor" ekranı (harita gerçekten orada hesaplanır, ~3,5 sn), ana sayfaya
  yumuşak geçiş (main.dart AnimatedSwitcher).
- **Doğum saati bilinmiyor:** `Profile.timeKnown` (kaydedilir), `BirthData.timeKnown`. `Chart.shownSign` bilinmeyen
  Yükselen / o gün burç değiştiren Ay için "—" verir; `Chart.moonSigns` (1 ya da 2 burç), `Chart.topicHouse` (saat yoksa
  ev yerine burcun doğal teması). Rapor 8 bölümde burç temelli metne geçer (`_reportNoTime`), Ay belirsizse iki ihtimal
  yazılır; takvim/yeniay/retro metinleri ev yerine tema kullanır; skor ve saatlik plan Yükselen'i saymaz; çarkta ev
  çizgileri gizli; yıldız haritasında AC satırı ve ev numaraları gizli; sohbet bağlamı yapay zekâya Yükselen/ev
  dememesini söyler; rapor başında bilgi şeridi. Saati bilinen kullanıcının tüm metinleri birebir aynı (karşılaştırmalı test).
- **Arkadaş/partner/çocuk formu ve Profil düzenleme:** "Saati bilmiyorum" anahtarı (birthForm boş saat döndürür).
- **Sunucu:** `supabase/migrations_manual/006_birth_time_known.sql` (profiles.birth_time_known). İstemci bu sütunu ayrı,
  hatası yutulan bir çağrıyla yazar. **006 sunucuya uygulandı (10 Aralık)**: sütun boolean, varsayılan true,
  authenticated için INSERT/UPDATE yetkisi var; mevcut 35 profilin hepsi true. Not: bilgisayardaki Supabase CLI
  başka hesaplara da girip çıkıyor; komuttan önce `npx supabase projects list` ile emuastro'nun bağlı olduğunu kontrol et.
- **Ay döngüsü düzeltmesi:** dolunay/yeniay anı 6 saatlik adım yerine ikiye bölmeyle dakikasına kadar bulunuyor
  (önceden Türkiye saatinde 24 Kasım dolunayı 25'ine düşüyordu; extra_test artık geçiyor).
- Gerçek cihazda denenmedi: burç sembolleri (♑) iOS'ta emoji gibi çıkıyor mu, isim ekranında klavye düzeni.
- 10 Aralık: astro-chat talimatı — cevap uzunluğu mesaja göre (teşekkür/onaya 1-2 cümle, basit soruya 2-4, ayrıntılıya ≤150 kelime);
  mesaj türüne anlamına bakarak karar verir, noktalama/yazım hatasına takılmaz. Deploy edildi ve test edildi.
- **Saat bulucu (10 Aralık, sky_tools.dart `RectifyScreen`, `openRectify`):** artık ÜCRETSİZ (PremiumFeature.rectify
  enum'dan silindi; Profil'de "ÜCRETSİZ" etiketi; Premium sayfasındaki "doğum saati bulucu" maddesi çıkarıldı →
  ASC'deki abonelik açıklamasında da geçiyorsa silinmeli). Yeni akış: giriş (nasıl çalışır, tarih/yer, e-Devlet notu) →
  4 soru tek tek (ilerleme çubuğu, A–D kartlar, seçince ilerler) → sonuç kartı (uyum %, saat aralığı, "Bu aralıktan saat
  seç", aralığın ortasından açılır) + 2 olasılık + yeniden yanıtla → "Haritan güncellendi". Rapor şeridinde ve yıldız
  haritasında "Saatini birlikte bulalım" bağlantısı. Saati bilinmeyen biri ilk kez saat eklerken aylık değişiklik
  sınırına takılmaz (`updateProfile` firstTime). Widget testi: `test/rectify_screen_test.dart`.
- **Build durumu:** 10 Aralık işleri (onboarding, saat bilinmiyor, saat bulucu) yalnız kodda; App Store'a yeni build
  gerekiyor. 1.2.0 hâlâ incelemede → onaylanırsa sürümü 1.2.1 yap (onaylı sürüm numarası tekrar gönderilemez),
  reddedilirse 1.2.0 ile yeni build gönder. Önce `docs/cihaz_testi_1.2.0+6.md` listesi gerçek cihazda geçilmeli.

## Sıradaki sürüm için karar (10 Aralık)
- **Saat bulucu ara çözüm (1.2.1 ya da sonrası):** sorular + en olası Yükselen herkese açık kalsın; saat aralığı,
  diğer olasılıklar ve "Bu aralıktan saat seç" adımı Premium olsun (Premium değilse o kısım kilitli kart + Premium sayfası).
  Yapılırken: Premium sayfasına madde geri eklenmeli, ASC abonelik açıklaması güncellenmeli, `rectify_screen_test`
  Premium/değil iki durumu da test etmeli. 10 Aralık build'i ücretsiz haliyle çıkıyor.
- 1.2.0 onaylandı, Ready for Distribution; abonelikler (aylık/yıllık) yayında. Mağazaya yayılması birkaç saat sürdü (önce 1.1 indi).
  Sıradaki: canlıda gerçek satın alma/geri yükleme kontrolü, sonra 1.3 (ödüllü reklam), Android/Play Store.

## 10 Aralık 2026 — Premium öne çıkarıldı (commit dbba580, 1.2.1'e girecek)
- Tanıtım sonu (onboarding.dart `_PrepareScreen`): harita hazır olunca Premium değilse teklif kartı (15 bölüm, kilitli
  Aşk dili/Kariyer kodu/Gölge yönler, günde 10 soru) + `Store.ctaLabel()` ("3 gün ücretsiz dene"; deneme yoksa "Premium'u gör")
  + her zaman görünen "Şimdilik geç".
- Sor (chat.dart): hak bitince popup yerine sohbet içinde kart ("Sorun yarım kalmasın"); soru balonu kalır, Premium alınırsa
  soru kendiliğinden yeniden sorulur. Hak 0 iken Sor açılınca da kart görünür.
- Rapor (detail.dart): kilitli bölüme dokununca ilk cümle okunur, devamı bulanık + "Tamamını oku".
- Ana sayfa (home.dart `_TomorrowCard`, Bugün uzak dur'un altında): "Yarın için" yarının en güçlü skoru açık, öneri bulanık;
  alt satır "Bu ayın en uygun günlerini bul" → Premium (Premium'da Uygun gün bulucu açılır).
- `Store.trialText/ctaLabel` (premium.dart), `openPremium` artık Future döner.
- Premium sayfası (premium.dart) yeniden tasarlandı: ortalı başlık + alt cümle, 6 özellik ikonlu satır (başlık + açıklama, açık
  panel üzerinde okunaklı), yıllık planda "%X TASARRUF" (aylığa göre; hesaplanamazsa "EN AVANTAJLI") rozeti, seçili plan
  vurgusu, gölgeli mor buton, "Apple ile güvenli · İstediğin an iptal". Plan kartları web'de görünmez → TestFlight'ta bak.
- Profil üstündeki Premium kartı (profile.dart `_premiumCard`): altın "EMUASTRO PREMIUM" etiketi, büyük başlık, "14 rapor bölümü
  … seni bekliyor", 3 özellik çipi, beyaz düğme (`Store.ctaLabel()`, iPhone'da "3 gün ücretsiz dene"). Premium'da sade "Tüm raporun açık".

## 11 Aralık 2026 — Splash'e zodyak çarkı ve yıldızlar
- `lib/screens/intro.dart` `_SkyPainter`: logo akışı aynı (EMU → altın yay → Astro → çubuk, 1,5 sn). Arkada mor zeminde
  parıldayan yıldızlar (sabit tohumlu, bazıları pembe/artı ışıltılı) ve soluk altın zodyak çarkı (12 dilim, derece çentikleri,
  burç simgeleri); çark belirirken yavaşça dönüp oturur, simgeler dik kalır.
- Burç simgeleri emojiye dönmesin diye gömülü yazı tipi: `assets/fonts/NotoSansSymbols-Zodiac.ttf` (Noto Sans Symbols'ün
  yalnız U+2648–2653 alt kümesi, 3,5 KB, OFL), pubspec'te `ZodiacSymbols`. (Harita çarkı hâlâ sistem yazı tipini kullanıyor.)
- 2. tur: çark büyütüldü (dış .93, iç .86 × logo; çubuk iç çembere değmiyor). "Astro" görseli yerine kodla çizilen
  `_AstroWord`: geniş aralıklı "A S T R O" (Figtree 600, krem), iki yanda altın ince çizgiler, harf aralığı açılarak belirir.
  `layer_word.png` artık kullanılmıyor (assets'te duruyor).
- 3. tur: EMU harfleri EmuEzan'dakiyle aynı (temiz beyaz; kaynak emuezan `assets/images/logo_layer_emu.png`, genişliğe göre
  ölçeklenip eski harflerin yerine oturtuldu, etraftaki koyu gren temizlendi). `layer_arc.png`'deki eski çatlaklı EMU ve
  Astro izleri silindi (y>432 boş). ASTRO yazısı biraz aşağı alındı (Alignment 0,.9).
- **Yeni ikon (12 Aralık, kullanıcı onayladı):** mor zemin + altın yay + beyaz EMU (EmuEzan) + "A S T R O" (Figtree 800,
  iki yanda altın çizgi), grup ikonun tam ortasında. Kaynak 1024: `ekran/8_ikon_yeni_1024.png`. Uygulandığı yerler:
  `assets/brand/logo.png` (onboarding 2 yer + PDF), iOS AppIcon'un tüm boyları, Android `mipmap-*/ic_launcher.png`,
  `web/icons/*`, `web/favicon.png`. App Store'da yeni build ile görünür. ASC'deki mağaza ekran görüntüleri eski logoyu
  gösteriyorsa (store_assets) sonra güncellenebilir.
- Ekran görüntüleri `ekran/` (eski hâl 1–4, splash 5_*, 6_*, güncel splash 7_*, `yeni_splash.mp4`). Cihazda (TestFlight) bakılmalı.
- Abonelik fiyatı kodda değil: App Store Connect → Subscriptions'tan değiştirilir.
- Sıradaki: Premium'u göze batırma (kullanıcı hangi ekranları istediğini söyleyecek).
- **12 Aralık: EMU rengi eski pembeye döndü** (kullanıcı isteği; splash + ikon + logo). Harf şekli EmuEzan'ın temiz harfleri,
  renk eski pembe (orta ton ~#FCB8C8, parlak yerler ~#FED0D8), pürüzsüz tonlama; çatlak doku yok. `layer_emu.png` ve tüm ikon
  boyları yeniden üretildi.

## 12 Aralık 2026 — Fiyat kararı ve Profil Premium kartı
- **Fiyat (kullanıcı kararı):** aylık 49,99 TL, yıllık 449,99 TL (= 9 × aylık → "3 ay bizden"). Kullanıcı ASC'de girecek
  (Subscriptions → her ürün → Subscription Pricing, Türkiye). 3 gün deneme kalıyor.
- `Store.freeMonths()` (premium.dart): yıllık fiyat kaç aylığa denkse 12'den farkı; gerçek mağaza fiyatlarından hesaplanır
  (%1 yuvarlama payı, aşarsa bir ay az). `Store.monthlyPrice/annualPrice/...Text` getter'ları. Önizleme için
  `--dart-define=PREVIEW_PRICES=true` web'de örnek fiyat (₺49,99 / ₺449,99) gösterir; normal derlemede kapalı.
- Premium sayfası: yıllık plan rozeti "3 AY BİZDEN", notu "12 ay kullan, 9 ay öde" (hesaplanamazsa eski %/EN AVANTAJLI).
- Profil Premium kartı (profile.dart): altın çerçeve + parıltı (`_GoldFrame`), "3 AY BİZDEN" altın etiket (`_OfferPill`),
  fiyat şeridi (Yıllık plan · 12 ay kullan, 9 ay öde · ₺449,99/yıl · aylık ₺49,99), düğmede süzülen ışık (`_ShineButton`).
  Fiyat yoksa şerit ve etiket görünmez. Görüntü: `ekran/11_profil_premium_karti.png`.
- Ortak parçalar `lib/widgets/premium_bits.dart`: `premiumGold`, `GoldFrame`, `OfferPill`, `ShineButton` (yükseklik/renk/gradyan).
- Ana sayfa Doğum Dosyan kartı (home.dart `_ChartFolderFront`), Premium değilken: sol üstte "3 AY BİZDEN", kilitli kısmı
  altın tonlu ilerleme çubuğu, küçük beyaz "Premium" yerine altın parlayan "🔒 14 bölümü aç" düğmesi.
  Görüntü: `ekran/12_anasayfa_dogum_dosyan.png`.
- Sıradaki: Premium sayfası.
- **Kullanıcı kararı:** "3 AY BİZDEN" yalnız satın alma sayfasında (premium.dart yıllık plan rozeti + "12 ay kullan, 9 ay öde").
  Profil kartından ve ana sayfa Doğum Dosyan kartından kaldırıldı; Profil fiyat şeridinde "İstediğin an iptal et" yazıyor.
- **Premium sayfası yenilendi (premium.dart):** üstte mor başlık kartı (altın çerçeve, yıldız, altın EMUASTRO PREMIUM,
  "Yıllık planda 3 ay bizden · 12 ay kullan, yalnızca 9 ayını öde" altın şeridi); hemen altında planlar: yıllıkta altın
  "3 AY BİZDEN" rozeti ve üstü çizili 12×aylık (₺599,88); parlayan mor düğme ("3 gün ücretsiz başla" / deneme yoksa
  "Yıllık planı al · 3 ay bizden"); fiyat açıklaması; özellik listesi artık planların altında ("PREMİUM'DA NELER VAR").
  Plan kartları Store getter'larıyla çiziliyor (web önizlemede de görünür). `Store.formatLike` fiyat metnini aynı biçimde
  yeniden yazar (test: `test/price_format_test.dart`). Görüntüler: `ekran/13_*`.
- **Diğer Premium yerleri aynı altın dile geçti** (3 ay bizden YOK, yalnız satın alma sayfasında):
  tanıtım sonu teklifi (onboarding `_offer`: mor kart + altın çerçeve + altın etiket + altın kilitler, parlayan mor düğme),
  Sor'da hak bitti kartı (chat `_upsell`: mor kart + altın çerçeve, beyaz parlayan düğme), rapor kilitli bölüm "Tamamını oku"
  (altın `GoldCta`) ve rapor altı "Kalan X bölümü Premium ile aç" (altın çerçeve + altın kilit + altın "Aç"),
  ana sayfa "Yarın için" (altın parıltı + altın "🔒 Premium" etiketi). Yeni ortak parçalar: `PremiumKicker`, `GoldCta`,
  `premiumGoldGradient`, `premiumOnGold`. Görüntüler: `ekran/14_*`.
- Fark edilen eski bir pürüz: tanıtım sonundaki "Güneş/Ay/Yükselen" mor kartının köşelerinde açık renkli kare kenar görünüyor
  (web önizleme; bu değişiklikle ilgili değil). Cihazda bakılmalı.

## 1.2.1 yayın hazırlığı (12 Aralık 2026) — SIRADAKİ ADIMLAR
Sürüm `pubspec.yaml` → `1.2.1+8` (App Store'a giden build numarası Codemagic `$BUILD_NUMBER`).
Dal: `claude/clever-euler-yjns5b` (hepsi push edildi).

**1.2.1'e girenler:** 10 Aralık işleri (yeni onboarding, doğum saati bilinmeyenler, ücretsiz saat bulucu, Premium
teklifleri) + 12 Aralık işleri: splash (zodyak çarkı, yıldızlar, EmuEzan harfleri eski pembe renkte, A S T R O),
yeni uygulama ikonu ve logo, Profil/ana sayfa/Premium sayfası/tanıtım sonu/Sor/rapor/Yarın için kartlarında altın Premium dili,
"3 ay bizden" (yalnız satın alma sayfasında, fiyatlardan hesaplanır).

**Kullanıcının yapacakları (sırayla):**
1. App Store Connect → EmuAstro → Subscriptions → EmuAstro Premium:
   `emuastro_premium_monthly` = 49,99 TL, `emuastro_premium_yearly` = 449,99 TL (Subscription Pricing, Türkiye;
   diğer ülkeler otomatik). Yeni build gerekmez, canlıdaki fiyat da değişir. 3 günlük deneme aynı kalır.
2. Codemagic'te build al → TestFlight.
3. TestFlight'ta kontrol (gerçek iPhone):
   - Splash: burç simgeleri altın çizgi (emoji değil), EMU pembe, ASTRO ortalı, çubuk çembere değmiyor.
   - Ana ekran ikonu yeni hâlinde (iOS ikon önbelleği için gerekirse telefonu yeniden başlat).
   - Premium sayfası: gerçek fiyatlar, yıllıkta "3 AY BİZDEN" + üstü çizili ₺599,88, "12 ay kullan, 9 ay öde";
     düğme "3 gün ücretsiz başla"; Sandbox ile satın alma ve geri yükleme.
   - Profil kartı fiyat şeridi, ana sayfa "14 bölümü aç", Sor'da hak bitince kart, rapor kilitli bölüm, Yarın için.
   - Tanıtım sonundaki Güneş/Ay/Yükselen kartının köşelerinde kare kenar var mı (web'de görüldü).
   - `docs/cihaz_testi_1.2.0+6.md` listesindeki onboarding / saat bulucu maddeleri.
4. ASC'de 1.2.1 sürümü: build'i seç, "What's New" yaz, gerekirse mağaza ekran görüntülerini yeni logoyla yenile
   (`store_assets/`), otomatik yayın seçili gönder. Abonelik açıklamasında saat bulucu Premium diye geçiyorsa düzelt
   (1.2.1'de saat bulucu ücretsiz).

**Sonra:** saat bulucu ara çözümü (Premium kısmı), 1.3 ödüllü reklam, Android/Play Store.

## 13 Aralık 2026 — Mağaza metinleri ve görselleri (SON DURUM)
- **Ana dal:** GitHub'da `main` yok; varsayılan (ana) dal `claude/emuastro-astrology-app-5ndtcu`. Her şey oraya
  birleştirildi (çalışma dalı `claude/clever-euler-yjns5b` ile aynı commit).
- **Kullanıcı 1.2.1 build'ini aldı** (Codemagic). Fiyatları ASC'de 49,99 / 449,99 yapmayı "sonra" diye erteledi.
- **Mağaza ekran görüntüleri yenilendi:** `store_assets/iphone_6.9` (1320×2868) ve `iphone_6.3` (1206×2622), 7'şer:
  01 ana sayfa, 02 takvim, 03 premium, 04 rapor, 05 harita, 06 ilişkiler, 07 sohbet. Karanlık tema, web önizlemeden
  (`PREVIEW_PRICES=true`, URL `?date=2026-12-14&lang=tr&theme=dark&tab=N&scroll=N`; `?date=` splash'ı atlar).
  Kullanıcı görselleri GitHub'dan buldu, yüklüyor. **03_premium ₺49,99/₺449,99 gösteriyor: ASC fiyatları
  değişmeden yüklenmemeli.**
- **Yenilikler metni (TR+EN):** `store_assets/yenilikler_1.2.1.md`. "3 ay bizden" cümlesi de fiyatlara bağlı.
- **Abonelik metinleri:** `store_assets/abonelik_aciklamasi.md` (ürün ad/açıklama + uygulama açıklamasının sonundaki
  abonelik bloğu, EULA/Gizlilik linkleriyle). Kullanıcı ad/açıklamaları 1.2.0'da zaten girmişti; yalnız "doğum saati
  bulucu" Premium diye geçiyorsa silinmeli.
- **İngilizce:** uygulamada 26 Kasım'dan beri var (Profil → çark → Ayarlar → Dil: Sistem/Türkçe/English). Kullanıcı
  "dil değiştirme yeri yok" dedi; web'de var (`ekran/16_ayarlar_dil.png`). Telefondaki ekranı henüz gelmedi →
  yeni oturumda telefondan ekran görüntüsü iste, eski build mi bakıyor kontrol et. App Store sayfasında İngilizce
  yerelleştirme yok (yalnız Türkçe); istenirse ASC'de English (U.S.) eklenir, metin/görseller hazırlanır.
- Ayarlar > Hakkında'daki "EmuAstro 1.0" → "EmuAstro 1.2.1" yapıldı (alınan build'de yok, sonraki build'e girer).
- **Açık işler:** ASC fiyatları, TestFlight kontrolü (yukarıdaki liste), 1.2.1 gönderimi, İngilizce sorunu netleşmesi;
  sonra saat bulucu ara çözümü, 1.3 ödüllü reklam, Android/Play Store.

## 12 Aralık 2026 — Abonelik fiyatları güncellendi (ASC)
- App Store Connect'te yeni fiyatlar **13 Aralık 2026**'dan itibaren 175 ülkede geçerli (Türkiye temel fiyat):
  - Aylık (`emuastro_premium_monthly`): **49,99 ₺**
  - Yıllık (`emuastro_premium_yearly`): **449,99 ₺** → 12 aylığa göre ~%25 tasarruf ("3 ay bizden").
- Aylıkta mevcut abonelerin fiyatı korunmadı ("Price not preserved"): yenilemede yeni fiyat uygulanır.
- Kodda değişiklik yok: fiyatlar ve "%X TASARRUF" rozeti mağazadan otomatik hesaplanıyor (premium.dart `_saving`).
  Rozet metnini "3 AY BEDAVA" yapma fikri konuşuldu, kullanıcı istemedi.

## 13 Aralık 2026 — 1.2.1+8: saat bulucu Premium + ödüllü reklam (tek gönderim)
- Kullanıcı kararı: 1.2.1 henüz ASC'ye gönderilmedi (13 Aralık build'i alındı ama eskidi); saat bulucu Premium kısmı ve
  ödüllü reklam aynı 1.2.1'e girecek → Codemagic'te YENİ build gerekli. `store_assets/yenilikler_1.2.1.md` ve abonelik
  açıklamasına saat bulucu (Premium) ve reklamla soru eklenmeli.
- **Saat bulucu:** sorular + en olası Yükselen herkese açık. Saat aralığı, diğer olasılıklar ve saat seçimi
  `PremiumFeature.birthTime` (sky_tools.dart `_lock`): kilitli kart + `Store.ctaLabel()` → Premium sayfası. Premium sayfasına
  "Doğum saati bulucu" maddesi eklendi. `rectify_screen_test` iki durumu da test ediyor. ASC abonelik açıklamasına eklenmeli.
- **Ödüllü reklam (kullanıcı kararı: A + kişiselleştirilmemiş):** Sor'da hak bitince kartta "Reklam izle, 1 soru kazan"
  (chat.dart `_watchAd`); günde en fazla 3 (`kAdQuestionsPerDay`). Bekleyen soru ödülden sonra kendiliğinden gönderilir.
  - `lib/services/ads.dart` (google_mobile_ads 9.3, `nonPersonalizedAds: true`, ATT yok, SSV userId = Supabase id).
  - Sunucu: `supabase/migrations_manual/007_ad_rewards.sql` (chat_usage.bonus, ad_rewards, `grant_ad_question`),
    yeni fonksiyon `admob-ssv` (Google imzası doğrulanır), astro-chat limiti = 3 + bonus.
  - Sıra: önce 007 SQL, sonra `functions deploy admob-ssv --use-api --no-verify-jwt`, sonra astro-chat deploy.
  - **Şu an Google TEST ID'leri:** ads.dart (birim ID'leri), Info.plist `GADApplicationIdentifier`, AndroidManifest meta-data.
    Kullanıcı AdMob hesabı açıp gerçek App ID + ödüllü birim ID'sini verecek; AdMob panelinde birimin SSV URL'si
    `https://kdetlfanhyoezdjpyfli.supabase.co/functions/v1/admob-ssv` olmalı.
  - ASC: App Privacy'ye reklam verisi (Advertising Data, Product Interaction, Device ID; takip yok), yaş/reklam beyanı güncellenmeli.
- **14 Aralık — sunucuya yüklendi:** 007 SQL (canlıda), `admob-ssv` (v2, --no-verify-jwt; sahte imza 401, panel testi 200),
  `astro-chat` (v21: sınır = 3 + chat_usage.bonus). `grant_ad_question` rollback içinde denendi (ikinci aynı işlem -1).
- **DİKKAT — eski 1.3 dalı bulundu:** `claude/emuastro-1.3-reklam` (8 Aralık) reklamı zaten yazmıştı: banner + ödüllü, UMP/ATT
  (kişiselleştirilmiş), `admob-reward` fonksiyonu (canlıda hâlâ duruyor, artık kullanılmıyor), 006_ad_rewards.sql (ad_rewards
  tablosu oradan; 007 bu tabloya `day` ile yazıyor). Canlıdaki astro-chat artık o dalın sayımını değil `bonus`'u kullanıyor:
  o dal olduğu gibi birleştirilirse sunucu tarafı uyuşmaz. Bu dal kullanıcıya soruldu.
- **14 Aralık — eski daldan alınanlar (kullanıcı kararı: yalnız metin + ID kontrolü, banner yok):**
  - Birim ID: `--dart-define=ADMOB_REWARDED_IOS` (ads.dart). Debug'da Google test ID; release'te ID yoksa reklam düğmesi hiç görünmez.
  - codemagic.yaml: `ADMOB_APP_ID_IOS` ve `ADMOB_REWARDED_IOS` zorunlu (test ID ya da eksikse build durur), App ID'yi
    PlistBuddy Info.plist'e yazar. Kullanıcı bu iki değişkeni Codemagic `emuastro_yayin` grubuna eklemeli.
  - Gizlilik: legal.dart + l10n "Reklamlar" bölümü, docs/privacy.html TR/EN (ödüllü, kişiselleştirilmemiş, takip yok);
    "üçüncü taraflar"a AdMob eklendi. docs/ GitHub Pages'e push'la yayına çıkar.
  - Eski dal `claude/emuastro-1.3-reklam` artık birleştirilmeyecek; canlıdaki `admob-reward` fonksiyonu kullanılmıyor (silinebilir).
- **AdMob kimlikleri (14 Aralık):** App ID `ca-app-pub-6421157294075465~7843336460`, ödüllü birim
  `ca-app-pub-6421157294075465/1789384803` (Codemagic'e girilecek). Banner birimi (…/9061370164) kullanılmıyor.
  Ödüllü birimin SSV adresi kullanıcı tarafından `admob-ssv` olarak değiştirildi.
- `docs/app-ads.txt` hazır ama proje sayfası alt klasörde (`halilcuneytturhan.github.io/emuastro/`); AdMob kök adrese bakar →
  `halilcuneytturhan.github.io` reposu kullanıcıda zaten var: dosyayı onun köküne koymak gerekiyor. ASC'deki geliştirici web sitesi bu alan adında olmalı.
- **15 Aralık — 1.2.1 build'i (commit 0dbfd66) Codemagic'te başarılı.** Sıradaki: TestFlight'ta saat bulucu kilidi + Sor'da
  ödüllü reklam (sonra Supabase'de `ad_rewards` / `chat_usage.bonus` kontrolü), App Privacy'ye reklam verisi, 1.2.1 gönderimi.
- **DİKKAT (kilit dosyası):** Bu bilgisayardaki Flutter 3.50.3, Codemagic'teki 3.47.8. Yerelde `flutter pub add/get`
  pubspec.lock'u yeni SDK'ya göre değiştiriyor (test_api 0.7.14, `listen` paketi) → Codemagic `--enforce-lockfile` ile düşüyor.
  Paket eklerken lock farkını kontrol et; SDK'ya bağlı paketleri (test_api vb.) eski sürümde bırak.

## 15 Aralık 2026 — TestFlight geri bildirimi düzeltmeleri (commit edilmedi)
- **Klavye:** Sor'da klavye açılınca alt bar gizlenir (main.dart `viewInsetsOf`), giriş kutusu klavyenin üstüne iner (chat.dart).
- **Reklam ödülü gelmedi:** TestFlight'ta reklam izlendi ama Google SSV hiç gelmedi (ad_rewards boş). Çözüm: reklam bitince
  uygulama `ad-claim` fonksiyonunu çağırır (JWT, `grant_ad_question`, tx `app:<responseId>`, günde en fazla 3). SSV de kalır;
  her SSV çağrısı `ad_ssv_log` tablosuna yazılır (008_ad_claim.sql uygulandı; ad-claim + admob-ssv deploy edildi).
  Bilinen ödünleşim: istemci ödülü isteyebildiği için hileyle günde en fazla 3 ek soru alınabilir.
- **Yıl özeti kartı:** yeni tasarım kullanıcıya beğenilmedi → eski mor kart + noktalı yıl korundu, yalnız düzenlendi: etiketler
  sabit genişlikte solda, değerler sağa yaslı, satırlar ince çizgiyle ayrık, yazı boyutu ayarından etkilenmez (tools.dart `_row`).
- **Paylaşırken geçiş reklamı** (`Ads.showInterstitial`, `ShareCard.shareWithAd`): Premium'da yok, 3 dakikada en fazla 1,
  4 sn'de yüklenmezse paylaşım beklemez. Birim `--dart-define=ADMOB_INTERSTITIAL_IOS`; codemagic.yaml bunu da zorunlu tutar.
  Geçiş birimi açıldı: `ca-app-pub-6421157294075465/7846187960` (yalnız metin/resim, VİDEO KAPALI: kullanıcı 30 sn izletmek istemiyor; AdMob süre sınırı sunmuyor), Codemagic ADMOB_INTERSTITIAL_IOS girildi.
- Gizlilik metinleri paylaşma reklamını da anlatıyor (legal.dart, l10n, docs/privacy.html).
- TestFlight'ta fiyatların dolar görünmesi: Sandbox hesabının ülkesi (ABD). Kod sorunu değil.
- **15 Aralık (2. tur):**
  - Gökyüzü olayı sayfası (detail.dart `EventDetail`) yeniden: başlık kartı, "Senin için…" bölümü okunaklı panelde, rozet kartı
    + altın "Rozeti koleksiyonuma ekle" düğmesi.
  - "Bugün uzak dur" İngilizce kalıyordu: `app.day` açılışta dil netleşmeden hesaplanıyordu. Artık dil değişince yeniden
    hesaplanır (sample.dart `day` getter, `_dayEn`).
  - Dışarı her paylaşım `shareOut` / `ShareCard.share` üzerinden: önce geçiş reklamı (videosuz; Premium'da yok, 3 dk'da 1).
    Kapsam: kartlar, günün kartları, davet, uyum testi, PDF.
  - Bugünün pusulası (home.dart `_MoveFolders`): geçiş 460 ms, sekme/gölge/yazı derinlikle kesintisiz kayar, kaydırılan
    kart uzaklaşırken solar ve arkada yavaşça belirir.
  - Paylaşılan her kart görselinin altına "EmuAstro · Astroloji ve Harita · App Store" şeridi eklenir (share_card.dart `_brand`,
    ekrandaki kart değişmez). Günün kartı Story görselinde de yakalama anında uygulama adı görünür. Metin paylaşımlarında ad zaten var.

## 15 Aralık 2026 — iOS build GitHub Actions'a taşındı (Codemagic kuyruğu yavaş)
- `.github/workflows/ios-testflight.yml` (EmuFit şablonu): elle başlatılır (`gh workflow run ios-testflight.yml`), macos-26,
  Flutter 3.47.8, SPM açık (`--enable-swift-package-manager`), `pod repo update`, `--config-only --no-codesign`, Apple bulut
  imzalama (xcodebuild archive + exportArchive upload, `-authenticationKey*`). Yapı numarası 100 + run_number.
- Secret'lar (kullanıcı girer): ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8, APPLE_TEAM_ID (EmuFit'teki Admin anahtar),
  REVENUECAT_IOS_KEY, ADMOB_APP_ID_IOS, ADMOB_REWARDED_IOS, ADMOB_INTERSTITIAL_IOS.
- codemagic.yaml'a da SPM satırı eklendi. SPM çakışırsa purchases_flutter 11.0.7'ye inmek kullanıcıya sorulacak.
- **15 Aralık akşam — GitHub Actions build'i BAŞARILI** (run 49616557647, yapı 1.2.1 (107)), TestFlight'a yüklendi.
  Oturana kadar çözülenler (EmuFit'e de aynısı uygulanmalı):
  1. ASC_ISSUER_ID'de fazladan karakter (37) → 401. Workflow artık kimlikleri temizliyor ("Kimlikleri temizle").
  2. Otomatik imzalı arşiv geliştirme profili istiyor (hesapta cihaz yok); "Apple Distribution" zorlamak SPM hedefleriyle çakışıyor
     → arşiv İMZASIZ (CODE_SIGNING_ALLOWED=NO), imzayı -exportArchive bulut imzalama atıyor.
  3. GoogleMobileAds/UserMessagingPlatform "Invalid Signature" → yüklemeden önce Frameworks'teki imzalar siliniyor.
  - Uyarı: Nisan 2027'den itibaren iOS 27 SDK (Xcode 27) zorunlu; workflow en yeni kararlı Xcode'u seçiyor.
