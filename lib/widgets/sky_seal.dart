import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/sample.dart';
import '../l10n.dart';
import '../screens/home.dart' show todayTag;
import '../theme.dart';
import 'dots.dart';
import 'surface.dart';

/// Günlük kart açılışı: "Gök Mührü".
///
/// Akış: basılı tutarak mührü çöz → yörüngedeki gezegenler kartlara dönüşüp
/// yay şeklinde dizilir → kartı yukarı kaydır / dokun, dikey eksende döner ve
/// skor sıfırdan sayarak dolar → hepsi açılınca kartlar takımyıldız gibi
/// birleşir, "Güne başla".
Future<void> openSkySeal(BuildContext context) {
  return Navigator.of(context).push(PageRouteBuilder(
    opaque: false,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 360),
    pageBuilder: (_, __, ___) => const SkySeal(),
    transitionsBuilder: (_, a, __, child) =>
        FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeOut), child: child),
  ));
}

const sealPals = [Pal.gold, Pal.navy, Pal.deepGreen];

enum _Phase { sealed, bursting, spread, focus, done }

class SkySeal extends StatefulWidget {
  const SkySeal({super.key});
  @override
  State<SkySeal> createState() => _SkySealState();
}

class _SkySealState extends State<SkySeal> with TickerProviderStateMixin {
  _Phase phase = _Phase.sealed;
  late final AnimationController hold =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _burst();
        });
  late final AnimationController orbit =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
  late final AnimationController burst =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1250));
  late final AnimationController flip =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late final AnimationController gather =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 800));

  final revealed = <int>{};
  int? focused;

  @override
  void dispose() {
    hold.dispose();
    orbit.dispose();
    burst.dispose();
    flip.dispose();
    gather.dispose();
    super.dispose();
  }

  void _burst() {
    HapticFeedback.heavyImpact();
    setState(() => phase = _Phase.bursting);
    burst.forward().then((_) {
      if (mounted) setState(() => phase = _Phase.spread);
    });
  }

  void _reveal(int i) {
    if (phase != _Phase.spread) return;
    HapticFeedback.mediumImpact();
    setState(() {
      focused = i;
      phase = _Phase.focus;
    });
    flip.forward(from: revealed.contains(i) ? 1 : 0);
  }

  void _putBack() {
    if (phase != _Phase.focus || flip.isAnimating) return;
    HapticFeedback.selectionClick();
    setState(() {
      revealed.add(focused!);
      focused = null;
      phase = revealed.length == 3 ? _Phase.done : _Phase.spread;
    });
    if (phase == _Phase.done) gather.forward();
  }

  void _finish() {
    app.markSealOpened();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width, h = mq.size.height;
    final center = Offset(w / 2, h * .46);
    final scores = app.day.scores;

    final String counter;
    final String hint;
    switch (phase) {
      case _Phase.sealed:
      case _Phase.bursting:
        counter = '';
        hint = tr('Mührü çözmek için basılı tut');
      case _Phase.spread:
        counter = '${revealed.length}/3';
        hint = tr('Bir kartı yukarı kaydır ya da dokun');
      case _Phase.focus:
        counter = '${revealed.length + (revealed.contains(focused) ? 0 : 1)}/3';
        hint = tr('Yörüngesine göndermek için dokun');
      case _Phase.done:
        counter = '3/3';
        hint = tr('Bugünün gökyüzü çözüldü');
    }

    return Material(
      color: const Color(0xFF07060D),
      child: Stack(children: [
        // yıldız alanı
        Positioned.fill(
          child: AnimatedBuilder(
            animation: orbit,
            builder: (_, __) => CustomPaint(
                painter: _StarField(app.today.day * 31 + app.today.month, orbit.value)),
          ),
        ),
        // üst başlık
        Positioned(
          top: mq.padding.top + 18,
          left: 20,
          right: 20,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('GÖK MÜHRÜ'),
                    style: T.sectionLabel.copyWith(color: Colors.white54)),
                const SizedBox(height: 4),
                Text(
                    l('${app.today.day} ${monthName(app.today.month)} ${dayName(app.today.weekday)}',
                        '${dayName(app.today.weekday)}, ${monthName(app.today.month)} ${app.today.day}'),
                    style: T.monoTitle.copyWith(color: Colors.white)),
              ]),
            ),
            if (phase != _Phase.done)
              GestureDetector(
                onTap: _finish,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                      border: Border.all(color: Colors.white24),
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(tr('Atla'),
                      style: const TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: Colors.white70)),
                ),
              ),
          ]),
        ),
        // mühür
        if (phase == _Phase.sealed || phase == _Phase.bursting)
          Positioned(
            left: center.dx - 130,
            top: center.dy - 130,
            width: 260,
            height: 260,
            child: GestureDetector(
              onTapDown: (_) {
                HapticFeedback.selectionClick();
                hold.forward();
              },
              onTapUp: (_) {
                if (!hold.isCompleted) hold.reverse();
              },
              onTapCancel: () {
                if (!hold.isCompleted) hold.reverse();
              },
              child: AnimatedBuilder(
                animation: Listenable.merge([hold, orbit, burst]),
                builder: (_, __) => CustomPaint(
                  painter: _SealPainter(
                      hold: hold.value, orbit: orbit.value, burst: burst.value),
                  child: Center(
                    child: Opacity(
                      opacity: (1 - burst.value * 2).clamp(0, 1),
                      child: DotText(
                          '${app.today.day.toString().padLeft(2, '0')}.${app.today.month.toString().padLeft(2, '0')}',
                          pitch: 4.2,
                          glow: .8),
                    ),
                  ),
                ),
              ),
            ),
          ),
        // kartlar
        if (phase.index >= _Phase.bursting.index)
          for (final i in _paintOrder())
            _cardLayer(i, w, h, center, scores[i]),
        // alt sayaç
        Positioned(
          left: 0,
          right: 0,
          bottom: mq.padding.bottom + 26,
          child: Column(children: [
            if (counter.isNotEmpty) DotText(counter, pitch: 3.6, glow: .6),
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(hint,
                  key: ValueKey(hint),
                  style: const TextStyle(
                      fontFamily: 'Figtree',
                      fontSize: 12.5,
                      color: Colors.white60)),
            ),
            const SizedBox(height: 16),
            AnimatedOpacity(
              opacity: phase == _Phase.done ? 1 : 0,
              duration: const Duration(milliseconds: 400),
              child: IgnorePointer(
                ignoring: phase != _Phase.done,
                child: GestureDetector(
                  onTap: _finish,
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: const Color(0x66E9D9A6)),
                      gradient: const LinearGradient(
                          colors: [Color(0xFF2A2440), Color(0xFF3A2F1C)]),
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(tr('Güne başla'),
                          style: const TextStyle(
                              fontFamily: 'Figtree',
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: Color(0xFFF3E7C4))),
                      const SizedBox(width: 8),
                      const Text('✦', style: TextStyle(color: Color(0xFFF3E7C4))),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  List<int> _paintOrder() {
    final o = [0, 1, 2];
    if (focused != null) {
      o.remove(focused);
      o.add(focused!);
    }
    return o;
  }

  /// Kart i'nin yay üzerindeki yeri (spread) ve açısı.
  (Offset, double) _slot(int i, double w, Offset c) {
    final a = (i - 1) * .42; // radyan, yay
    final r = w * .62;
    final pivot = Offset(c.dx, c.dy + r);
    final p = pivot + Offset(math.sin(a) * r, -math.cos(a) * r);
    return (p, a * .55);
  }

  /// Hepsi açılınca: takımyıldız düzeni (üçgen).
  Offset _gatherPos(int i, double w, Offset c) {
    const pts = [Offset(-.25, .06), Offset(0, -.14), Offset(.25, .06)];
    return c + Offset(pts[i].dx * w, pts[i].dy * w);
  }

  Widget _cardLayer(int i, double w, double h, Offset c, int score) {
    final small = Size(w * .3, w * .3 * 1.24);
    final big = Size(w * .72, w * .72 * 1.2);
    return AnimatedBuilder(
      animation: Listenable.merge([burst, flip, gather]),
      builder: (context, _) {
        // çıkış: merkezden yörünge açısıyla fırlayıp yuvasına oturur
        final b = Curves.easeOutBack.transform(
            ((burst.value - .25 - i * .08) / .6).clamp(0.0, 1.0));
        final (slotP, slotA) = _slot(i, w, c);
        final startA = orbit.value * 2 * math.pi + i * 2 * math.pi / 3;
        final start = c + Offset(math.cos(startA), math.sin(startA)) * 70;
        var pos = Offset.lerp(start, slotP, b)!;
        var size = Size.lerp(const Size(18, 18), small, b)!;
        var angle = slotA * b;
        var flipT = revealed.contains(i) ? 1.0 : 0.0;

        if (i == focused) {
          final f = Curves.easeInOutCubic.transform(flip.value);
          final lift = Curves.easeOutCubic.transform((flip.value / .45).clamp(0.0, 1.0));
          pos = Offset.lerp(slotP, c, lift)!;
          size = Size.lerp(small, big, lift)!;
          angle = slotA * (1 - lift);
          flipT = revealed.contains(i) ? 1 : ((f - .2) / .8).clamp(0.0, 1.0);
        }
        if (phase == _Phase.done) {
          final g = Curves.easeInOutCubic.transform(gather.value);
          pos = Offset.lerp(slotP, _gatherPos(i, w, c), g)!;
          angle = slotA * (1 - g);
        }
        if (b <= 0 && i != focused) return const SizedBox.shrink();

        final showFront = flipT > .5;
        final rot = flipT * math.pi;
        final card = Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0012)
            ..rotateX(showFront ? rot - math.pi : rot),
          child: SizedBox.fromSize(
            size: size,
            child: showFront
                ? _Front(
                    i: i,
                    score: score,
                    big: i == focused,
                    count: i == focused && !revealed.contains(i)
                        ? ((flip.value - .55) / .45).clamp(0.0, 1.0)
                        : 1)
                : _Back(i: i),
          ),
        );

        return Positioned(
          left: pos.dx - size.width / 2,
          top: pos.dy - size.height / 2,
          width: size.width,
          height: size.height,
          child: Transform.rotate(
            angle: angle,
            child: GestureDetector(
              onTap: () => i == focused ? _putBack() : _reveal(i),
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) < -120 && i != focused) _reveal(i);
              },
              child: Opacity(opacity: i == focused ? 1 : b.clamp(0.0, 1.0), child: card),
            ),
          ),
        );
      },
    );
  }
}

