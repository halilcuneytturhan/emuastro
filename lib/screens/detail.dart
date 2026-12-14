import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../l10n.dart';

import '../data/sample.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/sprites.dart';
import '../widgets/surface.dart';
import 'premium.dart';
import '../widgets/premium_bits.dart';
import 'sky_tools.dart' show openRectify;

class _Back extends StatelessWidget {
  const _Back();
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
              color: C.surface,
              shape: BoxShape.circle,
              border: Border.all(color: C.line)),
          child: Icon(Icons.chevron_left_rounded, color: C.ink),
        ),
      );
}

/// 15 bölümlük kişisel harita raporu. İlk bölüm ücretsiz, diğerleri Premium.
class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key});
  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  int open = 0;
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: C.page,
      body: PaperBackground(
        child: ListenableBuilder(
          listenable: app,
          builder: (context, _) => ListView(
            padding: EdgeInsets.fromLTRB(kSide, top + 14, kSide, 60),
            children: [
              const Align(alignment: Alignment.centerLeft, child: _Back()),
              const SizedBox(height: 22),
              // başlık kartı: büyük üçlü ve açık bölüm oranı
              Pearl(
                pal: Pal.purple,
                radius: 26,
                shadowAlpha: .4,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('KİŞİSEL HARİTAN'), style: T.bandKicker),
                  const SizedBox(height: 8),
                  Text(tr('Tüm rapor'),
                      style: T.monoCard.copyWith(fontSize: 20, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(app.profile.name,
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: .75))),
                  const SizedBox(height: 16),
                  Row(children: [
                    for (final (k, (t, v)) in [
                      (tr('Güneş'), app.sun),
                      (tr('Ay'), app.moon),
                      (tr('Yükselen'), app.asc),
                    ].indexed) ...[
                      if (k > 0) const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(14)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(upper(t),
                                style: TextStyle(
                                    fontFamily: 'Figtree',
                                    fontWeight: FontWeight.w700,
                                    fontSize: 9.5,
                                    letterSpacing: .6,
                                    color: Colors.white.withValues(alpha: .7))),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(v,
                                  style: const TextStyle(
                                      fontFamily: 'Figtree',
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                      color: Colors.white)),
                            ),
                          ]),
                        ),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .22),
                            borderRadius: BorderRadius.circular(3)),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: app.unlocked / reportSections.length,
                          child: Container(
                              decoration: BoxDecoration(
                                  color: Colors.white, borderRadius: BorderRadius.circular(3))),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(l('${app.unlocked}/${reportSections.length} bölüm açık', '${app.unlocked}/${reportSections.length} unlocked'),
                        style: const TextStyle(
                            fontFamily: 'Figtree',
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                            color: Colors.white)),
                  ]),
                ]),
              ),
              const SizedBox(height: 22),
              if (!app.chart.timeKnown) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: C.accent.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: C.accent.withValues(alpha: .35)),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.schedule_rounded, size: 20, color: C.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                          l('Doğum saatin olmadığı için bu rapor Yükselen ve ev bilgisi olmadan hazırlandı. Saatini eklersen tam rapor açılır.',
                              'Your birth time is missing, so this report is prepared without your Rising sign and houses. Add it to unlock the full report.'),
                          style: T.body.copyWith(fontSize: 13, color: C.ink, height: 1.4)),
                    ),
                  ]),
                ),
                const SizedBox(height: 8),
                Pressable(
                  onTap: () => openRectify(context),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(24)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(l('Saatini birlikte bulalım', 'Let’s find your birth time'),
                          style: const TextStyle(
                              fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 14, color: Colors.white)),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
                    ]),
                  ),
                ),
                const SizedBox(height: 22),
              ],
              Text(upper(l('Bölümler', 'Sections')), style: T.sectionLabel.copyWith(color: C.grey)),
              const SizedBox(height: 10),
              for (var i = 0; i < reportSections.length; i++) ...[
                Builder(builder: (context) {
                  final locked = i >= app.unlocked;
                  final isOpen = open == i;
                  final text = reportText(app.chart, i);
                  return Pressable(
                    scale: .985,
                    onTap: () {
                      setState(() => open = open == i ? -1 : i);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      decoration: BoxDecoration(
                        color: C.panel,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: isOpen ? C.accent.withValues(alpha: .5) : Colors.transparent,
                            width: 1.2),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                                color: locked
                                    ? C.greyLight.withValues(alpha: .25)
                                    : isOpen
                                        ? C.accent
                                        : C.accent.withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(11)),
                            child: Center(
                              child: Text('${i + 1}'.padLeft(2, '0'),
                                  style: TextStyle(
                                      fontFamily: 'PlexMono',
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12.5,
                                      color: locked
                                          ? C.grey
                                          : isOpen
                                              ? Colors.white
                                              : C.accent)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(reportSections[i],
                                  style: T.heading.copyWith(
                                      fontSize: 15, color: locked ? C.grey : C.ink)),
                              if (!isOpen) ...[
                                const SizedBox(height: 2),
                                Text(
                                    locked
                                        ? l('Premium · önizlemek için dokun', 'Premium · tap to preview')
                                        : text,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: T.body.copyWith(fontSize: 12.2)),
                              ],
                            ]),
                          ),
                          const SizedBox(width: 8),
                          if (locked && !isOpen)
                            Icon(Icons.lock_outline_rounded, size: 18, color: C.greyLight)
                          else
                            AnimatedRotation(
                              duration: const Duration(milliseconds: 220),
                              turns: isOpen ? .5 : 0,
                              child: Icon(Icons.expand_more_rounded, color: C.grey),
                            ),
                        ]),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: isOpen && locked
                              ? _lockedPreview(text)
                              : isOpen
                              ? Padding(
                                  padding: const EdgeInsets.fromLTRB(2, 14, 2, 2),
                                  child: Text(text,
                                      style: T.body.copyWith(
                                          color: C.ink, fontSize: 14.2, height: 1.5)),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                      ]),
                    ),
                  );
                }),
                const SizedBox(height: 10),
              ],
              if (app.unlocked < reportSections.length) ...[
                const SizedBox(height: 6),
                Pressable(
                  onTap: () => openPremium(context),
                  child: GoldFrame(
                   on: true,
                   child: Pearl(
                    pal: Pal.purple,
                    radius: 22,
                    padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                    child: Row(children: [
                      const Icon(Icons.lock_rounded, size: 20, color: premiumGold),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                            l('Kalan ${reportSections.length - app.unlocked} bölümü Premium ile aç',
                                'Unlock the other ${reportSections.length - app.unlocked} sections with Premium'),
                            style: const TextStyle(
                                fontFamily: 'Figtree',
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: Colors.white)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                            gradient: premiumGoldGradient, borderRadius: BorderRadius.circular(12)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(l('Aç', 'Unlock'),
                              style: const TextStyle(
                                  fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 12.5, color: premiumOnGold)),
                          const Icon(Icons.chevron_right_rounded, size: 18, color: premiumOnGold),
                        ]),
                      ),
                    ]),
                   ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Text(
                  tr('Astrolojik yorumlar eğlence ve öz farkındalık amaçlıdır; tıbbi, finansal, hukuki tavsiye, garanti edilmiş performans veya kesin sonuç değildir.'),
                  style: T.body.copyWith(fontSize: 9.4, color: C.greyLight)),
            ],
          ),
        ),
      ),
    );
  }
  /// Kilitli bölüm önizlemesi: ilk cümle okunur, devamı bulanık, altında
  /// Premium düğmesi. Bulanık kısım kısa tutulur; tamamı Premium'da.
  Widget _lockedPreview(String text) {
    final cut = RegExp(r'[.!?…](\s|$)').firstMatch(text);
    final first = cut == null ? text : text.substring(0, cut.end).trim();
    var rest = cut == null ? '' : text.substring(cut.end).trim();
    if (rest.length > 220) rest = rest.substring(0, 220);
    final style = T.body.copyWith(color: C.ink, fontSize: 14.2, height: 1.5);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(first, style: style),
        if (rest.isNotEmpty)
          ExcludeSemantics(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
              child: Text(rest, maxLines: 3, overflow: TextOverflow.clip, style: style),
            ),
          ),
        const SizedBox(height: 12),
        GoldCta(l('Tamamını oku', 'Read it all'), onTap: () => openPremium(context)),
      ]),
    );
  }
}

