import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../l10n.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../services/ads.dart';

/// İçindeki kartı görsel (PNG) olarak paylaşılabilir yapar.
/// Kartın içindeki herhangi bir [ShareTap] dokununca görüntüyü yakalar.
class ShareCard extends StatefulWidget {
  final Widget child;
  final String text;
  const ShareCard({super.key, required this.child, required this.text});

  static _ShareCardState? of(BuildContext c) =>
      c.findAncestorStateOfType<_ShareCardState>();

  @override
  State<ShareCard> createState() => _ShareCardState();
}

class _ShareCardState extends State<ShareCard> {
  final _key = GlobalKey();

  Future<void> share() async {
    await Ads.showInterstitial();
    try {
      final b = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await _brand(await b.toImage(pixelRatio: 3));
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      await SharePlus.instance.share(ShareParams(
        text: '${widget.text}\n\n${l('EmuAstro ile günlük haritanı keşfet.', 'Discover your daily chart with EmuAstro.')}',
        files: [
          XFile.fromData(data!.buffer.asUint8List(),
              name: 'emuastro.png', mimeType: 'image/png')
        ],
      ));
    } catch (_) {
      await SharePlus.instance.share(ShareParams(text: widget.text));
    }
  }

  /// Paylaşılan her görselin altına uygulama adını yazar (ekrandaki kart değişmez).
  static Future<ui.Image> _brand(ui.Image card) async {
    const pad = 54.0, strip = 150.0;
    final w = card.width.toDouble() + pad * 2, h = card.height.toDouble() + pad + strip;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, Rect.fromLTWH(0, 0, w, h));
    c.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFF15102B));
    c.drawImage(card, const Offset(pad, pad), Paint());
    ui.Paragraph text(String s, double size, FontWeight weight, Color color, String family) {
      final b = ui.ParagraphBuilder(ui.ParagraphStyle(textAlign: TextAlign.center))
        ..pushStyle(ui.TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, color: color, letterSpacing: .5))
        ..addText(s);
      return b.build()..layout(ui.ParagraphConstraints(width: w));
    }

    final name = text('EmuAstro', 52, FontWeight.w800, const Color(0xFFFFFFFF), 'InterTight');
    final tag = text(l('Astroloji ve Harita · App Store', 'Astrology & Birth Chart · App Store'), 30, FontWeight.w600,
        const Color(0xFFE2C27F), 'Figtree');
    final top = card.height + pad + (strip - name.height - tag.height - 6) / 2;
    c.drawParagraph(name, Offset(0, top));
    c.drawParagraph(tag, Offset(0, top + name.height + 6));
    return rec.endRecording().toImage(w.round(), h.round());
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(key: _key, child: widget.child);
}

/// Dokununca en yakın [ShareCard]'ı paylaşır.
class ShareTap extends StatelessWidget {
  final Widget child;
  const ShareTap({super.key, required this.child});
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ShareCard.of(context)?.share(),
        child: Padding(padding: const EdgeInsets.all(6), child: child),
      );
}

/// Uygulamadan dışarı her paylaşım bundan geçer: önce (Premium değilse) kısa, videosuz geçiş reklamı.
Future<ShareResult> shareOut(ShareParams p) async {
  await Ads.showInterstitial();
  return SharePlus.instance.share(p);
}