/// Kartın sırtı: koyu yüzey, karta özgü takımyıldız çizgisi ve Roma rakamı.
class _Back extends StatelessWidget {
  final int i;
  const _Back({required this.i});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, c) {
      final r = c.maxWidth * .12;
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1B1830), Color(0xFF0E0C18)]),
          border: Border.all(color: const Color(0x55E9D9A6), width: 1),
          boxShadow: const [
            BoxShadow(color: Color(0x88000000), blurRadius: 18, offset: Offset(0, 10))
          ],
        ),
        child: CustomPaint(painter: _ConstellationPainter(i)),
      );
    });
  }
}

class _ConstellationPainter extends CustomPainter {
  final int i;
  _ConstellationPainter(this.i);
  static const _shapes = [
    [Offset(.25, .3), Offset(.45, .22), Offset(.62, .38), Offset(.5, .55), Offset(.72, .66)],
    [Offset(.3, .62), Offset(.38, .36), Offset(.55, .26), Offset(.7, .42), Offset(.62, .62)],
    [Offset(.22, .5), Offset(.4, .4), Offset(.5, .58), Offset(.66, .3), Offset(.78, .48)],
  ];
  static const _num = ['I', 'II', 'III'];
  @override
  void paint(Canvas canvas, Size s) {
    const gold = Color(0xFFE9D9A6);
    // ince çift çerçeve
    final inset = s.width * .07;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(inset, inset, s.width - 2 * inset, s.height - 2 * inset),
            Radius.circular(s.width * .07)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .6
          ..color = gold.withValues(alpha: .25));
    final pts = [for (final p in _shapes[i]) Offset(p.dx * s.width, p.dy * s.height)];
    final line = Paint()
      ..color = gold.withValues(alpha: .45)
      ..strokeWidth = .8;
    for (var k = 0; k < pts.length - 1; k++) {
      canvas.drawLine(pts[k], pts[k + 1], line);
    }
    for (final p in pts) {
      canvas.drawCircle(p, s.width * .022,
          Paint()..color = gold.withValues(alpha: .9));
      canvas.drawCircle(p, s.width * .055,
          Paint()..color = gold.withValues(alpha: .12));
    }
    final tp = TextPainter(
        text: TextSpan(
            text: _num[i],
            style: TextStyle(
                fontFamily: 'InterTight',
                fontSize: s.width * .1,
                letterSpacing: 2,
                color: gold.withValues(alpha: .7))),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(canvas, Offset((s.width - tp.width) / 2, s.height * .8));
  }

