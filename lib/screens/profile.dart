import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';

import '../data/sample.dart';
import '../astro/interpret.dart' show celebrities, planetName;
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dots.dart';
import '../widgets/sprites.dart';
import '../widgets/surface.dart';
import '../widgets/gift_box.dart';
import '../widgets/wheel.dart';
import 'detail.dart';
import 'daily_cards.dart';
import 'friends.dart' show birthForm;
import 'premium.dart';
import 'star_map.dart';
import 'settings.dart';
import 'tools.dart';
import 'sky_tools.dart';

class ProfileScreen extends StatefulWidget {
  final ScrollController controller;
  final VoidCallback openRelations;
  const ProfileScreen(
      {super.key, required this.controller, required this.openRelations});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final twinCtl = ScrollController();

  Widget _p(Widget w) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: kSide), child: w);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final w = MediaQuery.of(context).size.width;
    final pr = app.profile;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => ListView(
        controller: widget.controller,
        padding: EdgeInsets.only(top: top + 26, bottom: 150),
        children: [
          _p(Text(tr('PROFİL'), style: T.sectionLabel)),
          const SizedBox(height: 4),
          _p(Row(children: [
            Text(pr.name,
                style: T.monoTitleBold.copyWith(
                    fontSize: 26, letterSpacing: 0, fontWeight: FontWeight.w600)),
            const SizedBox(width: 9),
            GestureDetector(
                onTap: () => editProfile(context),
                child: const Sprite('pencil', size: 17, cells: 14)),
            const Spacer(),
            GestureDetector(
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen())),
              behavior: HitTestBehavior.opaque,
              child: Semantics(
                label: tr('Ayarlar'),
                button: true,
                child: Container(
                  width: 44,
                  height: 44,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(color: C.panel, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const Sprite('gear', size: 24, cells: 16),
                ),
              ),
            ),
          ])),
          const SizedBox(height: 22),
          _p(Pressable(
            onTap: () => app.premium
                ? Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const DetailScreen()))
                : openPremium(context),
            child: _GoldFrame(
              on: kPaidFeatures && !app.premium,
              child: Pearl(
                pal: Pal.purpleBand,
                radius: 24,
                sheenAt: const Alignment(.6, -.6),
                sheenSize: .55,
                shadowAlpha: .5,
                shadowBlur: 18,
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                child: _premiumCard(),
              ),
            ),
          )),
          const SizedBox(height: 44),
          _p(Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: app.toggleTransit,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: app.transit ? C.accent : Colors.transparent,
                        border: Border.all(
                            color: const Color(0xFF9C8BE8), width: 1.4)),
                  ),
                  const SizedBox(width: 10),
                  Text('Transit',
                      style: T.monoCard
                          .copyWith(color: const Color(0xFF55506A), fontSize: 13)),
                ]),
              ),
            ),
          )),
          const SizedBox(height: 4),
          Stack(clipBehavior: Clip.none, children: [
            Center(child: ChartWheel(size: w * .597, data: app)),
            Positioned(
              right: kSide,
              bottom: -22,
              child: GestureDetector(
                onTap: () => _fullChart(context),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                      color: C.panel, shape: BoxShape.circle),
                  child: const Icon(Icons.open_in_full_rounded,
                      size: 13, color: Color(0xFF9C8BE8)),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 26),
          _p(Row(children: [
            for (final (k, v) in [
              (tr('Güneş'), app.sun),
              (tr('Ay'), app.moon),
              (tr('Yükselen'), app.asc)
            ])
              Expanded(
                child: Column(children: [
                  Text(k, style: T.body.copyWith(fontSize: 9.4)),
                  const SizedBox(height: 5),
                  Text(v, style: T.heading.copyWith(fontSize: 13.4)),
                ]),
              ),
          ])),
          const SizedBox(height: 28),
          _p(Divider(height: 1, color: C.line)),
          const SizedBox(height: 46),
          _p(Row(children: [
            Text(tr('Koleksiyonum'), style: T.monoTitle),
            const SizedBox(width: 15),
            GestureDetector(
              onTap: () => showInfo(context, tr('Rozetler'),
                  l('Ana Sayfa’daki gökyüzü olaylarına dokun, etkisini oku ve rozeti koleksiyonuna ekle. Şu ana kadar ${app.badges.length} rozet kazandın.', 'Tap a sky event on Home, read its effect and add the badge to your collection. Badges so far: ${app.badges.length}.')),
              child: Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                        center: Alignment(-.4, -.4),
                        colors: [Color(0xFF9C8BE8), Color(0xFF4C35B5)])),
                child: const Center(
                    child: Text('?',
                        style: TextStyle(
                            fontFamily: 'Figtree',
                            fontWeight: FontWeight.w900,
                            fontSize: 10,
                            color: Colors.white))),
              ),
            ),
          ])),
          const SizedBox(height: 17),
          Padding(
              padding: const EdgeInsets.only(left: kSide + 15, right: kSide + 6),
              child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final b in app.badges.toList().reversed.take(3))
                  Pressable(
                   onTap: () => showInfo(context, tr('Koleksiyonum'),
                       b == 'elci'
                           ? l('Elçi rozeti: ${app.invites} arkadaşın davet kodunla EmuAstro’ya katıldı.', 'Ambassador badge: ${app.invites} friends joined EmuAstro with your invite code.')
                           : b.startsWith('streak')
                           ? l('Seri rozeti: ${b.split('-').last} gün üst üste uygulamayı açtın.', 'Streak badge: you opened the app ${b.split('-').last} days in a row.')
                           : l('Gökyüzü rozeti: bu dönemin olayını okuyup koleksiyonuna ekledin.', 'Sky badge: you read this period’s event and added it to your collection.')),
                   child: DottedCircle(
                    size: 92,
                    fill: const Color(0xFFF3EFFF),
                    color: const Color(0xFF9C8BE8),
                    count: 60,
                    child: Sprite(
                        b.startsWith('streak') || b == 'elci'
                            ? 'star'
                            : b.startsWith('ingress')
                            ? 'sun'
                            : b.contains('saturn')
                                ? 'saturn'
                                : 'moon',
                        size: 40,
                        cells: 22),
                  ),
                  ),
                for (var k = app.badges.length; k < 3; k++)
                  DottedCircle(
                    size: 92,
                    fill: C.panel,
                    color: Color(0xFFA3A2A8),
                    count: 60,
                    child: DotText('?',
                        pitch: 3.0, color: Color(0xFF8E8D93), glow: 0),
                  ),
              ])),
          const SizedBox(height: 33),
          _p(Divider(height: 1, color: C.line)),
          const SizedBox(height: 39),
          _p(Text(tr('YILDIZ KARDEŞLERİN'), style: T.sectionLabel)),
          const SizedBox(height: 10),
          _p(Text(tr('Gökyüzünü kimlerle paylaşıyorsun?'), style: T.monoTitle)),
          const SizedBox(height: 28),
          SizedBox(
            height: 194,
            child: ListView.separated(
              controller: twinCtl,
              clipBehavior: Clip.none,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: kSide),
              itemCount: app.twins.length,
              separatorBuilder: (_, __) => const SizedBox(width: 13),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(bottom: 22),
                child: Pressable(
                  onTap: () => _twinSheet(context, app.twins[i]),
                  child: _TwinCard(app.twins[i]),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _p(Divider(height: 1, color: C.line)),
          const SizedBox(height: 37),
          _p(Text(tr('Günün sürprizi'), style: T.monoTitle)),
          const SizedBox(height: 62),
          const _GiftBox(),
          const SizedBox(height: 30),
          _p(Divider(height: 1, color: C.line)),
          const SizedBox(height: 23),
          _p(Text(tr('Araçlar'), style: T.monoTitle)),
          const SizedBox(height: 16),
          for (final (pal, sp, k, t, sub, page, feat) in [
            (Pal.gold, 'gold', l('BUGÜN', 'TODAY'), l('Saat saat günün', 'Your day hour by hour'), l('Hangi saat ne için güçlü?', 'Which hour is strong for what?'), const HourlyPlanScreen() as Widget, PremiumFeature.hourlyPlan),
            (Pal.purpleBand, 'star', kPaidFeatures ? 'PREMIUM' : tr('PLANLA'), tr('Uygun gün bulucu'), tr('İş, buluşma, taşınma için en iyi günler'), const GoodDayFinder() as Widget, PremiumFeature.bestDays),
            (Pal.purple, 'moon', l('HAFTA', 'WEEK'), l('Haftalık bülten', 'Weekly bulletin'), l('Haftanın teması ve en iyi günleri', 'Theme and best days of the week'), const WeeklyScreen() as Widget, PremiumFeature.weeklyBulletin),
            (Pal.navy, 'moonSmall', l('AY', 'MOON'), l('Ay takvimi ve ritüeller', 'Moon calendar & rituals'), l('Dolunay ve yeniayda sana özel niyetler', 'Personal intentions for Full & New Moons'), const MoonCalendarScreen() as Widget, PremiumFeature.moonRituals),
            (Pal.red, 'mercury', l('RETRO', 'RETRO'), l('Retro rehberi', 'Retrograde guide'), l('12 ayın retroları ve haritana etkisi', 'Next 12 months of retrogrades for you'), const RetroGuideScreen() as Widget, PremiumFeature.retroGuide),
            (Pal.amber, 'saturn', kPaidFeatures ? 'PREMIUM' : tr('ÖNGÖRÜ'), tr('Önümüzdeki 12 ay'), tr('Büyük gezegenlerin haritana etkisi'), const YearForecast() as Widget, PremiumFeature.yearAhead),
            (Pal.rose, 'venus', kPaidFeatures ? tr('ÜCRETSİZ') : tr('UYUM'), tr('Hızlı uyum testi'), tr('Doğum tarihiyle uyumunu gör, paylaş'), const QuickMatch() as Widget, null),
            (Pal.green, 'blue', kPaidFeatures ? tr('ÜCRETSİZ') : l('SAAT', 'TIME'), l('Doğum saatini bul', 'Find your birth time'), l('Saatini bilmiyorsan Yükselen’ini tahmin et', 'Estimate your Rising if you don’t know the time'), const RectifyScreen() as Widget, null),
            (Pal.navy, 'moon', tr('PAYLAŞ'), tr('Yılın özeti'), tr('Senin yılın tek kartta'), const YearSummary() as Widget, null),
          ]) ...[
            _p(_NavBand(
                pal: pal,
                sprite: sp,
                kicker: k,
                title: t,
                sub: sub,
                onTap: () => feat != null && !app.can(feat)
                    ? openPremium(context)
                    : Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => page)))),
            const SizedBox(height: 14),
          ],
          const SizedBox(height: 9),
          _p(Divider(height: 1, color: C.line)),
          const SizedBox(height: 23),
          _p(Pressable(onTap: () => editProfile(context), child: _BirthCard(onEdit: () => editProfile(context)))),
          const SizedBox(height: 23),
          _p(_NavBand(
            pal: Pal.plum,
            sprite: 'people',
            kicker: tr('İLİŞKİLER'),
            title: tr('Arkadaşlar ve ilişkiler'),
            sub: tr('Doğum haritalarınızı karşılaştır'),
            onTap: widget.openRelations,
          )),
          const SizedBox(height: 23),
          _p(Builder(builder: (context) {
            void open() => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
            final langName = switch (app.lang) {
              'tr' => 'Türkçe',
              'en' => 'English',
              _ => l('Sistem', 'System'),
            };
            final themeName = switch (app.themeMode) {
              'light' => l('Açık', 'Light'),
              'dark' => l('Karanlık', 'Dark'),
              _ => l('Sistem', 'System'),
            };
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Sprite('gear', size: 22, cells: 16),
                const SizedBox(width: 10),
                Expanded(child: Text(l('Ayarlar', 'Settings'), style: T.monoTitle)),
                GestureDetector(
                  onTap: open,
                  child: Text(l('Tümü', 'All'),
                      style: T.heading.copyWith(color: C.accent, fontSize: 13.4)),
                ),
              ]),
              const SizedBox(height: 12),
              SheetGroup(rows: [
                if (kPaidFeatures)
                  SheetRow(
                      icon: Icons.workspace_premium_outlined,
                      label: 'Premium',
                      value: app.premium ? l('Aktif', 'Active') : l('Ücretsiz plan', 'Free plan'),
                      onTap: open),
                SheetRow(
                    icon: Icons.notifications_none_rounded,
                    label: tr('Bildirimler'),
                    value: app.notificationsOn ? l('Açık', 'On') : l('Kapalı', 'Off'),
                    onTap: open),
                SheetRow(icon: Icons.language_rounded, label: l('Dil', 'Language'), value: langName, onTap: open),
                SheetRow(
                    icon: Icons.dark_mode_outlined,
                    label: l('Görünüm', 'Appearance'),
                    value: themeName,
                    onTap: open),
                SheetRow(
                    icon: Icons.shield_outlined,
                    label: tr('Hesap ve gizlilik'),
                    value: app.username == null ? null : '@${app.username}',
                    onTap: open),
              ]),
            ]);
          })),
        ],
      ),
    );
  }

  void _fullChart(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const StarMapScreen()));
}

