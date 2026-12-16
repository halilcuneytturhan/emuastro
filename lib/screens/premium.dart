import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/material.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/sample.dart';
import '../l10n.dart';
import '../services/backend.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/premium_bits.dart';
import '../widgets/sprites.dart';
import '../widgets/surface.dart';
import 'legal.dart';

/// Apple'ın standart kullanım koşulları (EULA).
const termsUrl = 'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';

/// RevenueCat herkese açık iOS anahtarı (appl_…). Codemagic'te
/// "emuastro_yayin" grubundaki REVENUECAT_IOS_KEY'den derlemeye verilir.
const _rcAppleKey = String.fromEnvironment('REVENUECAT_IOS_KEY');

/// RevenueCat'te tanımlı hak (entitlement) kimliği.
const premiumEntitlement = 'premium';

/// RevenueCat sarmalayıcısı. Anahtar yoksa satın alma kapalıdır ve ekran bunu
/// açıkça söyler; sahte başarı gösterilmez. Asıl hak sunucuda (webhook →
/// profiles.premium_until) tutulur; buradaki durum arayüz içindir.
class Store {
  static bool _ready = false;
  static String? _user;
  static Package? monthly, annual;
  static String? loadError;

  static bool get available =>
      !kIsWeb && Platform.isIOS && _rcAppleKey.isNotEmpty;

  static Future<void> init() async {
    if (!available || _ready) return;
    try {
      final uid = Backend.userId;
      await Purchases.configure(PurchasesConfiguration(_rcAppleKey)..appUserID = uid);
      _user = uid;
      _ready = true;
      Purchases.addCustomerInfoUpdateListener(_apply);
      _apply(await Purchases.getCustomerInfo());
      await loadOfferings();
    } catch (e) {
      loadError = '$e';
    }
  }

  /// Hesap silinip yeni anonim hesap açıldığında satın alımı yeni kimliğe bağlar.
  static Future<void> syncUser() async {
    if (!_ready) return;
    final uid = Backend.userId;
    if (uid == null || uid == _user) return;
    try {
      _apply((await Purchases.logIn(uid)).customerInfo);
      _user = uid;
    } catch (_) {}
  }

  static void _apply(CustomerInfo info) {
    final active = info.entitlements.active.containsKey(premiumEntitlement);
    if (active != app.purchased) app.setPurchased(active);
  }

  static Future<void> loadOfferings() async {
    if (!_ready) {
      // İlk kurulum başarısız olduysa (ör. açılışta internet yoktu) yeniden dene.
      await init();
      if (!_ready) return;
    }
    try {
      final o = (await Purchases.getOfferings()).current;
      monthly = o?.monthly;
      annual = o?.annual;
      loadError = o == null
          ? 'RevenueCat: current offering yok'
          : (monthly == null && annual == null)
              ? 'RevenueCat: offering içinde aylık/yıllık paket yok'
              : null;
    } catch (e) {
      loadError = '$e';
    }
  }

  /// "3 gün ücretsiz" gibi deneme metni; deneme yoksa null.
  static String? trialText(Package? p) {
    final i = p?.storeProduct.introductoryPrice;
    if (i == null || i.price != 0) return null;
    final n = i.periodNumberOfUnits * i.cycles;
    return switch (i.periodUnit) {
      PeriodUnit.day => l('$n gün ücretsiz', '$n-day free trial'),
      PeriodUnit.week => l('${n * 7} gün ücretsiz', '${n * 7}-day free trial'),
      PeriodUnit.month => l('$n ay ücretsiz', '$n-month free trial'),
      _ => l('Ücretsiz deneme', 'Free trial'),
    };
  }

  /// Yalnız önizleme derlemesi için (--dart-define=PREVIEW_PRICES=true):
  /// web'de mağaza olmadığından ekran görüntüsünde örnek fiyat gösterilir.
  static const _preview = bool.fromEnvironment('PREVIEW_PRICES');

