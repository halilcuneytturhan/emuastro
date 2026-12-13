import 'package:flutter/material.dart';

import '../astro/extra.dart';
import '../astro/interpret.dart' show planetName, signs, signTrait, scoreLabel, dailyScore;
import '../data/sample.dart' hide scoreLabel;
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dots.dart';
import '../widgets/pickers.dart';
import '../widgets/sprites.dart';
import '../widgets/surface.dart';
import 'friends.dart' show fmtDate;
import 'premium.dart' show openPremium, Store;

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
    final days = [for (var k = 0; k < 7; k++) w.start.add(Duration(days: k))];
    // her günün genel skoru: tüm alanların ortalaması
    final avg = [
      for (final d in days)
        (List.generate(scoreCats.length, (c) => dailyScore(app.chart, d, c)).reduce((a, b) => a + b) /
                scoreCats.length)
            .round()
    ];
    final peak = avg.indexOf(avg.reduce((a, b) => a > b ? a : b));
    final lo = avg.reduce((a, b) => a < b ? a : b);
    final t0 = app.today;
    bool isToday(DateTime d) => d.year == t0.year && d.month == t0.month && d.day == t0.day;
    Widget label(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(upper(s), style: T.sectionLabel.copyWith(color: C.grey)));
    return _page(context, upper(l('Haftalık bülten', 'Weekly bulletin')), '${_d(w.start)} – ${_d(end)}', [
      Pearl(
        pal: Pal.purple,
        radius: 24,
        shadowAlpha: .4,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(l('HAFTANIN TEMASI', 'THEME OF THE WEEK'), style: T.bandKicker)),
            const Sprite('gold', size: 22, cells: 14, shadow: false),
          ]),
          const SizedBox(height: 10),
          Text(w.theme,
              style: const TextStyle(
                  fontFamily: 'Figtree', fontSize: 15, height: 1.45, color: Colors.white)),
          const SizedBox(height: 18),
          // 7 günün genel enerjisi
          SizedBox(
            height: 92,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var k = 0; k < 7; k++)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text('${avg[k]}',
                        style: TextStyle(
                            fontFamily: 'Figtree',
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                            color: Colors.white.withValues(alpha: k == peak ? 1 : .6))),
                    const SizedBox(height: 4),
                    Container(
                      width: k == peak || isToday(days[k]) ? 12 : 8,
                      // haftanın en düşük/en yüksek gününe göre ölçekli
                      height: 12 +
                          40 *
                              ((avg[k] - lo) / ((avg[peak] - lo) == 0 ? 1 : (avg[peak] - lo))),
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: k == peak ? 1 : .42),
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    const SizedBox(height: 6),
                    Text(dayShort(days[k].weekday),
                        style: TextStyle(
                            fontFamily: 'Figtree',
                            fontWeight: isToday(days[k]) ? FontWeight.w800 : FontWeight.w500,
                            fontSize: 10.5,
                            color: Colors.white.withValues(alpha: isToday(days[k]) ? 1 : .7))),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 10),
          Text(
              l('Haftanın en güçlü günü: ${dayName(days[peak].weekday)}',
                  'Strongest day of the week: ${dayName(days[peak].weekday)}'),
              style: TextStyle(
                  fontFamily: 'Figtree', fontSize: 12, color: Colors.white.withValues(alpha: .8))),
        ]),
      ),
      const SizedBox(height: 24),
      label(l('Haftanın en iyi günleri', 'Best days of the week')),
      SheetGroup(rows: [
        for (final (cat, d, s) in w.best)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: C.accent.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(dayShort(d.weekday),
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w700,
                          fontSize: 9.5,
                          color: C.accent)),
                  Text('${d.day}',
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          height: 1.1,
                          color: C.accent)),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(cat, style: T.heading.copyWith(fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(dayName(d.weekday), style: T.body.copyWith(fontSize: 12)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(12)),
                child: Text(l('%$s', '$s%'), style: T.heading.copyWith(fontSize: 13)),
              ),
            ]),
          ),
      ]),
      const SizedBox(height: 24),
      label(l('Bu haftanın gökyüzü', 'This week’s sky')),
      if (w.events.isEmpty)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            const Sprite('moonSmall', size: 26, cells: 16),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                  l('Bu hafta büyük bir ay döngüsü ya da retro başlangıcı yok; ritmini koru.',
                      'No major lunation or retrograde start this week; keep your rhythm.'),
                  style: T.body.copyWith(color: C.ink, fontSize: 13.2, height: 1.4)),
            ),
          ]),
        )
      else
        SheetGroup(rows: [
          for (final e in w.events)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(children: [
                Sprite(e.contains('retro') ? 'mercury' : 'moonSmall', size: 24, cells: 16),
                const SizedBox(width: 14),
                Expanded(child: Text(e, style: T.body.copyWith(color: C.ink, fontSize: 13.4, height: 1.35))),
              ]),
            ),
        ]),
      const SizedBox(height: 16),
      Text(
          l('Skorlar, haftanın her günü için transitlerin doğum haritana etkisinden hesaplanır.',
              'Scores are calculated from how each day’s transits touch your birth chart.'),
          style: T.body.copyWith(fontSize: 10.5, color: C.greyLight)),
    ]);
  }
}

