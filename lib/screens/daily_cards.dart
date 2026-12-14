import 'package:share_plus/share_plus.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../astro/interpret.dart' show cardInsight;
import '../data/sample.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets/common.dart' show kSide;
import '../widgets/dots.dart';
import '../widgets/gift_box.dart';
import '../widgets/surface.dart';
import '../widgets/share_card.dart' show shareOut;

/// Günün kartları: kutu ortaya gelir, kapak açılır, beş kapalı kart
/// yelpaze gibi açılır. Kullanıcı kartları tek tek çevirir; her kart bir
/// yaşam alanının bugünkü skorunu, yorumunu ve 7 günlük eğilimini gösterir.
/// Açık mı? Kabuk (Shell) bu bayrağı dinleyip ekranı en üst katmanda
/// gösterir; ayrı bir rota açılmaz.
final dailyCardsOpen = ValueNotifier<bool>(false);

/// "Destene ekle" basılınca artar; Ana Sayfa'ya geçilir ve deste
/// kartların süzülerek gelişini oynatır.
final deckArrival = ValueNotifier<int>(0);

Future<void> openDailyCards(BuildContext context) async {
  dailyCardsOpen.value = true;
  while (dailyCardsOpen.value) {
    await Future.delayed(const Duration(milliseconds: 120));
  }
}

const cardPals = [Pal.gold, Pal.navy, Pal.deepGreen, Pal.onyx, Pal.red];

class DailyCardsScreen extends StatefulWidget {
  const DailyCardsScreen({super.key});
  @override
  State<DailyCardsScreen> createState() => _DailyCardsScreenState();
}

