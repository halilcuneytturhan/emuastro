import 'package:flutter/material.dart';

import '../l10n.dart';

import '../astro/places.dart';
import '../data/sample.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dots.dart';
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

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: C.page,
      body: PaperBackground(
        child: Padding(
          padding: EdgeInsets.fromLTRB(kSide, top + 20, kSide, bottom + 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              for (var i = 0; i < 5; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 4,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                        color: i <= step ? C.accent : C.line,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
            ]),
            const SizedBox(height: 36),
            Expanded(child: SingleChildScrollView(child: _body(context))),
            Row(children: [
              if (step > 0)
                TextButton(
                    onPressed: () => setState(() => step--),
                    child: Text(tr('Geri'),
                        style: TextStyle(fontFamily: 'Figtree', color: C.grey))),
              const Spacer(),
              GestureDetector(
                onTap: _canNext ? _next : null,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _canNext ? 1 : .35,
                  child: Container(
                    height: 54,
                    padding: const EdgeInsets.symmetric(horizontal: 34),
                    decoration: BoxDecoration(
                        color: C.button,
                        borderRadius: BorderRadius.circular(27)),
                    child: Center(
                      child: Text(step == 4 ? tr('Haritamı oluştur') : tr('Devam'),
                          style: const TextStyle(
                              fontFamily: 'Figtree',
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: Colors.white)),
                    ),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _title(String k, String t, String sub) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: T.sectionLabel),
        const SizedBox(height: 8),
        Text(t, style: T.display.copyWith(fontSize: 28)),
        const SizedBox(height: 10),
        Text(sub, style: T.body.copyWith(fontSize: 14)),
        const SizedBox(height: 28),
      ]);

  Widget _field(String label, String value, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
              color: C.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: C.line)),
          child: Row(children: [
            Text(label, style: T.body.copyWith(fontSize: 13)),
            const Spacer(),
            Text(value, style: T.heading.copyWith(fontSize: 15)),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, color: C.greyLight),
          ]),
        ),
      );

  Widget _body(BuildContext context) {
    switch (step) {
      case 0:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 20),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: Image.asset('assets/brand/logo.png', width: 150, height: 150),
            ),
          ),
          const SizedBox(height: 30),
          _title('EMUASTRO', tr('Gökyüzü sana ne söylüyor?'),
              tr('Doğum haritanı hesaplayıp her gün sana özel skorlar, uyarılar ve öneriler hazırlıyoruz.')),
          Pearl(
            pal: Pal.purple,
            radius: 24,
            padding: const EdgeInsets.all(22),
            child: Row(children: [
              DotText('%72', pitch: 4.4),
              const SizedBox(width: 18),
              Expanded(
                child: Text(tr('Günün ritmi, gökyüzündeki hareketlerin doğum haritana etkisinden hesaplanır.'),
                    style: TextStyle(
                        fontFamily: 'Figtree', color: Colors.white, fontSize: 13)),
              ),
            ]),
          ),
        ]);
      case 1:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _title('1 / 4', tr('Sana nasıl hitap edelim?'), tr('Ana sayfada seni bu isimle karşılarız.')),
          TextField(
            controller: name,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            style: T.heading.copyWith(fontSize: 18, color: C.ink),
            cursorColor: C.accent,
            decoration: InputDecoration(
              hintText: tr('İsmin'),
              hintStyle: T.heading.copyWith(fontSize: 18, color: C.grey, fontWeight: FontWeight.w500),
              filled: true,
              fillColor: C.panel,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: C.line)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: C.line)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: C.accent, width: 2)),
            ),
          ),
        ]);
      case 2:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _title('2 / 4', tr('Ne zaman doğdun?'), tr('Güneş ve gezegen burçların doğum tarihinden hesaplanır.')),
          _field(tr('Doğum tarihi'), fmtDate(birth), () async {
            final d = await showDatePicker(
                context: context,
                initialDate: birth,
                firstDate: DateTime(1900),
                lastDate: DateTime.now());
            if (d != null) setState(() => birth = d);
          }),
          const SizedBox(height: 12),
          _field(tr('Doğum saati'), unknownTime ? tr('Bilmiyorum') : '${time!.hour.toString().padLeft(2, '0')}:${time!.minute.toString().padLeft(2, '0')}', () async {
            final r = await showTimePicker(context: context, initialTime: time!, builder: _h24);
            if (r != null) setState(() {
              time = r;
              unknownTime = false;
            });
          }),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: unknownTime,
            onChanged: (v) => setState(() => unknownTime = v ?? false),
            title: Text(tr('Saatimi bilmiyorum (Ay ve Yükselen yaklaşık olur)'),
                style: T.body.copyWith(fontSize: 13, color: C.ink)),
          ),
        ]);
      case 3:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _title('3 / 4', tr('Nerede doğdun?'), tr('Yükselen burcun ve evlerin doğum yerine göre hesaplanır.')),
          _field(tr('Doğum yeri'), place.split(', ').first, () async {
            final r = await pickPlace(context, current: place);
            if (r != null) setState(() => place = r);
          }),
          const SizedBox(height: 12),
          Text(place, style: T.body.copyWith(fontSize: 12.5)),
          const SizedBox(height: 16),
          Text(l('Listede ${places.length} şehir var: Türkiye’nin 81 ili ve yurt dışında Türklerin yoğun yaşadığı şehirler. Köyün ya da ilçen yoksa en yakın il merkezini seç.', 'The list has ${places.length} cities: all 81 Turkish provinces and major cities abroad. If your town is missing, pick the nearest large city.'),
              style: T.body.copyWith(fontSize: 12.5)),
        ]);
      default:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _title('4 / 4', tr('Verilerin güvende'),
              tr('Haritan cihazında hesaplanır. İsmin ve doğum bilgilerin; kullanıcı adı ve sohbet gibi özellikler için şifreli bağlantıyla AB’deki sunucularımızda saklanır. Ayarlar’dan istediğin an hesabını ve tüm verilerini silebilirsin.')),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: consent,
            onChanged: (v) => setState(() => consent = v ?? false),
            title: Text(
                tr('Aydınlatma Metni’ni okudum; doğum bilgilerimin harita hesaplamak için işlenmesini kabul ediyorum.'),
                style: T.body.copyWith(fontSize: 13, color: C.ink)),
          ),
          TextButton(
            onPressed: () => openLegal(context),
            child: Text(tr('Aydınlatma Metni ve Gizlilik Politikası'),
                style: TextStyle(fontFamily: 'Figtree', color: C.accent, fontWeight: FontWeight.w700)),
          ),
        ]);
    }
  }
}

Widget _h24(BuildContext c, Widget? w) =>
    MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: w!);
