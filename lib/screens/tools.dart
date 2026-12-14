import 'package:flutter/material.dart';

import '../widgets/pickers.dart';

import '../l10n.dart';

import '../astro/ephemeris.dart';
import '../astro/interpret.dart';
import '../data/sample.dart' hide Chart, BirthData, scoreLabel, scoreCats;
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dots.dart';
import '../widgets/share_card.dart';
import '../widgets/sprites.dart';
import '../widgets/surface.dart';
import 'friends.dart' show fmtDate;
import 'premium.dart';
import 'package:share_plus/share_plus.dart';
import '../astro/extra.dart' show inviteCode, decodeInvite;

List<String> get _days => [for (var i = 1; i <= 7; i++) dayName(i)];
List<String> get _months => [for (var i = 1; i <= 12; i++) monthName(i)];

Widget _scaffold(BuildContext context, String kicker, String title, List<Widget> children) {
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
                  child: const Icon(Icons.chevron_left_rounded, size: 32))),
          const SizedBox(height: 10),
          Text(kicker, style: T.sectionLabel),
          const SizedBox(height: 6),
          Text(title, style: T.monoTitleBold),
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    ),
  );
}

Widget _lockedRow(BuildContext context, String t) => GestureDetector(
      onTap: () => openPremium(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Icon(Icons.lock_rounded, color: C.accent),
          const SizedBox(width: 12),
          Expanded(child: Text(t, style: T.heading.copyWith(fontSize: 13.5))),
          const Icon(Icons.chevron_right_rounded),
        ]),
      ),
    );

// ---------------- UYGUN GÜN BULUCU ----------------

class GoodDayFinder extends StatefulWidget {
  const GoodDayFinder({super.key});
  @override
  State<GoodDayFinder> createState() => _GoodDayFinderState();
}

class _GoodDayFinderState extends State<GoodDayFinder> {
  static List<(String, int, List<String>)> get purposes => [
    (tr('İş görüşmesi'), 1, ['mercury', 'sun', 'jupiter']),
    (tr('İlk buluşma'), 0, ['venus', 'moon']),
    (tr('Taşınma / yeni başlangıç'), 2, ['moon', 'jupiter', 'mars']),
    (tr('Önemli bir karar'), 1, ['mercury', 'saturn']),
    (tr('Spor hedefi başlatmak'), 2, ['mars', 'sun']),
  ];
  int sel = 0;

  @override
  Widget build(BuildContext context) {
    final (_, cat, planets) = purposes[sel];
    final days = <(DateTime, int, String)>[];
    for (var k = 0; k < 30; k++) {
      final d = app.today.add(Duration(days: k));
      var s = dailyScore(app.chart, d, cat).toDouble();
      final hits = transitHits(app.chart, DateTime(d.year, d.month, d.day, 12), only: planets);
      String why = tr('Genel akış destekleyici.');
      for (final h in hits) {
        final good = h.asp == 'üçgen' || h.asp == 'altmışlık';
        s += good ? 6 : (h.asp == 'kavuşum' ? 2 : -6);
        if (good && why.startsWith('Genel')) why = '${aspectPhrase(h.transit, h.natal, h.asp)} destekliyor.';
      }
      days.add((d, s.round().clamp(5, 99), why));
    }
    days.sort((a, b) => b.$2.compareTo(a.$2));
    return _scaffold(context, kPaidFeatures ? tr('PREMIUM ARAÇ') : tr('ARAÇ'), tr('Uygun gün bulucu'), [
      Text(tr('Ne için gün arıyorsun?'), style: T.body.copyWith(color: C.ink)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < purposes.length; i++)
          ChoiceChip(
            label: Text(purposes[i].$1, style: const TextStyle(fontFamily: 'Figtree')),
            selected: sel == i,
            onSelected: (_) => setState(() => sel = i),
          ),
      ]),
      const SizedBox(height: 20),
      Text(tr('Önümüzdeki 30 günün en uygun günleri'), style: T.heading),
      const SizedBox(height: 12),
      for (final (i, (d, s, why)) in days.take(5).indexed)
        if (i > 0 && !app.premium)
          _lockedRow(context, l('${i + 1}. gün Premium’da', 'Day ${i + 1} is in Premium'))
        else
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: Pearl(
              pal: i == 0 ? Pal.purple : Pal.charcoal,
              radius: 20,
              shadowAlpha: .2,
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                DotText('%$s', pitch: 3.4, glow: .2),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${d.day} ${_months[d.month - 1]} ${_days[d.weekday - 1]}',
                        style: T.monoCard.copyWith(fontSize: 14)),
                    const SizedBox(height: 4),
                    Text(why,
                        style: TextStyle(
                            fontFamily: 'Figtree',
                            fontSize: 11.5,
                            color: Colors.white.withValues(alpha: .7))),
                  ]),
                ),
              ]),
            ),
          ),
    ]);
  }
}