Future<void> editProfile(BuildContext context) async {
  final pr = app.profile;
  final r = await birthForm(context,
      title: tr('Profili düzenle'),
      kicker: l('PROFİL', 'PROFILE'),
      subtitle: l('Haritan bu bilgilerden hesaplanır.', 'Your chart is calculated from these details.'),
      sprite: 'pencil',
      name: pr.name,
      birth: pr.birth,
      time: pr.time,
      timeKnown: pr.timeKnown,
      place: pr.place,
      birthLocked: !app.canEditBirth,
      warning: app.canEditBirth
          ? l('Doğum tarihi, saati ve yeri ayda yalnızca bir kez değiştirilebilir. Yükselen ve evler bu bilgilerden hesaplanır; emin olmadan değiştirme.',
              'Birth date, time and place can be changed only once a month. Rising and houses are calculated from them, so only change them if you’re sure.')
          : () {
              final n = app.lastBirthEdit!.add(const Duration(days: 30));
              return l('Doğum bilgilerini bu ay değiştirdin. Bir sonraki değişiklik: ${n.day}.${n.month}.${n.year}. Şimdilik yalnızca ismini değiştirebilirsin.',
                  'You changed your birth details this month. Next change: ${n.day}/${n.month}/${n.year}. For now you can only change your name.');
            }());
  if (r == null) return;
  final (n, b, t, pl, _) = r;
  final err = app.updateProfile(n, b, t, pl);
  if (err != null && context.mounted) showInfo(context, tr('Değiştirilemedi'), err);
}

