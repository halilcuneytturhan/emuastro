import 'package:flutter/material.dart';

import '../l10n.dart';

import '../data/sample.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/sprites.dart';
import 'premium.dart';
import '../services/ads.dart';
import '../widgets/premium_bits.dart';
import '../widgets/surface.dart';
import 'legal.dart';
import '../services/backend.dart';

/// Haritanla ilgili soru-cevap. Yanıtlar cihazdaki yorum motorundan gelir.
class ChatScreen extends StatefulWidget {
  final ScrollController controller;
  const ChatScreen({super.key, required this.controller});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  static List<String> get suggestions => [
    tr('Bugün nelere dikkat etmeliyim?'),
    tr('Bu hafta iş görüşmesi için hangi gün uygun?'),
    tr('Aşk hayatım için haritam ne diyor?'),
    tr('Enerjimi nasıl yükseltirim?'),
  ];

  String? _pending;
  // Hak bitince sorulan ama cevaplanamayan soru; Premium alınırsa yeniden sorulur.
  String? _blocked;

  int get _left => (app.questionLimit - app.questionsToday).clamp(0, app.questionLimit);

  /// Hak bittiyse ve Premium satılıyorsa sohbetin içinde gösterilen kart.
  bool get _showUpsell => kPaidFeatures && !app.premium && (_blocked != null || _left == 0);

  Future<void> _upgrade() async {
    await openPremium(context);
    if (!mounted || !app.premium) return;
    final q = _blocked;
    setState(() => _blocked = null);
    if (q != null) _send(q);
  }
  bool _adBusy = false;
  bool get _canWatchAd => Ads.supported && app.adQuestionsToday < kAdQuestionsPerDay;

  /// Reklamı izleyene +1 soru. Ödülü sunucu Google'dan alır; birkaç saniye gecikebilir,
  /// bu yüzden bekleyen soru kısa aralıklarla yeniden denenir.
  Future<void> _watchAd() async {
    if (_adBusy) return;
    setState(() => _adBusy = true);
    final earned = await Ads.show();
    if (!mounted) return;
    if (!earned) {
      setState(() => _adBusy = false);
      showInfo(context, l('Reklam açılamadı', 'Couldn’t load the ad'),
          l('Şu an gösterilecek reklam yok. Biraz sonra yeniden dene.', 'No ad is available right now. Try again in a moment.'));
      return;
    }
    app.addAdQuestion();
    final q = _blocked;
    if (q == null) {
      setState(() => _adBusy = false);
      return;
    }
    setState(() {
      _blocked = null;
      _pending = q;
    });
    _scrollEnd();
    String? err;
    for (var i = 0; i < 5; i++) {
      if (i > 0) await Future.delayed(const Duration(seconds: 2));
      err = await app.askAsync(q);
      if (err == null) break;
    }
    if (!mounted) return;
    setState(() {
      _pending = null;
      _adBusy = false;
      if (err != null) _blocked = q;
    });
    if (err != null) {
      showInfo(context, l('Biraz bekle', 'Hang on'),
          l('Hakkın birkaç saniye içinde tanımlanacak. Sorunu yeniden göndermek için tekrar dene.',
              'Your extra question will arrive in a few seconds. Try sending again.'));
    }
    _scrollEnd();
  }

  // Ekranda yalnız bu oturumun soruları görünür; öncekiler "Önceki sorular"da.
  late int _start = app.chat.length;
  List<ChatMsg> get _now => app.chat.length >= _start ? app.chat.sublist(_start) : app.chat;