class _DailyCardsScreenState extends State<DailyCardsScreen>
    with TickerProviderStateMixin {
  late final AnimationController intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500));
  // yıldızların yavaş parıltısı
  late final AnimationController twinkle = AnimationController(
      vsync: this, duration: const Duration(seconds: 6))
    ..repeat();
  final revealed = <int>{};
  int focused = -1;
  bool dealt = false, gathering = false;
  late final bool already = app.boxOpenedToday;
  int get n => app.day.scores.length;
  final _shot = GlobalKey();
  bool _capturing = false;

  /// Odaktaki kartı yıldızlı arka planla dikey (Story) görsel olarak paylaşır.
  Future<void> _shareStory() async {
    setState(() => _capturing = true);
    await Future.delayed(const Duration(milliseconds: 60));
    try {
      final b = _shot.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      await shareOut(ShareParams(
        text: l('Günün kartım · EmuAstro', 'My card of the day · EmuAstro'),
        files: [XFile.fromData(data!.buffer.asUint8List(), name: 'emuastro_story.png', mimeType: 'image/png')],
      ));
    } catch (_) {}
    if (mounted) setState(() => _capturing = false);
  }

  @override
  void initState() {
    super.initState();
    if (already) {
      revealed.addAll(List.generate(n, (i) => i));
      dealt = true;
      intro.value = 1;
    } else {
      intro.addListener(() {
        if (!dealt && intro.value > .55) {
          setState(() => dealt = true);
        }
      });
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) intro.forward();
      });
    }
  }

  @override
  void dispose() {
    twinkle.dispose();
    intro.dispose();
    super.dispose();
  }

  void _tapCard(int i) {
    HapticFeedback.selectionClick();
    setState(() {
      if (focused == i) {
        focused = -1; // yerine koy
      } else {
        // açık kart varken başka karta basılırsa ikisi yer değiştirir
        focused = i;
        revealed.add(i);
      }
    });
  }

  Future<void> _finish() async {
    app.openBox();
    HapticFeedback.mediumImpact();
    setState(() {
      focused = -1;
      gathering = true;
    });
    await Future.delayed(const Duration(milliseconds: 520));
    if (mounted) {
      dailyCardsOpen.value = false;
      deckArrival.value++;
    }
  }

  void _skip() {
    app.openBox();
    dailyCardsOpen.value = false;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final W = mq.size.width, H = mq.size.height;
    final top = mq.padding.top;
    final d = app.today;
    final done = revealed.length == n && focused == -1;

    // yelpaze yuvaları
    const cw = 92.0, ch = 128.0;
    final fanR = W * 1.35;
    final fanC = Offset(W / 2, H * .66 + fanR);
    Rect slot(int i) {
      final a = (i - (n - 1) / 2) * 0.115;
      final c = fanC + Offset(math.sin(a), -math.cos(a)) * fanR;
      return Rect.fromCenter(center: c, width: cw, height: ch);
    }

    double slotAngle(int i) => (i - (n - 1) / 2) * 0.115;
    final fw = math.min(W - 72, 300.0);
    final focusRect =
        Rect.fromCenter(center: Offset(W / 2, H * .44), width: fw, height: fw * 1.32);
    final boxCenter = Offset(W / 2, H * .5);
    // kartlar kutunun üst ağzından çıkar
    final mouth = Rect.fromCenter(
        center: boxCenter - const Offset(10, 175), width: cw * .7, height: ch * .7);

    return Scaffold(
      backgroundColor: Colors.transparent,
      // Tam ekran: tüm çocuklar konumlu olduğunda Stack 0×0'a küçülmesin.
      body: RepaintBoundary(
        key: _shot,
        child: Stack(fit: StackFit.expand, children: [
        // gece gökyüzü
        Positioned.fill(
          child: AnimatedBuilder(
            animation: Listenable.merge([intro, twinkle]),
            builder: (_, __) =>
                CustomPaint(painter: _SkyPainter(intro.value, twinkle.value)),
          ),
        ),
        // üst bilgi
        Positioned(
          top: top + 12,
          left: kSide,
          right: kSide,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(upper(l('Günün kartları', 'Cards of the day')),
                    style: T.sectionLabel.copyWith(color: const Color(0xFFCBB8FF))),
                const SizedBox(height: 6),
                Text(l('${d.day} ${monthName(d.month)} ${dayName(d.weekday)}',
                        '${dayName(d.weekday)}, ${monthName(d.month)} ${d.day}'),
                    style: T.monoTitle.copyWith(color: Colors.white, fontSize: 17)),
              ]),
            ),
            GestureDetector(
              onTap: done ? _finish : _skip,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: .18))),
                child: Text(done ? l('Kapat', 'Close') : l('Geç', 'Skip'),
                    style: const TextStyle(
                        fontFamily: 'Figtree',
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontSize: 13)),
              ),
            ),
          ]),
        ),
        // kutu: büyür, kapak açılır, kartlar çıkınca aşağı süzülüp kaybolur
        AnimatedBuilder(
          animation: intro,
          builder: (_, __) {
            final v = intro.value;
            final appear = Curves.easeOutBack.transform((v / .3).clamp(0, 1));
            final lid = Curves.easeInOut.transform(((v - .28) / .25).clamp(0, 1));
            final gone = Curves.easeIn.transform(((v - .62) / .38).clamp(0, 1));
            if (already || gone >= .98) {
              return const Positioned(left: 0, top: 0, child: SizedBox.shrink());
            }
            return Positioned(
              left: boxCenter.dx - 102,
              top: boxCenter.dy - 139 + 160 * gone,
              width: 205,
              height: 278,
              // saydamlık yerine küçülerek iner (web'de saydam katman +
              // bulanık gölge birleşimi sayfayı gizleyebiliyor)
              child: Transform.scale(
                scale: (.55 + .45 * appear) * (1 - .6 * gone),
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: GiftBoxPainter(lid),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 60, right: 26),
                      child: Column(children: [
                        for (final t in [
                          d.day.toString().padLeft(2, '0'),
                          d.month.toString().padLeft(2, '0'),
                          (d.year % 100).toString().padLeft(2, '0')
                        ]) ...[
                          DotText(t, pitch: 6.0, dot: .68, glow: .5),
                          const SizedBox(height: 13),
                        ]
                      ]),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        // kartlar (odaktaki en üstte çizilir)
        for (final i in [
          for (var k = 0; k < n; k++)
            if (k != focused) k,
          if (focused >= 0) focused
        ])
          // anahtar en dışta: sıra değişince (odaktaki en üste) kart yeni
          // baştan kurulmaz, bulunduğu yerden süzülerek gelir
          Builder(key: ValueKey('cardB$i'), builder: (_) {
            final isF = i == focused;
            final r = gathering
                ? Rect.fromCenter(
                    center: Offset(W / 2, H * .5 + i * 3.0), width: cw, height: ch)
                : !dealt
                    ? mouth
                    : isF
                        ? focusRect
                        : slot(i);
            final angle = (isF || gathering || !dealt) ? 0.0 : slotAngle(i);
            return AnimatedPositioned(
              key: ValueKey('card$i'),
              duration: Duration(
                  milliseconds: !dealt ? 1 : (isF ? 720 : 640 + (gathering ? 0 : i * 60))),
              curve: Curves.easeInOutCubic,
              left: r.left,
              top: r.top,
              width: r.width,
              height: r.height,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: dealt ? 1 : 0,
                child: AnimatedRotation(
                  duration: const Duration(milliseconds: 680),
                  curve: Curves.easeInOutCubic,
                  turns: angle / (2 * math.pi),
                  child: GestureDetector(
                    onTap: dealt && !gathering ? () => _tapCard(i) : null,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: revealed.contains(i) ? 1 : 0),
                      duration: const Duration(milliseconds: 820),
                      curve: Curves.easeInOutCubic,
                      builder: (_, t, __) {
                        final showFront = t > .5;
                        // durgunken dönüşüm matrisi kullanma (web'de 3B
                        // dönüşüm katmanı tüm sayfayı gizleyebiliyor)
                        if (t <= 0.001) return _scaled(_CardBack(index: i));
                        if (t >= 0.999) return _scaled(_CardFront(cat: i));
                        return Transform(
                          alignment: Alignment.center,
                          // perspektifli çevirme; tam 90°'de matris tekil olmasın
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, .0012)
                            ..rotateY(math.pi * (t == .5 ? .499 : t)),
                          child: showFront
                              ? Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()..rotateY(math.pi),
                                  child: _scaled(_CardFront(cat: i)))
                              : _scaled(_CardBack(index: i)),
                        );
                      },
                    ),
                  ),
                ),
              ),
            );
          }),
        // Paylaşılan Story görselinde uygulama adı (yalnız yakalama anında görünür).
        if (_capturing)
          Positioned(
            left: 0,
            right: 0,
            bottom: mq.padding.bottom + 40,
            child: Column(children: [
              const Text('EmuAstro',
                  style: TextStyle(fontFamily: 'InterTight', fontWeight: FontWeight.w800, fontSize: 22, color: Colors.white)),
              const SizedBox(height: 3),
              Text(l('Astroloji ve Harita · App Store', 'Astrology & Birth Chart · App Store'),
                  style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w600, fontSize: 12.5, color: Color(0xFFE2C27F))),
            ]),
          ),
        // sayaç ve yönerge
        Positioned(
          left: 0,
          right: 0,
          bottom: mq.padding.bottom + 26,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: dealt && !gathering ? 1 : 0,
            child: Column(children: [
              if (focused >= 0 && !_capturing)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: GestureDetector(
                    onTap: _shareStory,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white.withValues(alpha: .22))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.ios_share_rounded, color: Colors.white, size: 16),
                        const SizedBox(width: 8),
                        Text(l('Hikâyede paylaş', 'Share to story'),
                            style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w700, color: Colors.white, fontSize: 13)),
                      ]),
                    ),
                  ),
                ),
              DotText('${revealed.length}/$n', pitch: 4.2, color: Colors.white, glow: .5),
              const SizedBox(height: 10),
              Text(
                  focused >= 0
                      ? l('Yerine koymak için dokun', 'Tap to put it back')
                      : done
                          ? l('Bugünün kartları açıldı', 'Today’s cards are revealed')
                          : l('Kartları tek tek çevir', 'Turn the cards one by one'),
                  style: TextStyle(
                      fontFamily: 'Figtree',
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: .72))),
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                child: done
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(kSide, 16, kSide, 0),
                        child: GestureDetector(
                          onTap: _finish,
                          child: Container(
                            height: 54,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(27),
                              gradient: const LinearGradient(
                                  colors: [Color(0xFF8C6BFF), Color(0xFF5B3BD6)]),
                              boxShadow: [
                                BoxShadow(
                                    color: const Color(0xFF8C6BFF).withValues(alpha: .45),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8))
                              ],
                            ),
                            child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(l('Destene ekle', 'Add to your deck'),
                                      style: const TextStyle(
                                          fontFamily: 'Figtree',
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: Colors.white)),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.arrow_forward_rounded,
                                      color: Colors.white, size: 18),
                                ]),
                          ),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ]),
          ),
        ),
      ]),
      ),
    );
  }

  /// Kartı sabit tasarım ölçüsünde çizip bulunduğu kutuya ölçekler; küçük
  /// yelpaze kartı büyük kartın birebir küçültülmüş hâli olur.
  Widget _scaled(Widget w) => FittedBox(
      fit: BoxFit.fill, child: SizedBox(width: 300, height: 396, child: w));
}

