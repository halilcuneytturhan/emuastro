import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dart:ui' show ImageFilter;

import '../astro/interpret.dart' show daily, scoreCats;
import '../l10n.dart';

import '../data/sample.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dots.dart';
import '../widgets/sprites.dart';
import '../widgets/surface.dart';
import 'detail.dart';
import 'sky_tools.dart';
import 'star_map.dart';
import 'daily_cards.dart';
import 'premium.dart';
import 'tools.dart' show QuickMatch, YearSummary, GoodDayFinder;
import '../widgets/share_card.dart';
import '../widgets/extras.dart';
import '../widgets/premium_bits.dart';
import '../services/pdf_export.dart';

class HomeScreen extends StatelessWidget {
  final ScrollController controller;
  const HomeScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final d = app.today;
    final dateLabel = upper(l('${d.day} ${monthName(d.month)} ${dayName(d.weekday)}',
        '${dayName(d.weekday)}, ${monthName(d.month)} ${d.day}'));
    final events = app.events;
    final banner = events.isEmpty
        ? null
        : (events.toList()
              ..sort((a, b) => a.date.difference(d).abs().compareTo(b.date.difference(d).abs())))
            .first;
    return ListView(
      controller: controller,
      padding: EdgeInsets.only(top: top + 25.5, bottom: 140),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: kSide),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dateLabel, style: T.sectionLabel),
                    const SizedBox(height: 4.5),
                    Text('${tr('Merhaba')}, ${app.profile.name}', style: T.display),
                  ]),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 3, right: 10),
              child: GestureDetector(
                onTap: () {
                  app.markEventsSeen();
                  _notificationsSheet(context, events);
                },
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: Stack(clipBehavior: Clip.none, children: [
                    const Sprite('bell', size: 22, cells: 18),
                    if (app.hasUnseen)
                    Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                                color: Color(0xFFF2343C),
                                shape: BoxShape.circle))),
                  ]),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 24),
        if (banner != null)
          _pad(EventBand(banner, palForEvent(banner),
              onTap: () => openEvent(context, banner, palForEvent(banner)))),
        const SizedBox(height: 16),
        if ((d.month == 2 && d.day <= 14) || (d.month == 12 && d.day >= 15) || (d.month == 1 && d.day <= 7)) ...[
          const SizedBox(height: 12),
          _pad(GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => d.month == 2 ? const QuickMatch() : const YearSummary())),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                Text(d.month == 2 ? '♥' : '✦', style: TextStyle(fontSize: 20, color: C.accent)),
                const SizedBox(width: 12),
                Expanded(child: Text(d.month == 2 ? tr('Sevgililer Günü uyum testi') : l('${d.month == 12 ? d.year : d.year - 1} yılının özeti hazır', 'Your ${d.month == 12 ? d.year : d.year - 1} year in review is ready'),
                    style: T.heading.copyWith(fontSize: 13.6))),
                const Icon(Icons.chevron_right_rounded),
              ]),
            ),
          )),
        ],
        _pad(const _ChartFolders()),
        const SizedBox(height: 23),
        _pad(const _NeverCard()),
        const SizedBox(height: 24),
        _pad(const _TomorrowCard()),
        const SizedBox(height: 24),
        if (!app.boxOpenedToday)
          _pad(Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Pressable(
              onTap: () => openDailyCards(context),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                      colors: [Color(0xFF2E2358), Color(0xFF1A1438)]),
                ),
                child: Row(children: [
                  const Text('✦', style: TextStyle(fontSize: 22, color: Color(0xFFE2C27F))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l('Günün 5 kartı seni bekliyor', 'Your 5 cards of the day are waiting'),
                          style: const TextStyle(
                              fontFamily: 'Figtree',
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: Colors.white)),
                      const SizedBox(height: 2),
                      Text(l('Kutuyu aç, kartları tek tek çevir', 'Open the box and turn the cards'),
                          style: TextStyle(
                              fontFamily: 'Figtree',
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: .7))),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Color(0xFFE2C27F)),
                ]),
              ),
            ),
          )),
        const _Performance(),
        const SizedBox(height: 40),
        _pad(const WeekStrip()),
        const SizedBox(height: 12),
        _pad(Pressable(
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const StarMapScreen())),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: C.accent.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(13)),
                child: const Center(child: Sprite('star', size: 22, cells: 16)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l('Yıldız haritan', 'Your star map'), style: T.heading.copyWith(fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(l('Doğduğun andaki gökyüzü: gezegenler, evler, açılar', 'The sky at your birth: planets, houses, aspects'),
                      style: T.body.copyWith(fontSize: 11.8)),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, color: C.greyLight),
            ]),
          ),
        )),
        const SizedBox(height: 10),
        _pad(Row(children: [
          for (final (ic, t, page) in [
            (Icons.schedule_rounded, l('Saat saat bugün', 'Today by the hour'), const HourlyPlanScreen() as Widget),
            (Icons.view_week_rounded, l('Haftalık bülten', 'Weekly bulletin'), const WeeklyScreen() as Widget),
          ]) ...[
            Expanded(
              child: Pressable(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(16)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(ic, size: 17, color: C.accent),
                    const SizedBox(width: 8),
                    Flexible(child: Text(t, overflow: TextOverflow.ellipsis, style: T.heading.copyWith(fontSize: 13))),
                  ]),
                ),
              ),
            ),
            if (t == l('Saat saat bugün', 'Today by the hour')) const SizedBox(width: 10),
          ],
        ])),
        const SizedBox(height: 16),
        _pad(const MoonCard()),
        const SizedBox(height: 56),
        _pad(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Gökyüzü takvimi'), style: T.monoTitle),
          const SizedBox(height: 6),
          Text(tr('Yaklaşan olaylar ve sana dokunuşları'),
              style: T.body.copyWith(fontSize: 12.6)),
          const SizedBox(height: 11),
          for (final e in events) ...[
            EventBand(e, palForEvent(e),
                onTap: () => openEvent(context, e, palForEvent(e))),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 10),
          Text(tr('Bugünün pusulası'), style: T.monoTitleBold),
          const SizedBox(height: 24),
        ])),
        const _MoveFolders(),
        const SizedBox(height: 25),
        _pad(_DarkButton(
            label: tr('Tüm rapor'),
            mono: true,
            height: 68,
            color: const Color(0xFF1C1B21),
            trailing: const Icon(Icons.chevron_right_rounded,
                color: Colors.white, size: 26),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const DetailScreen())))),
        const SizedBox(height: 43),
        _pad(_DarkButton(
            label: tr('PDF indir / paylaş'),
            height: 61,
            color: C.button,
            trailing: const ShareIcon(size: 13),
            onTap: () async {
              try {
                await exportPdf();
              } catch (e) {
                if (context.mounted) {
                  showInfo(context, 'PDF', l('PDF oluşturulamadı: $e', 'Could not create PDF: $e'));
                }
              }
            })),
        const SizedBox(height: 14),
        _pad(Text(
            tr('Tüm başlıklar tek dosyada. Paylaş menüsünden Dosyalar’a kaydedebilirsin.'),
            style: T.body.copyWith(fontSize: 9.4))),
        const SizedBox(height: 40),
        _pad(Text(
            tr('Astrolojik yorumlar eğlence ve öz farkındalık amaçlıdır; tıbbi, finansal, hukuki tavsiye, garanti edilmiş performans veya kesin sonuç değildir.'),
            style: T.body.copyWith(fontSize: 9.4, color: C.greyLight))),
      ],
    );
  }
}