String _fmt(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

/// Profil'in üstündeki Premium kartı. Premium değilse içinde gerçek bir
/// düğme vardır ki satın alma sayfasını açtığı anlaşılsın.
Widget _premiumCard() {
  const white = Colors.white;
  final dim = Colors.white.withValues(alpha: .82);
  Widget chip(IconData ic, String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(ic, size: 13, color: white),
          const SizedBox(width: 5),
          Text(t, style: const TextStyle(fontFamily: 'Figtree', fontSize: 11.5, fontWeight: FontWeight.w700, color: white)),
        ]),
      );
  final kicker = Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
        color: const Color(0xFFE2C27F), borderRadius: BorderRadius.circular(8)),
    child: Text(
        kPaidFeatures ? (app.premium ? l('PREMIUM AKTİF', 'PREMIUM ACTIVE') : 'EMUASTRO PREMIUM') : tr('KİŞİSEL RAPOR'),
        style: const TextStyle(
            fontFamily: 'Figtree', fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900, color: Color(0xFF3A2A12))),
  );
  if (!kPaidFeatures || app.premium) {
    return Row(children: [
      const Sprite('star', size: 34, cells: 20),
      const SizedBox(width: 16),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          kicker,
          const SizedBox(height: 8),
          Text(kPaidFeatures ? l('Tüm raporun açık', 'Your full report is open') : tr('Haritanın tam raporu'),
              style: const TextStyle(fontFamily: 'InterTight', fontSize: 18, fontWeight: FontWeight.w800, color: white)),
          const SizedBox(height: 3),
          Text(l('Raporunu oku ve tüm araçları kullan', 'Read your report and use every tool'),
              style: TextStyle(fontFamily: 'Figtree', fontSize: 13, color: dim)),
        ]),
      ),
      const _ArrowCircle(),
    ]);
  }
  final free = Store.freeMonths();
  final mText = Store.monthlyPriceText, aText = Store.annualPriceText;
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 6, runSpacing: 6, children: [
            kicker,
            if (free != null) _OfferPill(l('$free AY BİZDEN', '$free MONTHS FREE')),
          ]),
          const SizedBox(height: 10),
          Text(tr('Haritanın tamamını aç'),
              style: const TextStyle(
                  fontFamily: 'InterTight', fontSize: 21, height: 1.15, fontWeight: FontWeight.w800, color: white)),
          const SizedBox(height: 5),
          Text(l('${app.totalSections - app.unlocked} rapor bölümü ve daha fazlası seni bekliyor',
                  '${app.totalSections - app.unlocked} report sections and more are waiting'),
              style: TextStyle(fontFamily: 'Figtree', fontSize: 13, height: 1.35, color: dim)),
        ]),
      ),
      const SizedBox(width: 10),
      const Sprite('star', size: 40, cells: 22),
    ]),
    const SizedBox(height: 12),
    Wrap(spacing: 6, runSpacing: 6, children: [
      chip(Icons.auto_stories_rounded, l('Tam rapor', 'Full report')),
      chip(Icons.forum_rounded, l('Günde $kPremiumDailyQuestions soru', '$kPremiumDailyQuestions questions/day')),
      chip(Icons.favorite_rounded, l('İlişki raporları', 'Relationships')),
    ]),
    if (aText != null || mText != null) ...[
      const SizedBox(height: 14),
      // Fiyat şeridi: mağazadan gelen gerçek fiyatlar; yıllıkta kaç ay hediye.
      Container(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold.withValues(alpha: .45)),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(aText != null ? l('Yıllık plan', 'Yearly plan') : l('Aylık plan', 'Monthly plan'),
                  style: const TextStyle(
                      fontFamily: 'Figtree', fontSize: 12, fontWeight: FontWeight.w800, color: _gold, letterSpacing: .3)),
              const SizedBox(height: 2),
              Text(
                  free != null
                      ? l('12 ay kullan, ${12 - free} ay öde', 'Use 12 months, pay for ${12 - free}')
                      : l('İstediğin an iptal et', 'Cancel anytime'),
                  style: TextStyle(fontFamily: 'Figtree', fontSize: 12.5, height: 1.3, color: dim)),
            ]),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(aText != null ? l('$aText/yıl', '$aText/yr') : l('$mText/ay', '$mText/mo'),
                style: const TextStyle(
                    fontFamily: 'InterTight', fontSize: 17, fontWeight: FontWeight.w800, color: white)),
            if (aText != null && mText != null)
              Text(l('aylık $mText', 'monthly $mText'),
                  style: TextStyle(fontFamily: 'Figtree', fontSize: 11.5, color: dim)),
          ]),
        ]),
      ),
    ],
    const SizedBox(height: 14),
    _ShineButton(
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(Store.ctaLabel(),
            style: const TextStyle(
                fontFamily: 'Figtree', fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(0xFF4B2FA8))),
        const SizedBox(width: 6),
        const Icon(Icons.arrow_forward_rounded, size: 18, color: Color(0xFF4B2FA8)),
      ]),
    ),
  ]);
}

