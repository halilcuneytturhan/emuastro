import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';

// ====================================================================
// EMU ortak tekerlekli seçiciler (EmuFit `EmufitWheelTimePicker` ile aynı
// dil): koyu buzlu cam panel, solda kapat (✕), sağda onay (✓), ortada
// başlık; iOS Alarm'daki gibi dikey tekerlekler, seçili satırın arkasında
// yatay bant. Vurgu rengi EmuAstro moru.
// ====================================================================

const _accent = Color(0xFF9C7BFF);
const _text = Color(0xFFF2F4F4);
const _muted = Color(0xFFA9ADAD);
const _extent = 46.0;

Future<T?> _glassSheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: const Color(0x59000000),
    builder: (_) => ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, .45],
              colors: [Color(0xA6161616), Color(0xDB070707)],
            ),
            border: Border(top: BorderSide(color: Color(0x24FFFFFF), width: .8)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 6),
                child: Container(
                  width: 52,
                  height: 3.5,
                  decoration: BoxDecoration(
                      color: const Color(0xE6FFFFFF), borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Flexible(child: child),
            ]),
          ),
        ),
      ),
    ),
  );
}

/// EmuFit'teki yuvarlak gezinme düğmesi (✕ / ✓).
class _NavButton extends StatelessWidget {
  final bool confirm;
  final VoidCallback onTap;
  const _NavButton({required this.confirm, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: confirm ? tr('Kaydet') : tr('Vazgeç'),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xE6D9D9DC),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: .38)),
                ),
                child: Icon(confirm ? Icons.check_rounded : Icons.close_rounded,
                    color: const Color(0xFF1C1C1E), size: 22),
              ),
            ),
          ),
        ),
      );
}

Widget _header(BuildContext context, String title, VoidCallback onConfirm) => Row(children: [
      _NavButton(confirm: false, onTap: () => Navigator.of(context).pop()),
      Expanded(
        child: Text(title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontFamily: 'Figtree', color: _text, fontSize: 17, fontWeight: FontWeight.w700)),
      ),
      _NavButton(confirm: true, onTap: onConfirm),
    ]);

/// Tek tekerlek. [labels] doluysa metin, değilse iki haneli sayı gösterir.
/// [loop] ise sonsuz döner (saat/dakika).
class _Wheel extends StatefulWidget {
  final int count, value;
  final double width;
  final bool loop;
  final String Function(int i) label;
  final ValueChanged<int> onChanged;
  const _Wheel(
      {super.key,
      required this.count,
      required this.value,
      required this.width,
      required this.label,
      required this.onChanged,
      this.loop = false});
  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> {
  // Sonsuz tekerlekte ortadan başlanır ki iki yöne de dönebilsin.
  late final int _base = widget.loop ? widget.count * 500 : 0;
  late final FixedExtentScrollController _c =
      FixedExtentScrollController(initialItem: _base + widget.value);
  late int _index = _base + widget.value;

  @override
  void didUpdateWidget(_Wheel old) {
    super.didUpdateWidget(old);
    // gün sayısı değişince (ör. 31 → 28) taşan seçimi geri çek
    if (!widget.loop && widget.value != _index && widget.value < widget.count && _c.hasClients) {
      _c.jumpToItem(widget.value);
      _index = widget.value;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      child: ListWheelScrollView.useDelegate(
        controller: _c,
        itemExtent: _extent,
        physics: const FixedExtentScrollPhysics(),
        diameterRatio: 2.2,
        perspective: .002,
        onSelectedItemChanged: (i) {
          HapticFeedback.selectionClick();
          setState(() => _index = i);
          widget.onChanged(widget.loop ? i % widget.count : i);
        },
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: widget.loop ? widget.count * 1000 : widget.count,
          builder: (context, i) {
            final distance = (i - _index).abs();
            final selected = distance == 0;
            return Center(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 120),
                style: TextStyle(
                  fontFamily: 'Figtree',
                  color: selected
                      ? _text
                      : _muted.withValues(alpha: switch (distance) { 1 => .75, 2 => .4, _ => .2 }),
                  fontSize: selected ? 26 : 21,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                child: Text(widget.label(widget.loop ? i % widget.count : i), maxLines: 1),
              ),
            );
          },
        ),
      ),
    );
  }
}

