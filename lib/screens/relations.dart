import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n.dart';

import '../data/sample.dart';
import '../theme.dart';
import '../widgets/sky_seal.dart';
import '../widgets/common.dart';
import '../widgets/sprites.dart';
import 'package:share_plus/share_plus.dart';
import '../astro/interpret.dart' show synastry;
import 'friends.dart';
import 'settings.dart' show createUsername;

class RelationsScreen extends StatefulWidget {
  final ScrollController controller;
  const RelationsScreen({super.key, required this.controller});
  @override
  State<RelationsScreen> createState() => _RelationsScreenState();
}

class _RelationsScreenState extends State<RelationsScreen> {
  int seg = 0;
  void _addFriend() => addFriendFlow(context, partner: seg == 1);

  void _openFriend(Friend f) => Navigator.of(context)
      .push(skyRoute((_) => FriendReport(friend: f)));

  Future<void> _sendGift() async {
    final code = await app.createGiftCodeAsync();
    if (!mounted) return;
    if (code == null) {
      showInfo(context, tr('Hediye hakkın kalmadı'), tr('En fazla 3 arkadaşına hediye gönderebilirsin.'));
      return;
    }
    try {
      await SharePlus.instance.share(ShareParams(
          text: l('Sana 3 günlük EmuAstro Premium hediye ediyorum! Uygulamada İlişkiler > “Hediye kodun mu var? Gir” bölümüne şu kodu yaz: $code', 'I’m gifting you 3 days of EmuAstro Premium! In the app go to Relationships > “Have a gift code? Enter it” and type: $code')));
    } catch (_) {
      if (mounted) showInfo(context, tr('Hediye kodun'), l('$code\nKodu arkadaşınla paylaş; 3 gün Premium açılır.', '$code\nShare the code with your friend; it unlocks 3 days of Premium.'));
    }
  }

