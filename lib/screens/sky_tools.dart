import 'package:flutter/material.dart';

import '../astro/extra.dart';
import '../astro/interpret.dart' show planetName, signs, scoreLabel;
import '../data/sample.dart' hide scoreLabel;
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dots.dart';
import '../widgets/pickers.dart';
import '../widgets/sprites.dart';
import '../widgets/surface.dart';
import 'friends.dart' show fmtDate;

Widget _page(BuildContext context, String kicker, String title, List<Widget> children,
    {String? sub}) {
  final top = MediaQuery.of(context).padding.top;
  return Scaffold(
    backgroundColor: C.page,
    body: PaperBackground(
      child: ListView(
        padding: EdgeInsets.fromLTRB(kSide, top + 14, kSide, 60),
        children: [
          Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Icon(Icons.chevron_left_rounded, size: 32, color: C.ink))),
          const SizedBox(height: 10),
          Text(kicker, style: T.sectionLabel),
          const SizedBox(height: 6),
          Text(title, style: T.monoTitleBold),
          if (sub != null) ...[
            const SizedBox(height: 8),
            Text(sub, style: T.body.copyWith(fontSize: 13)),
          ],
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    ),
  );
}

String _d(DateTime d) => l('${d.day} ${monthName(d.month)}', '${monthName(d.month)} ${d.day}');

const _rulerSprite = {
  'sun': 'gold', 'moon': 'moonSmall', 'mercury': 'mercury', 'venus': 'venus',
  'mars': 'mars', 'jupiter': 'jupiter', 'saturn': 'saturn'
};

// ---------------- SAATLİK GÜN PLANI ----------------

class HourlyPlanScreen extends StatefulWidget {
  const HourlyPlanScreen({super.key});
  @override
  State<HourlyPlanScreen> createState() => _HourlyPlanScreenState();
}

class _HourlyPlanScreenState extends State<HourlyPlanScreen> {
  int dayOffset = 0;
  @override
  Widget build(BuildContext context) {
    final day = app.today.add(Duration(days: dayOffset));
    final slots = hourlyPlan(app.chart, day);
    final best = [...slots]..sort((a, b) => b.score.compareTo(a.score));
    final nowH = DateTime.now().hour;
    return _page(context, upper(l('Saat saat', 'Hour by hour')), l('Günün saatleri', 'Hours of the day'),
        sub: l('Gezegen saatleri ve Ay’ın o saatteki açıları doğum haritanla birlikte okunur.',
            'Planetary hours and the Moon’s aspects at each hour are read against your birth chart.'),
        [
          Row(children: [
            for (var k = 0; k < 3; k++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text([l('Bugün', 'Today'), l('Yarın', 'Tomorrow'), dayName(app.today.add(const Duration(days: 2)).weekday)][k],
                      style: const TextStyle(fontFamily: 'Figtree')),
                  selected: dayOffset == k,
                  onSelected: (_) => setState(() => dayOffset = k),
                ),
              ),
          ]),
          const SizedBox(height: 16),
          Pearl(
            pal: Pal.gold,
            radius: 22,
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              DotText('${best.first.start.toString().padLeft(2, '0')}', pitch: 4.4),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l('Günün en güçlü saati', 'Strongest hour of the day'), style: T.bandKicker),
                  const SizedBox(height: 4),
                  Text('${best.first.start.toString().padLeft(2, '0')}:00–${(best.first.start + 2).toString().padLeft(2, '0')}:00 · ${best.first.theme}',
                      style: T.monoCard.copyWith(fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(best.first.use,
                      style: const TextStyle(fontFamily: 'Figtree', fontSize: 12, color: Colors.white70)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          for (final s in slots)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: C.panel,
                borderRadius: BorderRadius.circular(18),
                border: dayOffset == 0 && nowH >= s.start && nowH < s.start + 2
                    ? Border.all(color: C.accent, width: 1.4)
                    : null,
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 54,
                  child: Text('${s.start.toString().padLeft(2, '0')}:00',
                      style: T.monoTitle.copyWith(fontSize: 15)),
                ),
                Sprite(_rulerSprite[s.ruler]!, size: 22, cells: 14, shadow: false),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${s.theme} · ${planetName[s.ruler]}', style: T.heading.copyWith(fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(s.use, style: T.body.copyWith(fontSize: 12.5)),
                    const SizedBox(height: 4),
                    Text(s.note, style: T.body.copyWith(fontSize: 11.5, color: C.grey)),
                  ]),
                ),
                const SizedBox(width: 8),
                Column(children: [
                  Text(l('%${s.score}', '${s.score}%'),
                      style: T.heading.copyWith(
                          fontSize: 14,
                          color: s.score >= 66 ? const Color(0xFF13905F) : s.score < 45 ? const Color(0xFFB0283F) : C.ink)),
                  Text(scoreLabel(s.score), style: T.body.copyWith(fontSize: 10)),
                ]),
              ]),
            ),
        ]);
  }
}