/// Bildirimler: bugünün özeti ve yaklaşan gökyüzü olayları.
void _notificationsSheet(BuildContext context, List<SkyEvent> events) {
  final d = app.today;
  String when(DateTime t) {
    final diff = DateTime(t.year, t.month, t.day).difference(DateTime(d.year, d.month, d.day)).inDays;
    if (diff == 0) return l('Bugün', 'Today');
    if (diff == 1) return l('Yarın', 'Tomorrow');
    if (diff == -1) return l('Dün', 'Yesterday');
    return l('${t.day} ${monthName(t.month)}', '${monthName(t.month)} ${t.day}');
  }

  Widget item({required Widget lead, required String title, required String sub, required String tag, VoidCallback? onTap}) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(13)),
              child: Center(child: lead),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(title, style: T.heading.copyWith(fontSize: 14))),
                  Text(tag, style: T.body.copyWith(fontSize: 11, color: C.grey)),
                ]),
                const SizedBox(height: 3),
                Text(sub, style: T.body.copyWith(fontSize: 12.6, height: 1.35)),
              ]),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Icon(Icons.chevron_right_rounded, size: 20, color: C.greyLight),
              ),
            ],
          ]),
        ),
      );

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => EmuSheet(
      kicker: upper(l('${d.day} ${monthName(d.month)}', '${monthName(d.month)} ${d.day}')),
      title: tr('Bildirimler'),
      icon: const Sprite('bell', size: 24, cells: 18),
      children: [
        Text(upper(l('Bugün', 'Today')), style: T.sectionLabel.copyWith(color: C.grey)),
        const SizedBox(height: 8),
        SheetGroup(rows: [
          item(
            lead: Text(l('%${app.day.scores[0]}', '${app.day.scores[0]}%'),
                style: T.heading.copyWith(fontSize: 12.5, color: C.accent)),
            title: l('Günün ritmi', 'Rhythm of the day'),
            sub: '${scoreCats[0].$1}: ${scoreLabel(app.day.scores[0])}',
            tag: l('Bugün', 'Today'),
          ),
          item(
            lead: const Icon(Icons.do_not_disturb_on_outlined, size: 20, color: Color(0xFFB0304A)),
            title: tr('Bugün uzak dur'),
            sub: app.neverToday,
            tag: l('Bugün', 'Today'),
          ),
        ]),
        if (events.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(upper(tr('Gökyüzü takvimi')), style: T.sectionLabel.copyWith(color: C.grey)),
          const SizedBox(height: 8),
          SheetGroup(rows: [
            for (final e in events)
              item(
                lead: Sprite(e.kind, size: 24, cells: 16),
                title: e.title,
                sub: l('Haritana etkileri hazır.', 'Your personal reading is ready.'),
                tag: when(e.date),
                onTap: () {
                  Navigator.pop(ctx);
                  openEvent(context, e, palForEvent(e));
                },
              ),
          ]),
        ],
        const SizedBox(height: 14),
        Row(children: [
          Icon(Icons.notifications_active_outlined, size: 15, color: C.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
                l('Her sabah 09:00’da günün özeti, pazartesileri haftalık bülten gelir. Ayarlar’dan kapatabilirsin.',
                    'Daily summary every morning at 09:00 and the weekly bulletin on Mondays. You can turn them off in Settings.'),
                style: T.body.copyWith(fontSize: 11.5, height: 1.35)),
          ),
        ]),
      ],
    ),
  );
}

