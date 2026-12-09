import 'dart:convert';
import 'dart:math' as math;

import '../l10n.dart';
import 'ephemeris.dart';
import 'interpret.dart';
import 'places.dart';

double _lon(String id, DateTime utc) => geoLongitude(id, dayNumber(utc));
String _l(String t, String e) => L.en ? e : t;

String houseTopic(int h) => (L.en
    ? const ['', 'self-image and new starts', 'money and self-worth', 'communication and learning', 'home and family',
        'love and creativity', 'daily routine and health', 'relationships and partnerships', 'shared resources and change',
        'travel, study and beliefs', 'career and reputation', 'friends and community', 'rest and the inner world']
    : const ['', 'kişisel imaj ve yeni başlangıçlar', 'para ve öz değer', 'iletişim ve öğrenme', 'ev ve aile',
        'aşk ve yaratıcılık', 'günlük rutin ve sağlık', 'ilişkiler ve ortaklıklar', 'ortak kaynaklar ve dönüşüm',
        'yolculuk, eğitim ve inançlar', 'kariyer ve itibar', 'arkadaşlar ve topluluk', 'dinlenme ve iç dünya'])[h.clamp(0, 12)];

// ---------------- SAATLİK GÜN PLANI ----------------

/// Güneşin doğuş/batış saati (yerel, ondalık saat) — basit formül.
(double, double) sunTimes(DateTime day, Place p) {
  final utcNoon = toUtc(DateTime(day.year, day.month, day.day, 12), p);
  final off = (DateTime.utc(day.year, day.month, day.day, 12).difference(utcNoon).inMinutes) / 60.0;
  final sunLon = _lon('sun', utcNoon) * math.pi / 180;
  final decl = math.asin(math.sin(23.44 * math.pi / 180) * math.sin(sunLon));
  final lat = p.lat * math.pi / 180;
  final cosH = (math.sin(-0.833 * math.pi / 180) - math.sin(lat) * math.sin(decl)) /
      (math.cos(lat) * math.cos(decl));
  final h = math.acos(cosH.clamp(-1.0, 1.0)) * 180 / math.pi / 15;
  final solarNoon = 12 - p.lon / 15 + off; // yerel saat
  return (solarNoon - h, solarNoon + h);
}

const _chaldean = ['saturn', 'jupiter', 'mars', 'sun', 'venus', 'mercury', 'moon'];
const _dayRuler = {
  DateTime.sunday: 'sun', DateTime.monday: 'moon', DateTime.tuesday: 'mars', DateTime.wednesday: 'mercury',
  DateTime.thursday: 'jupiter', DateTime.friday: 'venus', DateTime.saturday: 'saturn'
};

String rulerFor(DateTime day, double hour, (double, double) sun) {
  final (rise, set) = sun;
  final start = _chaldean.indexOf(_dayRuler[day.weekday]!);
  int idx;
  if (hour >= rise && hour < set) {
    idx = ((hour - rise) / ((set - rise) / 12)).floor();
  } else {
    final night = 24 - (set - rise);
    final since = hour >= set ? hour - set : hour + 24 - set;
    idx = 12 + (since / (night / 12)).floor();
  }
  return _chaldean[(start + idx) % 7];
}

Map<String, (String, String)> get _rulerUse => L.en
    ? const {
        'sun': ('Visibility', 'presentations, asking for recognition, leading'),
        'moon': ('Feelings', 'family time, heartfelt talks, rest'),
        'mercury': ('Communication', 'messages, interviews, study, paperwork'),
        'venus': ('Love & beauty', 'dates, shopping, care, making peace'),
        'mars': ('Energy', 'workouts, tough tasks, bold moves'),
        'jupiter': ('Opportunity', 'applications, money matters, big asks'),
        'saturn': ('Focus', 'planning, organising, long-term work'),
      }
    : const {
        'sun': ('Görünürlük', 'sunum, takdir isteme, liderlik'),
        'moon': ('Duygular', 'aile zamanı, içten sohbet, dinlenme'),
        'mercury': ('İletişim', 'mesajlar, görüşmeler, ders, evrak'),
        'venus': ('Aşk ve güzellik', 'buluşma, alışveriş, bakım, barışma'),
        'mars': ('Enerji', 'spor, zor işler, cesur adımlar'),
        'jupiter': ('Fırsat', 'başvurular, para işleri, büyük talepler'),
        'saturn': ('Odak', 'planlama, düzen, uzun vadeli iş'),
      };