  @override
  bool shouldRepaint(covariant _ConstellationPainter o) => o.i != i;
}

/// Kartın yüzü: renkli inci yüzey, sıfırdan sayan nokta skor.
class _Front extends StatelessWidget {
  final int i, score;
  final bool big;
  final double count;
  const _Front({required this.i, required this.score, required this.big, required this.count});
  @override
  Widget build(BuildContext context) {
    final cat = scoreCats[i].$1;
    final v = (score * Curves.easeOutCubic.transform(count)).round();
    return LayoutBuilder(builder: (_, c) {
      final k = c.maxWidth / 300;
      return Pearl(
        pal: sealPals[i],
        radius: 30 * k,
        sheenAt: const Alignment(.3, .05),
        sheenSize: .55,
        lightFrom: const Alignment(-.4, -1),
        shadowAlpha: .5,
        shadowBlur: 26 * k,
        shadowY: 12 * k,
        child: Stack(children: [
          Positioned(
              left: 20 * k,
              top: 18 * k,
              right: 20 * k,
              child: Text(cat,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.monoCard.copyWith(fontSize: 15 * k))),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: 0,
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                DotText('%$v', pitch: 9 * k, dot: .68),
                SizedBox(height: 10 * k),
                Opacity(
                  opacity: count,
                  child: Text(scoreLabel(score),
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w500,
                          fontSize: 13 * k,
                          color: const Color(0xE6FFFFFF))),
                ),
              ]),
            ),
          ),
          Positioned(
              left: 20 * k,
              bottom: 16 * k,
              child: Text(todayTag,
                  style: T.small.copyWith(color: Colors.white70, fontSize: 11 * k))),
        ]),
      );
    });
  }
}