Widget _pad(Widget w) =>
    Padding(padding: const EdgeInsets.symmetric(horizontal: kSide), child: w);

Pal palForEvent(SkyEvent e) => switch (e.kind) {
      'sun' => Pal.redBand,
      'moon' => Pal.goldBand,
      _ => Pal.greenBand,
    };

String get todayTag => l('${app.today.day} ${monthName(app.today.month)} · emuastro', '${monthName(app.today.month)} ${app.today.day} · emuastro');

void openEvent(BuildContext context, SkyEvent e, Pal pal) =>
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => EventDetail(event: e, pal: pal)));

/// Doğum Dosyan yığını.
class _ChartFolders extends StatelessWidget {
  const _ChartFolders();
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 330,
      child: LayoutBuilder(builder: (ctx, c) {
        final w = c.maxWidth;
        Widget back(
                {required double top,
                required double l,
                required double r,
                required double tabS,
                required double tabE,
                required Pal pal,
                required String label}) =>
            Positioned(
              top: top,
              left: l,
              right: r,
              height: 330 - top - 30,
              child: Pearl(
                pal: pal,
                shadowAlpha: .25,
                sheenAt: const Alignment(.5, -1),
                shape: (s) => folderPath(s,
                    tabStart: tabS, tabEnd: tabE, tabH: 34, slope: 26, r: 22),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.only(left: tabS + 14, top: 9),
                    child: SizedBox(
                        width: tabE - tabS,
                        height: 18,
                        child: Center(
                            child: Text(label,
                                style: T.tabLabel.copyWith(
                                    fontSize: (T.tabLabel.fontSize ?? 12) + 1,
                                    color: Colors.white.withValues(alpha: .85),
                                    fontWeight: FontWeight.w600)))),
                  ),
                ),
              ),
            );
        return Stack(clipBehavior: Clip.none, children: [
          back(
              top: 0,
              l: 19.5,
              r: 18,
              tabS: (w - 37.5) * .5 - 15,
              tabE: (w - 37.5) * .78,
              pal: Pal.pink,
              label: tr('GÜNEŞ')),
          back(
              top: 25,
              l: 8,
              r: 8.5,
              tabS: (w - 16.5) * .4 - 18,
              tabE: (w - 16.5) * .68,
              pal: Pal.blue,
              label: tr('YÜKSELEN')),
          Positioned(
            top: 50,
            left: 0,
            right: 0,
            height: 280,
            child: Pressable(
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DetailScreen())),
              child: Pearl(
                pal: Pal.purple,
                sheenAt: const Alignment(.42, .02),
                sheenSize: .42,
                sheenAngle: -1.05,
                sheenStretch: 2.3,
                shadowAlpha: .45,
                shadowBlur: 24,
                shadowY: 12,
                shape: (s) => folderPath(s,
                    tabEnd: w * .43, tabH: 35, slope: 30, r: 24, tr: 20),
                child: const _ChartFolderFront(),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

class _ChartFolderFront extends StatelessWidget {
  const _ChartFolderFront();
  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Positioned(
          left: 16,
          top: 8,
          child: Text(tr('Doğum Dosyan'),
              style: TextStyle(
                  fontFamily: 'PlexMono',
                  fontWeight: FontWeight.w500,
                  fontSize: 13.6,
                  letterSpacing: .3,
                  color: Colors.white))),
      // dokunulabilir olduğu belli olsun: sağ üstte "aç" düğmesi
      Positioned(
        right: 18,
        top: 42,
        child: Container(
          height: 30,
          padding: const EdgeInsets.only(left: 12, right: 6),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .18),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withValues(alpha: .35), width: .8)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(l('Dosyayı aç', 'Open file'),
                style: const TextStyle(
                    fontFamily: 'Figtree',
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                    color: Colors.white)),
            const Icon(Icons.chevron_right_rounded, size: 18, color: Colors.white),
          ]),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: 106,
        child: Column(children: [
          DotText('${app.unlocked}/${app.totalSections}', pitch: 6.75),
          const SizedBox(height: 12),
          Text(
              app.premium
                  ? l('Tüm ${app.totalSections} bölüm açık', 'All ${app.totalSections} sections unlocked')
                  : l('${app.unlocked} bölüm açık · ${app.totalSections - app.unlocked} bölüm Premium\'da', '${app.unlocked} section unlocked · ${app.totalSections - app.unlocked} in Premium'),
              style: const TextStyle(
                  fontFamily: 'Figtree',
                  fontSize: 12.6,
                  fontWeight: FontWeight.w500,
                  color: Color(0xE6FFFFFF))),
        ]),
      ),
      Positioned(
        left: 31,
        right: 31,
        top: 211,
        // açık bölüm oranı: sayfa göstergesi (kaydırma) sanılmasın diye çubuk
        child: Container(
          height: 6,
          decoration: BoxDecoration(
              // kilitli kısım altın tonda: geri kalanın Premium'da olduğu sezilsin
              color: app.premium
                  ? Colors.white.withValues(alpha: .22)
                  : premiumGold.withValues(alpha: .38),
              borderRadius: BorderRadius.circular(3)),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: app.unlocked / app.totalSections,
            child: Container(
                decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(3))),
          ),
        ),
      ),
      Positioned(
        left: 22,
        bottom: 22,
        width: app.premium ? 228 : null,
        right: app.premium ? null : 168,
        child: Text(tr('Mizaç, duygusal dünya, gölge yönler, aşk ve kariyer kodların.'),
            style: TextStyle(
                fontFamily: 'Figtree',
                fontSize: 10.6,
                height: 1.3,
                color: Colors.white.withValues(alpha: .6))),
      ),
      if (!app.premium)
        Positioned(
          right: 18,
          bottom: 18,
          width: 140,
          child: GestureDetector(
            onTap: () => openPremium(context),
            // Altın, üzerinden ışık süzülen düğme: kaç bölümün kilitli olduğunu söyler.
            child: ShineButton(
              height: 34,
              color: premiumGold,
              gradient: const LinearGradient(colors: [Color(0xFFFFE7A8), Color(0xFFE2A93A)]),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Sprite('lock', size: 12, cells: 11, shadow: false),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                      l('${app.totalSections - app.unlocked} bölümü aç', 'Unlock ${app.totalSections - app.unlocked}'),
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: const TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: Color(0xFF3A2A12))),
                ),
              ]),
            ),
          ),
        ),
    ]);
  }
}