class HourSlot {
  final int start; // saat (0-23)
  final String ruler;
  final int score;
  final String theme, use, note;
  HourSlot(this.start, this.ruler, this.score, this.theme, this.use, this.note);
}

List<HourSlot> hourlyPlan(Chart c, DateTime day) {
  final p = findPlace(c.data.place) ?? places.first;
  final sun = sunTimes(day, p);
  final out = <HourSlot>[];
  for (var h = 6; h < 24; h += 2) {
    final mid = h + 1.0;
    final ruler = rulerFor(day, mid, sun);
    final local = DateTime(day.year, day.month, day.day, h + 1);
    final utc = toUtc(local, p);
    var s = 55.0;
    // gezegen saati yöneticisinin doğum haritanla ilişkisi
    final rl = _lon(ruler, utc);
    for (final n in ['sun', 'moon', 'asc', 'venus', 'mars']) {
      if (n == 'asc' && !c.timeKnown) continue;
      final nl = n == 'asc' ? c.asc : c.p(n).lon;
      final a = aspectBetween(rl, nl, orbScale: .8);
      if (a == null) continue;
      s += (a.$1 == 'kare' || a.$1 == 'karşıtlık') ? -7 : 7;
    }
    // transit Ay'ın o saatteki açıları
    final ml = _lon('moon', utc);
    String note = _l('Sakin bir akış.', 'A calm flow.');
    for (final n in ['sun', 'moon', 'mercury', 'venus', 'mars', 'saturn']) {
      final a = aspectBetween(ml, c.p(n).lon, orbScale: .7);
      if (a == null) continue;
      final hard = a.$1 == 'kare' || a.$1 == 'karşıtlık';
      s += hard ? -9 : 9;
      note = '${aspectPhrase('moon', n, a.$1)}: ${hard ? _l('acele etme, tepkini yumuşat.', 'don’t rush, soften your reactions.') : _l('destekleyici bir an.', 'a supportive moment.')}';
    }
    final (theme, use) = _rulerUse[ruler]!;
    out.add(HourSlot(h, ruler, s.round().clamp(10, 95), theme, use, note));
  }
  return out;
}

// ---------------- AY DÖNGÜLERİ ----------------

class Lunation {
  final DateTime date;
  final bool full;
  final int sign, house;
  /// false: doğum saati yok, [house] burcun doğal teması.
  final bool byHouse;
  Lunation(this.date, this.full, this.sign, this.house, {this.byHouse = true});
}