// ---------------- YILLIK ÖNGÖRÜ ----------------

const _outerTheme = {
  'jupiter': 'büyüme ve fırsat',
  'saturn': 'sorumluluk ve olgunlaşma',
  'uranus': 'ani değişim ve özgürleşme',
  'neptune': 'hayaller ve sezgi',
  'pluto': 'derin dönüşüm',
};
const _outerThemeEn = {
  'jupiter': 'growth and opportunity', 'saturn': 'responsibility and maturity',
  'uranus': 'sudden change and liberation', 'neptune': 'dreams and intuition', 'pluto': 'deep transformation',
};
const _natalAreaEn = {
  'sun': 'identity and goals', 'moon': 'emotional world and home', 'mercury': 'communication and learning',
  'venus': 'relationships and money', 'mars': 'energy and career moves', 'jupiter': 'beliefs and luck',
  'saturn': 'structure and duties', 'pluto': 'areas of power', 'asc': 'appearance and approach',
};
const _natalArea = {
  'sun': 'kimliğin ve hedeflerin',
  'moon': 'duygusal dünyan ve evin',
  'mercury': 'iletişimin ve eğitimin',
  'venus': 'ilişkilerin ve paran',
  'mars': 'enerjin ve kariyer hamlelerin',
  'jupiter': 'inançların ve şansın',
  'saturn': 'düzenin ve sorumlulukların',
  'pluto': 'güç alanların',
  'asc': 'görünüşün ve yaklaşımın',
};