// ---------------- DOĞUM SAATİ BULUCU ----------------

/// Saat bulucuyu açar (ücretsiz araç).
void openRectify(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RectifyScreen()));

/// Doğum saatini bilmeyen kullanıcı için adım adım Yükselen tahmini:
/// giriş → 4 soru (her biri ayrı adım) → sonuç → saati kaydetme.
class RectifyScreen extends StatefulWidget {
  const RectifyScreen({super.key});
  @override
  State<RectifyScreen> createState() => _RectifyScreenState();
}

class _RectifyScreenState extends State<RectifyScreen> {
  // 0: giriş, 1..n: sorular, n+1: sonuç, n+2: kaydedildi
  int step = 0;
  final picked = <int, int>{}; // soru -> seçilen şık
  List<(int, int, String)>? result;
  String? savedSign;

  int get _n => rectifyQuestions.length;

  void _choose(int qi, int oi) {
    setState(() => picked[qi] = oi);
    Future.delayed(const Duration(milliseconds: 280), () {
      if (!mounted) return;
      setState(() {
        if (qi < _n - 1) {
          step = qi + 2;
        } else {
          final qs = rectifyQuestions;
          result = rectify(app.profile.birth, app.profile.place,
              [for (var i = 0; i < _n; i++) qs[i].$2[picked[i]!].$2]);
          step = _n + 1;
        }
      });
    });
  }

  void _back() {
    if (step == 0 || step == _n + 2) {
      Navigator.pop(context);
    } else {
      setState(() => step--);
    }
  }

  (int, int) _window(String range) {
    int m(String s) {
      final p = s.split(':');
      return int.parse(p[0]) * 60 + int.parse(p[1]);
    }

    final parts = range.split('–');
    return (m(parts[0]), m(parts[1]));
  }

