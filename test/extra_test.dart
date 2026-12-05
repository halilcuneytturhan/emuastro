import 'package:flutter_test/flutter_test.dart';
import 'package:emuastro/astro/extra.dart';
import 'package:emuastro/astro/interpret.dart';
import 'package:emuastro/astro/places.dart';

void main() {
  final c = Chart.of(BirthData('buket', DateTime(2004, 7, 25, 9, 30), 'İstanbul, Türkiye'));
  final day = DateTime(2026, 11, 25);

  test('saatlik plan: 06–24 arası 9 dilim, skorlar 10–95', () {
    final s = hourlyPlan(c, day);
    expect(s.length, 9);
    expect(s.every((x) => x.score >= 10 && x.score <= 95), isTrue);
    // 25 Kasım 2026 Çarşamba: gün yöneticisi Merkür, ilk gezegen saati Merkür
    final sun = sunTimes(day, places.first);
    expect(rulerFor(day, sun.$1 + .1, sun), 'mercury');
  });

  test('ay döngüleri: 3 ayda 6 civarı dolunay/yeniay, 24 Kasım dolunayı İkizler', () {
    final l = lunations(c, DateTime(2026, 11, 20));
    expect(l.length, inInclusiveRange(5, 7));
    final first = l.first;
    expect(first.full, isTrue);
    expect(first.date.day, 24);
    expect(signs[first.sign], 'İkizler');
  });

  test('retro dönemleri bulunur ve sıralıdır', () {
    final r = retroPeriods(c, day);
    expect(r, isNotEmpty);
    for (var i = 1; i < r.length; i++) {
      expect(!r[i].start.isBefore(r[i - 1].start), isTrue);
    }
  });

  test('davet kodu gidiş-dönüş', () {
    final b = BirthData('Ayşe', DateTime(1999, 3, 14, 7, 45), 'İzmir, Türkiye');
    final d = decodeInvite('Merhaba! ${inviteCode(b)} kodunu gir')!;
    expect(d.name, 'Ayşe');
    expect(d.local, DateTime(1999, 3, 14, 7, 45));
    expect(d.place, 'İzmir, Türkiye');
    expect(decodeInvite('rastgele'), isNull);
  });

  test('doğum saati düzeltici en çok işaretlenen burcu öne alır', () {
    final r = rectify(DateTime(2004, 7, 25), 'İstanbul, Türkiye', [
      [5, 7, 11], [1, 9, 5], [1, 5, 9], [5, 8, 11]
    ]);
    expect(r.first.$1, 5); // Başak
    expect(r.first.$3, contains('–'));
  });
}
