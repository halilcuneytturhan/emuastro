import 'package:flutter/material.dart';

import '../l10n.dart';
import '../data/sample.dart' show kPaidFeatures;

import '../theme.dart';
import '../widgets/common.dart';

void openLegal(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => const LegalScreen()));

/// KVKK aydınlatma metni ve gizlilik politikası (taslak — yayından önce
/// hukuk danışmanı tarafından gözden geçirilmeli).
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});
  static List<(String, String)> get sections => [
    (tr('Veri sorumlusu'), tr('EmuAstro uygulamasının geliştiricisi. İletişim bilgisi mağaza sayfasında yer alır.')),
    (tr('İşlenen veriler'), tr('İsim, doğum tarihi, doğum saati, doğum yeri; isteğe bağlı olarak telefon numarası, kullanıcı adı, eklediğin arkadaşların isim ve doğum bilgileri, sohbet geçmişi ve kazandığın rozetler.')),
    (tr('İşleme amacı'), tr('Doğum haritanı ve günlük yorumlarını hesaplamak, arkadaşlarınla uyum raporu oluşturmak, uygulama içi tercihlerini hatırlamak.')),
    (tr('Saklama yeri'), tr('Harita, arkadaş ve tercih bilgilerin cihazında saklanır. Hesap için profil bilgilerin (isim, kullanıcı adı, doğum bilgileri), günlük sohbet sayın ve bildirim jetonun Supabase altyapısındaki AB (Frankfurt) sunucularında saklanır. Telefon numaran yalnızca tek yönlü şifrelenmiş (hash) olarak tutulur. Rehberin yalnızca kişi seçerken cihazda okunur, kaydedilmez.')),
    (tr('Yapay zekâ sohbeti'), tr('Sohbet özelliğini kullandığında sorunuz ve doğum haritanın özeti, yanıt üretilmesi için Google (Gemini) yapay zekâ hizmetine yurt dışına aktarılır. Bu aktarım yalnızca sen soru sorduğunda yapılır; sohbet içeriği bizim sunucularımızda saklanmaz. Google, bu içeriği hizmetini iyileştirmek ve yapay zekâ modellerini geliştirmek için kullanabilir; bu nedenle sohbette kimliğini belirleyen bilgiler (ad, telefon, adres vb.) paylaşma. Sağlık, hukuk veya finans gibi hassas bilgileri sohbette paylaşmamanı öneririz. Yapay zekâ yanıtları hatalı olabilir.')),
    (tr('Saklama süresi'), tr('Veriler, uygulamayı silene ya da Ayarlar > Tüm verileri sil seçeneğini kullanana kadar cihazında kalır.')),
    if (kPaidFeatures) (tr('Satın almalar'), tr('Premium abonelik ödemeleri App Store tarafından işlenir; ödeme bilgilerine erişimimiz yoktur. Abonelik durumunu doğrulamak için RevenueCat kullanılır; yalnızca anonim hesap kimliğin ve satın alma kaydın iletilir.')),
    (tr('Reklamlar'), tr('Ücretsiz kullanımda Google AdMob reklamları gösterilir: Sor’da soru hakkın bitince istersen ödüllü reklam izleyip ek soru kazanabilirsin, uygulamadan bir şey paylaşırken de kısa bir reklam çıkabilir. Premium’da reklam gösterilmez. Reklamlar kişiselleştirilmez ve takip izni istenmez. AdMob reklamı göstermek, ölçmek ve kötüye kullanımı önlemek için cihaz bilgisi, yaklaşık konum (IP’den) ve reklam etkileşimi gibi verileri işleyebilir. Kazandığın soru hakkı, anonim hesap kimliğinle sunucumuzda kaydedilir.')),
    (tr('Hakların'), tr('KVKK 11. madde kapsamındaki haklarını (bilgi talebi, düzeltme, silme vb.) uygulama içinden verilerini düzenleyerek ya da silerek kullanabilir, sorularını mağaza sayfasındaki iletişim adresine iletebilirsin.')),
    (tr('Sorumluluk reddi'), tr('Astrolojik yorumlar eğlence ve öz farkındalık amaçlıdır; tıbbi, psikolojik, finansal veya hukuki tavsiye yerine geçmez.')),
  ];
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: C.page,
      body: ListView(
        padding: EdgeInsets.fromLTRB(kSide, top + 14, kSide, 60),
        children: [
          Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.chevron_left_rounded, size: 32))),
          const SizedBox(height: 10),
          Text(tr('KVKK · GİZLİLİK'), style: T.sectionLabel),
          const SizedBox(height: 6),
          Text(tr('Aydınlatma Metni'), style: T.monoTitleBold),
          const SizedBox(height: 18),
          for (final (h, b) in sections) ...[
            Text(h, style: T.heading),
            const SizedBox(height: 6),
            Text(b, style: T.body.copyWith(color: C.ink, fontSize: 13.5)),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