class _CardBack extends StatelessWidget {
  final int index;
  const _CardBack({required this.index});
  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _BackPainter(index, app.cardBack),
        child: Align(
          alignment: const Alignment(0, .82),
          child: DotText('${index + 1}', pitch: 6, color: Color(cardBackThemes.firstWhere((t) => t.$1 == app.cardBack, orElse: () => cardBackThemes.first).$5), glow: .6),
        ),
      );
}

class _BackPainter extends CustomPainter {
  final int i;
  final Color top, bottom, orn;
  _BackPainter(this.i, String theme)
      : top = Color(_theme(theme).$3),
        bottom = Color(_theme(theme).$4),
        orn = Color(_theme(theme).$5),
        super(repaint: Grain.ready);
  static (String, String, int, int, int) _theme(String k) =>
      cardBackThemes.firstWhere((t) => t.$1 == k, orElse: () => cardBackThemes.first);
  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(30));
    canvas.drawRRect(
        r.shift(const Offset(0, 10)),
        Paint()
          ..color = Colors.black.withValues(alpha: .45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [top, Color.lerp(top, bottom, .5)!, bottom])
              .createShader(Offset.zero & s));
    paintGrain(canvas, Offset.zero & s, opacity: .8);
    final gold = Paint()
      ..color = orn
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final c = Offset(s.width / 2, s.height * .43);
    // zodyak çarkı
    canvas.drawCircle(c, 92, gold);
    canvas.drawCircle(c, 74, gold..strokeWidth = .8);
    for (var k = 0; k < 12; k++) {
      final a = k * math.pi / 6 + i * .2;
      canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * 74,
          c + Offset(math.cos(a), math.sin(a)) * 92, gold);
      canvas.drawCircle(c + Offset(math.cos(a + math.pi / 12), math.sin(a + math.pi / 12)) * 83,
          2.2, Paint()..color = orn);
    }
    // ortadaki yıldız
    final star = Path();
    for (var k = 0; k < 16; k++) {
      final rr = k.isEven ? 46.0 : 10.0;
      final a = -math.pi / 2 + k * math.pi / 8;
      final o = c + Offset(math.cos(a), math.sin(a)) * rr;
      k == 0 ? star.moveTo(o.dx, o.dy) : star.lineTo(o.dx, o.dy);
    }
    star.close();
    canvas.drawPath(
        star,
        Paint()
          ..shader = RadialGradient(colors: [Color.lerp(orn, Colors.white, .7)!, orn])
              .createShader(Rect.fromCircle(center: c, radius: 46)));
    // takımyıldız noktaları
    final rnd = math.Random(7 + i);
    final dot = Paint()..color = orn.withValues(alpha: .7);
    for (var k = 0; k < 40; k++) {
      final o = Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height);
      if ((o - c).distance < 100) continue;
      canvas.drawCircle(o, rnd.nextDouble() * 1.4 + .4, dot);
    }
    canvas.restore();
    // altın çerçeve
    canvas.drawRRect(
        r.deflate(10),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = orn.withValues(alpha: .6));
    final tp = TextPainter(
        text: TextSpan(
            text: 'EMUASTRO',
            style: TextStyle(
                fontFamily: 'PlexMono',
                fontSize: 11,
                letterSpacing: 3,
                color: orn)),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(canvas, Offset((s.width - tp.width) / 2, 22));
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

class _CardFront extends StatelessWidget {
  final int cat;
  const _CardFront({required this.cat});
  @override
  Widget build(BuildContext context) {
    final v = app.day.scores[cat];
    final trend = app.day.trends[cat];
    return Pearl(
      pal: cardPals[cat % cardPals.length],
      radius: 30,
      shadowAlpha: .5,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(scoreCats[cat].$1, style: T.monoCard.copyWith(fontSize: 16)),
        const SizedBox(height: 26),
        Center(child: DotText(l('%$v', '$v%'), pitch: 8.2)),
        const SizedBox(height: 10),
        Center(
          child: Text(scoreLabel(v),
              style: const TextStyle(
                  fontFamily: 'Figtree',
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: Colors.white)),
        ),
        const SizedBox(height: 18),
        Text(cardInsight(cat, v),
            style: TextStyle(
                fontFamily: 'Figtree',
                fontSize: 14,
                height: 1.4,
                color: Colors.white.withValues(alpha: .9))),
        const Spacer(),
        SizedBox(
          height: 34,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var k = 0; k < trend.length; k++)
              Expanded(
                child: Center(
                  child: Container(
                    width: k == trend.length - 1 ? 10 : 6,
                    height: 6 + 28 * trend[k],
                    decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: k == trend.length - 1 ? 1 : .4),
                        borderRadius: BorderRadius.circular(5)),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        Text(l('Son 7 gün', 'Last 7 days'),
            style: TextStyle(
                fontFamily: 'Figtree', fontSize: 10, color: Colors.white.withValues(alpha: .6))),
      ]),
    );
  }
}