class YearForecast extends StatelessWidget {
  const YearForecast({super.key});
  @override
  Widget build(BuildContext context) {
    // ayın tonu: 0 sakin, 1 destekleyici, 2 zorlayıcı
    final tones = <int>[];
    final movers = <List<String>>[];
    final months = <(DateTime, List<String>)>[];
    for (var m = 0; m < 12; m++) {
      final d = DateTime(app.today.year, app.today.month + m, 15);
      final hits = transitHits(app.chart, d,
              only: ['jupiter', 'saturn', 'uranus', 'neptune', 'pluto'])
          .where((h) => h.orb < 3)
          .take(3);
      final lines = [
        for (final h in hits)
          l('${aspectPhrase(h.transit, h.natal, h.asp)}: ${_natalArea[h.natal] ?? ''} alanında ${_outerTheme[h.transit]} ${h.asp == 'kare' || h.asp == 'karşıtlık' ? 'sınavı' : 'desteği'}.', '${aspectPhrase(h.transit, h.natal, h.asp)}: ${h.asp == 'kare' || h.asp == 'karşıtlık' ? 'a test' : 'support'} of ${_outerThemeEn[h.transit]} for your ${_natalAreaEn[h.natal] ?? ''}.')
      ];
      final sun = positions(d.toUtc()).first;
      if (lines.isEmpty) {
        lines.add(app.chart.timeKnown
            ? l('Güneş haritanın ${app.chart.house(sun.lon)}. evinde: sakin ve dengeli bir ay; ${signs[sun.sign]} temaları öne çıkıyor.', 'The Sun is in your house ${app.chart.house(sun.lon)}: a calm, balanced month; ${signs[sun.sign]} themes stand out.')
            : l('Güneş ${signLoc[sun.sign]}: sakin ve dengeli bir ay; ${signs[sun.sign]} temaları öne çıkıyor.', 'The Sun is ${signLoc[sun.sign]}: a calm, balanced month; ${signs[sun.sign]} themes stand out.'));
      }
      months.add((d, lines));
      final hard = hits.any((h) => h.asp == 'kare' || h.asp == 'karşıtlık');
      tones.add(hits.isEmpty ? 0 : hard ? 2 : 1);
      movers.add([for (final h in hits) h.transit]);
    }
    const toneCol = [Color(0xFF9C8BE8), Color(0xFF2FC873), Color(0xFFE77BA4)];
    final toneName = [l('Sakin', 'Calm'), l('Destekleyici', 'Supportive'), l('Zorlayıcı', 'Challenging')];
    const sprite = {
      'jupiter': 'jupiter', 'saturn': 'saturn', 'uranus': 'blue', 'neptune': 'neptune', 'pluto': 'pluto'
    };
    return _scaffold(context, kPaidFeatures ? tr('PREMIUM RAPOR') : tr('ÖNGÖRÜ RAPORU'), tr('Önümüzdeki 12 ay'), [
      Text(tr('Jüpiter, Satürn, Uranüs, Neptün ve Plüton’un doğum haritana etkileri.'),
          style: T.body.copyWith(fontSize: 13)),
      const SizedBox(height: 16),
      // yılın özeti: 12 ayın tonu
      Pearl(
        pal: Pal.amber,
        radius: 24,
        shadowAlpha: .4,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l('ÖNÜMÜZDEKİ 12 AYIN ÖZETİ', 'YOUR NEXT 12 MONTHS'), style: T.bandKicker),
          const SizedBox(height: 14),
          Row(children: [
            for (final (k, t) in [
              (1, l('Destekleyici\nay', 'Supportive\nmonths')),
              (2, l('Zorlayıcı\nay', 'Challenging\nmonths')),
              (0, l('Sakin\nay', 'Calm\nmonths')),
            ]) ...[
              if (k != 1) const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(children: [
                    Text('${tones.where((x) => x == k).length}',
                        style: const TextStyle(
                            fontFamily: 'Figtree',
                            fontWeight: FontWeight.w800,
                            fontSize: 24,
                            color: Colors.white)),
                    const SizedBox(height: 2),
                    Text(t,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'Figtree',
                            fontSize: 11.5,
                            height: 1.25,
                            color: Colors.white.withValues(alpha: .9))),
                  ]),
                ),
              ),
            ],
          ]),
          const SizedBox(height: 12),
          Text(
              l('Destekleyici aylar fırsat ve kolaylık, zorlayıcı aylar sabır ve emek ister.',
                  'Supportive months bring opportunity and ease; challenging months ask for patience and effort.'),
              style: TextStyle(
                  fontFamily: 'Figtree', fontSize: 12, height: 1.35, color: Colors.white.withValues(alpha: .9))),
        ]),
      ),
      const SizedBox(height: 22),
      // zaman çizelgesi
      for (final (i, (d, lines)) in months.indexed)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: i > 0 && !app.premium
                    ? GestureDetector(
                        onTap: () => openPremium(context),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                              color: C.panel, borderRadius: BorderRadius.circular(18)),
                          child: Row(children: [
                            Icon(Icons.lock_rounded, size: 18, color: C.accent),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(l('${_months[d.month - 1]} ${d.year} Premium’da', '${_months[d.month - 1]} ${d.year} is in Premium'),
                                    style: T.heading.copyWith(fontSize: 13.4))),
                            Icon(Icons.chevron_right_rounded, color: C.greyLight),
                          ]),
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                        decoration: BoxDecoration(
                            color: C.panel, borderRadius: BorderRadius.circular(18)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(
                              width: 6,
                              height: 22,
                              decoration: BoxDecoration(
                                  color: toneCol[tones[i]], borderRadius: BorderRadius.circular(3)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(
                                    '${_months[d.month - 1]} ${d.year}${i == 0 ? l(' · bu ay', ' · this month') : ''}',
                                    style: T.heading.copyWith(fontSize: 15))),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                  color: toneCol[tones[i]].withValues(alpha: .16),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Text(toneName[tones[i]],
                                  style: TextStyle(
                                      fontFamily: 'Figtree',
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11,
                                      color: toneCol[tones[i]])),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          for (final (k, line) in lines.indexed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: Sprite(
                                      k < movers[i].length ? (sprite[movers[i][k]] ?? 'star') : 'gold',
                                      size: 18,
                                      cells: 12),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: Text(line,
                                        style: T.body.copyWith(color: C.ink, fontSize: 13.4, height: 1.42))),
                              ]),
                            ),
                        ]),
                      ),
              ),
            ),
          ]),
        ),
    ]);
  }
}