class EventDetail extends StatelessWidget {
  final SkyEvent event;
  final Pal pal;
  const EventDetail({super.key, required this.event, required this.pal});
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: C.page,
      body: PaperBackground(
        child: ListenableBuilder(
          listenable: app,
          builder: (context, _) {
            final earned = app.badges.contains(event.key);
            return ListView(
              padding: EdgeInsets.fromLTRB(kSide, top + 14, kSide, 60),
              children: [
                const Align(alignment: Alignment.centerLeft, child: _Back()),
                const SizedBox(height: 18),
                // Başlık kartı: olayın türü, tarihi ve adı tek bakışta.
                Pearl(
                  pal: pal,
                  radius: 26,
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                  child: Row(children: [
                    Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Sprite(event.kind, size: 40, cells: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(event.kicker,
                            style: TextStyle(
                                fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.6,
                                color: Colors.white.withValues(alpha: .75))),
                        const SizedBox(height: 6),
                        Text(event.title,
                            style: const TextStyle(
                                fontFamily: 'InterTight', fontWeight: FontWeight.w800, fontSize: 25, height: 1.15, color: Colors.white)),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 26),
                Text(upper(event.sub), style: T.sectionLabel),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  decoration: BoxDecoration(
                    color: C.panel,
                    borderRadius: BorderRadius.circular(20),
                    border: Border(left: BorderSide(color: C.accent, width: 3)),
                  ),
                  child: Text(event.body,
                      style: T.body.copyWith(color: C.ink, fontSize: 16, height: 1.6, fontWeight: FontWeight.w500)),
                ),
                const SizedBox(height: 26),
                Text(upper(l('Rozet', 'Badge')), style: T.sectionLabel),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: C.panel,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2C27F).withValues(alpha: earned ? .7 : .35), width: 1.2),
                  ),
                  child: Column(children: [
                    Row(children: [
                      EventBadge(event.kind, pal, size: 58, locked: !earned),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(earned ? l('Rozet koleksiyonunda', 'Badge collected') : l('Bu dönemin rozeti', 'This period’s badge'),
                              style: T.heading.copyWith(fontSize: 16)),
                          const SizedBox(height: 4),
                          Text(
                              earned
                                  ? l('Profil › Koleksiyonum bölümünde görebilirsin.', 'See it in Profile › My collection.')
                                  : l('Etkiyi okuduysan rozeti koleksiyonuna ekle.', 'Read the influence? Add the badge to your collection.'),
                              style: T.body.copyWith(fontSize: 13.5, height: 1.4)),
                        ]),
                      ),
                    ]),
                    if (!earned) ...[
                      const SizedBox(height: 14),
                      Pressable(
                        onTap: () {
                          app.earnBadge(event.key);
                          showInfo(context, tr('Rozet kazandın'),
                              l('“${event.title}” rozeti Profil > Koleksiyonum bölümüne eklendi.', 'The “${event.title}” badge was added to Profile > My collection.'));
                        },
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(color: const Color(0xFFE2C27F), borderRadius: BorderRadius.circular(24)),
                          alignment: Alignment.center,
                          child: Text(l('Rozeti koleksiyonuma ekle', 'Add badge to my collection'),
                              style: const TextStyle(
                                  fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF2A1A57))),
                        ),
                      ),
                    ],
                  ]),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