class _NeverCard extends StatelessWidget {
  const _NeverCard();
  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => showCardSheet(context,
          pal: Pal.red,
          kicker: upper(tr('Bugün uzak dur')),
          title: app.neverToday,
          sections: [
            (l('Bunun yerine', 'Instead'), app.day.todo),
            (l('Dikkat', 'Watch out'), app.day.watch),
            (l('Neden?', 'Why?'),
                l('Bu uyarı, bugün gökyüzündeki en sıkı gergin açının doğum haritanda dokunduğu noktaya göre seçilir. Etkisi gün içinde azalır.',
                    'This warning is chosen from the tightest tense aspect in today’s sky touching your birth chart. Its effect fades during the day.')),
          ]),
      child: ShareCard(
      text: '${tr('Bugün uzak dur')}: ${app.neverToday}',
      child: Pearl(
      pal: Pal.red,
      radius: 23,
      sheenAt: const Alignment(.9, -.9),
      sheenSize: .45,
      shadowAlpha: .55,
      shadowBlur: 22,
      shadowY: 10,
      padding: const EdgeInsets.fromLTRB(21.5, 20, 21.5, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Bugün uzak dur'), style: T.monoCard),
        const SizedBox(height: 11),
        Text(app.neverToday, style: T.cardBody),
        const SizedBox(height: 18),
        Row(children: [
          Text(todayTag, style: T.small.copyWith(color: Colors.white54)),
          const Spacer(),
          const ShareTap(child: ShareIcon(size: 12.5)),
        ]),
      ]),
    ),
    ),
    );
  }
}

class _Performance extends StatefulWidget {
  const _Performance();
  @override
  State<_Performance> createState() => _PerformanceState();
}


/// Kart destesi: ön kart parmağı izler, bırakınca yumuşakça uçar ya da geri döner.
mixin _SwipeDeck<W extends StatefulWidget> on State<W>, TickerProviderStateMixin<W> {
  double dx = 0;
  late final AnimationController _fly = AnimationController(vsync: this);
  void Function()? _flyListener;

  void deckUpdate(DragUpdateDetails d) {
    if (_fly.isAnimating) return;
    setState(() => dx += d.primaryDelta ?? 0);
  }

  /// [advance] yön ile çağrılır: -1 sola (sonraki), 1 sağa (önceki).
  void deckEnd(DragEndDetails d, double width, void Function(int dir) advance) {
    if (_fly.isAnimating) return;
    final v = d.primaryVelocity ?? 0;
    final go = dx.abs() > width * .22 || v.abs() > 450;
    final dir = go ? (dx != 0 ? dx.sign.toInt() : (v < 0 ? -1 : 1)) : 0;
    final from = dx;
    final to = go ? dir * width * 1.1 : 0.0;
    if (_flyListener != null) _fly.removeListener(_flyListener!);
    _flyListener = () => setState(() => dx = from + (to - from) * Curves.easeOutCubic.transform(_fly.value));
    _fly.addListener(_flyListener!);
    _fly.duration = Duration(milliseconds: go ? 240 : 300);
    _fly.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      setState(() {
        if (go) advance(dir);
        dx = 0;
      });
    });
  }

  Widget deckFront(Widget child) => Transform.translate(
      offset: Offset(dx, 0),
      child: Transform.rotate(angle: dx / 1400, child: child));

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }
}