const _gold = Color(0xFFE2C27F);

/// Premium değilken kartın etrafındaki ince altın çerçeve ve hafif parıltı.
class _GoldFrame extends StatelessWidget {
  final bool on;
  final Widget child;
  const _GoldFrame({required this.on, required this.child});
  @override
  Widget build(BuildContext context) {
    if (!on) return child;
    return Container(
      padding: const EdgeInsets.all(1.6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25.6),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6DFA4), Color(0xFFB8862F), Color(0xFFF6DFA4), Color(0xFFB8862F)],
          stops: [0, .35, .7, 1],
        ),
        boxShadow: [
          BoxShadow(color: const Color(0xFFE2A93A).withValues(alpha: .28), blurRadius: 22, spreadRadius: 1),
        ],
      ),
      child: child,
    );
  }
}

/// "3 AY BİZDEN" gibi altın teklif etiketi.
class _OfferPill extends StatelessWidget {
  final String text;
  const _OfferPill(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: const LinearGradient(colors: [Color(0xFFFFE7A8), Color(0xFFE2A93A)]),
          boxShadow: [BoxShadow(color: const Color(0xFFE2A93A).withValues(alpha: .45), blurRadius: 10)],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.card_giftcard_rounded, size: 12, color: Color(0xFF3A2A12)),
          const SizedBox(width: 4),
          Text(text,
              style: const TextStyle(
                  fontFamily: 'Figtree', fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900, color: Color(0xFF3A2A12))),
        ]),
      );
}

