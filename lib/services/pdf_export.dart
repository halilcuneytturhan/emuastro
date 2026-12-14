import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../astro/interpret.dart';
import '../data/sample.dart';
import '../l10n.dart';
import '../widgets/share_card.dart' show shareOut;

/// Tüm başlıkları tek PDF'te toplar ve paylaşım menüsünü açar.
/// Düzen, EMU ortak dışa aktarma şablonuna uyar (gidertakip/docs/EMU_PDF_SABLONU.md).
Future<String?> exportPdf() async {
  final bytes = await AstroPdf.build(
    regular: await rootBundle.load('assets/fonts/Figtree-400.ttf'),
    bold: await rootBundle.load('assets/fonts/Figtree-800.ttf'),
    logo: (await rootBundle.load('assets/brand/logo.png')).buffer.asUint8List(),
    generatedAt: DateTime.now(),
  );
  final name = 'emuastro-${_fileSafe(app.profile.name)}.pdf';
  if (kIsWeb) {
    await shareOut(ShareParams(
        files: [XFile.fromData(bytes, name: name, mimeType: 'application/pdf')]));
    return null;
  }
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/$name');
  await f.writeAsBytes(bytes);
  await shareOut(
      ShareParams(files: [XFile(f.path, mimeType: 'application/pdf')], subject: name));
  return null;
}

String _fileSafe(String s) {
  final clean = s.trim().toLowerCase().replaceAll(RegExp(r'[^\wçğıöşü]+'), '-');
  return clean.isEmpty ? 'rapor' : clean;
}

abstract final class AstroPdf {
  static const String brand = 'EmuAstro';
  static const String reportName = 'Kişisel Harita Raporu';

  static const int _brand = 0xFF5B3FB8;
  static const int _brandSoft = 0xFFEEE9FB;
  static const int _zebra = 0xFFF6F5F9;
  static const int _text = 0xFF1B1A1F;
  static const int _grey = 0xFF5E5C66;
  static const int _line = 0xFFDAD7E3;

