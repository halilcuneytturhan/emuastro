# EmuAstro — Devam Notu

Son güncelleme: 8 Aralık 2026. Yeni Claude oturumu önce aşağıdaki "ŞU ANKİ DURUM" bölümünü okusun.

## ŞU ANKİ DURUM (8 Aralık 2026, hesap değişimi öncesi)

**Dallar**
- Ana dal: `claude/emuastro-astrology-app-5ndtcu`. 1.2.0+4 burada, pushlandı. Son commit 3c9f7d0: Elçi rozeti + yapay zekâ onayı.
- `claude/emuastro-1.3-reklam`: AdMob çalışması (ayrıntı en alttaki "1.3 AdMob" bölümünde). Pushlandı. Ana dala ALINMADI, 1.2 onaylanınca birleştirilecek.
- Eski `claude/brave-lovelace-f6phtl` ve `claude/focused-ritchie-bykenk` dallarına dokunma, birleştirme.
- `.claude/launch.json`: önizleme portu 8123 (makineye özel, commit edilmez).

**1.2'de yapılanlar (ana dalda, hepsi deploy edildi)**
- Sor:
  - Gerçek transitler gönderiliyor: `Backend.chatSummary` (doğum haritası, bugünün gökyüzü, haritaya etkiler, skorlar).
  - astro-chat sistem istemindeki "ASTROLOJİK DOĞRULUK" kuralı modelin konum uydurmasını engelliyor.
  - Model sırası: gemini-3.5-flash-lite (~1,5 sn), sonra 3.6-flash.
- "Önceki sorular" paneli.
- Apple 5.1.2(i) için yapay zekâ onay penceresi: soru ve harita özeti Google Gemini'ye gider; ad ve telefon gitmez.
- Davet: artık Premium vermiyor (3.1.1 riski). Davet edene Elçi rozeti veriliyor (`005_referral_badge.sql` uygulandı, `my_invite_count` RPC).
- Günlük soru hakkı: Ücretsiz 3, Premium 10.

**1.2: kalan işler (sıradaki iş)**
1. Codemagic'te 1.2 build'i bitti. TestFlight'ta kontrol edilecekler:
   - Açılış
   - Sor onay penceresi; cevap gelmesi; sayacın 3→2 düşmesi; transitlerin doğruluğu
   - Sandbox satın alma (iki abonelik, "Premium aktif", geri yükleme)
   - Davet ekranında Elçi rozeti (24 saat Premium yazmamalı)
   - Gizlilik ve koşullar sayfaları, hesap silme
   - Kullanıcı sonucu henüz bildirmedi.
