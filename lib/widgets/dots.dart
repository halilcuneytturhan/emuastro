import 'package:flutter/material.dart';

/// Büyük skor ve tarih rakamları: kalın display yazı, üstten alta solan
/// ışık geçişi ve yumuşak hale. (Eski adıyla DotText; API korunur.)
class DotText extends StatelessWidget {
  final String text;
  final double pitch; // ölçek: yükseklik ≈ 7 × pitch
  final double dot; // geriye uyum için, kullanılmıyor
  final Color color;
  final double glow;
  final bool dimPercent;
  const DotText(this.text,
      {super.key,
      this.pitch = 6.6,
      this.dot = 0.68,
      this.color = Colors.white,
      this.glow = 0.5,
      this.dimPercent = true});

  @override
  Widget build(BuildContext context) {
    final size = pitch * 7.4;
    final base = TextStyle(
      fontFamily: 'InterTight',
      fontWeight: FontWeight.w900,
      fontSize: size,
      height: 1,
      letterSpacing: -size * .045,
      color: color,
      shadows: glow > 0
          ? [Shadow(color: color.withValues(alpha: .45 * glow), blurRadius: pitch * 2.2)]
          : null,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final spans = <InlineSpan>[];
    for (final ch in text.split('')) {
      if (ch == '%') {
        spans.add(TextSpan(
            text: '%',
            style: base.copyWith(
                fontSize: size * .52,
                fontWeight: FontWeight.w800,
                color: dimPercent ? color.withValues(alpha: .7) : color)));
      } else {
        spans.add(TextSpan(text: ch));
      }
    }
    return SizedBox(
      height: pitch * 7,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ShaderMask(
          blendMode: BlendMode.modulate,
          shaderCallback: (r) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Colors.white.withValues(alpha: .78)]).createShader(r),
          child: Text.rich(TextSpan(style: base, children: spans),
              textHeightBehavior: const TextHeightBehavior(
                  applyHeightToFirstAscent: false, applyHeightToLastDescent: false)),
        ),
      ),
    );
  }
}

/// Noktalı çizgi (ilerleme ve kılavuz).
class DotLine extends StatelessWidget {
  final int count, filled;
  final double size, gap;
  final Color on, off;
  const DotLine(
      {super.key,
      required this.count,
      required this.filled,
      this.size = 2.6,
      this.gap = 1.6,
      this.on = Colors.white,
      this.off = const Color(0x40FFFFFF)});
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
            count,
            (i) => Container(
                  width: size,
                  height: size,
                  margin: EdgeInsets.only(right: i == count - 1 ? 0 : gap),
                  decoration: BoxDecoration(
                      color: i < filled ? on : off, shape: BoxShape.circle),
                )),
      );
}