  static const List<String> _months = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];

  static String _longDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  static Future<Uint8List> build({
    required ByteData regular,
    required ByteData bold,
    required Uint8List logo,
    required DateTime generatedAt,
  }) {
    final c = app.chart;
    final d = app.day;
    final b = app.profile;
    final brandC = PdfColor.fromInt(_brand);
    final soft = PdfColor.fromInt(_brandSoft);
    final zebra = PdfColor.fromInt(_zebra);
    final text = PdfColor.fromInt(_text);
    final grey = PdfColor.fromInt(_grey);
    final line = PdfColor.fromInt(_line);
    final subtitle = '${b.name} · ${_date(b.birth)} ${b.time}';

    pw.Widget cell(String v,
            {bool right = false, bool isBold = false, double size = 10, PdfColor? color}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 8),
          child: pw.Text(_safe(v),
              textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
              style: pw.TextStyle(
                  fontSize: size,
                  color: color ?? text,
                  fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        );

    pw.TableRow groupRow(String title, [String right = '']) => pw.TableRow(
          repeat: true,
          decoration: pw.BoxDecoration(color: brandC),
          children: [
            cell(title, isBold: true, size: 11, color: PdfColors.white),
            cell(right, isBold: true, size: 11, right: true, color: PdfColors.white),
          ],
        );

    pw.TableBorder border() => pw.TableBorder(
          bottom: pw.BorderSide(color: line, width: 0.6),
          horizontalInside: pw.BorderSide(color: line, width: 0.4),
        );

    pw.Widget stat(String label, String value) => pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration:
                pw.BoxDecoration(color: soft, borderRadius: pw.BorderRadius.circular(6)),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(label, style: pw.TextStyle(fontSize: 9, color: grey)),
              pw.SizedBox(height: 4),
              pw.Text(value,
                  style: pw.TextStyle(
                      fontSize: 15, color: brandC, fontWeight: pw.FontWeight.bold)),
            ]),
          ),
        );

    /// Etiket / açıklama satırlarından oluşan gruplu tablo.
    pw.Widget pairs(String title, List<(String, String)> rows, {String right = ''}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 18),
          child: pw.Table(
            columnWidths: const {0: pw.FixedColumnWidth(130), 1: pw.FlexColumnWidth()},
            border: border(),
            children: [
              groupRow(title, right),
              for (var i = 0; i < rows.length; i++)
                pw.TableRow(
                  decoration: i.isOdd ? pw.BoxDecoration(color: zebra) : null,
                  children: [
                    cell(rows[i].$1, isBold: true, color: grey),
                    cell(rows[i].$2),
                  ],
                ),
            ],
          ),
        );

    final doc = pw.Document(title: '$brand $reportName', author: brand, creator: brand);
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 32),
      maxPages: 500,
      theme: pw.ThemeData.withFont(base: pw.Font.ttf(regular), bold: pw.Font.ttf(bold)),
      header: (ctx) => ctx.pageNumber == 1
          ? pw.SizedBox()
          : pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 12),
              padding: const pw.EdgeInsets.only(bottom: 6),
              decoration: pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: line, width: 0.6))),
              child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                pw.Text('$brand · $reportName', style: pw.TextStyle(fontSize: 9, color: grey)),
                pw.Text(_safe(subtitle), style: pw.TextStyle(fontSize: 9, color: grey)),
              ]),
            ),
      footer: (ctx) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10),
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('Oluşturulma: ${_longDate(generatedAt)}',
              style: pw.TextStyle(fontSize: 8.5, color: grey)),
          pw.Text('Sayfa ${ctx.pageNumber} / ${ctx.pagesCount}',
              style: pw.TextStyle(fontSize: 8.5, color: grey)),
        ]),
      ),
      build: (_) => [
        // Kapak bandı
        pw.Container(
          padding: const pw.EdgeInsets.all(18),
          decoration:
              pw.BoxDecoration(color: brandC, borderRadius: pw.BorderRadius.circular(8)),
          child: pw.Row(children: [
            pw.ClipRRect(
              horizontalRadius: 8,
              verticalRadius: 8,
              child: pw.Image(pw.MemoryImage(logo), width: 38, height: 38),
            ),
            pw.SizedBox(width: 12),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(brand,
                  style: pw.TextStyle(
                      fontSize: 19, color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
              pw.Text(reportName, style: pw.TextStyle(fontSize: 11, color: soft)),
            ]),
            pw.Spacer(),
            pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
              pw.Text(_safe(b.name),
                  style: pw.TextStyle(
                      fontSize: 10.5, color: PdfColors.white, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 2),
              pw.Text('${_date(b.birth)} ${b.time}',
                  style: pw.TextStyle(fontSize: 9, color: soft)),
              pw.Text(_safe(b.place), style: pw.TextStyle(fontSize: 9, color: soft)),
            ]),
          ]),
        ),
        pw.SizedBox(height: 12),
        pw.Row(children: [
          stat('Güneş', c.signName('sun')),
          pw.SizedBox(width: 10),
          stat('Ay', c.shownSign('moon')),
          pw.SizedBox(width: 10),
          stat('Yükselen', c.shownSign('asc')),
        ]),
        pw.SizedBox(height: 18),
        pw.Text('Gezegen konumları',
            style: pw.TextStyle(fontSize: 12, color: text, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.Table(
          columnWidths: const {
            0: pw.FlexColumnWidth(),
            1: pw.FixedColumnWidth(90),
            2: pw.FixedColumnWidth(60),
            3: pw.FixedColumnWidth(60),
          },
          border: border(),
          children: [
            pw.TableRow(
              repeat: true,
              decoration: pw.BoxDecoration(color: soft),
              children: [
                for (final (i, l) in const ['Gezegen', 'Burç', 'Derece', 'Ev'].indexed)
                  cell(l, isBold: true, size: 9, right: i >= 2, color: brandC),
              ],
            ),
            for (final (i, pl) in c.planets.indexed)
              pw.TableRow(
                decoration: i.isOdd ? pw.BoxDecoration(color: zebra) : null,
                children: [
                  cell('${planetName[pl.id]}${pl.retro ? ' (R)' : ''}'),
                  cell(signs[pl.sign], color: grey),
                  cell('${pl.degInSign.toStringAsFixed(1)}°', right: true, color: grey),
                  cell(c.timeKnown ? '${c.house(pl.lon)}.' : '—', right: true, isBold: true),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Row(children: [
          stat('Fırsat ve akış', '%${d.scores[0]}'),
          pw.SizedBox(width: 10),
          stat('Zihin ve odak', '%${d.scores[1]}'),
          pw.SizedBox(width: 10),
          stat('Enerji', '%${d.scores[2]}'),
        ]),
        pairs(tr('Bugün'), [
          ('Bugün yap', d.todo),
          ('Uzak dur', d.never),
          ('Dikkat et', d.watch),
          ('Bu dönem', d.period),
        ], right: _date(app.today)),
        if (app.events.isNotEmpty)
          pairs('Gökyüzü takvimi', [
            for (final e in app.events) (e.kicker, '${e.title}: ${e.body}'),
          ]),
        pairs('Kişisel harita raporu', [
          for (var i = 0; i < reportSections.length; i++)
            if (i < app.unlocked) (reportSections[i], reportText(c, i)),
          if (!app.premium)
            ('Premium', 'Diğer ${reportSections.length - 1} bölüm Premium ile açılır.'),
        ]),
        pw.SizedBox(height: 20),
        pw.Text(
            'Astrolojik yorumlar eğlence ve öz farkındalık amaçlıdır; tıbbi, finansal veya hukuki tavsiye değildir.',
            style: pw.TextStyle(fontSize: 8, color: grey)),
      ],
    ));
    return doc.save();
  }

  /// Gömülü yazı tipinde olmayan emoji vb. PDF'te kutu olarak çıkmasın.
  static String _safe(String s) => s
      .replaceAll(RegExp(r'[‍←-⯿︀-️\u{1F000}-\u{1FAFF}]', unicode: true), '')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .trim();
}
