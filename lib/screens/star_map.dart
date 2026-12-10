import 'package:flutter/material.dart';

import '../astro/interpret.dart' show planetName, signs, aspName;
import '../data/sample.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/sprites.dart';
import '../widgets/surface.dart';
import '../widgets/wheel.dart';
import 'friends.dart' show fmtDate;
import 'sky_tools.dart' show openRectify;

/// Yıldız haritası: doğum anındaki gökyüzü. Çark, gezegenlerin burç/derece/ev
/// tablosu, element dengesi ve gezegenler arası açılar.
class StarMapScreen extends StatelessWidget {
  const StarMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final c = app.chart;
    final pr = app.profile;
    final w = mq.size.width;
    Widget label(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(upper(s), style: T.sectionLabel.copyWith(color: C.grey)));

    // element dengesi: ateş, toprak, hava, su
    const elems = [
      ('Ateş', 'Fire', Color(0xFFE0603F)),
      ('Toprak', 'Earth', Color(0xFF3E9B6B)),
      ('Hava', 'Air', Color(0xFFE2B33F)),
      ('Su', 'Water', Color(0xFF4C7DD8)),
    ];
    const main = ['sun', 'moon', 'mercury', 'venus', 'mars', 'jupiter', 'saturn', 'uranus', 'neptune', 'pluto'];
    final counts = List.filled(4, 0);
    for (final p in c.planets) {
      if (main.contains(p.id)) counts[p.sign % 4]++;
    }
    if (c.timeKnown) counts[(c.asc / 30).floor() % 4]++;
    final total = counts.reduce((a, b) => a + b);
    final aspects = c.aspects();

