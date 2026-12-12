import 'package:flutter/material.dart';

// Premium'u öne çıkaran ortak parçalar: altın çerçeve, "3 AY BİZDEN" etiketi,
// üzerinden ışık süzülen düğme. Profil kartı ve ana sayfa kullanır.

/// Premium vurgularında kullanılan altın (Profil kartı etiketiyle aynı).
const premiumGold = Color(0xFFE2C27F);

/// Premium değilken kartın etrafındaki ince altın çerçeve ve hafif parıltı.
class GoldFrame extends StatelessWidget {
  final bool on;
  final Widget child;
  const GoldFrame({super.key, required this.on, required this.child});
  @override
  Widget build(BuildContext context) {
    if (!on) return child;
    return Container(
      padding: const EdgeInsets.all(1.6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25.6),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF6DFA4),
            Color(0xFFB8862F),
            Color(0xFFF6DFA4),
            Color(0xFFB8862F),
          ],
          stops: [0, .35, .7, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE2A93A).withValues(alpha: .28),
            blurRadius: 22,
            spreadRadius: 1,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// "3 AY BİZDEN" gibi altın teklif etiketi.
class OfferPill extends StatelessWidget {
  final String text;
  const OfferPill(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      gradient: const LinearGradient(
        colors: [Color(0xFFFFE7A8), Color(0xFFE2A93A)],
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFFE2A93A).withValues(alpha: .45),
          blurRadius: 10,
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.card_giftcard_rounded,
          size: 12,
          color: Color(0xFF3A2A12),
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontFamily: 'Figtree',
            fontSize: 10,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w900,
            color: Color(0xFF3A2A12),
          ),
        ),
      ],
    ),
  );
}

/// Beyaz satın alma düğmesi; üzerinden birkaç saniyede bir ışık süzülür.
/// Animasyonlar kapalıysa düz düğme.
class ShineButton extends StatefulWidget {
  final Widget child;
  final double height;
  final Color color;
  final Gradient? gradient;
  const ShineButton({
    super.key,
    required this.child,
    this.height = 46,
    this.color = Colors.white,
    this.gradient,
  });
  @override
  State<ShineButton> createState() => _ShineButtonState();
}

class _ShineButtonState extends State<ShineButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.height / 2),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: widget.color,
                gradient: widget.gradient,
              ),
            ),
            if (!still)
              AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  // Turun ilk %40'ında ışık soldan sağa geçer, sonra bekler.
                  final t = (_c.value / .4).clamp(0.0, 1.0);
                  return FractionalTranslation(
                    translation: Offset(-1 + 2.2 * t, 0),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0x00F3E3B5),
                            Color(0x88F3E3B5),
                            Color(0x00F3E3B5),
                          ],
                          stops: [.3, .5, .7],
                        ),
                      ),
                    ),
                  );
                },
              ),
            widget.child,
          ],
        ),
      ),
    );
  }
}

/// Premium düğmelerindeki altın geçiş.
const premiumGoldGradient = LinearGradient(colors: [Color(0xFFFFE7A8), Color(0xFFE2A93A)]);

/// Altın zemin üstündeki koyu kahve yazı rengi.
const premiumOnGold = Color(0xFF3A2A12);

/// "EMUASTRO PREMIUM" gibi küçük altın etiket.
class PremiumKicker extends StatelessWidget {
  final String text;
  const PremiumKicker(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: premiumGold, borderRadius: BorderRadius.circular(8)),
        child: Text(text,
            style: const TextStyle(
                fontFamily: 'Figtree', fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w900, color: premiumOnGold)),
      );
}

/// Altın, üzerinden ışık süzülen kilit açma düğmesi.
class GoldCta extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final double height;
  final IconData icon;
  const GoldCta(this.text,
      {super.key, required this.onTap, this.height = 44, this.icon = Icons.lock_open_rounded});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(height / 2),
            boxShadow: [BoxShadow(color: const Color(0xFFE2A93A).withValues(alpha: .35), blurRadius: 14, offset: const Offset(0, 5))],
          ),
          child: ShineButton(
            height: height,
            color: premiumGold,
            gradient: premiumGoldGradient,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 17, color: premiumOnGold),
              const SizedBox(width: 8),
              Flexible(
                child: Text(text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 14, color: premiumOnGold)),
              ),
            ]),
          ),
        ),
      );
}