/// Mühür: iç içe yörüngeler, dönen üç gezegen, basılı tutunca dolan halka,
/// çözülünce dışa yayılan ışık dalgası.
class _SealPainter extends CustomPainter {
  final double hold, orbit, burst;
  _SealPainter({required this.hold, required this.orbit, required this.burst});
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    const gold = Color(0xFFE9D9A6);
    final fade = (1 - burst * 1.6).clamp(0.0, 1.0);
    final grow = 1 + Curves.easeOut.transform(burst) * .5;

    // dış hale
    canvas.drawCircle(
        c,
        118 * grow,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFF3B2F6E).withValues(alpha: .55 * fade + hold * .2),
            Colors.transparent
          ]).createShader(Rect.fromCircle(center: c, radius: 130 * grow)));

    // yörünge halkaları
    for (final (k, r) in [(0, 46.0), (1, 72.0), (2, 98.0)]) {
      canvas.drawCircle(
          c,
          r * grow,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .7
            ..color = gold.withValues(alpha: (.18 + k * .06) * fade));
      final a = orbit * 2 * math.pi * (k.isEven ? 1 : -1) * (1 + k * .3) + k * 2.1;
      final p = c + Offset(math.cos(a), math.sin(a)) * r * grow;
      final pc = sealPals[k].light;
      canvas.drawCircle(p, 9, Paint()..color = pc.withValues(alpha: .25 * fade));
      canvas.drawCircle(p, 4.5, Paint()..color = pc.withValues(alpha: fade));
    }

    // basılı tutma halkası
    if (hold > 0 && burst == 0) {
      canvas.drawArc(
          Rect.fromCircle(center: c, radius: 120),
          -math.pi / 2,
          hold * 2 * math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..color = gold.withValues(alpha: .9));
    }

    // çözülme dalgası
    if (burst > 0) {
      for (var k = 0; k < 2; k++) {
        final t = (burst - k * .12).clamp(0.0, 1.0);
        canvas.drawCircle(
            c,
            30 + t * 260,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2 * (1 - t) + .3
              ..color = gold.withValues(alpha: (1 - t) * .7));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SealPainter o) =>
      o.hold != hold || o.orbit != orbit || o.burst != burst;
}

/// Tarihe göre sabit, yavaşça kayan yıldız alanı.
class _StarField extends CustomPainter {
  final int seed;
  final double t;
  _StarField(this.seed, this.t);
  @override
  void paint(Canvas canvas, Size s) {
    final r = math.Random(seed);
    final p = Paint();
    for (var k = 0; k < 140; k++) {
      final x = r.nextDouble() * s.width;
      final y = (r.nextDouble() * s.height + t * 40 * (k % 3 + 1)) % s.height;
      final tw = .35 + .65 * (0.5 + 0.5 * math.sin(t * 2 * math.pi * 3 + k));
      p.color = Colors.white.withValues(alpha: (.15 + r.nextDouble() * .5) * tw);
      canvas.drawCircle(Offset(x, y), r.nextDouble() * 1.1 + .3, p);
    }
  }

  @override
  bool shouldRepaint(covariant _StarField o) => o.t != t || o.seed != seed;
}

