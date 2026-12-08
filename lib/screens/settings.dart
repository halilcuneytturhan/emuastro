import 'package:flutter/material.dart';

import '../services/ads.dart';
import '../l10n.dart';

import '../data/sample.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/surface.dart';
import 'premium.dart';
import 'legal.dart';
import '../services/notifications.dart';
import 'profile.dart' show editProfile;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    Widget row(String t, String sub, VoidCallback onTap, {Color? color}) =>
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(t, style: T.heading.copyWith(color: color)),
          subtitle: Text(sub, style: T.body.copyWith(fontSize: 12)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        );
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
                      child: const Icon(Icons.chevron_left_rounded, size: 32))),
              const SizedBox(height: 10),
              Text(l('AYARLAR', 'SETTINGS'), style: T.sectionLabel),
              const SizedBox(height: 6),
              Text(tr('Ayarlar'), style: T.display),
              const SizedBox(height: 20),
              row(tr('Profil ve doğum bilgileri'),
                  '${app.profile.name} · ${app.profile.place}', () => editProfile(context)),
              if (kPaidFeatures)
              row('Premium', app.premium ? tr('Etkin') : tr('Ücretsiz plan'),
                  () => openPremium(context)),
              row(tr('Kullanıcı adı'), app.username == null ? tr('Oluşturulmadı') : '@${app.username}',
                  () => createUsername(context)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: app.notificationsOn,
                onChanged: (v) {
                  app.setNotifications(v);
                  Notifications.reschedule();
                },
                title: Text(tr('Bildirimler'), style: T.heading),
                subtitle: Text(tr('Her sabah 09:00 günlük skor, önemli gökyüzü olaylarından bir gün önce uyarı'),
                    style: T.body.copyWith(fontSize: 12)),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr('Dil'), style: T.heading),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'system', label: Text(tr('Sistem'))),
                      const ButtonSegment(value: 'tr', label: Text('Türkçe')),
                      const ButtonSegment(value: 'en', label: Text('English')),
                    ],
                    selected: {app.lang},
                    onSelectionChanged: (v) => app.setLang(v.first),
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l('Kart sırtı', 'Card back'), style: T.heading),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(children: [
                    for (final (k, name, top, bottom, orn) in cardBackThemes)
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            if (!app.can(PremiumFeature.cardThemes) && k != 'classic') {
                              openPremium(context);
                              return;
                            }
                            app.setCardBack(k);
                          },
                          child: Column(children: [
                            Container(
                              height: 64,
                              margin: const EdgeInsets.symmetric(horizontal: 5),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [Color(top), Color(bottom)]),
                                border: Border.all(
                                    color: app.cardBack == k ? C.accent : Colors.transparent, width: 2),
                              ),
                              child: Center(
                                  child: Icon(Icons.auto_awesome, color: Color(orn), size: 20)),
                            ),
                            const SizedBox(height: 4),
                            Text(L.en ? const {'Gece': 'Night', 'Zümrüt': 'Emerald', 'Oniks': 'Onyx', 'Bordo': 'Burgundy'}[name]! : name,
                                style: T.body.copyWith(fontSize: 11.5)),
                          ]),
                        ),
                      ),
                  ]),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr('Görünüm'), style: T.heading),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'system', label: Text(tr('Sistem'))),
                      ButtonSegment(value: 'light', label: Text(tr('Açık'))),
                      ButtonSegment(value: 'dark', label: Text(tr('Karanlık'))),
                    ],
                    selected: {app.themeMode},
                    onSelectionChanged: (v) => app.setThemeMode(v.first),
                  ),
                ),
              ),
              row(tr('Aydınlatma Metni ve Gizlilik'), tr('KVKK kapsamındaki bilgilendirme'), () => openLegal(context)),
              FutureBuilder<bool>(
                future: Ads.privacyOptionsRequired(),
                builder: (context, s) => s.data == true
                    ? row(l('Reklam gizlilik seçenekleri', 'Ad privacy options'),
                        l('Reklam onayını değiştir', 'Change your ad consent'), Ads.showPrivacyOptions)
                    : const SizedBox.shrink(),
              ),
              row(tr('Hakkında'), tr('EmuAstro 1.0 · logo ve marka EmuAstro’ya aittir'), () => showInfo(context, 'EmuAstro',
                  tr('Gezegen konumları cihazda hesaplanır (Schlyter yöntemi, ~1–2 yay dakikası doğruluk). Ev sistemi: eşit ev. Yorumlar eğlence ve öz farkındalık amaçlıdır.'))),
              const SizedBox(height: 12),
              row(tr('Hesabı ve tüm verileri sil'), tr('Sunucudaki hesabın ve cihazdaki profil, arkadaşlar, sohbet ve rozetler kalıcı silinir'), () async {
                final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                          title: Text(tr('Tüm veriler silinsin mi?')),
                          content: Text(kPaidFeatures
                              ? tr('Hesabın ve tüm verilerin kalıcı olarak silinir. Bu işlem geri alınamaz. Aktif bir aboneliğin varsa, aboneliği App Store / Google Play hesap ayarlarından ayrıca iptal etmelisin.')
                              : tr('Hesabın ve tüm verilerin kalıcı olarak silinir. Bu işlem geri alınamaz.')),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(c, false),
                                child: Text(tr('Vazgeç'))),
                            FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFE5484D),
                                    foregroundColor: Colors.white,
                                    shape: const StadiumBorder(),
                                    textStyle: const TextStyle(
                                        fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 15)),
                                onPressed: () => Navigator.pop(c, true),
                                child: Text(tr('Sil'))),
                          ],
                        ));
                if (ok != true || !context.mounted) return;
                final nav = Navigator.of(context);
                final err = await app.resetAll();
                if (err != null) {
                  if (context.mounted) showInfo(context, tr('Silinemedi'), err);
                  return;
                }
                await Notifications.reschedule();
                nav.popUntil((r) => r.isFirst);
              }, color: Colors.red),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> createUsername(BuildContext context) async {
  final c = TextEditingController(text: app.username ?? '');
  String? err;
  await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
            builder: (ctx, setS) => AlertDialog(
              backgroundColor: C.page,
              title: Text(tr('Kullanıcı adı'), style: T.monoTitleBold),
              content: TextField(
                controller: c,
                autofocus: true,
                decoration: InputDecoration(prefixText: '@', errorText: err),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(tr('Vazgeç'))),
                TextButton(
                    onPressed: () async {
                      final v = c.text.trim().toLowerCase();
                      if (!RegExp(r'^[a-z0-9_.]{3,20}$').hasMatch(v)) {
                        setS(() => err = tr('3–20 karakter: harf, rakam, _ ve .'));
                        return;
                      }
                      final e = await app.setUsername(v);
                      if (!ctx.mounted) return;
                      if (e != null) {
                        setS(() => err = e);
                        return;
                      }
                      Navigator.pop(ctx);
                    },
                    child: Text(tr('Kaydet'))),
              ],
            ),
          ));
}