// ---------------- HIZLI UYUM TESTİ ----------------

class QuickMatch extends StatefulWidget {
  const QuickMatch({super.key});
  @override
  State<QuickMatch> createState() => _QuickMatchState();
}

class _QuickMatchState extends State<QuickMatch> {
  final name = TextEditingController();
  DateTime? birth;
  (int, List<String>)? result;
  Chart? other;

  void _calc() {
    if (birth == null) return;
    final n = name.text.trim().isEmpty ? 'O' : name.text.trim();
    other = Chart.of(BirthData(n, DateTime(birth!.year, birth!.month, birth!.day, 12),
        'İstanbul, Türkiye', timeKnown: false));
    setState(() => result = synastry(app.chart, other!));
  }

  @override
  Widget build(BuildContext context) {
    return _scaffold(context, kPaidFeatures ? tr('ÜCRETSİZ') : tr('UYUM'), tr('Hızlı uyum testi'), [
      Text(tr('Yalnızca doğum tarihiyle iki harita arasındaki uyumu gör, sonucu paylaş.'),
          style: T.body),
      const SizedBox(height: 16),
      TextField(controller: name, decoration: InputDecoration(labelText: tr('Onun ismi'))),
      const SizedBox(height: 10),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(tr('Doğum tarihi'), style: TextStyle(fontFamily: 'Figtree')),
        trailing: Text(birth == null ? tr('Seç') : fmtDate(birth!), style: T.heading),
        onTap: () async {
          final d = await pickDate(context, initial: DateTime(1998), first: DateTime(1920), last: DateTime.now());
          if (d != null) {
            birth = d;
            _calc();
          }
        },
      ),
      const SizedBox(height: 8),
      // davet kodu: doğum bilgisini kodlar; arkadaş uygulamada girince
      // ikinizin uyumu saatli ve yerli tam haritayla hesaplanır
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l('Uyum kodu ile tam uyum', 'Full match with a match code'), style: T.heading.copyWith(fontSize: 14)),
          const SizedBox(height: 4),
          Text(l('Kodunu arkadaşına gönder; o da uygulamada girince doğum saati ve yeriyle tam uyumunuzu görür.',
                  'Send your code; when your friend enters it in the app you both see a full match with birth time and place.'),
              style: T.body.copyWith(fontSize: 12.5)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextButton.icon(
                onPressed: () => shareOut(ShareParams(
                    text: l('EmuAstro’da uyumumuza bak! Uygulamada İlişkiler > Hızlı uyum testi > “Kod gir” bölümüne şu kodu yaz: ${inviteCode(BirthData(app.profile.name, app.profile.local, app.profile.place))}',
                        'Check our match on EmuAstro! In the app go to Quick match test > “Enter code” and type: ${inviteCode(BirthData(app.profile.name, app.profile.local, app.profile.place))}'))),
                icon: Icon(Icons.ios_share_rounded, color: C.accent, size: 18),
                label: Text(l('Kodumu paylaş', 'Share my code'),
                    style: TextStyle(fontFamily: 'Figtree', color: C.accent, fontWeight: FontWeight.w800)),
              ),
            ),
            Expanded(
              child: TextButton.icon(
                onPressed: () async {
                  final c = TextEditingController();
                  final code = await showDialog<String>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                            title: Text(l('Uyum kodu', 'Match code')),
                            content: TextField(controller: c, decoration: const InputDecoration(hintText: 'EA-…')),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Vazgeç'))),
                              TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(tr('Kullan'))),
                            ],
                          ));
                  if (code == null) return;
                  final b = decodeInvite(code);
                  if (b == null) {
                    if (context.mounted) showInfo(context, l('Kod geçersiz', 'Invalid code'), l('Kodu eksiksiz yapıştırdığından emin ol.', 'Make sure you pasted the whole code.'));
                    return;
                  }
                  other = Chart.of(b);
                  name.text = b.name;
                  setState(() => result = synastry(app.chart, other!));
                },
                icon: Icon(Icons.qr_code_rounded, color: C.accent, size: 18),
                label: Text(l('Kod gir', 'Enter code'),
                    style: TextStyle(fontFamily: 'Figtree', color: C.accent, fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      if (result != null)
        ShareCard(
          text: l('${app.profile.name} & ${other!.data.name}: uyumumuz %${result!.$1}! Seninkini EmuAstro’da test et.',
              '${app.profile.name} & ${other!.data.name}: our match is ${result!.$1}%! Test yours on EmuAstro.'),
          child: Pearl(
            pal: Pal.rose,
            radius: 26,
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Text('${app.profile.name} & ${other!.data.name}',
                  style: T.monoCard.copyWith(fontSize: 16)),
              const SizedBox(height: 16),
              DotText('%${result!.$1}', pitch: 7.5),
              const SizedBox(height: 10),
              Text('${scoreLabel(result!.$1)} · ${tr('Güneş')} ${app.chart.signName('sun')} & ${other!.signName('sun')}',
                  style: const TextStyle(fontFamily: 'Figtree', color: Colors.white, fontSize: 13)),
              const SizedBox(height: 10),
              const Align(
                  alignment: Alignment.centerRight,
                  child: ShareTap(child: ShareIcon(size: 14))),
            ]),
          ),
        ),
    ]);
  }
}