Widget _wheels(BuildContext context, List<Widget> wheels) {
  return MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.5,
    child: SizedBox(
      height: _extent * 5,
      child: Stack(alignment: Alignment.center, children: [
        Container(
          height: _extent,
          margin: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
              color: _accent.withValues(alpha: .14), borderRadius: BorderRadius.circular(14)),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: wheels),
        ),
      ]),
    ),
  );
}

String _two(int v) => '$v'.padLeft(2, '0');

/// Saat seçici (EmuFit ile aynı): saat 00–23 | dakika 00–59.
Future<TimeOfDay?> pickTime(BuildContext context,
    {required TimeOfDay initial, String? title}) {
  var h = initial.hour, m = initial.minute;
  return _glassSheet<TimeOfDay>(
    context,
    Builder(
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _header(ctx, title ?? tr('Doğum saati'),
                () => Navigator.of(ctx).pop(TimeOfDay(hour: h, minute: m))),
            const SizedBox(height: 8),
            _wheels(ctx, [
              _Wheel(count: 24, value: h, width: 96, loop: true, label: _two, onChanged: (v) => h = v),
              const SizedBox(width: 20),
              _Wheel(count: 60, value: m, width: 96, loop: true, label: _two, onChanged: (v) => m = v),
            ]),
            if (title == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Text(
                  l('Doğum saatini bilmiyorsan 12:00 bırak; Ay ve Yükselen yaklaşık olur.', 'If you don\'t know your birth time, leave 12:00; Moon and Rising will be approximate.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Figtree', color: _muted, fontSize: 12)),
            ),
          ]),
        ),
      ),
    ),
  );
}

/// Tarih seçici: aynı tekerlek dilinde gün | ay | yıl.
Future<DateTime?> pickDate(BuildContext context,
    {required DateTime initial, DateTime? first, DateTime? last, String? title}) {
  final lo = first ?? DateTime(1900);
  final hi = last ?? DateTime.now();
  var d = initial.isBefore(lo) ? lo : (initial.isAfter(hi) ? hi : initial);
  return _glassSheet<DateTime>(
    context,
    StatefulBuilder(
      builder: (ctx, setS) {
        final years = hi.year - lo.year + 1;
        final days = DateTime(d.year, d.month + 1, 0).day;
        DateTime clampD(int y, int mo, int day) {
          final max = DateTime(y, mo + 1, 0).day;
          var r = DateTime(y, mo, math.min(day, max));
          if (r.isBefore(lo)) r = lo;
          if (r.isAfter(hi)) r = hi;
          return r;
        }

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _header(ctx, title ?? tr('Doğum tarihi'),
                  () => Navigator.of(ctx).pop(DateTime(d.year, d.month, d.day))),
              const SizedBox(height: 4),
              Text(dayName(d.weekday),
                  style: const TextStyle(fontFamily: 'Figtree', color: _muted, fontSize: 13)),
              const SizedBox(height: 4),
              _wheels(ctx, [
                _Wheel(
                    key: ValueKey('d$days'),
                    count: days,
                    value: d.day - 1,
                    width: 64,
                    label: (i) => _two(i + 1),
                    onChanged: (v) => setS(() => d = clampD(d.year, d.month, v + 1))),
                const SizedBox(width: 6),
                _Wheel(
                    count: 12,
                    value: d.month - 1,
                    width: 136,
                    label: (i) => monthName(i + 1),
                    onChanged: (v) => setS(() => d = clampD(d.year, v + 1, d.day))),
                const SizedBox(width: 6),
                _Wheel(
                    count: years,
                    value: d.year - lo.year,
                    width: 88,
                    label: (i) => '${lo.year + i}',
                    onChanged: (v) => setS(() => d = clampD(lo.year + v, d.month, d.day))),
              ]),
            ]),
          ),
        );
      },
    ),
  );
}