class _PerformanceState extends State<_Performance>
    with TickerProviderStateMixin, _SwipeDeck {
  int front = 0;
  static const _pals = [Pal.gold, Pal.navy, Pal.deepGreen, Pal.onyx, Pal.red];

  // Günün kartları desteye eklenince kartlar yukarıdan süzülerek gelir.
  final _deckKey = GlobalKey();
  late final AnimationController _arrive = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500), value: 1);

  @override
  void initState() {
    super.initState();
    deckArrival.addListener(_onArrival);
  }

  Future<void> _onArrival() async {
    // Ana sayfa sekmesine geçilmesini bekle, desteye kaydır, sonra oynat.
    _arrive.value = 0;
    setState(() => front = 0);
    await Future.delayed(const Duration(milliseconds: 120));
    final ctx = _deckKey.currentContext;
    if (ctx != null && ctx.mounted) {
      await Scrollable.ensureVisible(ctx,
          alignment: .35,
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic);
    }
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    await _arrive.forward(from: 0);
  }

  @override
  void dispose() {
    deckArrival.removeListener(_onArrival);
    _arrive.dispose();
    super.dispose();
  }

  /// k: kartın destedeki görsel sırası (0 en arka, 2 en ön). Arkadakiler
  /// önce gelir; her kart yukarıdan, hafif dönerek süzülüp yerine oturur.
  Widget _arrival(int k, Widget child) => AnimatedBuilder(
        animation: _arrive,
        child: child,
        builder: (_, c) {
          final start = k * .2;
          final t = ((_arrive.value - start) / .6).clamp(0.0, 1.0);
          if (t >= 1) return c!;
          final e = Curves.easeOutBack.transform(t);
          return Opacity(
            opacity: (t * 2.5).clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset((1 - e) * (k.isEven ? 90 : -90), -(1 - e) * 520),
              child: Transform.rotate(angle: (1 - e) * (k.isEven ? .35 : -.35), child: c),
            ),
          );
        },
      );
  int get n => scoreCats.length;
  List<(String, int, String, Pal)> get cards => [
        for (var c = 0; c < n; c++)
          (scoreCats[c].$1, app.day.scores[c], scoreLabel(app.day.scores[c]), _pals[c])
      ];

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final cw = w * .6935; // 298 / 430
    const ch = 359.0;
    // çizim sırası: en altta önceki, üstünde sıradaki, en önde aktif kart.
    // Kaydırınca hep görünen arka kart (sıradaki) öne gelir.
    final order = [(front + n - 1) % n, (front + 1) % n, front];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _pad(Text(tr('BUGÜNÜN ENERJİSİ'), style: T.sectionLabel)),
      const SizedBox(height: 13),
      _pad(Row(children: [
        Expanded(child: Text(tr('Günün ritmi'), style: T.monoTitle)),
        Container(
          width: 51,
          height: 29,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF0E6),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFF5C9A8), width: .8),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 11,
              height: 13,
              decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFF7B07A), Color(0xFFF58C8C)])),
            ),
            const SizedBox(width: 8),
            Text('${app.streak}',
                style: TextStyle(
                    fontFamily: 'Figtree',
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: Color(0xFF0B0A0F))),
          ]),
        ),
      ])),
      const SizedBox(height: 34),
      SizedBox(
        key: _deckKey,
        height: ch + 14,
        child: GestureDetector(
          onHorizontalDragUpdate: deckUpdate,
          onHorizontalDragEnd: (d) => deckEnd(
              d, w, (dir) => front = (front + 1) % n),
          child: Stack(alignment: Alignment.topCenter, children: [
            for (final i in order)
              AnimatedPositioned(
                key: ValueKey(i),
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                top: i == front ? 0 : 10,
                left: w / 2 -
                    cw / 2 +
                    (i == front ? 0 : (i == (front + 1) % n ? 37 : -29)),
                width: cw,
                height: ch,
                child: _arrival(order.indexOf(i), (i == front ? deckFront : (Widget c) => c)(AnimatedRotation(
                  duration: const Duration(milliseconds: 380),
                  turns: i == front
                      ? 0
                      : (i == (front + 1) % n ? 4.5 / 360 : -4 / 360),
                  child: Pressable(
                    onTap: () => i == front
                        ? _perfSheet(context, i)
                        : setState(() => front = i),
                    child: ShareCard(
                    text: '${cards[i].$1}: %${cards[i].$2} ${cards[i].$3}',
                    child: _PerfCard(
                      data: cards[i], isFront: i == front, cw: cw))),
                ))),
              ),
          ]),
        ),
      ),
    ]);
  }
}