  static double? get monthlyPrice =>
      monthly?.storeProduct.price ?? (_preview ? 49.99 : null);
  static double? get annualPrice =>
      annual?.storeProduct.price ?? (_preview ? 449.99 : null);
  static String? get monthlyPriceText =>
      monthly?.storeProduct.priceString ?? (_preview ? '₺49,99' : null);
  static String? get annualPriceText =>
      annual?.storeProduct.priceString ?? (_preview ? '₺449,99' : null);

  /// [like] gibi biçimlenmiş bir fiyat metninde ("₺449,99") sayıyı [v] ile
  /// değiştirir; para birimi simgesi ve ondalık ayırıcı aynı kalır.
  static String formatLike(String like, double v) {
    final m = RegExp(r'\d[\d.,\s\u00a0]*\d|\d').firstMatch(like);
    if (m == null) return like;
    final n = m.group(0)!;
    final dec = RegExp(r'[.,]\d{2}$').hasMatch(n) ? n[n.length - 3] : ',';
    final group = dec == ',' ? '.' : ',';
    final whole = v.truncate().toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'), (x) => '${x[1]}$group');
    final cents = ((v - v.truncate()) * 100).round().toString().padLeft(2, '0');
    return like.replaceFirst(n, '$whole$dec$cents');
  }

  /// Yıllık plan kaç aylık ücretine denk geliyorsa 12'den farkı: "3 ay bizden".
  /// Mağazadaki gerçek fiyatlardan hesaplanır; yıllık fiyat o kadar aylığın
  /// toplamını (%1 yuvarlama payıyla) aşıyorsa bir ay az sayılır, abartılmaz.
  static int? freeMonths() {
    final a = annualPrice, m = monthlyPrice;
    if (a == null || m == null || m <= 0) return null;
    var paid = (a / m).round();
    if (a > m * paid * 1.01) paid++;
    final free = 12 - paid;
    return free >= 1 && free < 12 ? free : null;
  }

  /// Satış düğmelerinde kullanılan kısa çağrı: deneme varsa "3 gün ücretsiz dene".
  static String ctaLabel() {
    final t = trialText(annual) ?? trialText(monthly);
    return t == null ? l('Premium’u gör', 'See Premium') : l('$t dene', 'Start $t');
  }

  /// null: başarılı ya da kullanıcı vazgeçti; metin: gösterilecek hata.
  static Future<String?> buy(Package p) async {
    if (!_ready) return tr('Satın alma şu an kullanılamıyor.');
    await syncUser();
    try {
      final r = await Purchases.purchase(PurchaseParams.package(p));
      _apply(r.customerInfo);
      await Backend.syncProfile().catchError((_) {});
      return null;
    } on PlatformException catch (e) {
      if (PurchasesErrorHelper.getErrorCode(e) ==
          PurchasesErrorCode.purchaseCancelledError) {
        return null;
      }
      return tr('Satın alma tamamlanamadı. Daha sonra yeniden dene.');
    }
  }

  static Future<String> restore() async {
    if (!_ready) return tr('Satın alma şu an kullanılamıyor.');
    await syncUser();
    try {
      final info = await Purchases.restorePurchases();
      _apply(info);
      return info.entitlements.active.containsKey(premiumEntitlement)
          ? tr('Premium aboneliğin geri yüklendi.')
          : tr('Bu Apple hesabında etkin bir Premium aboneliği bulunamadı.');
    } catch (_) {
      return tr('Geri yükleme şu an yapılamadı.');
    }
  }

  static Future<void> manage() async {
    String? url;
    try {
      url = (await Purchases.getCustomerInfo()).managementURL;
    } catch (_) {}
    await launchUrl(
        Uri.parse(url ?? 'https://apps.apple.com/account/subscriptions'),
        mode: LaunchMode.externalApplication);
  }
}