/// Beyaz satın alma düğmesi; üzerinden birkaç saniyede bir ışık süzülür.
/// Animasyonlar kapalıysa düz düğme.
class _ShineButton extends StatefulWidget {
  final Widget child;
  const _ShineButton({required this.child});
  @override
  State<_ShineButton> createState() => _ShineButtonState();
}

class _ShineButtonState extends State<_ShineButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(23),
      child: SizedBox(
        height: 46,
        child: Stack(fit: StackFit.expand, children: [
          const ColoredBox(color: Colors.white),
          if (!still)
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                // Turun ilk %40'ında ışık soldan sağa geçer, sonra bekler.
                final t = (_c.value / .4).clamp(0.0, 1.0);
                return FractionalTranslation(
                  translation: Offset(-1 + 2.2 * t, 0),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        Color(0x00F3E3B5),
                        Color(0x88F3E3B5),
                        Color(0x00F3E3B5),
                      ], stops: [.3, .5, .7]),
                    ),
                  ),
                );
              },
            ),
          widget.child,
        ]),
      ),
    );
  }
}

class _ArrowCircle extends StatelessWidget {
  const _ArrowCircle();
  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
            shape: BoxShape.circle, color: Colors.white.withValues(alpha: .14)),
        child: const Icon(Icons.north_east_rounded, color: Colors.white, size: 18),
      );
}