List<Lunation> lunations(Chart c, DateTime from, {int days = 95}) {
  final out = <Lunation>[];
  var prev = (_lon('moon', from.toUtc()) - _lon('sun', from.toUtc()) + 360) % 360;
  for (var hStep = 6; hStep <= days * 24; hStep += 6) {
    final t = from.toUtc().add(Duration(hours: hStep));
    final e = (_lon('moon', t) - _lon('sun', t) + 360) % 360;
    final crossedNew = prev > 300 && e < 60;
    final crossedFull = prev < 180 && e >= 180;
    if (crossedNew || crossedFull) {
      // 6 saatlik adımın içinde gerçek anı ikiye bölerek bul (yanlış güne düşmesin).
      final target = crossedFull ? 180.0 : 0.0;
      double off(DateTime x) {
        var d = (_lon('moon', x) - _lon('sun', x) + 360) % 360 - target;
        if (d > 180) d -= 360;
        if (d < -180) d += 360;
        return d;
      }
      var lo = t.subtract(const Duration(hours: 6)), hi = t;
      for (var k = 0; k < 12; k++) {
        final mid = lo.add(Duration(seconds: hi.difference(lo).inSeconds ~/ 2));
        if (off(mid) < 0) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      final ml = _lon('moon', hi);
      out.add(Lunation(hi.toLocal(), crossedFull, (ml / 30).floor() % 12, c.topicHouse(ml), byHouse: c.timeKnown));
    }
    prev = e;
  }
  return out;
}

String lunationRitual(Lunation l) {
  final topic = houseTopic(l.house);
  if (!l.byHouse) {
    final sg = signs[l.sign];
    if (L.en) {
      return l.full
          ? 'Full Moon in $sg ($topic): write down what you achieved here and one habit you’ll release. Light a candle, read it aloud, then tear up the “release” note.'
          : 'New Moon in $sg ($topic): write three intentions starting with “I am…” about this area. Keep the note for 28 days and check it at the next Full Moon.';
    }
    return l.full
        ? '$sg Dolunayı ($topic): bu alanda neleri başardığını ve bırakacağın bir alışkanlığı yaz. Bir mum yak, yüksek sesle oku, sonra “bırakıyorum” notunu yırt.'
        : '$sg Yeniayı ($topic): bu alanla ilgili “Ben…” diye başlayan üç niyet yaz. Notu 28 gün sakla, bir sonraki dolunayda tekrar bak.';
  }
  if (L.en) {
    return l.full
        ? 'Full Moon in your ${l.house}th house ($topic): write down what you achieved here and one habit you’ll release. Light a candle, read it aloud, then tear up the “release” note.'
        : 'New Moon in your ${l.house}th house ($topic): write three intentions starting with “I am…” about this area. Keep the note for 28 days and check it at the next Full Moon.';
  }
  return l.full
      ? 'Dolunay haritanın ${l.house}. evinde ($topic): bu alanda neleri başardığını ve bırakacağın bir alışkanlığı yaz. Bir mum yak, yüksek sesle oku, sonra “bırakıyorum” notunu yırt.'
      : 'Yeniay haritanın ${l.house}. evinde ($topic): bu alanla ilgili “Ben…” diye başlayan üç niyet yaz. Notu 28 gün sakla, bir sonraki dolunayda tekrar bak.';
}

// ---------------- RETRO DÖNEMLERİ ----------------

class RetroPeriod {
  final String planet;
  final DateTime start;
  final DateTime? end;
  final int sign, house;
  /// Aramaya başlandığında gezegen zaten retrodaydı.
  final bool ongoing;
  /// false: doğum saati yok, [house] burcun doğal teması.
  final bool byHouse;
  RetroPeriod(this.planet, this.start, this.end, this.sign, this.house, {this.ongoing = false, this.byHouse = true});
}

List<RetroPeriod> retroPeriods(Chart c, DateTime from, {int days = 365}) {
  final out = <RetroPeriod>[];
  for (final id in ['mercury', 'venus', 'mars', 'jupiter', 'saturn']) {
    double speed(DateTime t) {
      var d = _lon(id, t.add(const Duration(hours: 12))) - _lon(id, t.subtract(const Duration(hours: 12)));
      if (d > 180) d -= 360;
      if (d < -180) d += 360;
      return d;
    }

    final base = DateTime.utc(from.year, from.month, from.day, 12);
    var wasR = speed(base) < 0;
    final startedRetro = wasR;
    DateTime? start = wasR ? base : null;
    for (var k = 1; k <= days; k++) {
      final t = base.add(Duration(days: k));
      final r = speed(t) < 0;
      if (r && !wasR) start = t;
      if (!r && wasR && start != null) {
        final l = _lon(id, start);
        out.add(RetroPeriod(id, start.toLocal(), t.toLocal(), (l / 30).floor() % 12, c.topicHouse(l),
            ongoing: startedRetro && start == base, byHouse: c.timeKnown));
        start = null;
      }
      wasR = r;
    }
    if (start != null) {
      final l = _lon(id, start);
      out.add(RetroPeriod(id, start.toLocal(), null, (l / 30).floor() % 12, c.topicHouse(l), byHouse: c.timeKnown));
    }
  }
  out.sort((a, b) => a.start.compareTo(b.start));
  return out;
}

String retroAdvice(RetroPeriod r) {
  final topic = houseTopic(r.house);
  const tr = {
    'mercury': 'Sözleşme, cihaz ve yolculuk planlarını iki kez kontrol et; eski bağlantılar geri dönebilir.',
    'venus': 'Yeni ilişkiye ve büyük estetik değişikliklere acele etme; geçmişten biri gündeme gelebilir.',
    'mars': 'Yeni ve riskli işlere başlamak yerine yarım kalanları bitir; öfkeni bedenden at.',
    'jupiter': 'Büyüme içe dönük: inançlarını, eğitim planlarını gözden geçir.',
    'saturn': 'Sorumlulukları yeniden düzenle; ertelediğin yapısal işleri tamamla.',
  };
  const en = {
    'mercury': 'Double-check contracts, devices and travel plans; old contacts may return.',
    'venus': 'Don’t rush new relationships or big makeovers; someone from the past may resurface.',
    'mars': 'Finish what’s pending instead of starting risky new things; work anger out physically.',
    'jupiter': 'Growth turns inward: review your beliefs and study plans.',
    'saturn': 'Reorganise your duties; finish the structural tasks you postponed.',
  };
  if (!r.byHouse) {
    return L.en
        ? 'Touches $topic themes. ${en[r.planet]}'
        : '${topic[0].toUpperCase()}${topic.substring(1)} temalarına dokunuyor. ${tr[r.planet]}';
  }
  return L.en
      ? 'Affects your ${r.house}th house ($topic). ${en[r.planet]}'
      : 'Haritanın ${r.house}. evini ($topic) etkiliyor. ${tr[r.planet]}';
}

// ---------------- PARTNERLE GÜNLÜK UYUM ----------------

(int, String) partnerToday(Chart me, Chart other, DateTime day) {
  final (base, _) = synastry(me, other);
  final utc = DateTime(day.year, day.month, day.day, 18).toUtc();
  var s = base.toDouble();
  final moon = _lon('moon', utc), venus = _lon('venus', utc), mars = _lon('mars', utc);
  var tense = 0, soft = 0;
  for (final ch in [me, other]) {
    for (final (t, tl) in [('moon', moon), ('venus', venus), ('mars', mars)]) {
      for (final n in ['moon', 'venus', 'sun']) {
        final a = aspectBetween(tl, ch.p(n).lon, orbScale: t == 'moon' ? .8 : .6);
        if (a == null) continue;
        if (a.$1 == 'kare' || a.$1 == 'karşıtlık') {
          tense++;
          s -= 4;
        } else {
          soft++;
          s += 4;
        }
      }
    }
  }
  final v = s.round().clamp(10, 98);
  final text = tense > soft
      ? _l('Bugün sabır günü: küçük şeyleri büyütmeyin, akşam birlikte yürüyüş iyi gelir.',
          'A day for patience: don’t blow small things up; an evening walk together helps.')
      : soft > tense
          ? _l('Bugün aranızda sıcak bir akış var: plan yapmak ya da içten bir konuşma için ideal.',
              'There’s a warm flow between you today: ideal for making plans or a heartfelt talk.')
          : _l('Dengeli bir gün: birbirinize küçük bir sürpriz yapın.', 'A balanced day: surprise each other with something small.');
  return (v, text);
}

// ---------------- HAFTALIK BÜLTEN ----------------

class Weekly {
  final DateTime start;
  final List<(String, DateTime, int)> best; // kategori, en iyi gün, skor
  final List<String> events;
  final String theme;
  Weekly(this.start, this.best, this.events, this.theme);
}

Weekly weekly(Chart c, DateTime anyDay) {
  final start = DateTime(anyDay.year, anyDay.month, anyDay.day).subtract(Duration(days: anyDay.weekday - 1));
  final best = <(String, DateTime, int)>[];
  for (var cat = 0; cat < scoreCats.length; cat++) {
    var bd = start, bs = -1;
    for (var k = 0; k < 7; k++) {
      final d = start.add(Duration(days: k));
      final s = dailyScore(c, d, cat);
      if (s > bs) {
        bs = s;
        bd = d;
      }
    }
    best.add((scoreCats[cat].$1, bd, bs));
  }
  final events = <String>[];
  for (final l in lunations(c, start, days: 7)) {
    events.add('${_l('${l.date.day} ${monthName(l.date.month)}', '${monthName(l.date.month)} ${l.date.day}')}: ${signs[l.sign]} ${l.full ? _l('Dolunayı', 'Full Moon') : _l('Yeniayı', 'New Moon')}');
  }
  for (final r in retroPeriods(c, start, days: 7)) {
    if (!r.ongoing && !r.start.isBefore(start)) {
      events.add('${_l('${r.start.day} ${monthName(r.start.month)}', '${monthName(r.start.month)} ${r.start.day}')}: ${planetName[r.planet]} ${_l('retrosu başlıyor', 'turns retrograde')}');
    }
  }
  final sunL = _lon('sun', start.add(const Duration(days: 3)).toUtc());
  final theme = _l('Bu hafta Güneş haritanın ${c.house(sunL)}. evinde: ${houseTopic(c.house(sunL))} konuları öne çıkıyor.',
      'This week the Sun is in your house ${c.house(sunL)}: ${houseTopic(c.house(sunL))} themes take the lead.');
  return Weekly(start, best, events, theme);
}

// ---------------- DOĞUM SAATİ DÜZELTİCİ ----------------

/// Her soru: metin ve seçeneklerin işaret ettiği burçlar (0-11).
List<(String, List<(String, List<int>)>)> get rectifyQuestions => L.en
    ? const [
        ('People’s first impression of you is…', [('Energetic, direct', [0, 4, 8]), ('Calm, steady', [1, 3, 9]), ('Chatty, curious', [2, 6, 10]), ('Mysterious, deep', [5, 7, 11])]),
        ('Your body type / bearing is closest to…', [('Athletic, quick', [0, 2, 8]), ('Solid, grounded', [1, 9, 5]), ('Soft, gentle', [3, 11, 6]), ('Striking, intense', [4, 7, 10])]),
        ('Facing something new, you…', [('Jump in', [0, 4, 8]), ('Plan carefully', [1, 5, 9]), ('Talk it through', [2, 6, 10]), ('Feel it out', [3, 7, 11])]),
        ('Friends describe you as…', [('Bold', [0, 4, 7]), ('Reliable', [1, 3, 9]), ('Witty', [2, 6, 10]), ('Dreamy', [5, 8, 11])]),
      ]
    : const [
        ('İnsanlar seni ilk gördüğünde…', [('Enerjik, dobra', [0, 4, 8]), ('Sakin, ağırbaşlı', [1, 3, 9]), ('Konuşkan, meraklı', [2, 6, 10]), ('Gizemli, derin', [5, 7, 11])]),
        ('Duruşun / fiziğin en çok hangisine yakın?', [('Atletik, hızlı', [0, 2, 8]), ('Sağlam, yere basan', [1, 9, 5]), ('Yumuşak, narin', [3, 11, 6]), ('Çarpıcı, yoğun', [4, 7, 10])]),
        ('Yeni bir durumla karşılaşınca…', [('Hemen atılırım', [0, 4, 8]), ('Dikkatle planlarım', [1, 5, 9]), ('Konuşarak çözerim', [2, 6, 10]), ('Hissederek ilerlerim', [3, 7, 11])]),
        ('Arkadaşların seni nasıl anlatır?', [('Cesur', [0, 4, 7]), ('Güvenilir', [1, 3, 9]), ('Esprili', [2, 6, 10]), ('Hayalperest', [5, 8, 11])]),
      ];

/// Cevaplardan en olası yükselen burçları ve doğum gününde o burcun
/// yükseldiği saat aralıklarını döndürür.
List<(int, int, String)> rectify(DateTime birthDate, String place, List<List<int>> answers) {
  final score = List.filled(12, 0);
  for (final a in answers) {
    for (final s in a) {
      score[s]++;
    }
  }
  final p = findPlace(place) ?? places.first;
  // her burcun yükseldiği saat aralığı
  final ranges = <int, (int, int)>{};
  int? cur;
  int curStart = 0;
  for (var m = 0; m <= 24 * 60; m += 4) {
    final local = DateTime(birthDate.year, birthDate.month, birthDate.day).add(Duration(minutes: m));
    final (asc, _) = angles(toUtc(local, p), p.lat, p.lon);
    final s = (asc / 30).floor() % 12;
    if (s != cur) {
      if (cur != null && !ranges.containsKey(cur)) ranges[cur] = (curStart, m);
      cur = s;
      curStart = m;
    }
  }
  if (cur != null && !ranges.containsKey(cur)) ranges[cur] = (curStart, 24 * 60);
  String hm(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  final order = List.generate(12, (i) => i)..sort((a, b) => score[b].compareTo(score[a]));
  return [
    for (final s in order.take(3))
      if (ranges[s] != null) (s, score[s], '${hm(ranges[s]!.$1)}–${hm(ranges[s]!.$2.clamp(0, 1439))}')
  ];
}

// ---------------- DAVET KODU ----------------

String inviteCode(BirthData b) {
  final raw = '${b.name.length > 14 ? b.name.substring(0, 14) : b.name}|'
      '${b.local.year}${b.local.month.toString().padLeft(2, '0')}${b.local.day.toString().padLeft(2, '0')}|'
      '${b.local.hour.toString().padLeft(2, '0')}${b.local.minute.toString().padLeft(2, '0')}|${places.indexWhere((p) => p.name == b.place)}';
  return 'EA-${base64Url.encode(utf8.encode(raw)).replaceAll('=', '')}';
}

BirthData? decodeInvite(String code) {
  try {
    var c = code.trim();
    final i = c.indexOf('EA-');
    if (i < 0) return null;
    c = c.substring(i + 3).split(RegExp(r'\s')).first;
    while (c.length % 4 != 0) {
      c += '=';
    }
    final parts = utf8.decode(base64Url.decode(c)).split('|');
    final d = parts[1], t = parts[2];
    final pi = int.parse(parts[3]);
    return BirthData(
        parts[0],
        DateTime(int.parse(d.substring(0, 4)), int.parse(d.substring(4, 6)), int.parse(d.substring(6, 8)),
            int.parse(t.substring(0, 2)), int.parse(t.substring(2, 4))),
        pi >= 0 && pi < places.length ? places[pi].name : places.first.name);
  } catch (_) {
    return null;
  }
}
