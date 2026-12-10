import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emuastro/data/sample.dart';
import 'package:emuastro/l10n.dart';
import 'package:emuastro/screens/sky_tools.dart';

void main() {
  testWidgets('saat bulucu: Premium olmadan açılır, soru → sonuç → saat kaydı', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    L.en = false;
    // Saati bilinmeyen profil, ilk kez saat ekleyecek.
    app.lastBirthEdit = null;
    expect(app.updateProfile('Halil', DateTime(1995, 1, 31), '', 'İstanbul, Türkiye'), isNull,
        reason: 'test kurulumu');
    app.lastBirthEdit = DateTime.now(); // aylık sınır dolu olsa bile ilk saat eklenebilmeli
    expect(app.profile.timeKnown, isFalse);
    expect(app.can(PremiumFeature.fullReport), isFalse, reason: 'kullanıcı Premium değil');

    await t.pumpWidget(MaterialApp(home: Builder(
      builder: (ctx) => Scaffold(
        body: Center(child: TextButton(onPressed: () => openRectify(ctx), child: const Text('aç'))),
      ),
    )));
    await t.tap(find.text('aç'));
    await t.pumpAndSettle();
    expect(find.text('Doğum saatini birlikte bulalım'), findsOneWidget);

    await t.tap(find.text('Başlayalım'));
    await t.pumpAndSettle();
    for (final (q, a) in [
      ('İnsanlar seni ilk gördüğünde…', 'Enerjik, dobra'),
      ('Duruşun / fiziğin en çok hangisine yakın?', 'Atletik, hızlı'),
      ('Yeni bir durumla karşılaşınca…', 'Hemen atılırım'),
      ('Arkadaşların seni nasıl anlatır?', 'Cesur'),
    ]) {
      expect(find.text(q), findsOneWidget);
      await t.tap(find.text(a));
      await t.pumpAndSettle();
    }
    expect(find.text('En olası Yükselen’in'), findsOneWidget);
    expect(find.text('Yükselen Koç'), findsOneWidget);
    expect(find.textContaining('%100 uyum'), findsOneWidget);

    await t.tap(find.text('Bu aralıktan saat seç'));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.check_rounded).last);
    await t.pumpAndSettle();

    expect(find.text('Haritan güncellendi'), findsOneWidget);
    expect(app.profile.timeKnown, isTrue);
    expect(app.asc, 'Koç');
  });
}
