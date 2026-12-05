import 'dart:async';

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
      vsync: this, duration: const Duration(milliseconds: 2600));
  bool _done = false;
  Timer? _safety;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    _safety = Timer(const Duration(seconds: 5), _finish);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Logo katmanlarını önceden yükle; ilk karede boşluk olmasın.
    for (final a in ['emu', 'arc', 'word']) {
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
      value: SystemUiOverlayStyle.light
          .copyWith(statusBarColor: Colors.transparent),
      child: ColoredBox(
        color: IntroScreen.background,
        child: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final emu = _phase(0, .32);
              final arc = _phase(.26, .66, Curves.easeInOutCubic);
              final word = _phase(.6, .84);
              return Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: w,
                  height: w * 897 / 900,
                  child: Semantics(
                    label: 'EmuAstro',
                    image: true,
                    child: Stack(fit: StackFit.expand, children: [
                      Opacity(
                        opacity: emu,
                        child: Transform.scale(
                            scale: .94 + .06 * emu,
                            child: Image.asset('assets/brand/layer_emu.png')),
                      ),
                      ClipRect(
                        clipper: _Wipe(arc),
                        child: Image.asset('assets/brand/layer_arc.png'),
                      ),
                      Opacity(
                        opacity: word,
                        child: Transform.translate(
                          offset: Offset(0, 10 * (1 - word)),
                          child: Image.asset('assets/brand/layer_word.png'),
                        ),
                      ),
                    ]),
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
                          widthFactor:
                              Curves.easeOutCubic.transform(_c.value).clamp(0, 1),
                          heightFactor: 1,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [
                              Color(0xFFE2A93A),
                              Color(0xFFF4C9DA)
                            ])),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }
}

class _Wipe extends CustomClipper<Rect> {
  final double t;
  _Wipe(this.t);
  @override
  Rect getClip(Size s) => Rect.fromLTWH(0, 0, s.width * t, s.height);
  @override
  bool shouldReclip(_Wipe o) => o.t != t;
}