// ---------------- YILIN ÖZETİ ----------------


class YearSummary extends StatelessWidget {
  const YearSummary({super.key});
  @override
  Widget build(BuildContext context) {
    final y = app.today.year;
    var bestMonth = 0, bestScore = 0;
    for (var m = 1; m <= 12; m++) {
      final s = dailyScore(app.chart, DateTime(y, m, 15), 0);
      if (s > bestScore) {
        bestScore = s;
        bestMonth = m;
      }
    }
    final big = transitHits(app.chart, DateTime(y, 6, 30),
            only: ['jupiter', 'saturn', 'uranus', 'neptune', 'pluto'])
        .firstOrNull;
    final text =
        l('$y yılım: en parlak ayım ${_months[bestMonth - 1]} (%$bestScore), ${app.badges.length} rozet, ${app.streak} günlük seri.', 'My $y: brightest month ${_months[bestMonth - 1]} ($bestScore%), ${app.badges.length} badges, ${app.streak}-day streak.');
    final theme = big == null
        ? l('Denge ve istikrar', 'Balance and stability')
        : '${planetName[big.transit]} · ${L.en ? _outerThemeEn[big.transit] : _outerTheme[big.transit]}';
    return _scaffold(context, tr('YILIN ÖZETİ'), l('$y senin yılın', 'Your $y'), [
      ShareCard(
        text: l('$text EmuAstro’da kendi yılını gör.', '$text See your own year on EmuAstro.'),
        child: MediaQuery(
          // Paylaşılan görsel telefondaki yazı boyutu ayarından etkilenmesin.
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
          child: Pearl(
            pal: Pal.purple,
            radius: 28,
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(app.profile.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: T.monoCard.copyWith(fontSize: 15)),
                ),
                Text(l('YILIN ÖZETİ', 'YEAR IN REVIEW'),
                    style: TextStyle(
                        fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 10.5, letterSpacing: 1.6,
                        color: Colors.white.withValues(alpha: .7))),
              ]),
              const SizedBox(height: 20),
              DotText('$y', pitch: 6),
              const SizedBox(height: 22),
              _row(tr('En parlak ay'), '${_months[bestMonth - 1]} · %$bestScore'),
              _row(tr('Yılın teması'), theme),
              _row(tr('Büyük üçlün'), '${app.sun} · ${app.moon} · ${app.asc}'),
              _row(tr('Kazanılan rozet'), '${app.badges.length}'),
              _row(tr('En uzun seri'), l('${app.streak} gün', '${app.streak} days'), last: true),
              const SizedBox(height: 14),
              const Align(alignment: Alignment.centerRight, child: ShareTap(child: ShareIcon(size: 14))),
            ]),
          ),
        ),
      ),
    ]);
  }

  /// Etiket solda sabit genişlikte, değer sağa yaslı; satırlar ince çizgiyle ayrılır.
  Widget _row(String k, String v, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: Colors.white.withValues(alpha: .14))),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 118,
            child: Text(k,
                style: TextStyle(fontFamily: 'Figtree', fontSize: 13, height: 1.35, color: Colors.white.withValues(alpha: .7))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(v,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontFamily: 'Figtree', fontWeight: FontWeight.w700, fontSize: 14, height: 1.35, color: Colors.white)),
          ),
        ]),
      );
}

