# EmuAstro

Türkçe astroloji uygulaması (Flutter / Dart, iOS + Android). Üç ana sekme: **Ana Sayfa**, **İlişkiler**, **Profil**.

## Çalıştırma

```bash
flutter pub get
flutter run            # bağlı iOS/Android cihaz veya simülatör
flutter run -d chrome  # tarayıcıda önizleme (iPhone güvenli alanı taklit edilir)
```

## Web önizleme

Web önizlemede `?tab=0|1|2&scroll=<px>&compact=1&lang=tr|en&theme=light|dark&date=YYYY-MM-DD` parametreleriyle sekme, kaydırma, dil, tema ve tarih seçilebilir.

## Yapı

- `lib/widgets/surface.dart` – sedefli kart malzemesi (renk geçişi, sedef ışığı, sabit önbellekli gren, kenar ışığı, renkli gölge), kubbe sekmeli kart silueti `Path`'i
- `lib/widgets/dots.dart` – büyük skor/tarih rakamları (ışık geçişli display yazı), noktalı çizgiler
- `lib/widgets/sky_seal.dart` – Gök Mührü günlük kart açılışı, mühürlü kartlar (`SealedReveal`), detay sayfası geçişi (`skyRoute`)
- `lib/widgets/sprites.dart` – SDF tabanlı pikselli metalik ikonlar (hilal, Satürn, Güneş, yıldız, zil, kilit, kalem, dişli, rehber, telefon, @, kişiler, gezegenler)
- `lib/widgets/wheel.dart` – veriden çizilen doğum haritası
- `lib/widgets/common.dart` – rozet, etkinlik bandı, yüzen alt menü, sohbet ikonu
- `lib/screens/` – sekmeler ve detay ekranları
- `lib/data/sample.dart` – değiştirilebilir örnek veriler

## Supabase (isteğe bağlı sunucu)

Sunucu ayarları verilmezse uygulama tamamen yerel çalışır. Ayrı bir EmuAstro projesiyle bağlamak için:

1. supabase.com'da yeni proje aç. **Authentication > Providers > Anonymous** girişini aç.
2. SQL Editor'da `supabase/schema.sql` dosyasını çalıştır (profil, hediye kodu, rehber eşleştirme, sohbet kotası, bildirim jetonları; hepsi RLS'li).
3. Sohbet fonksiyonu:
   ```bash
   supabase link --project-ref <proje-ref>
   supabase secrets set ANTHROPIC_API_KEY=...   # anahtarı yalnız terminale yaz
   supabase functions deploy astro-chat
   ```
4. Uygulamayı çalıştır:
   ```bash
   flutter run --dart-define=SUPABASE_URL=https://<proje-ref>.supabase.co \
               --dart-define=SUPABASE_ANON_KEY=<publishable anon key>
   ```