class _SkyPainter extends CustomPainter {
  final double t, tw;
  _SkyPainter(this.t, this.tw);
  static final _stars = () {
    final r = math.Random(3);
    return [
      for (var i = 0; i < 140; i++)
        (Offset(r.nextDouble(), r.nextDouble()), r.nextDouble() * 1.3 + .3, r.nextDouble())
    ];
  }();

  @override
  void paint(Canvas canvas, Size s) {
    final a = (t * 3).clamp(0.0, 1.0);
    final rect = Offset.zero & s;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF120B2E),
                    const Color(0xFF241552),
                    const Color(0xFF0D0820),
                  ]).createShader(rect));
    canvas.drawCircle(
        Offset(s.width / 2, s.height * .48),
        s.width * .7,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFF8C6BFF).withValues(alpha: .28 * a),
            Colors.transparent
          ]).createShader(
              Rect.fromCircle(center: Offset(s.width / 2, s.height * .48), radius: s.width * .7)));
    for (final (o, r, b) in _stars) {
      final pulse = .5 + .5 * math.sin((tw + b) * 2 * math.pi);
      canvas.drawCircle(Offset(o.dx * s.width, o.dy * s.height), r,
          Paint()..color = Colors.white.withValues(alpha: (.2 + .6 * b * pulse) * a));
    }
  }

  @override
  bool shouldRepaint(covariant _SkyPainter o) => o.t != t || o.tw != tw;
}