void _twinSheet(BuildContext context, Twin t) {
  final c = celebrities.firstWhere((e) => e.name == t.name);
  final other = Chart.of(BirthData(c.name, c.date, c.place, timeKnown: false));
  final pal = switch (t.pal) {
    'rose' => Pal.rose,
    'amber' => Pal.amber,
    'navy' => Pal.navy,
    _ => Pal.deepGreen,
  };
  String row(String id) =>
      '${planetName[id]}: ${app.chart.shownSign(id)} · ${other.shownSign(id)}';
  showCardSheet(context,
      pal: pal,
      kicker: upper(tr('YILDIZ KARDEŞLERİN')),
      title: '${t.name} · ${t.job}',
      hero: DotText(l('%${t.pct}', '${t.pct}%'), pitch: 5),
      sections: [
        (l('Ortak noktalarınız', 'What you share'), t.common),
        (l('Sen · ${t.name}', 'You · ${t.name}'),
            ['sun', 'moon', 'mercury', 'venus', 'mars'].map(row).join('\n')),
        (l('Not', 'Note'),
            l('Ünlülerin doğum saati bilinmediği için öğlen alınır; Ay ve Yükselen yaklaşıktır.',
                'Celebrity birth times are unknown, so noon is used; Moon and Ascendant are approximate.')),
      ]);
}

