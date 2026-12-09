import 'package:flutter/material.dart';

import '../widgets/pickers.dart';

import '../l10n.dart';

import '../astro/places.dart';
import '../data/sample.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/surface.dart';
import 'friends.dart' show fmtDate;
import 'legal.dart';
import '../widgets/place_picker.dart';

/// İlk açılış: isim, doğum tarihi, saat, yer ve gizlilik onayı.
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int step = 0;
  final name = TextEditingController();
  DateTime birth = DateTime(2000, 1, 1);
  TimeOfDay? time = const TimeOfDay(hour: 12, minute: 0);
  bool unknownTime = false;
  String place = places.first.name;
  bool consent = false;

  bool get _canNext => switch (step) {
        0 => true,
        1 => name.text.trim().isNotEmpty,
        4 => consent,
        _ => true,
      };

  Future<void> _next() async {
    if (step < 4) {
      setState(() => step++);
      return;
    }
    final t = unknownTime || time == null
        ? '12:00'
        : '${time!.hour.toString().padLeft(2, '0')}:${time!.minute.toString().padLeft(2, '0')}';
    await app.finishOnboarding(name.text.trim(), birth, t, place);
    widget.onDone();
  }

  static const _signs = [
    ['Oğlak', 'Capricorn', '♑'], ['Kova', 'Aquarius', '♒'], ['Balık', 'Pisces', '♓'],
    ['Koç', 'Aries', '♈'], ['Boğa', 'Taurus', '♉'], ['İkizler', 'Gemini', '♊'],
    ['Yengeç', 'Cancer', '♋'], ['Aslan', 'Leo', '♌'], ['Başak', 'Virgo', '♍'],
    ['Terazi', 'Libra', '♎'], ['Akrep', 'Scorpio', '♏'], ['Yay', 'Sagittarius', '♐'],
  ];

  /// Yaklaşık Güneş burcu (yalnız önizleme; asıl hesap haritada yapılır).
  List<String> _sunSign(DateTime d) {
    const cut = [20, 19, 21, 20, 21, 21, 23, 23, 23, 23, 22, 22];
    final m = d.month - 1;
    final i = d.day < cut[m] ? m : (m + 1) % 12;
    return _signs[i];
  }

  String get _timeText => unknownTime
      ? tr('Bilmiyorum')
      : '${time!.hour.toString().padLeft(2, '0')}:${time!.minute.toString().padLeft(2, '0')}';

  void _back() {
    FocusScope.of(context).unfocus();
    setState(() => step--);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: C.page,
      body: PaperBackground(
        child: Padding(
          padding: EdgeInsets.fromLTRB(kSide, top + 12, kSide, bottom + 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: 40,
              child: Row(children: [
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: step > 0 ? 1 : 0,
                  child: IconButton(
                    onPressed: step > 0 ? _back : null,
                    tooltip: tr('Geri'),
                    icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: C.ink),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: (step + 1) / 5),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 5,
                        backgroundColor: C.line,
                        valueColor: AlwaysStoppedAnimation(C.accent),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 34,
                  child: Text('${step + 1}/5',
                      textAlign: TextAlign.right,
                      style: T.body.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: C.grey)),
                ),
              ]),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(.06, 0), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                layoutBuilder: (cur, prev) =>
                    Stack(alignment: Alignment.topCenter, children: [...prev, ?cur]),
                child: SingleChildScrollView(
                  key: ValueKey(step),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  child: _body(context),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              button: true,
              enabled: _canNext,
              child: GestureDetector(
                onTap: _canNext ? _next : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 56,
                  decoration: BoxDecoration(
                    color: _canNext ? C.button : C.button.withValues(alpha: .3),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: _canNext
                        ? [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 18, offset: const Offset(0, 8))]
                        : const [],
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(step == 0 ? l('Başlayalım', 'Get started') : step == 4 ? tr('Haritamı oluştur') : tr('Devam'),
                        style: TextStyle(
                            fontFamily: 'Figtree',
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            color: Colors.white.withValues(alpha: _canNext ? 1 : .4))),
                    const SizedBox(width: 8),
                    Icon(step == 4 ? Icons.auto_awesome_rounded : Icons.arrow_forward_rounded,
                        size: 18, color: Colors.white.withValues(alpha: _canNext ? 1 : .4)),
                  ]),
                ),
              ),
            ),
            if (step == 0) ...[
              const SizedBox(height: 12),
              Text(l('Yaklaşık 1 dakika sürer.', 'Takes about a minute.'),
                  textAlign: TextAlign.center, style: T.body.copyWith(fontSize: 12.5)),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _badge(IconData icon) => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: C.accent.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(icon, color: C.accent, size: 26),
      );

  Widget _title(IconData icon, String t, String sub) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _badge(icon),
        const SizedBox(height: 18),
        Text(t, style: T.display.copyWith(fontSize: 28, height: 1.15)),
        const SizedBox(height: 10),
        Text(sub, style: T.body.copyWith(fontSize: 14.5, height: 1.45)),
        const SizedBox(height: 28),
      ]);

  Widget _field(IconData icon, String label, String value, VoidCallback onTap) => Material(
        color: C.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
            child: Row(children: [
              Icon(icon, size: 20, color: C.accent),
              const SizedBox(width: 12),
              Text(label, style: T.body.copyWith(fontSize: 13.5)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(value,
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: T.heading.copyWith(fontSize: 15.5)),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: C.greyLight),
            ]),
          ),
        ),
      );

  Widget _feature(IconData icon, String t, String sub) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 19, color: C.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: T.heading.copyWith(fontSize: 14.5)),
              const SizedBox(height: 2),
              Text(sub, style: T.body.copyWith(fontSize: 12.8, height: 1.35)),
            ]),
          ),
        ]),
      );

  Widget _hint(String text) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded, size: 18, color: C.grey),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: T.body.copyWith(fontSize: 12.5, height: 1.4))),
        ]),
      );

  Widget _body(BuildContext context) {
    switch (step) {
      case 0:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),
          Center(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(34),
                boxShadow: [
                  BoxShadow(color: C.accent.withValues(alpha: .28), blurRadius: 40, offset: const Offset(0, 14)),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(34),
                child: Image.asset('assets/brand/logo.png', width: 132, height: 132),
              ),
            ),
          ),
          const SizedBox(height: 30),
          Center(child: Text('EMUASTRO', style: T.sectionLabel)),
          const SizedBox(height: 10),
          Text(tr('Gökyüzü sana ne söylüyor?'),
              textAlign: TextAlign.center, style: T.display.copyWith(fontSize: 30, height: 1.15)),
          const SizedBox(height: 10),
          Text(tr('Doğum haritanı hesaplayıp her gün sana özel skorlar, uyarılar ve öneriler hazırlıyoruz.'),
              textAlign: TextAlign.center, style: T.body.copyWith(fontSize: 14.5, height: 1.45)),
          const SizedBox(height: 28),
          _feature(Icons.blur_circular_rounded, l('Doğum haritan', 'Your birth chart'),
              l('Güneş, Ay, Yükselen ve gezegenlerin gerçek konumlarıyla.', 'With the real positions of the Sun, Moon, Rising and planets.')),
          _feature(Icons.wb_twilight_rounded, l('Günlük ritim', 'Daily rhythm'),
              l('Gökyüzündeki hareketlerin sana bugünkü etkisi.', 'How today’s sky affects you.')),
          _feature(Icons.favorite_border_rounded, l('Uyum ve arkadaşlar', 'Compatibility & friends'),
              l('Haritanı sevdiklerininkiyle karşılaştır.', 'Compare your chart with the people you love.')),
        ]);
      case 1:
        final n = name.text.trim();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _title(Icons.waving_hand_rounded, tr('Sana nasıl hitap edelim?'), tr('Ana sayfada seni bu isimle karşılarız.')),
          TextField(
            controller: name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            maxLength: 30,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_canNext) _next();
            },
            style: T.heading.copyWith(fontSize: 18, color: C.ink),
            cursorColor: C.accent,
            decoration: InputDecoration(
              counterText: '',
              hintText: tr('İsmin'),
              hintStyle: T.heading.copyWith(fontSize: 18, color: C.grey, fontWeight: FontWeight.w500),
              prefixIcon: Icon(Icons.person_outline_rounded, color: C.grey),
              filled: true,
              fillColor: C.panel,
              contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: C.line)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: C.line)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: C.accent, width: 2)),
            ),
          ),
          const SizedBox(height: 18),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: n.isEmpty ? 0 : 1,
            child: Text(l('Merhaba $n, tanıştığımıza memnun olduk.', 'Hi $n, nice to meet you.'),
                style: T.heading.copyWith(fontSize: 15, color: C.accent)),
          ),
        ]);
      case 2:
        final s = _sunSign(birth);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _title(Icons.cake_outlined, tr('Ne zaman doğdun?'), tr('Güneş ve gezegen burçların doğum tarihinden hesaplanır.')),
          _field(Icons.calendar_today_rounded, tr('Doğum tarihi'), fmtDate(birth), () async {
            final d = await pickDate(context, initial: birth, first: DateTime(1900), last: DateTime.now());
            if (d != null) setState(() => birth = d);
          }),
          const SizedBox(height: 12),
          _field(Icons.schedule_rounded, tr('Doğum saati'), _timeText, () async {
            final r = await pickTime(context, initial: time!);
            if (r != null) {
              setState(() {
                time = r;
                unknownTime = false;
              });
            }
          }),
          const SizedBox(height: 6),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: C.accent,
            value: unknownTime,
            onChanged: (v) => setState(() => unknownTime = v ?? false),
            title: Text(tr('Saatimi bilmiyorum (Ay ve Yükselen yaklaşık olur)'),
                style: T.body.copyWith(fontSize: 13, color: C.ink)),
          ),
          const SizedBox(height: 14),
          Pearl(
            pal: Pal.purple,
            radius: 22,
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              Text(s[2], style: const TextStyle(fontSize: 38, color: Colors.white)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l('GÜNEŞ BURCUN', 'YOUR SUN SIGN'),
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontSize: 11,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w800,
                          color: Colors.white.withValues(alpha: .7))),
                  const SizedBox(height: 4),
                  Text(L.en ? s[1] : s[0],
                      style: const TextStyle(
                          fontFamily: 'InterTight', fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                ]),
              ),
            ]),
          ),
        ]);
      case 3:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _title(Icons.place_outlined, tr('Nerede doğdun?'), tr('Yükselen burcun ve evlerin doğum yerine göre hesaplanır.')),
          _field(Icons.location_city_rounded, tr('Doğum yeri'), place.split(', ').first, () async {
            final r = await pickPlace(context, current: place);
            if (r != null) setState(() => place = r);
          }),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 18),
            child: Text(place, style: T.body.copyWith(fontSize: 12.5)),
          ),
          _hint(l('Listede ${places.length} şehir var: Türkiye’nin 81 ili ve yurt dışında Türklerin yoğun yaşadığı şehirler. Köyün ya da ilçen yoksa en yakın il merkezini seç.', 'The list has ${places.length} cities: all 81 Turkish provinces and major cities abroad. If your town is missing, pick the nearest large city.')),
        ]);
      default:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _title(Icons.verified_user_outlined, tr('Verilerin güvende'),
              l('Doğum bilgilerin yalnızca haritanı hesaplamak ve uygulamanın özellikleri için kullanılır.', 'Your birth details are only used to calculate your chart and power the app’s features.')),
          _feature(Icons.phone_iphone_rounded, l('Cihazında hesaplanır', 'Calculated on your device'),
              l('Haritan telefonunda hesaplanır.', 'Your chart is computed on your phone.')),
          _feature(Icons.lock_outline_rounded, l('Şifreli ve AB’de saklanır', 'Encrypted, stored in the EU'),
              l('İsmin ve doğum bilgilerin; kullanıcı adı ve sohbet gibi özellikler için şifreli bağlantıyla AB’deki sunucularımızda saklanır.', 'Your name and birth details are stored on our EU servers over an encrypted connection for features like username and chat.')),
          _feature(Icons.delete_outline_rounded, l('Kontrol sende', 'You are in control'),
              l('Ayarlar’dan istediğin an hesabını ve tüm verilerini silebilirsin.', 'Delete your account and all your data any time in Settings.')),
          const SizedBox(height: 8),
          Material(
            color: consent ? C.accent.withValues(alpha: .08) : C.surface,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => setState(() => consent = !consent),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.fromLTRB(6, 8, 14, 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: consent ? C.accent : C.line, width: consent ? 1.5 : 1),
                ),
                child: Row(children: [
                  Checkbox(
                    value: consent,
                    activeColor: C.accent,
                    onChanged: (v) => setState(() => consent = v ?? false),
                  ),
                  Expanded(
                    child: Text(
                        tr('Aydınlatma Metni’ni okudum; doğum bilgilerimin harita hesaplamak için işlenmesini kabul ediyorum.'),
                        style: T.body.copyWith(fontSize: 13, color: C.ink, height: 1.4)),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: () => openLegal(context),
            icon: Icon(Icons.description_outlined, size: 18, color: C.accent),
            label: Text(tr('Aydınlatma Metni ve Gizlilik Politikası'),
                style: TextStyle(fontFamily: 'Figtree', color: C.accent, fontWeight: FontWeight.w700)),
          ),
        ]);
    }
  }
}