  Future<void> _use(int sign, String range) async {
    final (a, b) = _window(range);
    final mid = (a + b) ~/ 2;
    final t = await pickTime(context,
        initial: TimeOfDay(hour: mid ~/ 60, minute: mid % 60),
        title: l('$range arasında bir saat seç', 'Pick a time between $range'));
    if (t == null || !mounted) return;
    final err = app.updateProfile(app.profile.name, app.profile.birth,
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}', app.profile.place);
    if (err != null) {
      showInfo(context, l('Kaydedilemedi', 'Could not save'), err);
      return;
    }
    setState(() {
      savedSign = app.chart.signName('asc');
      step = _n + 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    final inQuiz = step >= 1 && step <= _n;
    return Scaffold(
      backgroundColor: C.page,
      body: PaperBackground(
        child: Padding(
          padding: EdgeInsets.fromLTRB(kSide, top + 12, kSide, bottom + 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: 40,
              child: Row(children: [
                IconButton(
                  onPressed: _back,
                  tooltip: tr('Geri'),
                  icon: Icon(step == 0 || step == _n + 2 ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded,
                      size: 20, color: C.ink),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: inQuiz ? 1 : 0,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: inQuiz ? step / _n : 1),
                        duration: const Duration(milliseconds: 350),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, _) => LinearProgressIndicator(
                          value: v,
                          minHeight: 5,
                          backgroundColor: C.line,
                          valueColor: AlwaysStoppedAnimation(C.accent),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 34,
                  child: inQuiz
                      ? Text('$step/$_n',
                          textAlign: TextAlign.right,
                          style: T.body.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: C.grey))
                      : null,
                ),
              ]),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(.05, 0), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topCenter, children: [...prev, ?cur]),
                child: SingleChildScrollView(key: ValueKey(step), child: _body()),
              ),
            ),
            if (step == 0) ...[
              const SizedBox(height: 12),
              _primary(l('Başlayalım', 'Let’s start'), Icons.arrow_forward_rounded, () => setState(() => step = 1)),
            ],
            if (step == _n + 2) ...[
              const SizedBox(height: 12),
              _primary(l('Tamam', 'Done'), Icons.check_rounded, () => Navigator.pop(context)),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _primary(String text, IconData icon, VoidCallback onTap) => Pressable(
        onTap: onTap,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: C.button,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(text,
                style: const TextStyle(
                    fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 15.5, color: Colors.white)),
            const SizedBox(width: 8),
            Icon(icon, size: 18, color: Colors.white),
          ]),
        ),
      );