  Future<void> _redeem() async {
    final c = TextEditingController();
    final code = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
              backgroundColor: C.page,
              title: Text(tr('Hediye kodu'), style: T.monoTitleBold),
              content: TextField(
                  controller: c,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(hintText: 'EMU-XXXXXX-X')),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Vazgeç'))),
                TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(tr('Kullan'))),
              ],
            ));
    if (code == null || !mounted) return;
    final err = await app.redeemCodeAsync(code);
    if (!mounted) return;
    showInfo(context, err == null ? tr('Premium açıldı') : tr('Kod kullanılamadı'),
        err ?? tr('3 gün boyunca tüm Premium özellikler açık. İyi keşifler!'));
  }

  Future<void> _addPhone() async {
    final c = TextEditingController(text: app.phone ?? '');
    final v = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
              backgroundColor: C.page,
              title: Text(tr('Numaranı ekle'), style: T.monoTitleBold),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: c,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(hintText: '+90 5xx xxx xx xx')),
                const SizedBox(height: 10),
                Text(tr('Numaran yalnızca bu cihazda saklanır.'), style: T.body.copyWith(fontSize: 11.5)),
              ]),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Vazgeç'))),
                TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(tr('Kaydet'))),
              ],
            ));
    if (v == null) return;
    if (!RegExp(r'^\+?[0-9 ]{10,16}$').hasMatch(v)) {
      if (mounted) showInfo(context, tr('Numara geçersiz'), tr('Lütfen ülke koduyla birlikte gir.'));
      return;
    }
    app.setPhone(v);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return ListenableBuilder(listenable: app, builder: (context, _) => Stack(children: [
      ListView(
        controller: widget.controller,
        padding: EdgeInsets.only(top: top + 91, bottom: 150),
        children: seg == 0 ? _friends(context) : _soulmate(context),
      ),
      // kaydırırken üstte kalan segment kontrolü
      Positioned(
        top: top + 13,
        left: 0,
        right: 0,
        child: Center(child: _Segment(seg, (i) => setState(() => seg = i))),
      ),
    ]));
  }

  Widget _p(Widget w) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: kSide), child: w);

  List<Widget> _header(String label) => [
        _p(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: T.sectionLabel),
              const SizedBox(height: 9),
              Text(tr('İlişkiler'), style: T.display),
              const SizedBox(height: 3),
              GestureDetector(
                onTap: () => createUsername(context),
                child: Row(children: [
                  const Sprite('at', size: 17, cells: 14),
                  const SizedBox(width: 7),
                  Text(app.username == null ? tr('Kullanıcı adı oluştur') : '@${app.username}',
                      style: T.heading.copyWith(
                          color: C.accent, fontWeight: FontWeight.w700, fontSize: 13.4)),
                ]),
              ),
            ]),
          ),
          GestureDetector(
            onTap: _addFriend,
            child: Container(
              width: 67,
              height: 57,
              margin: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                color: C.surface,
                borderRadius: BorderRadius.circular(34),
                border: Border.all(color: C.line, width: .8),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: .04),
                      blurRadius: 8,
                      offset: const Offset(0, 3))
                ],
              ),
              child: const Center(child: DotPlus(size: 17)),
            ),
          ),
        ])),
      ];

  List<Widget> _friends(BuildContext context) => [
        ..._header(tr('ARKADAŞLAR · İLİŞKİLER')),
        const SizedBox(height: 19),
        _p(Text(tr('Rehberindekiler'), style: T.heading)),
        const SizedBox(height: 10),
        _p(Container(
          padding: const EdgeInsets.fromLTRB(17, 22, 17, 18),
          decoration: BoxDecoration(
              color: C.panel, borderRadius: BorderRadius.circular(23)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const SizedBox(width: 6),
              const Sprite('book', size: 34, cells: 22),
              const SizedBox(width: 16),
              Expanded(
                child: Text(tr('Rehberinden arkadaş ekle'),
                    style: T.heading.copyWith(fontSize: 14.2)),
              ),
            ]),
            const SizedBox(height: 16),
            Text(
                tr('Rehberin yalnızca bu cihazda okunur; seçtiğin kişiyi doğum bilgisiyle eklersin. Hiçbir numara sunucuya gönderilmez, rehberin kaydedilmez.'),
                style: T.body.copyWith(fontSize: 12.8, height: 1.3)),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () => pickFromContacts(context),
              child: Container(
                width: 134,
                height: 41,
                decoration: BoxDecoration(
                    color: const Color(0xFF7146F4),
                    borderRadius: BorderRadius.circular(21)),
                child: Center(
                  child: Text(tr('Rehberi aç'),
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: Colors.white)),
                ),
              ),
            ),
          ]),
        )),
        const SizedBox(height: 13),
        _p(GestureDetector(
          onTap: _addPhone,
          child: Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
                color: C.panel, borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              const Sprite('phone', size: 28, cells: 20),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(app.phone == null ? tr('Numaranı ekle') : app.phone!,
                          style: T.heading.copyWith(fontSize: 13.6, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(app.phone == null ? tr('Hediye ve davetlerde seni tanısınlar.') : tr('Numaran cihazında kayıtlı · değiştirmek için dokun'),
                          style: T.body.copyWith(fontSize: 9.2, height: 1.2)),
                    ]),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 16, color: Color(0xFF8E7AE8)),
            ]),
          ),
        )),
        const SizedBox(height: 25),
        _p(Text(tr('Çevren'), style: T.heading)),
        const SizedBox(height: 10),
        _p(SizedBox(
          height: 82,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            GestureDetector(
              onTap: _addFriend,
              child: Column(children: [
                DottedCircle(size: 64, child: DotPlus(size: 18)),
                SizedBox(height: 4),
                Text(tr('Ekle'),
                    style: TextStyle(
                        fontFamily: 'Figtree',
                        fontWeight: FontWeight.w700,
                        fontSize: 9.6,
                        color: C.ink)),
              ]),
            ),
            for (final f in app.friends.where((f) => !f.partner))
              GestureDetector(
               onTap: () => _openFriend(f),
               child: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Column(children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                            colors: [Color(0xFF8E6BC9), Color(0xFF4C3585)])),
                    child: Center(
                        child: Text(f.data.name.characters.first.toUpperCase(),
                            style: T.monoTitleBold
                                .copyWith(color: Colors.white))),
                  ),
                  const SizedBox(height: 4),
                  Text(f.data.name,
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w700,
                          fontSize: 9.6,
                          color: C.ink)),
                ]),
              ),
              ),
          ]),
        )),
        const SizedBox(height: 14),
        _p(Row(children: [
          const SizedBox(width: 4),
          const Sprite('people', size: 30, cells: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
                tr('Arkadaşını ekle, haritalarınız yan yana gelsin; uyumunuzu ve ortak noktalarınızı gör.'),
                style: T.body.copyWith(fontSize: 12.8, height: 1.27)),
          ),
        ])),
        const SizedBox(height: 74),
        const Center(child: _Doodles(width: 262)),
        const SizedBox(height: 30),
        Center(
            child: Text(tr('Bir arkadaşına Premium hediye et'),
                style: T.heading.copyWith(fontSize: 16.2, fontWeight: FontWeight.w800))),
        const SizedBox(height: 7),
        _p(Text(
            tr('Arkadaşın 3 gün boyunca EmuAstro Premium\'u ücretsiz denesin.\nEn fazla 3 arkadaşına hediye gönderebilirsin.'),
            textAlign: TextAlign.center,
            style: T.body.copyWith(fontSize: 12.4, height: 1.3))),
        const SizedBox(height: 14),
        Center(
          child: GestureDetector(
            onTap: _sendGift,
            child: Container(
              width: 151,
              height: 50,
              decoration: BoxDecoration(
                  color: C.button, borderRadius: BorderRadius.circular(25)),
              child: Center(
                  child: Text(tr('Hediyeyi paylaş'),
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w800,
                          fontSize: 13.8,
                          color: Colors.white))),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
            child: Text(l('${app.giftsLeft} hediye hakkın kaldı', '${app.giftsLeft} gifts left'),
                style: T.body.copyWith(
                    fontSize: 9.2, fontWeight: FontWeight.w600, color: C.grey))),
        const SizedBox(height: 15),
        Center(
          child: GestureDetector(
            onTap: _redeem,
            child: Text(tr('Hediye kodun mu var? Gir'),
                style: T.body.copyWith(
                    fontSize: 10.4,
                    fontWeight: FontWeight.w700,
                    color: C.accent)),
          ),
        ),
      ];

  List<Widget> _soulmate(BuildContext context) => [
        ..._header(tr('RUH EŞİ · İLİŞKİLER')),
        const SizedBox(height: 24),
        for (final f in app.friends.where((f) => f.partner))
          _p(GestureDetector(
            onTap: () => _openFriend(f),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                const Sprite('venus', size: 26, cells: 16),
                const SizedBox(width: 14),
                Expanded(child: Text(f.data.name, style: T.heading)),
                Text('%${synastry(app.chart, Chart.of(f.data)).$1}', style: T.monoTitleBold.copyWith(fontSize: 16)),
                const Icon(Icons.chevron_right_rounded),
              ]),
            ),
          )),
        const SizedBox(height: 16),
        const Center(child: _Doodles(width: 220)),
        const SizedBox(height: 26),
        _p(Text(tr('Ruh eşi raporu'),
            textAlign: TextAlign.center,
            style: T.monoTitleBold)),
        const SizedBox(height: 10),
        _p(Text(
            tr('Partnerinin doğum bilgilerini ekle; Venüs, Mars ve Ay açılarına göre uyum haritanı çıkaralım.'),
            textAlign: TextAlign.center,
            style: T.body.copyWith(fontSize: 12.8))),
        const SizedBox(height: 20),
        Center(
          child: GestureDetector(
            onTap: () => addFriendFlow(context, partner: true),
            child: Container(
              width: 170,
              height: 50,
              decoration: BoxDecoration(
                  color: C.button, borderRadius: BorderRadius.circular(25)),
              child: Center(
                  child: Text(tr('Partner ekle'),
                      style: TextStyle(
                          fontFamily: 'Figtree',
                          fontWeight: FontWeight.w800,
                          fontSize: 13.8,
                          color: Colors.white))),
            ),
          ),
        ),
      ];
}