    return Scaffold(
      backgroundColor: C.page,
      body: PaperBackground(
        child: ListView(
          padding: EdgeInsets.fromLTRB(kSide, mq.padding.top + 14, kSide, 60),
          children: [
            Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(Icons.chevron_left_rounded, size: 32, color: C.ink))),
            const SizedBox(height: 10),
            Text(upper(l('Yıldız haritası', 'Star map')), style: T.sectionLabel),
            const SizedBox(height: 6),
            Text(pr.name, style: T.monoTitleBold),
            const SizedBox(height: 6),
            Text('${fmtDate(pr.birth)} · ${pr.timeKnown ? pr.time : l('saat bilinmiyor', 'time unknown')} · ${pr.place}',
                style: T.body.copyWith(fontSize: 12.8)),
            const SizedBox(height: 18),
            // büyük üçlü
            Row(children: [
              for (final (i, (id, t, pal)) in [
                ('sun', tr('Güneş'), Pal.gold),
                ('moon', tr('Ay'), Pal.navy),
                ('asc', l('Yükselen', 'Rising'), Pal.purple),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Pearl(
                    pal: pal,
                    radius: 20,
                    shadowAlpha: .35,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(upper(t), style: T.bandKicker.copyWith(fontSize: 9.5)),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(c.shownSign(id),
                            style: const TextStyle(
                                fontFamily: 'Figtree',
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: Colors.white)),
                      ),
                    ]),
                  ),
                ),
              ],
            ]),
            const SizedBox(height: 16),
            // çark
            Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(26)),
              child: Column(children: [
                Center(child: ChartWheel(size: w - kSide * 2 - 36, data: app)),
                const SizedBox(height: 12),
                Text(l('Bir gezegene dokun, anlamını gör.', 'Tap a planet to see what it means.'),
                    style: T.body.copyWith(fontSize: 11.5)),
              ]),
            ),
            const SizedBox(height: 24),
            label(l('Element dengesi', 'Element balance')),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(20)),
              child: Column(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 10,
                    child: Row(children: [
                      for (var k = 0; k < 4; k++)
                        if (counts[k] > 0)
                          Expanded(flex: counts[k], child: Container(color: elems[k].$3)),
                    ]),
                  ),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  for (var k = 0; k < 4; k++)
                    Expanded(
                      child: Column(children: [
                        Text('${(counts[k] * 100 / total).round()}%',
                            style: T.heading.copyWith(fontSize: 14, color: elems[k].$3)),
                        const SizedBox(height: 2),
                        Text(l(elems[k].$1, elems[k].$2), style: T.body.copyWith(fontSize: 11.5)),
                      ]),
                    ),
                ]),
              ]),
            ),
            const SizedBox(height: 24),
            label(l('Gezegenler', 'Planets')),
            SheetGroup(rows: [
              if (c.timeKnown) _row(
                lead: Text('AC', style: T.heading.copyWith(fontSize: 12, color: C.accent)),
                name: l('Yükselen', 'Rising'),
                sign: signs[(c.asc / 30).floor() % 12],
                deg: c.asc % 30,
                house: 1,
              ),
              for (final p in c.planets)
                if (p.id != 'moon' || c.moonSure) _row(
                  lead: Sprite(planetSprite[p.id] ?? 'star', size: 22, cells: 14),
                  name: planetName[p.id] ?? p.id,
                  sign: signs[p.sign],
                  deg: p.degInSign,
                  house: c.timeKnown ? c.house(p.lon) : 0,
                  retro: p.retro,
                ),
            ]),
            if (!c.timeKnown) ...[
              const SizedBox(height: 10),
              Text(
                  l('Doğum saatin bilinmediği için Yükselen ve evler hesaplanmadı.',
                      'Rising and houses are not calculated because your birth time is unknown.'),
                  style: T.body.copyWith(fontSize: 11.5)),
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
                onPressed: () => openRectify(context),
                child: Text(l('Saatini birlikte bulalım →', 'Let’s find your birth time →'),
                    style: TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 13, color: C.accent)),
              ),
            ],
            const SizedBox(height: 24),
            label(l('Açılar', 'Aspects')),
            if (aspects.isEmpty)
              Text(l('Belirgin bir açı yok.', 'No major aspects.'), style: T.body)
            else
              SheetGroup(rows: [
                for (final (a, b, asp) in aspects)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: (asp == 'kare' || asp == 'karşıtlık')
                                ? const Color(0xFFE77BA4)
                                : C.accent),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('${planetName[a]} · ${planetName[b]}',
                            style: T.heading.copyWith(fontSize: 13.6)),
                      ),
                      Text(aspName(asp), style: T.body.copyWith(fontSize: 12.6, color: C.ink)),
                    ]),
                  ),
              ]),
            const SizedBox(height: 10),
            Row(children: [
              for (final (col, t) in [
                (C.accent, l('Uyumlu', 'Harmonious')),
                (const Color(0xFFE77BA4), l('Gergin', 'Tense')),
              ]) ...[
                Container(width: 8, height: 8, decoration: BoxDecoration(color: col, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text(t, style: T.body.copyWith(fontSize: 11.5)),
                const SizedBox(width: 16),
              ],
            ]),
          ],
        ),
      ),
    );
  }

  Widget _row(
          {required Widget lead,
          required String name,
          required String sign,
          required double deg,
          required int house,
          bool retro = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(children: [
          SizedBox(width: 28, child: Center(child: lead)),
          const SizedBox(width: 12),
          Expanded(
            child: Row(children: [
              Flexible(child: Text(name, style: T.heading.copyWith(fontSize: 13.8))),
              if (retro) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                      color: const Color(0xFFE77BA4).withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(6)),
                  child: const Text('R',
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                          color: Color(0xFFD0457A))),
                ),
              ],
            ]),
          ),
          Text('$sign ${deg.floor()}°${((deg % 1) * 60).floor().toString().padLeft(2, '0')}′',
              style: T.body.copyWith(color: C.ink, fontSize: 13)),
          if (house > 0) ...[
          const SizedBox(width: 10),
          Container(
            width: 42,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(10)),
            child: Center(
              child: Text(l('$house. ev', 'H$house'),
                  style: T.body.copyWith(fontSize: 11, color: C.ink, fontWeight: FontWeight.w700)),
            ),
          ),
          ],
        ]),
      );
}