// ---------------- AYRINTILI UYUM BÖLÜMLERİ ----------------

List<(String, String)> synastrySections(Chart a, Chart b) {
  String rel(String x, String y, String good, String hard, String none) {
    final asp = aspectBetween(a.p(x).lon, b.p(y).lon);
    if (asp == null) return none;
    return (asp.$1 == 'kare' || asp.$1 == 'karşıtlık') ? hard : good;
  }

  return [
    (tr('Aşk ve çekim'), rel('venus', 'mars', tr('Venüs–Mars uyumu güçlü: aranızda doğal bir çekim var.'), tr('Venüs–Mars gerilimi: çekim yoğun ama tempo farkı tartışma çıkarabilir.'), tr('Çekim zamanla ve ortak deneyimle büyüyen türden.'))),
    (tr('İletişim'), rel('mercury', 'mercury', tr('Zihinleriniz aynı dili konuşuyor; uzun sohbetler kolay.'), tr('Düşünme tarzlarınız farklı; dinlemeye zaman ayırmak önemli.'), tr('İletişim tarzlarınız birbirini tamamlıyor.'))),
    (tr('Duygusal bağ'), rel('moon', 'moon', tr('Duygusal ihtiyaçlarınız benzer; birbirinizi rahatlatıyorsunuz.'), tr('Duygusal ritimleriniz farklı; ihtiyaçlarınızı açıkça söyleyin.'), tr('Duygusal bağ güvenle derinleşiyor.'))),
    (tr('Uzun vade'), rel('saturn', 'sun', tr('Satürn bağı: ilişki ciddiyet ve kalıcılık taşıyor.'), tr('Satürn baskısı: sorumluluklar ilişkiyi zaman zaman ağırlaştırabilir.'), tr('Uzun vadeli yapı ortak hedeflerle kurulur.'))),
  ];
}

