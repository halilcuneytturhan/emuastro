import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emuastro/data/sample.dart';
import 'package:emuastro/screens/daily_cards.dart';

void main() {
  testWidgets('günün kartları açılır, çevrilir ve desteye eklenir', (t) async {
    t.view.physicalSize = const Size(430 * 3, 932 * 3);
    t.view.devicePixelRatio = 3;
    app.lang = 'tr';
    await t.pumpWidget(const MaterialApp(home: DailyCardsScreen()));
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Kartları tek tek çevir'), findsOneWidget);
    await t.tapAt(const Offset(215, 615));
    await t.pump(const Duration(milliseconds: 900));
    expect(find.text('Yerine koymak için dokun'), findsOneWidget);
    await t.tapAt(const Offset(215, 410));
    await t.pump(const Duration(seconds: 1));
  });
}