/// Detay sayfaları için geçiş: sayfa yıldız tozu gibi aşağıdan yükselir,
/// hafif dikey eğimle düzleşir.
Route<T> skyRoute<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 520),
      reverseTransitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (c, _, _) => builder(c),
      transitionsBuilder: (_, a, _, child) {
        final t = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return AnimatedBuilder(
          animation: t,
          builder: (_, c) => Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .001)
              ..translateByDouble(0.0, (1 - t.value) * 60, 0.0, 1.0)
              ..rotateX((1 - t.value) * .35),
            child: Opacity(opacity: t.value.clamp(0.0, 1.0), child: c),
          ),
          child: child,
        );
      },
    );

/// Günde bir kez açılan kartlar için mühür kaplaması.
///
/// Kart bugün açılmadıysa üstünde koyu bir takımyıldız örtüsü durur; basılı
/// tutunca halka dolar, ışık dalgasıyla örtü dikey eksende dönüp kartı açar.
/// Yerleşim kaymasın diye içerik görünmez halde altta ölçülür.
class SealedReveal extends StatefulWidget {
  final String id;
  final String title;
  final Color glow;
  final double radius;
  final Widget child;
  const SealedReveal(
      {super.key,
      required this.id,
      required this.title,
      required this.child,
      this.glow = const Color(0xFFE9D9A6),
      this.radius = 23});
  @override
  State<SealedReveal> createState() => _SealedRevealState();
}

class _SealedRevealState extends State<SealedReveal> with TickerProviderStateMixin {
  late final AnimationController hold =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 750))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _open();
        });
  late final AnimationController turn =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 820));
  late bool open = app.isRevealed(widget.id);

  @override
  void dispose() {
    hold.dispose();
    turn.dispose();
    super.dispose();
  }

  void _open() {
    HapticFeedback.mediumImpact();
    turn.forward().then((_) {
      app.markRevealed(widget.id);
      if (mounted) setState(() => open = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (open) return widget.child;
    return AnimatedBuilder(
      animation: Listenable.merge([hold, turn]),
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(turn.value);
        final front = t > .5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0012)
            ..rotateX(front ? (t - 1) * math.pi : t * math.pi),
          child: Stack(children: [
            Opacity(opacity: front ? 1 : 0, child: IgnorePointer(child: widget.child)),
            if (!front)
              Positioned.fill(
                child: GestureDetector(
                  onTapDown: (_) {
                    HapticFeedback.selectionClick();
                    hold.forward();
                  },
                  onTapUp: (_) {
                    if (!hold.isCompleted) hold.reverse();
                  },
                  onTapCancel: () {
                    if (!hold.isCompleted) hold.reverse();
                  },
                  child: _Veil(
                      title: widget.title,
                      glow: widget.glow,
                      radius: widget.radius,
                      hold: hold.value,
                      seed: widget.id.hashCode),
                ),
              ),
          ]),
        );
      },
    );
  }
}

class _Veil extends StatelessWidget {
  final String title;
  final Color glow;
  final double radius, hold;
  final int seed;
  const _Veil(
      {required this.title,
      required this.glow,
      required this.radius,
      required this.hold,
      required this.seed});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1B1830), Color(0xFF0E0C18)]),
        border: Border.all(color: glow.withValues(alpha: .35)),
        boxShadow: [
          BoxShadow(color: glow.withValues(alpha: .18 + hold * .3), blurRadius: 22, offset: const Offset(0, 8))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _StarField(seed, 0))),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(children: [
              SizedBox(
                width: 44,
                height: 44,
                child: CustomPaint(painter: _MiniSeal(hold, glow)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: T.monoCard.copyWith(fontSize: 13.6, color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(tr('Açmak için basılı tut'),
                          style: T.small.copyWith(color: Colors.white60)),
                    ]),
              ),
            ]),
          )),
        ]),
      ),
    );
  }
}

class _MiniSeal extends CustomPainter {
  final double hold;
  final Color glow;
  _MiniSeal(this.hold, this.glow);
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7
      ..color = glow.withValues(alpha: .35);
    canvas.drawCircle(c, s.width * .28, ring);
    canvas.drawCircle(c, s.width * .44, ring);
    canvas.drawCircle(c, 2.6, Paint()..color = glow);
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: s.width * .44),
        -math.pi / 2,
        math.max(hold, .001) * 2 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = glow.withValues(alpha: hold > 0 ? .95 : 0));
  }

  @override
  bool shouldRepaint(covariant _MiniSeal o) => o.hold != hold;
}