void _perfSheet(BuildContext context, int c) {
  final pals = [Pal.gold, Pal.navy, Pal.deepGreen, Pal.onyx, Pal.red];
  final v = app.day.scores[c];
  final trend = app.day.trends[c];
  final days = [for (var k = 6; k >= 0; k--) app.today.subtract(Duration(days: k))];
  showCardSheet(context,
      pal: pals[c],
      kicker: upper(tr('Günün ritmi')),
      title: '${scoreCats[c].$1} · ${scoreLabel(v)}',
      hero: Row(children: [
        DotText(l('%$v', '$v%'), pitch: 5),
        const Spacer(),
        for (var k = 0; k < 7; k++)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Column(children: [
              Container(
                width: 8,
                height: 50 * trend[k],
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: k == 6 ? 1 : .45),
                    borderRadius: BorderRadius.circular(4)),
              ),
              const SizedBox(height: 4),
              Text(dayShort(days[k].weekday).substring(0, 1),
                  style: const TextStyle(fontFamily: 'Figtree', fontSize: 10, color: Colors.white70)),
            ]),
          ),
      ]),
      sections: [
        (l('Bu skor ne anlatıyor?', 'What does this score mean?'),
            l('0–100 arası skor; bugünkü gezegenlerin doğum haritandaki ${scoreCats[c].$1.toLowerCase()} ile ilgili noktalara yaptığı uyumlu ve gergin açılardan hesaplanır.',
                'A 0–100 score calculated from today’s harmonious and tense aspects to the points in your chart linked to ${scoreCats[c].$1.toLowerCase()}.')),
        (l('Son 7 gün', 'Last 7 days'),
            [for (var k = 0; k < 7; k++) '${dayShort(days[k].weekday)} ${(trend[k] * 100).round()}'].join(' · ')),
        (l('Bugün için öneri', 'Tip for today'), app.day.todo),
      ]);
}