Future<void> openPremium(BuildContext context) async {
  if (!kPaidFeatures) return;
  await Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const PremiumScreen()));
}

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});
  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  bool yearly = true, busy = false;

  @override
  void initState() {
    super.initState();
    if (Store.monthly == null && Store.annual == null) {
      busy = true;
      _reload();
    }
  }

  Future<void> _reload() async {
    if (!busy) setState(() => busy = true);
    await Store.loadOfferings();
    if (mounted) setState(() => busy = false);
  }

  Package? get _selected =>
      yearly ? (Store.annual ?? Store.monthly) : (Store.monthly ?? Store.annual);

  /// "3 gün ücretsiz" gibi deneme metni; deneme yoksa null.
  String? _trial(Package? p) => Store.trialText(p);

  Future<void> _buy() async {
    final p = _selected;
    if (p == null || busy) return;
    setState(() => busy = true);
    final e = await Store.buy(p);
    if (!mounted) return;
    setState(() => busy = false);
    if (e != null) {
      showInfo(context, tr('Satın alma'), e);
    } else if (app.purchased) {
      final nav = Navigator.of(context);
      nav.pop();
      showPremiumDone(nav.overlay!.context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final mText = Store.monthlyPriceText, aText = Store.annualPriceText;
    final hasPlans = mText != null || aText != null;
    final isYearly = yearly ? aText != null : mText == null;
    final selText = isYearly ? aText : mText;
    final trial = _trial(_selected);
    final free = Store.freeMonths();
    return Scaffold(
      backgroundColor: C.page,
      body: PaperBackground(
        child: ListenableBuilder(
          listenable: app,
          builder: (context, _) => ListView(
            padding: EdgeInsets.fromLTRB(kSide, top + 14, kSide, 60),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Icon(Icons.close_rounded, size: 28, color: C.ink),
                ),
              ),
              const SizedBox(height: 10),
              _hero(free),
              const SizedBox(height: 22),
              if (app.purchased) ...[
                Text(tr('Premium aboneliğin etkin.'),
                    textAlign: TextAlign.center, style: T.heading),
                const SizedBox(height: 12),
                _btn(tr('Aboneliği yönet'), C.button, Store.manage),
              ] else if (!hasPlans) ...[
                Text(
                    !Store.available
                        ? tr('Satın alma bu cihazda kullanılamıyor.')
                        : busy
                            ? tr('Planlar yükleniyor…')
                            : tr('Planlar şu an yüklenemedi.'),
                    textAlign: TextAlign.center,
                    style: T.body),
                if (Store.available && !busy) ...[
                  if (Store.loadError != null) ...[
                    const SizedBox(height: 8),
                    Text(Store.loadError!,
                        textAlign: TextAlign.center,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: T.body.copyWith(fontSize: 11, color: C.grey)),
                  ],
                  const SizedBox(height: 14),
                  _btn(tr('Tekrar dene'), C.button, _reload),
                ],
              ]
              else ...[
                if (aText != null)
                  _plan(
                      selected: isYearly,
                      featured: true,
                      title: tr('Yıllık'),
                      price: l('$aText/yıl', '$aText/year'),
                      // 12 aylığın toplamı üstü çizili: aradaki fark "bizden".
                      was: free != null && mText != null
                          ? Store.formatLike(mText, Store.monthlyPrice! * 12)
                          : null,
                      note: [
                        if (_trial(Store.annual) != null) _trial(Store.annual)!,
                        free != null
                            ? l('12 ay kullan, ${12 - free} ay öde', 'Use 12 months, pay for ${12 - free}')
                            : l('aylık ~${Store.formatLike(aText, Store.annualPrice! / 12)}',
                                '~${Store.formatLike(aText, Store.annualPrice! / 12)}/month'),
                      ].join(' · '),
                      badge: free != null
                          ? l('$free AY BİZDEN', '$free MONTHS FREE')
                          : _saving() != null
                              ? l('%${_saving()} TASARRUF', 'SAVE ${_saving()}%')
                              : l('EN AVANTAJLI', 'BEST VALUE'),
                      onTap: () => setState(() => yearly = true)),
                if (aText != null && mText != null) const SizedBox(height: 14),
                if (mText != null)
                  _plan(
                      selected: !isYearly,
                      title: tr('Aylık'),
                      price: l('$mText/ay', '$mText/month'),
                      note: _trial(Store.monthly) ?? tr('İstediğin zaman iptal et'),
                      onTap: () => setState(() => yearly = false)),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: _buy,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(color: C.accent.withValues(alpha: .38), blurRadius: 20, offset: const Offset(0, 9)),
                      ],
                    ),
                    child: ShineButton(
                      height: 56,
                      color: C.accent,
                      child: Center(
                        child: Text(
                            busy
                                ? tr('Bekleniyor…')
                                : trial != null
                                    ? l('$trial başla', 'Start $trial')
                                    : isYearly && free != null
                                        ? l('Yıllık planı al · $free ay bizden', 'Get yearly · $free months free')
                                        : tr('Abone ol'),
                            style: const TextStyle(
                                fontFamily: 'Figtree',
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: Colors.white)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                    trial != null
                        ? l('Deneme bitince $selText ${isYearly ? 'yıllık' : 'aylık'} ücretlendirilir. Deneme bitmeden en az 24 saat önce iptal edersen ücret alınmaz.',
                            'After the trial, $selText is charged ${isYearly ? 'yearly' : 'monthly'}. Cancel at least 24 hours before the trial ends to avoid being charged.')
                        : l('$selText ${isYearly ? 'yıllık' : 'aylık'} ücretlendirilir.',
                            '$selText is charged ${isYearly ? 'yearly' : 'monthly'}.'),
                    textAlign: TextAlign.center,
                    style: T.body.copyWith(fontSize: 12, color: C.ink, height: 1.4)),
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (final (ic, t) in [
                    (Icons.lock_outline_rounded, l('Apple ile güvenli', 'Secure with Apple')),
                    (Icons.event_busy_rounded, l('İstediğin an iptal', 'Cancel anytime')),
                  ]) ...[
                    Icon(ic, size: 15, color: C.grey),
                    const SizedBox(width: 5),
                    Text(t, style: T.body.copyWith(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(width: 14),
                  ],
                ]),
              ],
              const SizedBox(height: 26),
              Text(upper(l('Premium\'da neler var', 'What\'s in Premium')),
                  textAlign: TextAlign.center, style: T.sectionLabel),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                decoration: BoxDecoration(
                  color: C.panel,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: C.line),
                ),
                child: Column(children: [
                  for (final (i, f) in _features.indexed) ...[
                    if (i > 0) Divider(height: 1, color: C.line),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                              color: C.accent.withValues(alpha: .14), borderRadius: BorderRadius.circular(12)),
                          child: Icon(f.$1, size: 20, color: C.accent),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(f.$2, style: T.heading.copyWith(fontSize: 15, height: 1.25)),
                            const SizedBox(height: 2),
                            Text(f.$3, style: T.body.copyWith(fontSize: 12.8, height: 1.35)),
                          ]),
                        ),
                      ]),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () async {
                    final msg = await Store.restore();
                    if (context.mounted) {
                      showInfo(context, tr('Satın alımları geri yükle'), msg);
                    }
                  },
                  child: Text(tr('Satın alımları geri yükle')),
                ),
              ),
              Text(
                  tr('Ödeme, onayladığında Apple hesabından alınır. Abonelik, dönem bitiminden en az 24 saat önce iptal edilmezse aynı ücretle otomatik yenilenir. Aboneliğini App Store hesap ayarlarından yönetebilir ve iptal edebilirsin.'),
                  textAlign: TextAlign.center,
                  style: T.body.copyWith(fontSize: 10.5)),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                TextButton(
                  onPressed: () => launchUrl(Uri.parse(termsUrl),
                      mode: LaunchMode.externalApplication),
                  child: Text(tr('Kullanım Koşulları'), style: _link),
                ),
                Text('·', style: T.body),
                TextButton(
                  onPressed: () => openLegal(context),
                  child: Text(tr('Gizlilik Politikası'), style: _link),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  /// Üstteki mor başlık kartı; yıllıkta hediye ay varsa altın teklif şeridi.
  Widget _hero(int? free) {
    const white = Colors.white;
    final dim = Colors.white.withValues(alpha: .82);
    return GoldFrame(
      on: !app.purchased,
      child: Pearl(
        pal: Pal.purpleBand,
        radius: 24,
        sheenAt: const Alignment(.6, -.6),
        sheenSize: .55,
        shadowAlpha: .5,
        shadowBlur: 18,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(children: [
          const Sprite('star', size: 46, cells: 22),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: premiumGold, borderRadius: BorderRadius.circular(8)),
            child: const Text('EMUASTRO PREMIUM',
                style: TextStyle(
                    fontFamily: 'Figtree',
                    fontSize: 10.5,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF3A2A12))),
          ),
          const SizedBox(height: 12),
          Text(tr('Haritanın tamamını aç'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'InterTight', fontSize: 26, height: 1.15, fontWeight: FontWeight.w800, color: white)),
          const SizedBox(height: 8),
          Text(
              l('Doğum haritanın tüm katmanları, her gün sana özel rehberlik.',
                  'Every layer of your birth chart, with daily guidance made for you.'),
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Figtree', fontSize: 14, height: 1.4, color: dim)),
          if (free != null && !app.purchased) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(colors: [Color(0xFFFFE7A8), Color(0xFFE2A93A)]),
                boxShadow: [BoxShadow(color: const Color(0xFFE2A93A).withValues(alpha: .4), blurRadius: 14)],
              ),
              child: Row(children: [
                const Icon(Icons.card_giftcard_rounded, size: 26, color: Color(0xFF3A2A12)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l('Yıllık planda $free ay bizden', '$free months free on yearly'),
                        style: const TextStyle(
                            fontFamily: 'InterTight', fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF3A2A12))),
                    const SizedBox(height: 2),
                    Text(l('12 ay kullan, yalnızca ${12 - free} ayını öde.', 'Use 12 months, pay for only ${12 - free}.'),
                        style: const TextStyle(fontFamily: 'Figtree', fontSize: 12.5, color: Color(0xCC3A2A12))),
                  ]),
                ),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  List<(IconData, String, String)> get _features => [
        (Icons.auto_stories_rounded, l('15 bölümlük tam rapor', 'Full 15-section report'),
            l('Aşk, kariyer, para, gölge yönler… PDF olarak da indir.', 'Love, career, money, shadow side… also as a PDF.')),
        (Icons.forum_rounded, l('Günde $kPremiumDailyQuestions soru', '$kPremiumDailyQuestions questions a day'),
            l('Astroloğuna her gün daha fazlasını sor.', 'Ask your astrologer more every day.')),
        (Icons.access_time_filled_rounded, l('Doğum saati bulucu', 'Birth time finder'),
            l('Saatini bilmiyorsan aralığını bul, haritanı netleştir.', 'Don’t know your time? Find the window, sharpen your chart.')),
        (Icons.schedule_rounded, l('Saat saat gün planı', 'Hour-by-hour plan'),
            l('Hangi saat ne için güçlü, haftalık bültenle birlikte.', 'Which hour is strong for what, plus a weekly bulletin.')),
        (Icons.nightlight_round, l('Ay ritüelleri ve retro rehberi', 'Moon rituals and retrograde guide'),
            l('Dolunay, yeniay ve retrolar sana özel.', 'Full Moons, New Moons and retrogrades, personalised.')),
        (Icons.favorite_rounded, l('Derin ilişki raporları', 'Deep relationship reports'),
            l('Partnerinle her gün güncellenen uyum.', 'Daily compatibility with your partner.')),
        (Icons.event_available_rounded, l('Uygun gün bulucu ve 12 ay', 'Best-day finder and 12 months'),
            l('İş, buluşma, taşınma için en iyi günler; kart temaları.', 'Best days for work, dates and moves; card themes.')),
      ];

  /// Yıllık plan aylığa göre yüzde kaç ucuz; hesaplanamazsa null.
  int? _saving() {
    final a = Store.annualPrice, m = Store.monthlyPrice;
    if (a == null || m == null || m <= 0) return null;
    final v = (1 - a / (m * 12)) * 100;
    return v >= 5 ? v.round() : null;
  }

  Widget _plan(
          {required bool selected,
          required String title,
          required String price,
          required String note,
          String? badge,
          String? was,
          bool featured = false,
          required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(clipBehavior: Clip.none, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.fromLTRB(16, 18, 18, 16),
            decoration: BoxDecoration(
              color: selected ? C.accent.withValues(alpha: .10) : C.panel,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: selected ? C.accent : C.line, width: selected ? 2 : 1),
            ),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? C.accent : Colors.transparent,
                  border: Border.all(color: selected ? C.accent : C.greyLight, width: 2),
                ),
                child: selected ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: T.heading.copyWith(fontSize: 16.5)),
                  const SizedBox(height: 3),
                  Text(note, style: T.body.copyWith(fontSize: 12.5)),
                ]),
              ),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                if (was != null)
                  Text(was,
                      style: T.body.copyWith(
                          fontSize: 12.5, decoration: TextDecoration.lineThrough, decorationColor: C.grey)),
                Text(price, style: T.heading.copyWith(fontSize: featured ? 17 : 15.5)),
              ]),
            ]),
          ),
          if (badge != null)
            Positioned(
              top: -10,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: const LinearGradient(colors: [Color(0xFFFFE7A8), Color(0xFFE2A93A)]),
                  boxShadow: [BoxShadow(color: const Color(0xFFE2A93A).withValues(alpha: .45), blurRadius: 10)],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.card_giftcard_rounded, size: 12, color: Color(0xFF3A2A12)),
                  const SizedBox(width: 4),
                  Text(badge,
                      style: const TextStyle(
                          fontFamily: 'Figtree',
                          fontSize: 10.5,
                          letterSpacing: .8,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF3A2A12))),
                ]),
              ),
            ),
        ]),
      );

  TextStyle get _link => TextStyle(
      fontFamily: 'Figtree',
      fontSize: 12,
      color: C.accent,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline);

  Widget _btn(String t, Color c, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [BoxShadow(color: c.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          child: Center(
              child: Text(t,
                  style: const TextStyle(
                      fontFamily: 'Figtree',
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: Colors.white))),
        ),
      );
}


/// Satın alma sonrası ekranın ortasında çıkan onay kartı.
void showPremiumDone(BuildContext context) {
  showDialog(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) => Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 320,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
          decoration: BoxDecoration(color: C.page, borderRadius: BorderRadius.circular(28)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Sprite('star', size: 56, cells: 20),
            const SizedBox(height: 16),
            Text(tr('PREMIUM AKTİF'), style: T.sectionLabel),
            const SizedBox(height: 6),
            Text(tr('Premium açıldı'), style: T.monoTitleBold, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(tr('Tüm Premium özellikler açık. İyi keşifler!'),
                textAlign: TextAlign.center, style: T.body.copyWith(fontSize: 14, color: C.ink)),
            const SizedBox(height: 22),
            SizedBox(width: double.infinity, child: SheetButton(label: tr('Tamam'), onTap: () => Navigator.pop(ctx))),
          ]),
        ),
      ),
    ),
  );
}