  void _history() {
    final old = app.chat.sublist(0, _start.clamp(0, app.chat.length));
    final pairs = <(String, String)>[];
    for (var i = 0; i + 1 < old.length; i++) {
      if (old[i].me && !old[i + 1].me) pairs.add((old[i].text, old[i + 1].text));
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EmuSheet(
        kicker: tr('GEÇMİŞ'),
        title: tr('Önceki sorular'),
        subtitle: l('${pairs.length} soru ve cevabı', '${pairs.length} questions and answers'),
        icon: const Sprite('star', size: 26, cells: 20),
        children: [
          for (final p in pairs.reversed)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.$1, style: T.body.copyWith(color: C.ink, fontWeight: FontWeight.w700, fontSize: 13.5)),
                const SizedBox(height: 6),
                Text(p.$2, style: T.body.copyWith(fontSize: 13)),
              ]),
            ),
        ],
      ),
    );
  }

  /// İlk soruda bir kez: verinin Google Gemini'ye gideceğini söyler, açık onay ister.
  Future<bool> _askConsent() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => EmuSheet(
        kicker: l('YAPAY ZEKÂ', 'AI'),
        title: l('Sor nasıl çalışır?', 'How Ask works'),
        icon: const Sprite('star', size: 26, cells: 20),
        children: [
          Text(
              l('Cevaplar Google’ın Gemini yapay zekâsıyla üretilir. Bunun için her soruda şunlar Google’a gönderilir:',
                  'Answers are generated by Google’s Gemini AI. For this, each question sends the following to Google:'),
              style: T.body.copyWith(color: C.ink, fontSize: 13.5)),
          const SizedBox(height: 10),
          for (final t in [
            l('Yazdığın soru', 'The question you type'),
            l('Doğum haritanın özeti (burç ve gezegen konumları) ve günün gökyüzü', 'A summary of your birth chart (signs and planet positions) and today’s sky'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.check_rounded, size: 16, color: C.accent),
                const SizedBox(width: 8),
                Expanded(child: Text(t, style: T.body.copyWith(fontSize: 13))),
              ]),
            ),
          const SizedBox(height: 6),
          Text(
              l('İsmin, telefonun ve hesap bilgilerin gönderilmez. Google bu içeriği hizmetini geliştirmek için kullanabilir; bu yüzden sohbette kimliğini belirleyen bilgiler paylaşma. Yapay zekâ cevapları hatalı olabilir.',
                  'Your name, phone number and account details are not sent. Google may use this content to improve its services, so don’t share identifying details in the chat. AI answers may be inaccurate.'),
              style: T.body.copyWith(fontSize: 12.2)),
          TextButton(
            onPressed: () => openLegal(ctx),
            child: Text(tr('Aydınlatma Metni ve Gizlilik Politikası'),
                style: TextStyle(fontFamily: 'Figtree', color: C.accent, fontWeight: FontWeight.w700, fontSize: 12.5)),
          ),
          const SizedBox(height: 6),
          SheetButton(label: l('Kabul ediyorum', 'I agree'), onTap: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Vazgeç'), style: T.body.copyWith(color: C.grey, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
    if (ok == true) app.setAiConsent(true);
    return ok == true;
  }

  Future<void> _send(String q) async {
    if (q.trim().isEmpty || _pending != null) return;
    if (Backend.enabled && !app.aiConsent && !await _askConsent()) return;
    if (!mounted) return;
    setState(() => _pending = q.trim());
    input.clear();
    FocusScope.of(context).unfocus();
    _scrollEnd();
    final err = await app.askAsync(q.trim());
    if (!mounted) return;
    setState(() => _pending = null);
    if (err != null) {
      if (kPaidFeatures && !app.premium) {
        setState(() => _blocked = q.trim());
        _scrollEnd();
      } else {
        showInfo(context, tr('Soru hakkın doldu'), err);
      }
      return;
    }
    _scrollEnd();
  }

  void _scrollEnd() {
    Future.delayed(const Duration(milliseconds: 80), () {
      if (widget.controller.hasClients) {
        widget.controller.animateTo(widget.controller.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Column(children: [
        Expanded(
          child: ListView(
            controller: widget.controller,
            padding: EdgeInsets.fromLTRB(kSide, top + 26, kSide, 20),
            children: [
              Text(tr('EMUASTRO’YA SOR'), style: T.sectionLabel),
              const SizedBox(height: 5),
              Text(tr('Sor'), style: T.display),
              const SizedBox(height: 6),
              Text(
                  () {
                    final left = (app.questionLimit - app.questionsToday).clamp(0, app.questionLimit);
                    return l('Bugün için $left soru hakkın var.', 'You have $left question${left == 1 ? '' : 's'} left today.') +
                        (kPaidFeatures ? ' · ${app.premium ? 'Premium' : tr('Ücretsiz plan')}' : '');
                  }(),
                  style: T.body),
              if (_start > 1) ...[
                const SizedBox(height: 12),
                Pressable(
                  onTap: _history,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [
                      Icon(Icons.history_rounded, size: 18, color: C.ink),
                      const SizedBox(width: 10),
                      Expanded(child: Text(l('Önceki sorular ve cevapları (${_start ~/ 2})', 'Previous questions and answers (${_start ~/ 2})'),
                          style: T.body.copyWith(color: C.ink, fontSize: 13.2, fontWeight: FontWeight.w600))),
                      Icon(Icons.chevron_right_rounded, size: 20, color: C.grey),
                    ]),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              if (_now.isEmpty && _pending == null) ...[
                Row(children: [
                  const Sprite('star', size: 34, cells: 20),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Text(
                          tr('Haritanı ve bugünkü gökyüzünü birlikte okuyarak yanıt veririm. Bir konu seç ya da kendi sorunu yaz.'),
                          style: T.body.copyWith(color: C.ink, fontSize: 13.5))),
                ]),
                const SizedBox(height: 18),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final s in suggestions)
                    GestureDetector(
                      onTap: () => _send(s),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                            color: C.panel,
                            borderRadius: BorderRadius.circular(18)),
                        child: Text(s,
                            style: T.body.copyWith(color: C.ink, fontSize: 12.6)),
                      ),
                    ),
                ]),
              ],
              for (final m in _now) _bubble(context, m.me, m.text),
              if (_pending != null) ...[
                _bubble(context, true, _pending!),
                _bubble(context, false, tr('Yıldızlara bakıyorum…'), italic: true),
              ],
              if (_blocked != null && _pending == null) _bubble(context, true, _blocked!),
              if (_showUpsell && _pending == null) _upsell(),
              if (_now.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                      tr('Yorumlar eğlence ve öz farkındalık amaçlıdır; tıbbi, finansal veya hukuki tavsiye değildir.'),
                      style: T.body.copyWith(fontSize: 9.4, color: C.greyLight)),
                ),
            ],
          ),
        ),
        Padding(
          // Klavye açıkken alt bar gizli: giriş kutusu klavyenin hemen üstünde durur.
          padding: EdgeInsets.fromLTRB(kSide, 6, kSide, View.of(context).viewInsets.bottom > 0 ? 10 : bottom + 80),
          child: Row(children: [
            Expanded(
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                    color: C.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: C.line)),
                child: TextField(
                  controller: input,
                  onSubmitted: _send,
                  textInputAction: TextInputAction.send,
                  decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: tr('Haritana bir soru sor…'),
                      hintStyle: TextStyle(fontFamily: 'Figtree', color: C.grey)),
                  style: const TextStyle(fontFamily: 'Figtree', fontSize: 14),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => _send(input.text),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: C.button, shape: BoxShape.circle),
                child: const Icon(Icons.arrow_upward_rounded,
                    color: Colors.white, size: 22),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _upsell() => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 12),
        child: GoldFrame(
          on: true,
          child: Pearl(
            pal: Pal.purpleBand,
            radius: 20,
            sheenAt: const Alignment(.6, -.6),
            sheenSize: .55,
            shadowAlpha: .45,
            shadowBlur: 16,
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const PremiumKicker('EMUASTRO PREMIUM'),
                const Spacer(),
                const Sprite('star', size: 24, cells: 16),
              ]),
              const SizedBox(height: 10),
              Text(
                  _blocked != null
                      ? l('Sorun yarım kalmasın', 'Don’t leave your question hanging')
                      : l('Bugünkü soruların bitti', 'You’ve used today’s questions'),
                  style: const TextStyle(fontFamily: 'InterTight', fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 6),
              Text(
                  l('Bugünkü ücretsiz sorularını kullandın. Premium ile günde $kPremiumDailyQuestions soru sorabilir, raporunun tamamını açabilirsin.',
                      'You’ve used your free questions for today. With Premium you get $kPremiumDailyQuestions questions a day and your full report.'),
                  style: TextStyle(fontFamily: 'Figtree', fontSize: 13, height: 1.4, color: Colors.white.withValues(alpha: .85))),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: _upgrade,
                child: ShineButton(
                  height: 46,
                  child: Center(
                    child: Text(Store.ctaLabel(),
                        style: const TextStyle(
                            fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF4B2FA8))),
                  ),
                ),
              ),
              if (_canWatchAd) ...[
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _adBusy ? null : _watchAd,
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: Colors.white.withValues(alpha: .7), width: 1.3),
                    ),
                    alignment: Alignment.center,
                    child: _adBusy
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                        : Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.play_circle_outline_rounded, size: 19, color: Colors.white),
                            const SizedBox(width: 7),
                            Text(l('Reklam izle, 1 soru kazan', 'Watch an ad, get 1 question'),
                                style: const TextStyle(fontFamily: 'Figtree', fontWeight: FontWeight.w800, fontSize: 14, color: Colors.white)),
                          ]),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Center(
                child: Text(l('Yarın $kFreeDailyQuestions ücretsiz hakkın yenilenir.', 'Your $kFreeDailyQuestions free questions renew tomorrow.'),
                    style: TextStyle(fontFamily: 'Figtree', fontSize: 11.5, color: Colors.white.withValues(alpha: .7))),
              ),
            ]),
          ),
        ),
      );

  Widget _bubble(BuildContext context, bool me, String text, {bool italic = false}) =>
              Align(
                  alignment: me ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * .78),
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                    decoration: BoxDecoration(
                      color: me ? const Color(0xFF7146F4) : C.panel,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(text,
                        style: TextStyle(
                            fontFamily: 'Figtree',
                            fontSize: 13.6,
                            height: 1.4,
                            fontStyle: italic ? FontStyle.italic : FontStyle.normal,
                            color: me ? Colors.white : (italic ? C.grey : C.ink))),
                  ),
                );
}