  Widget _badge(IconData icon) => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(color: C.accent.withValues(alpha: .12), borderRadius: BorderRadius.circular(16)),
        child: Icon(icon, color: C.accent, size: 26),
      );

  Widget _infoRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Icon(icon, size: 19, color: C.accent),
          const SizedBox(width: 12),
          Text(label, style: T.body.copyWith(fontSize: 13.5)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.right, overflow: TextOverflow.ellipsis, style: T.heading.copyWith(fontSize: 14.5)),
          ),
        ]),
      );

  Widget _step(String n, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: C.panel, shape: BoxShape.circle),
            child: Text(n, style: T.heading.copyWith(fontSize: 12.5, color: C.accent)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(t, style: T.body.copyWith(fontSize: 13.5, color: C.ink, height: 1.4))),
        ]),
      );

  Widget _body() {
    if (step == 0) return _intro();
    if (step <= _n) return _question(step - 1);
    if (step == _n + 1) return _result();
    return _saved();
  }

  Widget _intro() {
    final pr = app.profile;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _badge(Icons.schedule_rounded),
      const SizedBox(height: 18),
      Text(l('Doğum saatini birlikte bulalım', 'Let’s find your birth time'),
          style: T.display.copyWith(fontSize: 28, height: 1.15)),
      const SizedBox(height: 10),
      Text(
          l('Yükselen burç yaklaşık iki saatte bir değişir. Dört kısa soruyla mizacına en uygun Yükselen’i, doğduğun gün o burcun yükseldiği saat aralığıyla birlikte gösteriyoruz.',
              'The Rising sign changes roughly every two hours. With four short questions we show the Rising sign that fits you best, along with the hours it rose on your birthday.'),
          style: T.body.copyWith(fontSize: 14.5, height: 1.45)),
      const SizedBox(height: 22),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
            color: C.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
        child: Column(children: [
          _infoRow(Icons.calendar_today_rounded, tr('Doğum tarihi'), fmtDate(pr.birth)),
          Divider(height: 1, color: C.line),
          _infoRow(Icons.place_outlined, tr('Doğum yeri'), pr.place.split(', ').first),
        ]),
      ),
      const SizedBox(height: 22),
      Text(upper(l('Nasıl çalışır', 'How it works')), style: T.sectionLabel.copyWith(color: C.grey)),
      const SizedBox(height: 12),
      _step('1', l('Seni en iyi anlatan şıkları seç; ilk aklına geleni seçmek en doğrusu.', 'Pick the options that describe you best; your first instinct is usually right.')),
      _step('2', l('Cevaplarına en uyan üç Yükselen burcu ve saat aralıklarını görürsün.', 'See the three Rising signs that match your answers and their time windows.')),
      _step('3', l('İçine sinen aralıktan bir saat seç; haritan ve raporun hemen güncellenir.', 'Pick a time in the window that feels right; your chart and report update instantly.')),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded, size: 18, color: C.grey),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
                l('Bu bir tahmindir. Kesin saat için doğum belgen ya da nüfus kaydın (e-Devlet) en doğru kaynaktır.',
                    'This is an estimate. Your birth certificate is the most accurate source for the exact time.'),
                style: T.body.copyWith(fontSize: 12.5, height: 1.4)),
          ),
        ]),
      ),
    ]);
  }

  Widget _question(int qi) {
    final (q, opts) = rectifyQuestions[qi];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(upper(l('Soru ${qi + 1}', 'Question ${qi + 1}')), style: T.sectionLabel),
      const SizedBox(height: 8),
      Text(q, style: T.display.copyWith(fontSize: 26, height: 1.2)),
      const SizedBox(height: 24),
      for (final (oi, (t, _)) in opts.indexed) ...[
        _option(String.fromCharCode(65 + oi), t, picked[qi] == oi, () => _choose(qi, oi)),
        const SizedBox(height: 10),
      ],
    ]);
  }

  Widget _option(String letter, String text, bool sel, VoidCallback onTap) => Material(
        color: sel ? C.accent.withValues(alpha: .1) : C.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: sel ? C.accent : C.line, width: sel ? 1.6 : 1),
            ),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sel ? C.accent : C.panel,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: sel
                    ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                    : Text(letter, style: T.heading.copyWith(fontSize: 13, color: C.grey)),
              ),
              const SizedBox(width: 14),
              Expanded(child: Text(text, style: T.heading.copyWith(fontSize: 15.5))),
            ]),
          ),
        ),
      );

  /// Premium değilse: saat aralığı, diğer olasılıklar ve saat seçimi kilitli.
  Widget _lock(int others) => Container(
        margin: const EdgeInsets.only(top: 18),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: C.panel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: C.accent.withValues(alpha: .55), width: 1.2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.lock_rounded, size: 20, color: C.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(l('Doğum saatini netleştir', 'Pin down your birth time'),
                  style: T.heading.copyWith(fontSize: 15.5)),
            ),
          ]),
          const SizedBox(height: 8),
          for (final t in [
            l('Bu Yükselen için doğum saati aralığın', 'Your birth time window for this Rising sign'),
            if (others > 0) l('$others olasılık daha ve uyum oranları', '$others more possibilities with match rates'),
            l('Aralıktan saatini seç, haritan güncellensin', 'Pick your time and update your chart'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.check_rounded, size: 16, color: C.accent),
                const SizedBox(width: 8),
                Expanded(child: Text(t, style: T.body.copyWith(fontSize: 13))),
              ]),
            ),
          const SizedBox(height: 10),
          Pressable(
            onTap: () async {
              await openPremium(context);
              if (mounted) setState(() {});
            },
            child: Container(
              height: 46,
              decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(23)),
              alignment: Alignment.center,
              child: Text(Store.ctaLabel(),
                  style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 14.5, color: Colors.white)),
            ),
          ),
        ]),
      );

  Widget _result() {
    final r = result ?? const [];
    if (r.isEmpty) {
      return Text(l('Bir sonuç bulunamadı; soruları yeniden dene.', 'No result found; try the questions again.'),
          style: T.body);
    }
    final (sign, score, range) = r.first;
    final pct = (score / _n * 100).round();
    final open = app.can(PremiumFeature.birthTime);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(upper(l('Sonuç', 'Result')), style: T.sectionLabel),
      const SizedBox(height: 8),
      Text(l('En olası Yükselen’in', 'Your most likely Rising sign'), style: T.display.copyWith(fontSize: 26, height: 1.2)),
      const SizedBox(height: 18),
      Pearl(
        pal: Pal.purple,
        radius: 24,
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text('${l('Yükselen', 'Rising')} ${signs[sign]}',
                  style: const TextStyle(
                      fontFamily: 'InterTight', fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(10)),
              child: Text(l('%$pct uyum', '$pct% match'),
                  style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 12, color: Colors.white)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(_firstTrait(sign),
              style: TextStyle(fontFamily: 'Figtree', fontSize: 13.5, color: Colors.white.withValues(alpha: .85))),
          if (open) ...[
          const SizedBox(height: 16),
          Row(children: [
            Icon(Icons.schedule_rounded, size: 18, color: Colors.white.withValues(alpha: .85)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(l('Doğum saati aralığı: $range', 'Birth time window: $range'),
                  style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w700, fontSize: 14, color: Colors.white)),
            ),
          ]),
          const SizedBox(height: 16),
          Pressable(
            onTap: () => _use(sign, range),
            child: Container(
              height: 48,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
              child: Center(
                child: Text(l('Bu aralıktan saat seç', 'Pick a time in this window'),
                    style: const TextStyle(
                        fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF4C3585))),
              ),
            ),
          ),
          ],
        ]),
      ),
      if (!open) _lock(r.length - 1),
      if (open && r.length > 1) ...[
        const SizedBox(height: 22),
        Text(upper(l('Diğer olasılıklar', 'Other possibilities')), style: T.sectionLabel.copyWith(color: C.grey)),
        const SizedBox(height: 10),
        for (final (s, sc, rg) in r.skip(1)) ...[
          Material(
            color: C.surface,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _use(s, rg),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${l('Yükselen', 'Rising')} ${signs[s]}', style: T.heading.copyWith(fontSize: 15.5)),
                      const SizedBox(height: 2),
                      Text('$rg · ${l('%${(sc / _n * 100).round()} uyum', '${(sc / _n * 100).round()}% match')}',
                          style: T.body.copyWith(fontSize: 12.5)),
                    ]),
                  ),
                  Text(l('Seç', 'Pick'), style: T.heading.copyWith(fontSize: 13.5, color: C.accent)),
                  Icon(Icons.chevron_right_rounded, color: C.accent),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
      const SizedBox(height: 10),
      Center(
        child: TextButton.icon(
          onPressed: () => setState(() {
            picked.clear();
            result = null;
            step = 1;
          }),
          icon: Icon(Icons.refresh_rounded, size: 18, color: C.grey),
          label: Text(l('Soruları yeniden yanıtla', 'Answer again'),
              style: TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w700, color: C.grey)),
        ),
      ),
      Text(
          l('Uyum oranı yalnızca cevaplarının bu burçla örtüşmesini gösterir; kesin saat için doğum belgen en doğru kaynaktır.',
              'The match only shows how well your answers fit this sign; your birth certificate is the most accurate source.'),
          textAlign: TextAlign.center,
          style: T.body.copyWith(fontSize: 11.5, height: 1.4)),
    ]);
  }

  String _firstTrait(int sign) {
    final t = signTrait[sign];
    return '${t[0].toUpperCase()}${t.substring(1)}.';
  }

  Widget _saved() => Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
        const SizedBox(height: 40),
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(color: C.accent.withValues(alpha: .12), shape: BoxShape.circle),
          child: Icon(Icons.check_rounded, size: 44, color: C.accent),
        ),
        const SizedBox(height: 22),
        Text(l('Haritan güncellendi', 'Your chart is updated'),
            textAlign: TextAlign.center, style: T.display.copyWith(fontSize: 26)),
        const SizedBox(height: 10),
        Text(
            l('Doğum saatin ${app.profile.time} olarak kaydedildi. Yükselen’in artık ${savedSign ?? ''}; raporun, evlerin ve günlük yorumların buna göre hesaplanıyor.',
                'Your birth time is saved as ${app.profile.time}. Your Rising sign is now ${savedSign ?? ''}; your report, houses and daily readings use it.'),
            textAlign: TextAlign.center,
            style: T.body.copyWith(fontSize: 14, height: 1.45)),
        const SizedBox(height: 12),
        Text(
            l('Gerçek saatini öğrenirsen Profil’den düzeltebilirsin.',
                'If you learn your exact time, you can correct it in Profile.'),
            textAlign: TextAlign.center,
            style: T.body.copyWith(fontSize: 12.5)),
      ]);
}
