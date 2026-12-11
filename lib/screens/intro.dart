import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// EMU ailesinin açılış dili (EmuEzan ile aynı sıra): önce EMU harfleri,
/// ardından altın yay soldan sağa çizilir, en son "Astro" yazısı belirir.
/// Altında ince bir yükleme çubuğu dolar. Animasyonlar kapalıysa logo
/// sabit gösterilir.
class IntroScreen extends StatefulWidget {
  final VoidCallback onFinished;
  const IntroScreen({super.key, required this.onFinished});

  /// Native açılış ekranıyla aynı zemin; geçişte renk sıçraması olmaz.
  static const background = Color(0xFF3D1E5E);

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _done = false;
  Timer? _safety;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    _safety = Timer(const Duration(seconds: 3), _finish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Logo katmanlarını önceden yükle; ilk karede boşluk olmasın.
    for (final a in ['emu', 'arc']) {
      precacheImage(AssetImage('assets/brand/layer_$a.png'), context);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
      _finish();
    } else if (!_c.isAnimating && _c.value == 0) {
      _c.forward();
    }
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    _safety?.cancel();
    widget.onFinished();
  }

  @override
  void dispose() {
    _safety?.cancel();
    _c.dispose();
    super.dispose();
  }

  double _phase(double s, double e, [Curve c = Curves.easeOutCubic]) =>
      c.transform(((_c.value - s) / (e - s)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final w = (size.shortestSide * 0.52).clamp(150.0, 260.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: ColoredBox(
        color: IntroScreen.background,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Arka plan: parıldayan yıldızlar ve yavaşça dönen zodyak çarkı.
            RepaintBoundary(child: CustomPaint(painter: _SkyPainter(_c, w))),
            Center(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final emu = _phase(0, .32);
                  final arc = _phase(.26, .66, Curves.easeInOutCubic);
                  final word = _phase(.6, .84);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: w,
                        height: w * 897 / 900,
                        child: Semantics(
                          label: 'EmuAstro',
                          image: true,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Opacity(
                                opacity: emu,
                                child: Transform.scale(
                                  scale: .94 + .06 * emu,
                                  // Logo katmanlarının altında eski "Astro"nun
                                  // silik izi var; kırpılır.
                                  child: ClipRect(
                                    clipper: const _TopClip(730 / 897),
                                    child: Image.asset(
                                      'assets/brand/layer_emu.png',
                                    ),
                                  ),
                                ),
                              ),
                              ClipRect(
                                clipper: _Wipe(arc),
                                child: ClipRect(
                                  clipper: const _TopClip(730 / 897),
                                  child: Image.asset(
                                    'assets/brand/layer_arc.png',
                                  ),
                                ),
                              ),
                              Opacity(
                                opacity: word,
                                child: Transform.translate(
                                  offset: Offset(0, 10 * (1 - word)),
                                  child: _AstroWord(w: w, t: word),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),
                      SizedBox(
                        width: w * .62,
                        height: 3,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: ColoredBox(
                            color: Colors.white.withValues(alpha: .12),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: Curves.easeOutCubic
                                    .transform(_c.value)
                                    .clamp(0, 1),
                                heightFactor: 1,
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(0xFFE2A93A),
                                        Color(0xFFF4C9DA),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Splash arka planı: mor zeminde yanıp sönen yıldızlar ve logonun
/// arkasında soluk, ince altın çizgili bir zodyak çarkı. Çark belirirken
/// yavaşça döner; logonun önüne geçmeyecek kadar silik kalır.
class _SkyPainter extends CustomPainter {
  final Animation<double> t;
  final double logo;
  _SkyPainter(this.t, this.logo) : super(repaint: t);

  static const _gold = Color(0xFFE2A93A);
  static const _pink = Color(0xFFF4C9DA);
  static const _glyphs = [
    '\u2648',
    '\u2649',
    '\u264A',
    '\u264B',
    '\u264C',
    '\u264D',
    '\u264E',
    '\u264F',
    '\u2650',
    '\u2651',
    '\u2652',
    '\u2653',
  ];

  // Sabit tohumlu yıldız alanı: her açılışta aynı düzen.
  static final List<List<double>> _stars = () {
    final r = math.Random(7);
    return List.generate(
      46,
      (_) => [
        r.nextDouble(), // x
        r.nextDouble(), // y
        .6 + r.nextDouble() * 1.4, // yarıçap
        r.nextDouble(), // parıltı fazı
        r.nextDouble() < .18 ? 1.0 : 0.0, // pembe mi
      ],
    );
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    final c = Offset(size.width / 2, size.height / 2 - 20);

    // Yıldızlar
    final starIn = Curves.easeOut.transform((v / .35).clamp(0.0, 1.0));
    final paint = Paint();
    for (final s in _stars) {
      final tw = .35 + .65 * (.5 + .5 * math.sin((v * 3 + s[3]) * 2 * math.pi));
      final p = Offset(s[0] * size.width, s[1] * size.height);
      // Logonun tam arkasındaki yıldızlar daha silik.
      final near = ((p - c).distance / (logo * .7)).clamp(.25, 1.0);
      paint.color = (s[4] == 1 ? _pink : Colors.white).withValues(
        alpha: .55 * tw * starIn * near,
      );
      canvas.drawCircle(p, s[2], paint);
      if (s[2] > 1.7) {
        // Büyük yıldızlara ince artı ışıltısı
        paint
          ..strokeWidth = .6
          ..color = paint.color.withValues(alpha: paint.color.a * .6);
        final l = s[2] * 2.6 * tw;
        canvas.drawLine(p.translate(-l, 0), p.translate(l, 0), paint);
        canvas.drawLine(p.translate(0, -l), p.translate(0, l), paint);
      }
    }

    // Zodyak çarkı
    final wheelIn = Curves.easeOutCubic.transform((v / .5).clamp(0.0, 1.0));
    final rot =
        -math.pi / 6 * (1 - Curves.easeOutCubic.transform(v)) +
        v * math.pi / 40;
    final outer = logo * .93;
    final inner = outer * .86;
    final alpha = .30 * wheelIn;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(.92 + .08 * wheelIn);
    canvas.rotate(rot);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = _gold.withValues(alpha: alpha);
    canvas.drawCircle(Offset.zero, outer, line..strokeWidth = 1.1);
    canvas.drawCircle(Offset.zero, inner, line..strokeWidth = .8);
    canvas.drawCircle(
      Offset.zero,
      outer * 1.06,
      line
        ..color = _gold.withValues(alpha: alpha * .45)
        ..strokeWidth = .6,
    );
    line.color = _gold.withValues(alpha: alpha);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(d * inner, d * outer, line..strokeWidth = .8);
      // Derece çentikleri
      for (var k = 1; k < 6; k++) {
        final b = a + k * math.pi / 36;
        final e = Offset(math.cos(b), math.sin(b));
        canvas.drawLine(
          e * outer,
          e * (outer - (k == 3 ? 6 : 3.5)),
          line..strokeWidth = .5,
        );
      }
      // Burç simgesi
      final g = a + math.pi / 12;
      final tp = TextPainter(
        text: TextSpan(
          text: _glyphs[i],
          style: TextStyle(
            fontSize: logo * .085,
            color: _gold,
            height: 1,
            fontFamily: 'ZodiacSymbols', // gömülü; emojiye dönmez
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final m = (inner + outer) / 2;
      canvas.save();
      canvas.translate(math.cos(g) * m, math.sin(g) * m);
      canvas.rotate(-rot); // simgeler dik kalsın
      canvas.saveLayer(
        null,
        Paint()..color = Color.fromRGBO(0, 0, 0, alpha * 1.6),
      );
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkyPainter o) => o.logo != logo;
}

/// Logonun altındaki "ASTRO" yazısı: geniş aralıklı büyük harfler, iki yanda
/// ince altın çizgiler. Belirirken harf aralığı hafifçe açılır.
class _AstroWord extends StatelessWidget {
  final double w;
  final double t;
  const _AstroWord({required this.w, required this.t});

  static const _cream = Color(0xFFF8E9D4);
  static const _gold = Color(0xFFE2A93A);

  @override
  Widget build(BuildContext context) {
    final spacing = w * (.05 + .025 * t);
    Widget rule(bool left) => Container(
      width: w * .13 * t,
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: left
              ? [_gold.withValues(alpha: 0), _gold]
              : [_gold, _gold.withValues(alpha: 0)],
        ),
      ),
    );
    return Align(
      // Eski yazı görselinin yeriyle aynı (logo karesinin alt kısmı).
      alignment: const Alignment(0, .83),
      // Logo parçası: telefonun yazı boyutu ayarıyla büyümez, dar ekranda sığmazsa küçülür.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            rule(true),
            SizedBox(width: w * .045),
            // Harfler ayrı ayrı dizilir: aralık her platformda aynı, yazı tam ortada.
            for (var i = 0; i < 5; i++) ...[
              if (i > 0) SizedBox(width: spacing),
              Text(
                'ASTRO'[i],
                style: TextStyle(
                  fontFamily: 'Figtree',
                  fontWeight: FontWeight.w600,
                  fontSize: w * .1,
                  height: 1,
                  color: _cream,
                  decoration: TextDecoration.none,
                ),
                textScaler: TextScaler.noScaling,
              ),
            ],
            SizedBox(width: w * .045),
            rule(false),
          ],
        ),
      ),
    );
  }
}

class _TopClip extends CustomClipper<Rect> {
  final double f;
  const _TopClip(this.f);
  @override
  Rect getClip(Size s) => Rect.fromLTWH(0, 0, s.width, s.height * f);
  @override
  bool shouldReclip(_TopClip o) => o.f != f;
}

class _Wipe extends CustomClipper<Rect> {
  final double t;
  _Wipe(this.t);
  @override
  Rect getClip(Size s) => Rect.fromLTWH(0, 0, s.width * t, s.height);
  @override
  bool shouldReclip(_Wipe o) => o.t != t;
}