class _PerfCard extends StatelessWidget {
  final (String, int, String, Pal) data;
  final bool isFront;
  final double cw;
  const _PerfCard({required this.data, required this.isFront, required this.cw});
  @override
  Widget build(BuildContext context) {
    final (title, v, label, pal) = data;
    return Pearl(
      pal: pal,
      radius: 29,
      sheenAt: const Alignment(.3, .05),
      sheenSize: .55,
      lightFrom: const Alignment(-.4, -1),
      shadowAlpha: isFront ? .5 : .3,
      shadowBlur: 26,
      shadowY: 14,
      child: Stack(children: [
        Positioned(
            left: 21,
            top: 20,
            child: Text(title, style: T.monoCard.copyWith(fontSize: 15.6))),
        Positioned(
          right: 18,
          top: 19,
          child: GestureDetector(
            onTap: () => showInfo(context, title,
                l('Günün ritmi, transitlerin doğum haritana etkisinden hesaplanan 0–100 arası bir skordur. %$v: $label.', 'The rhythm of the day is a 0–100 score from how transits affect your birth chart. $v%: $label.')),
            child: Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                      center: Alignment(-.4, -.4),
                      colors: [Colors.white, Color(0xFFB9B6CC)]),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: .25),
                        blurRadius: 2,
                        offset: const Offset(0, 1))
                  ]),
              child: const Center(
                  child: Text('?',
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                          color: Color(0xFF5B48B5)))),
            ),
          ),
        ),
        // arkadaki kartların yazıları da çizilir: kart kayarken alttaki
        // kartın içeriği şimdiden görünür, öne gelince yazı birden belirmez.
        ...[
          Positioned(
            left: 0,
            right: 0,
            top: 86,
            child: Column(children: [
              DotText('%$v', pitch: 9.1, dot: .68),
              const SizedBox(height: 10),
              Text(label,
                  style: const TextStyle(
                      fontFamily: 'Figtree',
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                      color: Color(0xE6FFFFFF))),
            ]),
          ),
          Positioned(
              left: 20,
              right: 20,
              top: 252,
              height: 56,
              child: CustomPaint(painter: _TrendPainter(app.day.trends[scoreCats.indexWhere((e) => e.$1 == title)]))),
          Positioned(
            left: 20,
            right: 20,
            bottom: 18,
            child: Row(children: [
              Text(todayTag,
                  style: T.small.copyWith(color: Colors.white70)),
              const Spacer(),
              const ShareTap(child: ShareIcon(size: 12.5)),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<double> v;
  _TrendPainter(this.v);
  @override
  void paint(Canvas canvas, Size s) {
    final grid = Paint()..color = Colors.white.withValues(alpha: .16);
    for (final gy in [0.0, .5, 1.0]) {
      for (var x = 0.0; x <= s.width; x += 4.2) {
        canvas.drawCircle(Offset(x, s.height * gy), .55, grid);
      }
    }
    for (var i = 1; i < v.length; i++) {
      final x = s.width * i / (v.length - 1);
      for (var y = 0.0; y <= s.height; y += 4.2) {
        canvas.drawCircle(Offset(x, y), .5, grid);
      }
    }
    final dot = Paint()..color = Colors.white;
    for (var i = 0; i < v.length; i++) {
      final o = Offset(s.width * i / (v.length - 1) * .985 + 3,
          s.height * (1 - v[i] * 1.0) + 2);
      if (i == v.length - 1) {
        canvas.drawCircle(o, 8.5, Paint()..color = Colors.white.withValues(alpha: .35));
        canvas.drawCircle(o, 5.4, dot);
      } else {
        canvas.drawCircle(o, 3, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

/// Görünürlük ve Hareket: kaydırılabilir dosya destesi.
class _MoveFolders extends StatefulWidget {
  const _MoveFolders();
  @override
  State<_MoveFolders> createState() => _MoveFoldersState();
}

class _MoveFoldersState extends State<_MoveFolders>
    with TickerProviderStateMixin, _SwipeDeck {
  int active = 0;
  // Kaydırılıp arkaya giden kart: arkada görünürken yumuşakça belirir.
  int? _sent;
  static const pals = [Pal.green, Pal.ochre, Pal.red, Pal.onyx];
  static const _tabStarts = [0.0, 34.0, 92.0, 142.0];
  static const _dur = Duration(milliseconds: 460);

  /// Kesirli derinlik için sekme başlangıcı (geçişte sekme kayarak yer değiştirir).
  static double _tabAt(double d) {
    final i = d.floor().clamp(0, 3), j = d.ceil().clamp(0, 3);
    return _tabStarts[i] + (_tabStarts[j] - _tabStarts[i]) * (d - i);
  }

  @override
  Widget build(BuildContext context) {
    const tabW = 147.0;
    // arkadan öne: index 3,2,1,0 (aktif en önde)
    final order = List.generate(4, (k) => (active + 3 - k) % 4);
    return Column(children: [
      SizedBox(
        height: 302,
        child: GestureDetector(
          onHorizontalDragUpdate: deckUpdate,
          onHorizontalDragEnd: (d) => deckEnd(d, MediaQuery.of(context).size.width, (dir) {
                _sent = active;
                active = (active + 1) % 4;
              }),
          child: Stack(children: [
            for (final i in order)
              Builder(builder: (_) {
                final depth = (i - active + 4) % 4; // 0 = önde
                final top = 24.0 * (3 - (3 - depth)) ;
                final width = MediaQuery.of(context).size.width;
                return AnimatedPositioned(
                  key: ValueKey(i),
                  duration: _dur,
                  curve: Curves.easeOutCubic,
                  top: 72 - top,
                  left: kSide + depth * 10.0,
                  right: kSide + depth * 9.0 - (depth == 0 ? 0 : 0),
                  height: 227 + top,
                  child: TweenAnimationBuilder<double>(
                    // Kaydırılan kart arkaya geçince sıfırdan belirir; diğerleri tam görünür kalır.
                    key: ValueKey('fade$i${_sent == i ? active : -1}'),
                    tween: Tween(begin: _sent == i ? 0 : 1, end: 1),
                    duration: _dur,
                    curve: Curves.easeOut,
                    builder: (_, fade, child) => Opacity(opacity: fade, child: child),
                    child: TweenAnimationBuilder<double>(
                    tween: Tween(end: depth.toDouble()),
                    duration: _dur,
                    curve: Curves.easeOutCubic,
                    builder: (_, d, __) => (depth == 0
                        ? (Widget c) => Opacity(
                            // Kaydırırken kart uzaklaştıkça solar; ani kaybolma olmaz.
                            opacity: (1 - (dx.abs() / width) * .9).clamp(0.0, 1.0),
                            child: deckFront(c))
                        : (Widget c) => c)(GestureDetector(
                    onTap: () {
                      if (i != active) {
                        setState(() {
                          _sent = null;
                          active = i;
                        });
                        return;
                      }
                      final pal = pals[i];
                      showCardSheet(context,
                          pal: pal,
                          kicker: app.moves[i].$1,
                          title: app.moves[i].$2,
                          sections: [
                            for (var k = 0; k < 4; k++)
                              if (k != i) (app.moves[k].$1, app.moves[k].$2),
                          ]);
                    },
                    child: ShareCard(
                     text: '${app.moves[i].$1}: ${app.moves[i].$2}',
                     child: Pearl(
                      pal: pals[i],
                      shadowAlpha: .45 - (d.clamp(0.0, 1.0)) * .3,
                      sheenAt: const Alignment(.45, .35),
                      sheenSize: .6,
                      shape: (s) {
                        final ts = _tabAt(d);
                        return folderPath(s,
                            tabStart: ts,
                            tabEnd: ts + tabW - 20 * (1 - d.clamp(0.0, 1.0)),
                            tabH: 34,
                            slope: 26,
                            r: 24,
                            tr: 18);
                      },
                      child: Stack(children: [
                        Positioned(
                          left: _tabAt(d),
                          top: 9,
                          width: tabW - 10,
                          child: Padding(
                            padding: EdgeInsets.only(left: 30 - 8 * d.clamp(0.0, 1.0)),
                            child: Text(app.moves[i].$1,
                                style: T.tabLabel.copyWith(
                                    fontSize: (T.tabLabel.fontSize ?? 12) + 1,
                                    color: Colors.white.withValues(
                                        alpha: 1 - .15 * d.clamp(0.0, 1.0)))),
                          ),
                        ),
                        Positioned(
                            left: 22,
                            right: 22,
                            // arka kartta yazı öndekinin sekme boşluğundan taşmasın
                            top: 54 + 24 * d.clamp(0.0, 1.0),
                            child: Opacity(
                              // 2. karttan sonrası görünmez; geçişte yazı yavaşça solar/belirir.
                              opacity: (2 - d).clamp(0.0, 1.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(app.moves[i].$2,
                                      style: const TextStyle(
                                          fontFamily: 'Figtree',
                                          fontSize: 15.4,
                                          height: 1.45,
                                          color: Colors.white)),
                                  const SizedBox(height: 12),
                                  Text(todayTag,
                                      style: T.small.copyWith(
                                          color: Colors.white60)),
                                ]),
                            ),
                          ),
                        if (depth == 0)
                          const Positioned(
                              right: 16, bottom: 14, child: ShareTap(child: ShareIcon(size: 12.5))),
                      ]),
                    ),
                    ),
                  )),
                  ),
                  ),
                );
              }),
          ]),
        ),
      ),
      const SizedBox(height: 8),
      Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
              4,
              (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == active ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: i == active
                            ? const Color(0xFF2FC873)
                            : C.line),
                  ))),
    ]);
  }
}

class _DarkButton extends StatelessWidget {
  final String label;
  final bool mono;
  final double height;
  final Color color;
  final Widget trailing;
  final VoidCallback onTap;
  const _DarkButton(
      {required this.label,
      this.mono = false,
      required this.height,
      required this.color,
      required this.trailing,
      required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(height / 2)),
          child: Row(children: [
            Expanded(
                child: Text(label,
                    style: mono
                        ? T.monoCard.copyWith(fontSize: 14.6)
                        : const TextStyle(
                            fontFamily: 'Figtree',
                            fontWeight: FontWeight.w800,
                            fontSize: 13.8,
                            color: Colors.white))),
            trailing,
          ]),
        ),
      );
}

double clamp01(double v) => math.max(0, math.min(1, v));


/// Ana sayfada her gün değişen "Yarın için" kartı: yarının en güçlü alanı
/// herkese görünür; öneri cümlesi ve "en şanslı günler" Premium'da.
class _TomorrowCard extends StatelessWidget {
  const _TomorrowCard();

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final d = daily(app.chart, DateTime(now.year, now.month, now.day + 1));
    final cats = scoreCats;
    var best = 0;
    for (var i = 1; i < d.scores.length && i < cats.length; i++) {
      if (d.scores[i] > d.scores[best]) best = i;
    }
    final open = app.premium;
    const gold = Color(0xFFE2C27F);
    final tip = Text(d.todo,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontFamily: 'Figtree', fontSize: 13, height: 1.4, color: Colors.white.withValues(alpha: .88)));
    return Pressable(
      onTap: () => open
          ? Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GoodDayFinder()))
          : openPremium(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(colors: [Color(0xFF2E2358), Color(0xFF1A1438)]),
          border: Border.all(color: gold.withValues(alpha: .6)),
          boxShadow: open
              ? null
              : [BoxShadow(color: const Color(0xFFE2A93A).withValues(alpha: .22), blurRadius: 18, spreadRadius: 1)],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(l('YARIN İÇİN', 'FOR TOMORROW'),
                style: const TextStyle(
                    fontFamily: 'Figtree', fontSize: 10.5, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: gold)),
            const Spacer(),
            if (!open) const Icon(Icons.lock_outline_rounded, size: 15, color: gold),
          ]),
          const SizedBox(height: 6),
          Text(l('${cats[best].$1} öne çıkıyor · %${d.scores[best]}', '${cats[best].$1} stands out · ${d.scores[best]}%'),
              style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 15, color: Colors.white)),
          const SizedBox(height: 6),
          if (open)
            tip
          else
            ExcludeSemantics(child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 2.6, sigmaY: 2.6), child: tip)),
          const SizedBox(height: 10),
          Container(height: 1, color: Colors.white.withValues(alpha: .1)),
          const SizedBox(height: 10),
          Row(children: [
            const Text('✦', style: TextStyle(fontSize: 15, color: gold)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(l('Bu ayın en uygun günlerini bul', 'Find this month’s best days'),
                  style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w700, fontSize: 13, color: Colors.white)),
            ),
            if (open)
              const Icon(Icons.chevron_right_rounded, color: gold)
            else
              Container(
                padding: const EdgeInsets.fromLTRB(9, 4, 5, 4),
                decoration: BoxDecoration(gradient: premiumGoldGradient, borderRadius: BorderRadius.circular(11)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.lock_rounded, size: 12, color: premiumOnGold),
                  const SizedBox(width: 4),
                  Text(l('Premium', 'Premium'),
                      style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 11.5, color: premiumOnGold)),
                  const Icon(Icons.chevron_right_rounded, size: 16, color: premiumOnGold),
                ]),
              ),
          ]),
        ]),
      ),
    );
  }
}