// ---------------- AY TAKVİMİ VE RİTÜELLER ----------------

class MoonCalendarScreen extends StatelessWidget {
  const MoonCalendarScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final list = lunations(app.chart, app.today);
    return _page(context, upper(l('Ay takvimi', 'Moon calendar')), l('Dolunay ve yeniay ritüelleri', 'Full & New Moon rituals'),
        sub: l('Önümüzdeki 3 ayın ay döngüleri, haritanda dokundukları ev ve sana özel ritüel.',
            'The next 3 months of lunations, the house they touch in your chart and a personal ritual.'),
        [
          for (final x in list)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: Pearl(
                pal: x.full ? Pal.goldBand : Pal.navy,
                radius: 22,
                shadowAlpha: .3,
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Sprite(x.full ? 'gold' : 'moonSmall', size: 26, cells: 16, shadow: false),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                          '${_d(x.date)} · ${signs[x.sign]} ${x.full ? l('Dolunayı', 'Full Moon') : l('Yeniayı', 'New Moon')}',
                          style: T.monoCard.copyWith(fontSize: 14.5)),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Text(lunationRitual(x),
                      style: const TextStyle(fontFamily: 'Figtree', fontSize: 13, height: 1.42, color: Colors.white)),
                ]),
              ),
            ),
        ]);
  }
}

// ---------------- RETRO REHBERİ ----------------

class RetroGuideScreen extends StatelessWidget {
  const RetroGuideScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final list = retroPeriods(app.chart, app.today);
    final now = DateTime.now();
    return _page(context, upper(l('Retro rehberi', 'Retrograde guide')), l('Önümüzdeki 12 ayın retroları', 'Retrogrades in the next 12 months'),
        sub: l('Her retro, haritanda hangi evi etkiliyor ve ne yapmalı?', 'Which house each retrograde affects in your chart, and what to do.'),
        [
          if (list.isEmpty) Text(l('Önümüzdeki 12 ayda retro yok.', 'No retrogrades in the next 12 months.'), style: T.body),
          for (final r in list)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: C.panel,
                borderRadius: BorderRadius.circular(20),
                border: !r.start.isAfter(now) && (r.end == null || r.end!.isAfter(now))
                    ? Border.all(color: C.accent, width: 1.4)
                    : null,
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Sprite(_rulerSprite[r.planet] ?? 'violet', size: 24, cells: 14, shadow: false),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('${planetName[r.planet]} ${l('retrosu', 'retrograde')} · ${signs[r.sign]}',
                        style: T.heading.copyWith(fontSize: 15)),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(r.ongoing ? l('Şu an retroda · ${r.end == null ? '…' : _d(r.end!)} tarihinde bitiyor', 'Retrograde now · ends ${r.end == null ? '…' : _d(r.end!)}') : '${_d(r.start)} – ${r.end == null ? '…' : _d(r.end!)}',
                    style: T.body.copyWith(fontSize: 12.5, color: C.accent, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(retroAdvice(r), style: T.body.copyWith(color: C.ink, fontSize: 13.5, height: 1.4)),
              ]),
            ),
        ]);
  }
}

// ---------------- HAFTALIK BÜLTEN ----------------

class WeeklyScreen extends StatelessWidget {
  const WeeklyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final w = weekly(app.chart, app.today);
    final end = w.start.add(const Duration(days: 6));
    return _page(context, upper(l('Haftalık bülten', 'Weekly bulletin')), '${_d(w.start)} – ${_d(end)}', [
      Pearl(
        pal: Pal.purple,
        radius: 22,
        padding: const EdgeInsets.all(18),
        child: Text(w.theme,
            style: const TextStyle(fontFamily: 'Figtree', fontSize: 14, height: 1.42, color: Colors.white)),
      ),
      const SizedBox(height: 18),
      Text(l('Haftanın en iyi günleri', 'Best days of the week'), style: T.heading),
      const SizedBox(height: 10),
      for (final (cat, d, s) in w.best)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Expanded(child: Text(cat, style: T.body.copyWith(color: C.ink, fontSize: 14))),
            Text('${dayName(d.weekday)} · ${l('%$s', '$s%')}', style: T.heading.copyWith(fontSize: 14)),
          ]),
        ),
      const SizedBox(height: 14),
      Text(l('Bu haftanın gökyüzü', 'This week’s sky'), style: T.heading),
      const SizedBox(height: 8),
      if (w.events.isEmpty)
        Text(l('Bu hafta büyük bir ay döngüsü ya da retro başlangıcı yok; ritmini koru.',
            'No major lunation or retrograde start this week; keep your rhythm.'), style: T.body),
      for (final e in w.events)
        Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('• $e', style: T.body.copyWith(color: C.ink))),
    ]);
  }
}