class _TwinCard extends StatelessWidget {
  final Twin t;
  const _TwinCard(this.t);
  @override
  Widget build(BuildContext context) {
    final pal = switch (t.pal) {
      'rose' => Pal.rose,
      'amber' => Pal.amber,
      'navy' => Pal.navy,
      _ => Pal.deepGreen,
    };
    return SizedBox(
      width: 209,
      child: Pearl(
        pal: pal,
        radius: 22,
        sheenAt: const Alignment(.55, -.55),
        sheenSize: .6,
        shadowAlpha: .5,
        shadowBlur: 20,
        padding: const EdgeInsets.fromLTRB(18, 18, 0, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DotText('%${t.pct}', pitch: 3.4, dot: .74, glow: .2),
          const SizedBox(height: 14),
          Text(t.name,
              style: const TextStyle(
                  fontFamily: 'Figtree',
                  fontWeight: FontWeight.w700,
                  fontSize: 14.8,
                  color: Colors.white)),
          const SizedBox(height: 2),
          Text(t.job,
              style: TextStyle(
                  fontFamily: 'Figtree',
                  fontSize: 9.4,
                  color: Colors.white.withValues(alpha: .6))),
          const SizedBox(height: 12),
          DotLine(count: 30, filled: (30 * t.pct / 100 * 1.24).round().clamp(0, 30),
              size: 2.6, gap: 1.75, off: Colors.white.withValues(alpha: .2)),
          const SizedBox(height: 14),
          Text(t.common,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(
                  fontFamily: 'Figtree',
                  fontSize: 9.8,
                  color: Colors.white.withValues(alpha: .72))),
        ]),
      ),
    );
  }
}

/// Havada duran 3B pembe kutu. Dokununca kapak açılır, öneri görünür.
class _GiftBox extends StatefulWidget {
  const _GiftBox();
  @override
  State<_GiftBox> createState() => _GiftBoxState();
}

class _GiftBoxState extends State<_GiftBox> with SingleTickerProviderStateMixin {
  late final AnimationController ac =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  bool open = false;

