import 'dart:io';

import 'package:emuastro/services/pdf_export.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PDF şablona göre üretilir', () async {
    final bytes = await AstroPdf.build(
      regular: await rootBundle.load('assets/fonts/Figtree-400.ttf'),
      bold: await rootBundle.load('assets/fonts/Figtree-800.ttf'),
      logo: (await rootBundle.load('assets/brand/logo.png')).buffer.asUint8List(),
      generatedAt: DateTime(2026, 12, 5),
    );
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    final out = Platform.environment['PDF_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });
}