// ---------------- DOĞUM SAATİ DÜZELTİCİ ----------------

class RectifyScreen extends StatefulWidget {
  const RectifyScreen({super.key});
  @override
  State<RectifyScreen> createState() => _RectifyScreenState();
}

class _RectifyScreenState extends State<RectifyScreen> {
  final answers = <int, List<int>>{};
  List<(int, int, String)>? result;

  @override
  Widget build(BuildContext context) {
    final qs = rectifyQuestions;
    return _page(context, upper(l('Doğum saati', 'Birth time')), l('Yükselenini bul', 'Find your Rising sign'),
        sub: l('Doğum saatini bilmiyorsan dört soruyu yanıtla; mizacına en uygun yükselen burçları ve doğduğun gün bu burçların yükseldiği saat aralıklarını gösterelim.',
            'Don’t know your birth time? Answer four questions; we’ll show the Rising signs that fit you best and the hours they rose on your birthday.'),
        [
          for (final (qi, (q, opts)) in qs.indexed) ...[
            Text('${qi + 1}. $q', style: T.heading.copyWith(fontSize: 14.5)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (oi, (t, signsIdx)) in opts.indexed)
                ChoiceChip(
                  label: Text(t, style: const TextStyle(fontFamily: 'Figtree')),
                  selected: answers[qi] == signsIdx && answers.containsKey(qi) && _sel[qi] == oi,
                  onSelected: (_) => setState(() {
                    answers[qi] = signsIdx;
                    _sel[qi] = oi;
                    result = null;
                  }),
                ),
            ]),
            const SizedBox(height: 16),
          ],
          GestureDetector(
            onTap: answers.length < qs.length
                ? null
                : () => setState(() => result = rectify(app.profile.birth, app.profile.place, answers.values.toList())),
            child: Opacity(
              opacity: answers.length < qs.length ? .4 : 1,
              child: Container(
                height: 52,
                decoration: BoxDecoration(color: C.button, borderRadius: BorderRadius.circular(26)),
                child: Center(
                  child: Text(l('Sonucu göster', 'Show result'),
                      style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800, color: Colors.white)),
                ),
              ),
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: 20),
            Text(l('${fmtDate(app.profile.birth)} · ${app.profile.place}', '${fmtDate(app.profile.birth)} · ${app.profile.place}'),
                style: T.body),
            const SizedBox(height: 10),
            for (final (i, (sign, score, range)) in result!.indexed)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: i == 0 ? C.accent.withValues(alpha: .12) : C.panel,
                    borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${l('Yükselen', 'Rising')} ${signs[sign]}', style: T.heading.copyWith(fontSize: 15)),
                      Text(l('Doğum saati aralığı: $range', 'Birth time window: $range'), style: T.body.copyWith(fontSize: 12.5)),
                    ]),
                  ),
                  TextButton(
                    onPressed: () async {
                      final mid = range.split('–').first;
                      final hm = mid.split(':');
                      final t = await pickTime(context,
                          initial: TimeOfDay(hour: int.parse(hm[0]), minute: int.parse(hm[1])),
                          title: l('Bu aralıkta bir saat seç', 'Pick a time in this window'));
                      if (t == null || !context.mounted) return;
                      final err = app.updateProfile(app.profile.name, app.profile.birth,
                          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}', app.profile.place);
                      showInfo(context, err == null ? l('Kaydedildi', 'Saved') : l('Değiştirilemedi', 'Could not change'),
                          err ?? l('Doğum saatin güncellendi; harita yeniden hesaplandı.', 'Your birth time was updated and the chart recalculated.'));
                    },
                    child: Text(l('Kullan', 'Use'), style: TextStyle(fontFamily: 'Figtree', color: C.accent, fontWeight: FontWeight.w800)),
                  ),
                ]),
              ),
            Text(l('Bu bir tahmindir; kesin saat için nüfus kaydı ya da doğum belgesi en doğrusudur.',
                'This is an estimate; your birth certificate is the most accurate source.'), style: T.body.copyWith(fontSize: 11.5)),
          ],
        ]);
  }

  final _sel = <int, int>{};
}
