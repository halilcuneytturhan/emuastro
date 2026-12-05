import 'package:flutter/material.dart';

import 'surface.dart';

/// Üç boyutlu günlük kutu çizimi. [t]: kapak açılma oranı (0–1).
class GiftBoxPainter extends CustomPainter {
  final double t;
  GiftBoxPainter(this.t) : super(repaint: Grain.ready);
  @override
  void paint(Canvas canvas, Size s) {
    // ön yüz: (0,6)-(164,6) ... (8,270)-(164,276)
    const fl = 2.0, fr = 164.0, ft = 6.0, fb = 262.0;
    final front = Path()
      ..moveTo(fl, ft)
      ..lineTo(fr, ft + 6)
      ..lineTo(fr, fb + 4)
      ..lineTo(fl + 6, fb - 4)
      ..close();
    // sağ yüz (parlak pembe)
    final right = Path()
      ..moveTo(fr, ft + 6)
      ..lineTo(fr + 28, ft - 6)
      ..lineTo(fr + 28, fb - 16)
      ..lineTo(fr, fb + 4)
      ..close();
    // üst yüz (ince)
    final top = Path()
      ..moveTo(fl, ft)
      ..lineTo(fl + 28, ft - 12)
      ..lineTo(fr + 28, ft - 6)
      ..lineTo(fr, ft + 6)
      ..close();
    canvas.drawPath(
        right,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFF7BC4), Color(0xFFFD6CBB), Color(0xFFE85AA8)])
              .createShader(right.getBounds()));
    canvas.drawPath(top, Paint()..color = const Color(0xFFF07BB8));
    final fr0 = front.getBounds();
    canvas.save();
    canvas.clipPath(front);
    canvas.drawRect(
        fr0,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF8E3561), Color(0xFFB97B94), Color(0xFF99687D), Color(0xFF6B2347)],
                  stops: [0, .45, .62, 1])
              .createShader(fr0));
    // sedef ışığı
    canvas.drawCircle(
        Offset(fr0.width * .62, fr0.height * .48),
        fr0.width * .7,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFFF2C6DA).withValues(alpha: .45),
            const Color(0xFFF2C6DA).withValues(alpha: 0)
          ]).createShader(Rect.fromCircle(
              center: Offset(fr0.width * .62, fr0.height * .48),
              radius: fr0.width * .7)));
    paintGrain(canvas, fr0, opacity: .9);
    canvas.restore();
    // kapak (koyu vişne), açılırken yukarı kalkar
    canvas.save();
    canvas.translate(0, ft);
    // Kapak yukarı katlanır; ölçek hiçbir zaman 0'a ya da negatife inmez
    // (web çiziminde tekil/ters matris tüm katmanı gizleyebiliyor).
    final ls = (1 - t * .9).clamp(.1, 1.0);
    canvas.scale(1, ls);
    final lid = Path()
      ..moveTo(fl, 0)
      ..lineTo(fr, 6)
      ..lineTo(fr, 36)
      ..quadraticBezierTo(fr, 46, fr - 12, 45)
      ..lineTo(fl + 12, 41)
      ..quadraticBezierTo(fl + 2, 41, fl + 2, 31)
      ..close();
    canvas.drawPath(
        lid.shift(const Offset(0, 3)),
        // dönüşüm altında bulanık gölge web'de katmanı bozabildiği için
        // bulanıklık yok; hafif düz gölge
        Paint()..color = Colors.black.withValues(alpha: .18));
    canvas.drawPath(
        lid,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF7E1F50), Color(0xFF8A2A5C)])
              .createShader(lid.getBounds()));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GiftBoxPainter o) => o.t != t;
}

