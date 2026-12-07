import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../data/sample.dart';
import '../l10n.dart';
import '../services/backend.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/surface.dart';

/// "Arkadaşına öner": kullanıcının davet kodu + kod girme.
/// Kodu yeni bir kullanıcı girince davet eden 24 saat Premium kazanır
/// (sunucu: redeem_ref_code → profiles.bonus_until).
Future<void> openReferral(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _ReferralSheet(),
    );

class _ReferralSheet extends StatefulWidget {
  const _ReferralSheet();
  @override
  State<_ReferralSheet> createState() => _ReferralSheetState();
}

class _ReferralSheetState extends State<_ReferralSheet> {
  String? code;
  String? error;
  final input = TextEditingController();
  bool busy = false;
  String? result;
  bool ok = false;
  bool copied = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!Backend.enabled) {
      setState(() => error = l('Sunucuya bağlanılamadı. İnternetini kontrol edip tekrar dene.',
          'Couldn’t reach the server. Check your connection and try again.'));
      return;
    }
    try {
      final c = await Backend.myRefCode();
      if (mounted) setState(() => code = c);
    } catch (_) {
      if (mounted) {
        setState(() => error = l('Kodun alınamadı. Biraz sonra tekrar dene.',
            'Couldn’t get your code. Please try again later.'));
      }
    }
  }

  Future<void> _redeem() async {
    final v = input.text.trim();
    if (v.isEmpty || busy) return;
    setState(() {
      busy = true;
      result = null;
    });
    String r;
    try {
      r = Backend.enabled ? await Backend.redeemRefCode(v) : 'net';
    } catch (_) {
      r = 'net';
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      result = switch (r) {
        'ok' => l('Kod kullanıldı! Arkadaşın 24 saat Premium kazandı. 🎉',
            'Code applied! Your friend earned 24 hours of Premium. 🎉'),
        'invalid' => l('Bu kod bulunamadı.', 'Code not found.'),
        'self' => l('Kendi kodunu kullanamazsın.', 'You can’t use your own code.'),
        'used' => l('Daha önce bir davet kodu kullandın.', 'You’ve already used an invite code.'),
        'old' => l('Davet kodu yalnız uygulamayı yeni indirenler içindir.',
            'Invite codes are only for new users.'),
        _ => l('Bağlantı hatası, tekrar dene.', 'Connection error, try again.'),
      };
      ok = r == 'ok';
      if (ok) input.clear();
    });
  }

  String get _shareText => l(
      'EmuAstro ile doğum haritanı ve günlük gökyüzü yorumlarını keşfet! App Store’dan EmuAstro’yu indir, '
          'İlişkiler > Arkadaşına öner bölümüne davet kodumu yaz: $code',
      'Discover your birth chart and daily sky readings with EmuAstro! Get EmuAstro on the App Store and '
          'enter my invite code in Relations > Invite a friend: $code');

  @override
  Widget build(BuildContext context) {
    final bonus = app.bonusActive ? app.bonusUntil! : null;
    return EmuSheet(
      kicker: l('DAVET', 'INVITE'),
      title: l('Arkadaşına öner', 'Invite a friend'),
      icon: Icon(Icons.card_giftcard_rounded, color: C.accent, size: 24),
      children: [
        // kod kartı
        Pearl(
          pal: Pal.purple,
          radius: 24,
          shadowAlpha: .4,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(l('DAVET KODUN', 'YOUR INVITE CODE'), style: T.bandKicker)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(12)),
                child: Text(l('+24 saat Premium', '+24h Premium'),
                    style: const TextStyle(
                        fontFamily: 'Figtree',
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: Colors.white)),
              ),
            ]),
            const SizedBox(height: 16),
            Center(
              child: SizedBox(
                height: 40,
                child: code != null
                    ? FittedBox(
                        child: SelectableText(code!,
                            style: const TextStyle(
                                fontFamily: 'PlexMono',
                                fontWeight: FontWeight.w700,
                                fontSize: 30,
                                letterSpacing: 6,
                                color: Colors.white)),
                      )
                    : error != null
                        ? Center(
                            child: Text(error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontFamily: 'Figtree', fontSize: 13, color: Colors.white)))
                        : const Center(
                            child: SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2.2))),
              ),
            ),
          ]),
        ),
        if (bonus != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
                color: C.accent.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Icon(Icons.bolt_rounded, size: 16, color: C.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                    l('Davet ödülün aktif · ${_fmt(bonus)} saatine kadar Premium',
                        'Invite reward active · Premium until ${_fmt(bonus)}'),
                    style: T.body.copyWith(
                        color: C.accent, fontWeight: FontWeight.w700, fontSize: 12.2)),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: SheetButton(
              label: l('Paylaş', 'Share'),
              icon: Icons.ios_share_rounded,
              onTap: code == null
                  ? null
                  : () => SharePlus.instance.share(ShareParams(text: _shareText)),
            ),
          ),
          const SizedBox(width: 10),
          Pressable(
            onTap: code == null
                ? null
                : () {
                    Clipboard.setData(ClipboardData(text: code!));
                    setState(() => copied = true);
                    Future.delayed(const Duration(seconds: 2), () {
                      if (mounted) setState(() => copied = false);
                    });
                  },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                  color: C.panel,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: C.line)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(copied ? Icons.check_rounded : Icons.copy_rounded, size: 17, color: C.ink),
                const SizedBox(width: 6),
                Text(copied ? l('Kopyalandı', 'Copied') : l('Kopyala', 'Copy'),
                    style: TextStyle(
                        fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 14, color: C.ink)),
              ]),
            ),
          ),
        ]),
        const SizedBox(height: 22),
        Text(upper(l('Nasıl çalışır?', 'How it works')), style: T.sectionLabel.copyWith(color: C.grey)),
        const SizedBox(height: 8),
        SheetGroup(rows: [
          for (final (i, s) in [
            l('Kodunu arkadaşınla paylaş.', 'Share your code with a friend.'),
            l('Arkadaşın EmuAstro’yu indirip kodu girsin.', 'Your friend installs EmuAstro and enters it.'),
            l('Sen 24 saat Premium kazan. Her yeni arkadaş +24 saat.', 'You get 24 hours of Premium. Every new friend adds 24 hours.'),
          ].indexed)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(color: C.accent, shape: BoxShape.circle),
                  child: Center(
                      child: Text('${i + 1}',
                          style: const TextStyle(
                              fontFamily: 'Figtree',
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: Colors.white))),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(s, style: T.body.copyWith(color: C.ink, fontSize: 13.2, height: 1.3))),
              ]),
            ),
        ]),
        const SizedBox(height: 22),
        Text(upper(l('Davet kodun mu var?', 'Got an invite code?')),
            style: T.sectionLabel.copyWith(color: C.grey)),
        const SizedBox(height: 8),
        Container(
          height: 54,
          padding: const EdgeInsets.only(left: 14, right: 6),
          decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            Icon(Icons.confirmation_number_outlined, size: 19, color: C.accent),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: input,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (_) => _redeem(),
                style: TextStyle(
                    fontFamily: 'PlexMono', fontSize: 15, letterSpacing: 2, color: C.ink),
                decoration: InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    hintText: l('Kodu yaz', 'Enter code'),
                    hintStyle: TextStyle(fontFamily: 'Figtree', letterSpacing: 0, color: C.grey)),
              ),
            ),
            Pressable(
              onTap: busy ? null : _redeem,
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(color: C.button, borderRadius: BorderRadius.circular(21)),
                child: Center(
                  child: busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(tr('Kullan'),
                          style: const TextStyle(
                              fontFamily: 'Figtree',
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: Colors.white)),
                ),
              ),
            ),
          ]),
        ),
        if (result != null) ...[
          const SizedBox(height: 10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                size: 16, color: ok ? const Color(0xFF2FC873) : const Color(0xFFE5484D)),
            const SizedBox(width: 6),
            Expanded(child: Text(result!, style: T.body.copyWith(color: C.ink, fontSize: 12.5))),
          ]),
        ],
      ],
    );
  }

  static String _fmt(DateTime t) {
    final d = t.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }
}