2. App Store Connect 1.2 gönderimi:
   - İki aboneliği sürüme ekle.
   - App Privacy'ye Purchase History'yi ekle.
   - 6 maddelik review notunu yaz (memory'deki app-store-full-checklist).
   - Gerçek cihazda ekran kaydı çek.
   - Gerekirse Resolution Center'a cevap yaz.

**1.3: kalan işler (1.2 onaylandıktan sonra)**
- AdMob'da uygulama ve birimleri oluştur; SSV URL'sini gir.
- Codemagic'e 3 ADMOB_* değişkenini ekle.
- Dalı birleştir, sürümü 1.3.0 yap.
- App Privacy'ye tracking verilerini ekle.
- TestFlight'ta gerçek cihazda dene.
- Ayrıntılı liste en alttaki 1.3 bölümünde.

**Kurallar**
- Türkçe, samimi konuş ("kral").
- Yarım ya da "yakında" özellik olmaz.
- Commit ve push yalnızca kullanıcı "Push et" deyince yapılır.
- Sırları (anahtarlar vb.) kullanıcı kendisi girer.
- Supabase'de gerçek kullanıcılar var; toplu silme yapma.
- Supabase CLI bazen EmuYuva hesabına geçiyor. `npx supabase projects list` ile kontrol et; gerekirse kullanıcı `npx supabase login` yapsın.

## Yeni oturuma hızlı başlangıç

- Kullanıcı başka bir Claude hesabından devam ediyor; bu dosya tek bilgi kaynağı.
- Supabase CLI: `npx supabase projects list` ile `emuastro` (ref `kdetlfanhyoezdjpyfli`) bağlı mı kontrol et;
  değilse kullanıcı `npx supabase login` + `npx supabase link --project-ref kdetlfanhyoezdjpyfli` yapmalı.
- SQL çalıştırma: `npx supabase db query --linked "..."` veya `-f dosya.sql`. Fonksiyon deploy: `npx supabase functions deploy <ad> --use-api`.
- Web önizleme: `flutter build web --release`, sonra `.claude/launch.json` (python http.server, port 8123).
- Kullanıcıyı bekleyen kararlar: (1) `emuastro/` alt klasörünü silme onayı. Premium/hediye kodu v1'de gizli (3. oturum).
- Sıradaki büyük iş: App Store yayın hazırlığı (gizlilik URL'si, iOS derleme, Android imza).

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
  açıklama/anahtar kelime/destek URL, 5 ekran görüntüsü (`store_assets/iphone_6.3`, `iphone_6.9`), review notu.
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
telefon boyutu (375×812). Web önizleme: `flutter build web --release`, sonra `.claude/launch.json` "emuastro-web" (port 8123).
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

## 8 Aralık 2026 (devam) — 1.3 AdMob reklamları (dal: `claude/emuastro-1.3-reklam`, ana dala ALINMADI)
Kullanıcı kararı: ödüllü + alt banner, 1.3'te (1.2 önce onaylansın). Premium'da reklam yok.
- `lib/services/ads.dart`: `Ads.init()` (Shell açılınca: UMP onayı → iOS ATT → MobileAds), `AdBanner` (uyarlanabilir, yüklenmezse yer kaplamaz),
  ödüllü reklam (`Ads.showRewarded`, SSV userId = Supabase kimliği, customData `question`). Birim kimlikleri dart-define
  (`ADMOB_BANNER_IOS`, `ADMOB_REWARDED_IOS`); debug'da Google test kimlikleri, release'te kimlik yoksa reklam kapalı.
- Banner: Ana Sayfa sonu + araç ekranları (sky_tools `_page`, tools `_scaffold`). Sor/tanıtım/satın alma/ayarlarda yok.
- Sor: hak bitince "Reklam izle, +1 soru hakkı kazan" (günde 3, `kDailyAdRewards`, `app.adsToday`).
- Sunucu (UYGULANDI/DEPLOY EDİLDİ, geriye uyumlu): `006_ad_rewards.sql`, `admob-reward` Edge Function (--no-verify-jwt; Google
  ECDSA anahtarlarıyla imza doğrular, transaction_id tekil), astro-chat sınırı + bugünkü ödül sayısı (en fazla 3, Premium'da 0).
- iOS: Info.plist `GADApplicationIdentifier` (şimdilik test; Codemagic PlistBuddy ile gerçeğini yazar), `NSUserTrackingUsageDescription`
  (tr/en InfoPlist.strings), SKAdNetworkItems. Android manifest test APPLICATION_ID.
- codemagic.yaml: `ADMOB_APP_ID_IOS`, `ADMOB_BANNER_IOS`, `ADMOB_REWARDED_IOS` zorunlu (test kimliği ise build durur).
- Gizlilik: legal.dart "Reklamlar" bölümü, docs/privacy.html (TR/EN) reklam + "verilerin satılmaz" cümlesi düzeltildi. Ayarlar'da
  AB kullanıcıları için "Reklam gizlilik seçenekleri".
### 1.3 için kullanıcıda kalan
1. AdMob: uygulama ekle (iOS, com.emuastro.app), banner + ödüllü birim oluştur; ödüllü birimde Server-side verification URL'si:
   `https://kdetlfanhyoezdjpyfli.supabase.co/functions/v1/admob-reward` (panelde "Verify" 200 döner). Privacy & messaging → GDPR mesajı + IDFA açıklama mesajı.
   app-ads.txt'i GitHub Pages sitesine koy.
2. Codemagic `emuastro_yayin` grubuna 3 değişken: ADMOB_APP_ID_IOS (~ ile), ADMOB_BANNER_IOS, ADMOB_REWARDED_IOS (/ ile).
3. 1.2 onaylanınca bu dalı ana dala birleştir, sürümü 1.3.0 yap, build.
4. ASC App Privacy: Device ID, Advertising Data, Product Interaction, Coarse Location (tracking: evet, Third-Party Advertising). Yaş derecelendirmesi
   soruları (reklam var). Ekran kaydında ATT izni + ödüllü reklam.
5. TestFlight'ta gerçek cihazda: ATT penceresi, banner, ödüllü reklam sonrası +1 soru (sunucu SSV sayıyor mu).

## SON DURUM (hesap değişimi, 8 Aralık 2026) — buradan devam et
Yapılanlar (hepsi commit'li): 1.2 arayüz cilası (yıldız haritası, desteler, Doğum Dosyan, 12 ay, Kişisel haritan, ayarlar kartı),
astro-chat hızlandı (~1,5 sn) ve deploy edildi, sohbete bugünün gökyüzü eklendi, "Önceki sorular" paneli, soru hakkı
(abonelik/bonus → 10, ücretsiz → 3; deneme süresi hakkı artırmaz, sunucuyla aynı), davet ödülü Elçi rozeti, yapay zekâ onayı.
1.3 AdMob işi ayrı dalda (`claude/emuastro-1.3-reklam`), ana dala alınmadı.

Sıradaki (sırayla):
1. Codemagic build 1.2.0+4 (ana dal).
2. TestFlight: Sandbox satın alma + geri yükleme, Premium'da 10 soru, Önceki sorular paneli, yapay zekâ onayı, burç simgeleri cihazda.
3. ASC 1.2 gönderimi: iki abonelik sürüme ekli, App Privacy'ye Purchase History, review notu + satın alma ve onay penceresi görünen ekran kaydı.
4. 1.2 onaylanınca: 1.3 dalını birleştir, yukarıdaki "1.3 için kullanıcıda kalan" listesini yap.
5. Sonra Android / Play Store.
Kurallar: push yalnız "Push et" denince; anahtarları (appl_, sk_, webhook) kullanıcı girer; uygulamanın renk/font dilinin dışına çıkma; önizleme telefon boyutunda.
