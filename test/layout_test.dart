import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emuastro/main.dart';
import 'package:emuastro/data/sample.dart';
import 'package:emuastro/astro/interpret.dart' as astro;

void main() {
  test('örnek harita: Güneş Aslan, Ay Akrep, Yükselen Başak', () {
    final c = astro.Chart.of(astro.BirthData(
        'buket', DateTime(2004, 7, 25, 9, 30), 'İstanbul, Türkiye'));
    expect(c.signName('sun'), 'Aslan');
    expect(c.signName('moon'), 'Akrep');
    expect(c.signName('asc'), 'Başak');
  });

  test('hediye kodu: sunucu yoksa yerel/sahte kod kabul edilmez', () async {
    final a = AppData();
    final (code, err) = await a.createGiftCodeAsync();
    expect(code, isNull);
    expect(err, isNotNull);
    expect(a.giftsLeft, 3);
    expect(await a.redeemCodeAsync('EMU-AAAAAA-A'), isNotNull);
    expect(a.purchased, isFalse); // sahte kod satın alma açmaz
    expect(a.trialUntil, isNull);
  });

  test('günlük soru sınırı', () {
    final a = AppData();
    for (var i = 0; i < a.questionLimit; i++) {
      expect(a.ask('Soru $i'), isNull);
    }
    expect(a.chat.length, a.questionLimit * 2);
    expect(a.ask('Yine?'), isNotNull);
  });

  testWidgets('açılış ekranı logo katmanlarıyla başlar', (t) async {
    app.lang = 'tr';
    await t.pumpWidget(const EmuAstroApp());
    await t.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('EmuAstro'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('ilk açılış ekranı gösterilir', (t) async {
    t.view.physicalSize = const Size(430 * 3, 932 * 3);
    t.view.devicePixelRatio = 3;
    app.lang = 'tr';
    app.onboarded = false;
    await t.pumpWidget(const EmuAstroApp());
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Gökyüzü sana ne söylüyor?'), findsOneWidget);
  });

  testWidgets('dört sekme açılır', (t) async {
    t.view.physicalSize = const Size(430 * 3, 932 * 3);
    t.view.devicePixelRatio = 3;
    app.lang = 'tr';
    app.onboarded = true;
    await t.pumpWidget(const EmuAstroApp());
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Doğum Dosyan'), findsWidgets);
    await t.tap(find.bySemanticsLabel('İlişkiler'));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Rehberi aç', skipOffstage: false), findsWidgets);
    await t.tap(find.bySemanticsLabel('Sor'));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Haritana bir soru sor…', skipOffstage: false), findsWidgets);
    await t.tap(find.bySemanticsLabel('Profil'));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Transit', skipOffstage: false), findsWidgets);
  });
}