/// Ebeveyn (a) – çocuk (b) raporu: çocuğun mizacı, duygusal ihtiyacı,
/// öğrenme biçimi ve ebeveynle bağ.
List<(String, String)> childSections(Chart a, Chart b) {
  String rel(String x, String y, String good, String hard, String none) {
    final asp = aspectBetween(a.p(x).lon, b.p(y).lon);
    if (asp == null) return none;
    return (asp.$1 == 'kare' || asp.$1 == 'karşıtlık') ? hard : good;
  }

  // 0 ateş, 1 toprak, 2 hava, 3 su
  int el(String id) => b.sign(id) % 4;
  const temper = [
    ('Enerjik, cesur ve meraklı. Hareket ve yeni deneyim ister; sıkılınca huzursuzlanır. Ona sorumluluk ve küçük liderlik alanları ver.',
        'Energetic, brave and curious. Needs movement and new experiences; gets restless when bored. Give them small areas of responsibility and leadership.'),
    ('Sakin, sabırlı ve düzen seven. Rutin ona güven verir; ani değişikliklere alışması zaman alır. Önceden haber vermek işini kolaylaştırır.',
        'Calm, patient and fond of order. Routine makes them feel safe; sudden changes take time. Telling them ahead makes it easier.'),
    ('Konuşkan, sosyal ve zihni hızlı. Soru sormayı sever; arkadaşlık ve fikir alışverişiyle büyür. Merakını cevapsız bırakma.',
        'Chatty, social and quick-minded. Loves asking questions; grows through friendship and exchange of ideas. Don’t leave their curiosity unanswered.'),
    ('Hassas, sezgili ve duygusal. Ortamdaki havayı hemen hisseder; yargılanmadan dinlenmek ona iyi gelir. Sarılmak sözden çok şey anlatır.',
        'Sensitive, intuitive and emotional. Instantly senses the mood at home; being heard without judgement helps. A hug says more than words.'),
  ];
  const moonNeed = [
    ('Duygularını hemen dışa vurur ve çabuk geçer. Öfkesini bastırmak yerine harekete dökmesine izin ver.',
        'Shows feelings at once and moves on quickly. Let anger turn into movement instead of suppressing it.'),
    ('Güvende hissetmek için somut şeylere ihtiyaç duyar: düzenli uyku, sofra, dokunma. Tutarlılık en büyük hediyen.',
        'Needs tangible things to feel safe: regular sleep, meals, touch. Consistency is your biggest gift.'),
    ('Duygularını konuşarak çözer. Ne hissettiğini adlandırmasına yardım et; birlikte konuşmak onu sakinleştirir.',
        'Processes feelings by talking. Help them name what they feel; talking together calms them.'),
    ('Duyguları derin ve uzun sürer. Sabırlı ol, kırgınlığı küçümseme; kendi köşesi ve şefkat ona iyi gelir.',
        'Feelings run deep and last long. Be patient, don’t brush off hurt; a corner of their own and tenderness help.'),
  ];
  const learn = [
    ('Yaparak ve deneyerek öğrenir. Kısa, hareketli ve yarış içeren çalışmalar ilgisini tutar.',
        'Learns by doing. Short, active, game-like sessions hold their attention.'),
    ('Adım adım, tekrar ederek öğrenir. Elle tutulur örnekler ve sakin bir ortam verimini artırır.',
        'Learns step by step through repetition. Hands-on examples and a calm space help.'),
    ('Okuyarak, anlatarak ve tartışarak öğrenir. Öğrendiğini sana anlatmasını iste.',
        'Learns by reading, explaining and discussing. Ask them to teach you what they learned.'),
    ('Hikâye, resim ve duyguyla öğrenir. Konu bir anlama bağlandığında akılda kalır.',
        'Learns through stories, pictures and feeling. Topics stick when they carry meaning.'),
  ];
  (String, String) pick(List<(String, String)> list, int i) => list[i];
  String t((String, String) x) => l(x.$1, x.$2);

  return [
    (l('Mizacı (Güneş ${b.signName('sun')})', 'Temperament (Sun ${b.signName('sun')})'), t(pick(temper, el('sun')))),
    (l('Duygusal ihtiyacı (Ay ${b.shownSign('moon')})', 'Emotional needs (Moon ${b.shownSign('moon')})'), t(pick(moonNeed, el('moon')))),
    (l('Öğrenme biçimi (Merkür ${b.signName('mercury')})', 'Learning style (Mercury ${b.signName('mercury')})'), t(pick(learn, el('mercury')))),
    (l('Aranızdaki bağ', 'Your bond'), rel('moon', 'moon',
        l('Ay’larınız uyumlu: onun ne hissettiğini çoğu zaman sözsüz anlıyorsun.', 'Your Moons harmonise: you often sense their feelings without words.'),
        l('Duygusal ritimleriniz farklı: sana küçük görünen bir şey onun için büyük olabilir; sormayı alışkanlık edin.', 'Your emotional rhythms differ: what seems small to you may be big for them; make asking a habit.'),
        l('Bağınız birlikte geçirilen kaliteli zamanla derinleşiyor.', 'Your bond deepens with quality time together.'))),
    (l('Disiplin ve sınırlar', 'Discipline and limits'), rel('saturn', 'sun',
        l('Koyduğun sınırları kolay benimser; kurallarını kısa ve net tut, nedenini açıkla.', 'Accepts your limits easily; keep rules short and clear, explain why.'),
        l('Sınırlara karşı çıkabilir; yasak yerine seçenek sunmak çatışmayı azaltır.', 'May push against limits; offering choices instead of bans reduces conflict.'),
        l('Sınırlar ortak kararlarla en iyi işler; onu sürece dahil et.', 'Limits work best when decided together; involve them.'))),
    (l('Onu cesaretlendiren', 'What encourages them'), rel('sun', 'sun',
        l('Güneşleriniz uyumlu: övgün ona doğrudan ulaşır; çabasını takdir et.', 'Your Suns harmonise: your praise reaches them directly; appreciate effort.'),
        l('Hedefleriniz farklı olabilir; kendi yolunu bulmasına alan tanımak özgüvenini büyütür.', 'Your goals may differ; giving them room to find their way builds confidence.'),
        l('Küçük başarılarını birlikte kutlamak ona büyük güç verir.', 'Celebrating small wins together gives them great strength.'))),
  ];
}