class _Segment extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _Segment(this.index, this.onTap);
  @override
  Widget build(BuildContext context) {
    final labels = [tr('Arkadaşlar'), tr('Partner')];
    return Container(
      width: 192.5,
      height: 50.5,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [C.navTop, C.navBase]),
        border: Border.all(color: Colors.white.withValues(alpha: .35), width: .8),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF8E6CF5).withValues(alpha: .35),
              blurRadius: 16,
              offset: const Offset(0, 6))
        ],
      ),
      child: Stack(children: [
        AnimatedAlign(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: index == 0 ? Alignment.centerLeft : Alignment.centerRight,
          child: Container(
            width: 102,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: Colors.white.withValues(alpha: .16),
              border: Border.all(color: Colors.white.withValues(alpha: .55)),
            ),
          ),
        ),
        Row(children: [
          for (var i = 0; i < 2; i++)
            Expanded(
              flex: i == 0 ? 102 : 80,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: Center(
                    child: Text(labels[i],
                        style: T.nav.copyWith(
                            fontWeight:
                                i == index ? FontWeight.w700 : FontWeight.w500))),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// Siyah noktalarla çizilmiş gök karakterleri.
class _Doodles extends StatelessWidget {
  final double width;
  const _Doodles({required this.width});
  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size(width, width * 154 / 262), painter: _DoodleP());
}

/// Boş durum çizimi: üç küçük takımyıldız (sen ve arkadaşların) ince
/// çizgilerle birbirine bağlanır; etrafında yörünge yayı.
class _DoodleP extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 262;
    canvas.scale(k);
    final ink = C.ink;
    final line = Paint()
      ..color = ink.withValues(alpha: .35)
      ..strokeWidth = .9;
    final dash = Paint()
      ..color = ink.withValues(alpha: .18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    // yörünge yayı (kesikli)
    final arc = Path()..addOval(Rect.fromCenter(center: const Offset(131, 80), width: 236, height: 120));
    for (final m in arc.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 3.2), dash);
      }
    }
    const groups = [
      [Offset(46, 92), Offset(62, 66), Offset(80, 84), Offset(70, 108)],
      [Offset(116, 54), Offset(131, 34), Offset(148, 52), Offset(140, 76), Offset(122, 74)],
      [Offset(186, 96), Offset(200, 72), Offset(220, 86), Offset(212, 112)],
    ];
    for (final g in groups) {
      for (var i = 0; i < g.length; i++) {
        canvas.drawLine(g[i], g[(i + 1) % g.length], line);
      }
    }
    // gruplar arası bağ
    final bond = Paint()
      ..color = C.accent.withValues(alpha: .55)
      ..strokeWidth = 1.1;
    canvas.drawLine(groups[0][2], groups[1][4], bond);
    canvas.drawLine(groups[1][3], groups[2][1], bond);
    for (final g in groups) {
      for (final p in g) {
        canvas.drawCircle(p, 6, Paint()..color = C.accent.withValues(alpha: .10));
        canvas.drawCircle(p, 2.4, Paint()..color = ink);
      }
    }
    // merkez yıldız
    final c = groups[1][1];
    final star = Path();
    for (var i = 0; i < 8; i++) {
      final r = i.isEven ? 7.0 : 2.2;
      final a = i * math.pi / 4 - math.pi / 2;
      final pt = c + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
    }
    star.close();
    canvas.drawPath(star, Paint()..color = C.accent);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}
