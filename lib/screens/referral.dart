import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../data/sample.dart';
import '../l10n.dart';
import '../services/backend.dart';
import '../theme.dart';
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
      if (r == 'ok') input.clear();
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
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
        decoration: BoxDecoration(color: C.page, borderRadius: BorderRadius.circular(28)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l('Arkadaşına öner', 'Invite a friend'), style: T.monoTitleBold),
            const SizedBox(height: 6),
            Text(
                l('Kodunu paylaş. Arkadaşın uygulamayı indirip kodunu girince sen 24 saat Premium kazanırsın. Her yeni arkadaş +24 saat.',
                    'Share your code. When a friend installs the app and enters it, you get 24 hours of Premium. Every new friend adds 24 hours.'),
                style: T.body.copyWith(fontSize: 12.5)),
            const SizedBox(height: 16),
            Pearl(
              pal: Pal.purple,
              radius: 22,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              child: Center(
                child: code != null
                    ? SelectableText(code!,
                        style: const TextStyle(
                            fontFamily: 'IBMPlexMono',
                            fontWeight: FontWeight.w700,
                            fontSize: 26,
                            letterSpacing: 4,
                            color: Colors.white))
                    : error != null
                        ? Text(error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontFamily: 'Figtree', color: Colors.white))
                        : const SizedBox(
                            height: 30,
                            width: 30,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4)),
              ),
            ),
            if (bonus != null) ...[
              const SizedBox(height: 10),
              Text(
                  l('Davet ödülün aktif · ${_fmt(bonus)} saatine kadar Premium',
                      'Invite reward active · Premium until ${_fmt(bonus)}'),
                  style: T.body.copyWith(color: C.accent, fontWeight: FontWeight.w700, fontSize: 12.5)),
            ],
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: C.accent,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder()),
                    onPressed: code == null
                        ? null
                        : () => SharePlus.instance.share(ShareParams(text: _shareText)),
                    icon: const Icon(Icons.ios_share_rounded, size: 18),
                    label: Text(l('Paylaş', 'Share'),
                        style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                  onPressed: code == null
                      ? null
                      : () {
                          Clipboard.setData(ClipboardData(text: code!));
                          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                              SnackBar(content: Text(l('Kod kopyalandı', 'Code copied'))));
                        },
                  child: Text(l('Kopyala', 'Copy'),
                      style: TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800, color: C.ink)),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            Text(l('Davet kodun mu var?', 'Got an invite code?'), style: T.heading.copyWith(fontSize: 14)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: input,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(hintText: 'EA…'),
                  onSubmitted: (_) => _redeem(),
                ),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: busy ? null : _redeem,
                child: busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(tr('Kullan'),
                        style: TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800, color: C.accent)),
              ),
            ]),
            if (result != null) ...[
              const SizedBox(height: 8),
              Text(result!, style: T.body.copyWith(color: C.ink, fontSize: 12.5)),
            ],
          ],
        ),
      ),
    );
  }

  static String _fmt(DateTime t) {
    final d = t.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }
}