  @override
  void dispose() {
    ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = app.today;
    final lines = [
      d.day.toString().padLeft(2, '0'),
      d.month.toString().padLeft(2, '0'),
      (d.year % 100).toString().padLeft(2, '0')
    ];
    return GestureDetector(
      onTap: () async {
        HapticFeedback.mediumImpact();
        await openDailyCards(context);
        if (mounted) setState(() {});
      },
      child: Column(children: [
        SizedBox(
          width: 205,
          height: 278,
          child: AnimatedBuilder(
            animation: ac,
            builder: (_, __) => Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: GiftBoxPainter(ac.value),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 60, right: 26),
                    child: Column(
                      children: [
                        for (final l in lines) ...[
                          DotText(l, pitch: 6.0, dot: .68, glow: .5),
                          const SizedBox(height: 13),
                        ]
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 26,
                top: 24,
                child: Center(
                  child: Opacity(
                    opacity: 1 - ac.value,
                    child: const Text('emuastro',
                        style: TextStyle(
                            fontFamily: 'Figtree',
                            fontSize: 8.8,
                            fontWeight: FontWeight.w500,
                            color: Color(0xE6FFFFFF))),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Text(app.boxOpenedToday ? l('Bugünün kartları açıldı', 'Today’s cards are revealed') : l('Bugünün kartları kutuda', 'Today’s cards are in the box'),
            style: T.monoCard.copyWith(color: C.ink, fontSize: 14.4)),
        const SizedBox(height: 7),
        Text(app.boxOpenedToday ? l('Tekrar bakmak için dokun', 'Tap to look again') : tr('Açmak için dokun'),
            style: T.body.copyWith(fontSize: 12.4)),
      ]),
    );
  }
}

class _BirthCard extends StatelessWidget {
  final VoidCallback onEdit;
  const _BirthCard({required this.onEdit});
  @override
  Widget build(BuildContext context) {
    final pr = app.profile;
    return Pearl(
      pal: Pal.charcoal,
      radius: 26,
      shadowAlpha: .3,
      shadowBlur: 14,
      sheenAt: const Alignment(.6, -.8),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(tr('Doğum kaydım'), style: T.monoCard.copyWith(fontSize: 14.6)),
          const Spacer(),
          GestureDetector(
            onTap: onEdit,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: Color(0xFF3A393F)),
              child: const Icon(Icons.edit_rounded, color: Colors.white, size: 15),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        Center(child: DotText(_fmt(pr.birth), pitch: 6.0, dot: .7, glow: .55)),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: _cell(l('DOĞUM SAATİ', 'BIRTH TIME'), pr.timeKnown ? pr.time : l('Bilinmiyor', 'Unknown'))),
          const SizedBox(width: 13),
          Expanded(child: _cell(l('DOĞUM YERİ', 'BIRTHPLACE'), pr.place)),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(14)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(app.canEditBirth ? Icons.event_repeat_rounded : Icons.lock_clock_outlined,
                size: 16, color: Colors.white.withValues(alpha: .8)),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                  app.canEditBirth
                      ? l('Doğum tarihi, saati ve yeri ayda yalnızca bir kez değiştirilebilir.',
                          'Birth date, time and place can be changed only once a month.')
                      : () {
                          final n = app.lastBirthEdit!.add(const Duration(days: 30));
                          return l('Bu ay değiştirdin. Sonraki değişiklik: ${n.day}.${n.month}.${n.year}',
                              'Changed this month. Next change: ${n.day}/${n.month}/${n.year}');
                        }(),
                  style: TextStyle(
                      fontFamily: 'Figtree',
                      fontSize: 11.8,
                      height: 1.35,
                      color: Colors.white.withValues(alpha: .85))),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _cell(String k, String v) => Container(
        height: 53,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
            color: const Color(0xFF2B2A30),
            borderRadius: BorderRadius.circular(14)),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(k,
                  style: TextStyle(
                      fontFamily: 'Figtree',
                      fontWeight: FontWeight.w800,
                      fontSize: 8.4,
                      letterSpacing: 1,
                      color: Colors.white.withValues(alpha: .55))),
              const SizedBox(height: 3),
              Text(v,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontFamily: 'Figtree',
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      color: Colors.white)),
            ]),
      );
}

class _NavBand extends StatelessWidget {
  final Pal pal;
  final String sprite, kicker, title, sub;
  final VoidCallback onTap;
  const _NavBand(
      {required this.pal,
      required this.sprite,
      required this.kicker,
      required this.title,
      required this.sub,
      required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          height: 84,
          child: Pearl(
            pal: pal,
            radius: 22,
            sheenAt: const Alignment(.6, -.6),
            shadowAlpha: .45,
            shadowBlur: 16,
            child: Row(children: [
              const SizedBox(width: 22),
              Sprite(sprite, size: 30, cells: 20),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(kicker, style: T.bandKicker),
                      const SizedBox(height: 4),
                      Text(title, style: T.monoCard.copyWith(fontSize: 15)),
                      const SizedBox(height: 3),
                      Text(sub, style: T.bandSub),
                    ]),
              ),
              const _ArrowCircle(),
              const SizedBox(width: 18),
            ]),
          ),
        ),
      );
}
