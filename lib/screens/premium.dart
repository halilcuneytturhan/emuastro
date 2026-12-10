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
    if (!available) return;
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
    if (!_ready) return;
    try {
      final o = (await Purchases.getOfferings()).current;
      monthly = o?.monthly;
      annual = o?.annual;
      loadError = null;
    } catch (e) {
      loadError = '$e';
    }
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

void openPremium(BuildContext context) {
  if (!kPaidFeatures) return;
  Navigator.of(context)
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
      Store.loadOfferings().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  Package? get _selected =>
      yearly ? (Store.annual ?? Store.monthly) : (Store.monthly ?? Store.annual);

  /// "3 gün ücretsiz" gibi deneme metni; deneme yoksa null.
  String? _trial(Package? p) {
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
    final m = Store.monthly, a = Store.annual;
    final trial = _trial(_selected);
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
              const SizedBox(height: 18),
              Pearl(
                pal: Pal.purpleBand,
                radius: 26,
                padding: const EdgeInsets.all(24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Sprite('star', size: 44, cells: 24),
                  const SizedBox(height: 14),
                  Text('EMUASTRO PREMIUM', style: T.bandKicker),
                  const SizedBox(height: 6),
                  Text(tr('Haritanın tamamını aç'),
                      style: T.monoCard.copyWith(fontSize: 19)),
                  const SizedBox(height: 16),
                  for (final f in [
                    tr('15 bölümlük kişisel harita raporu ve PDF'),
                    l('Günde $kPremiumDailyQuestions soru', '$kPremiumDailyQuestions questions a day'),
                    tr('Saat saat gün planı ve haftalık bülten'),
                    l('Ay ritüelleri ve retro rehberi', 'Moon rituals and retrograde guide'),
                    tr('Derin ilişki raporları ve partnerle günlük uyum'),
                    tr('Uygun gün bulucu, 12 ay öngörü, kart temaları'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        const Icon(Icons.check_rounded, color: Colors.white, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(f,
                                style: const TextStyle(
                                    fontFamily: 'Figtree',
                                    color: Colors.white,
                                    fontSize: 14))),
                      ]),
                    ),
                ]),
              ),
              const SizedBox(height: 22),
              if (app.purchased) ...[
                Text(tr('Premium aboneliğin etkin.'),
                    textAlign: TextAlign.center, style: T.heading),
                const SizedBox(height: 12),
                _btn(tr('Aboneliği yönet'), C.button, Store.manage),
              ] else if (m == null && a == null)
                Text(
                    Store.available
                        ? tr('Planlar yükleniyor… İnternet bağlantını kontrol et.')
                        : tr('Satın alma bu cihazda kullanılamıyor.'),
                    textAlign: TextAlign.center,
                    style: T.body)
              else ...[
                if (a != null)
                  _plan(
                      selected: yearly,
                      title: tr('Yıllık'),
                      price: l('${a.storeProduct.priceString}/yıl', '${a.storeProduct.priceString}/year'),
                      note: [
                        if (_trial(a) != null) _trial(a)!,
                        l('aylık ~${_perMonth(a)}', '~${_perMonth(a)}/month'),
                      ].join(' · '),
                      onTap: () => setState(() => yearly = true)),
                if (a != null && m != null) const SizedBox(height: 10),
                if (m != null)
                  _plan(
                      selected: !yearly || a == null,
                      title: tr('Aylık'),
                      price: l('${m.storeProduct.priceString}/ay', '${m.storeProduct.priceString}/month'),
                      note: _trial(m) ?? tr('İstediğin zaman iptal et'),
                      onTap: () => setState(() => yearly = false)),
                const SizedBox(height: 18),
                _btn(
                    busy
                        ? tr('Bekleniyor…')
                        : trial != null
                            ? l('$trial başla', 'Start $trial')
                            : tr('Abone ol'),
                    C.button,
                    _buy),
                const SizedBox(height: 10),
                Text(
                    trial != null
                        ? l('Deneme bitince ${_selected!.storeProduct.priceString} ${yearly ? 'yıllık' : 'aylık'} ücretlendirilir. Deneme bitmeden en az 24 saat önce iptal edersen ücret alınmaz.',
                            'After the trial, ${_selected!.storeProduct.priceString} is charged ${yearly ? 'yearly' : 'monthly'}. Cancel at least 24 hours before the trial ends to avoid being charged.')
                        : l('${_selected!.storeProduct.priceString} ${yearly ? 'yıllık' : 'aylık'} ücretlendirilir.',
                            '${_selected!.storeProduct.priceString} is charged ${yearly ? 'yearly' : 'monthly'}.'),
                    textAlign: TextAlign.center,
                    style: T.body.copyWith(fontSize: 11.5, color: C.ink)),
              ],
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

  String _perMonth(Package p) {
    final s = p.storeProduct;
    final v = s.price / 12;
    final f = v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
    return '$f ${s.currencyCode}';
  }

  Widget _plan(
          {required bool selected,
          required String title,
          required String price,
          required String note,
          required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: C.panel,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected ? C.accent : C.line, width: selected ? 2 : 1),
          ),
          child: Row(children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? C.accent : C.grey),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: T.heading.copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                Text(note, style: T.body.copyWith(fontSize: 12)),
              ]),
            ),
            Text(price, style: T.heading.copyWith(fontSize: 14)),
          ]),
        ),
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
          height: 54,
          decoration:
              BoxDecoration(color: c, borderRadius: BorderRadius.circular(27)),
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
