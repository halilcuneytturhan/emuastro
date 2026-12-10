# 1.2.0+6 — Gerçek cihaz test listesi

Uygulamayı silip yeniden kur (onboarding'in baştan gelmesi için). iPhone'da ve mümkünse bir iPad'de dene.

## A. Onboarding (saati bilinen kullanıcı)
- [ ] Karşılama ekranı: logo, 3 özellik satırı, "Başlayalım" butonu. Premium / hediye / ücretsiz yazısı YOK.
- [ ] İsim: klavye açılınca kutu ve "Devam" butonu görünür kalıyor, hiçbir şey klavyenin altında kalmıyor.
- [ ] İsim yazınca "Merhaba X, tanıştığımıza memnun olduk" çıkıyor; klavyedeki "İleri/Enter" sonraki adıma geçiriyor.
- [ ] Doğum tarihi: burç kartındaki sembol (♑ gibi) düz beyaz sembol mü, yoksa renkli emoji mi? (Emoji ise not al.)
- [ ] Saat seçici 24 saat gösteriyor (AM/PM değil).
- [ ] Doğum yeri seçiliyor, şehir adı doğru.
- [ ] Gizlilik: onay verilmeden "Haritamı oluştur" soluk ve basılmıyor; karta dokununca mor çerçeve, buton aktif.
- [ ] "Haritan hazırlanıyor": halka dönüyor, 3 adım tikleniyor, sonda Güneş · Ay · Yükselen kartı.
- [ ] Ana sayfaya geçiş yumuşak (sert kesme yok).

## B. Saati bilinmeyen kullanıcı (uygulamayı tekrar silip kur)
- [ ] Onboarding'de "Saatimi bilmiyorum (Yükselen hesaplanmaz)" işaretle.
- [ ] Hazırlanıyor ekranı sonunda Yükselen YOK, altında açıklama notu var.
- [ ] Ana sayfa ve Profil'de Yükselen "—".
- [ ] Doğum Dosyası: başta bilgi şeridi + "Saatini birlikte bulalım" butonu; bölümlerde ev numarası ve Yükselen geçmiyor.
- [ ] "Saatini birlikte bulalım": Premium OLMADAN da saat bulucu açılıyor (ücretsiz araç).
- [ ] Saat bulucu → Başlayalım → 4 soru (seçince kendiliğinden ilerliyor) → sonuç kartı → "Bu aralıktan saat seç" → saat seç → "Haritan güncellendi". Profil'de Yükselen artık görünüyor, çarkta ev çizgileri geri geldi.
- [ ] Premium sayfasında "doğum saati bulucu" maddesi YOK; Profil'de araç "ÜCRETSİZ" etiketli.
- [ ] Sor (sohbet): "Yükselenim ne?" diye sor; saat yokken Yükselen uydurmamalı.

## C. Arkadaşlar
- [ ] Arkadaş ekle: "Saati bilmiyorum" anahtarı açılınca saat satırı "Bilmiyorum" yazıyor; kaydediliyor.
- [ ] Profili düzenle: anahtar mevcut duruma göre açık/kapalı geliyor.

## D. Genel
- [ ] Açık ve koyu temada onboarding'e bir kez bak.
- [ ] Yeniay/Dolunay bildirimi doğru günde (Ay takvimi ekranındaki tarih ile karşılaştır).
- [ ] iPad'de onboarding ve hazırlanıyor ekranı taşma yapmıyor.

## App Store gönderimi öncesi (önceki ret dersleri)
- [ ] İnceleme notu tam: demo akışı, abonelikler, yapay zekâ onayı, arka plan modları.
- [ ] Cihaz ekran kaydı: onboarding + satın alma + yapay zekâ onay penceresi.
- [ ] Her dildeki App Store açıklamasında EULA ve Gizlilik bağlantısı var.
- [ ] Sürüm 1.2.0+6 (pubspec.yaml).
