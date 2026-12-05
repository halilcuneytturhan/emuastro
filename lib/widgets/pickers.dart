import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n.dart';
import '../theme.dart';
import 'dots.dart';

Widget _sheetHeader(BuildContext context, String title, VoidCallback onSave) =>
    Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Row(children: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Vazgeç'),
              style: TextStyle(
                  fontFamily: 'Figtree', fontSize: 16, color: C.accent)),
        ),
        Expanded(
            child: Text(title,
                textAlign: TextAlign.center,
                style: T.heading.copyWith(fontSize: 16))),
        TextButton(
          onPressed: onSave,
          child: Text(tr('Kaydet'),
              style: TextStyle(
                  fontFamily: 'Figtree',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: C.accent)),
        ),
      ]),
    );

Future<T?> _sheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: C.page,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => child,
    );

/// iOS Alarm uygulamasındaki gibi: büyük rakamlı, sonsuz dönen saat ve
/// dakika tekerlekleri, ortada yuvarlak seçim bandı.
Future<TimeOfDay?> pickTime(BuildContext context,
    {required TimeOfDay initial, String? title}) {
  var h = initial.hour, m = initial.minute;
  return _sheet<TimeOfDay>(
    context,
    StatefulBuilder(
      builder: (ctx, setS) {
        Widget wheel(int count, int value, ValueChanged<int> onChanged) =>
            SizedBox(
              width: 96,
              child: CupertinoPicker(
                looping: true,
                itemExtent: 52,
                magnification: 1.12,
                squeeze: 1.05,
                useMagnifier: true,
                diameterRatio: 1.3,
                selectionOverlay: const SizedBox.shrink(),
                scrollController:
                    FixedExtentScrollController(initialItem: value),
                onSelectedItemChanged: (i) {
                  HapticFeedback.selectionClick();
                  onChanged(i % count);
                },
                children: [
                  for (var i = 0; i < count; i++)
                    Center(
                      child: Text(i.toString().padLeft(2, '0'),
                          style: TextStyle(
                              fontFamily: 'InterTight',
                              fontWeight: FontWeight.w300,
                              fontSize: 38,
                              fontFeatures: const [FontFeature.tabularFigures()],
                              color: C.ink)),
                    ),
                ],
              ),
            );
        return Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 10),
          Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: C.greyLight, borderRadius: BorderRadius.circular(2))),
          _sheetHeader(ctx, title ?? tr('Doğum saati'),
              () => Navigator.pop(ctx, TimeOfDay(hour: h, minute: m))),
          const SizedBox(height: 8),
          SizedBox(
            height: 260,
            child: Stack(alignment: Alignment.center, children: [
              // seçim bandı
              Container(
                height: 56,
                margin: const EdgeInsets.symmetric(horizontal: 40),
                decoration: BoxDecoration(
                    color: C.panel, borderRadius: BorderRadius.circular(16)),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                wheel(24, h, (v) => h = v),
                Text(':',
                    style: TextStyle(
                        fontFamily: 'InterTight',
                        fontWeight: FontWeight.w300,
                        fontSize: 38,
                        color: C.ink)),
                wheel(60, m, (v) => m = v),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            child: Text(
                tr('Doğum saatini bilmiyorsan 12:00 bırak; Ay ve Yükselen yaklaşık olur.'),
                textAlign: TextAlign.center,
                style: T.body.copyWith(fontSize: 12)),
          ),
        ]);
      },
    ),
  );
}

/// Premium takvim: noktalı büyük tarih, ay/yıl gezintisi, yıl ızgarası,
/// Türkçe/İngilizce gün ve ay adları.
Future<DateTime?> pickDate(BuildContext context,
    {required DateTime initial,
    DateTime? first,
    DateTime? last,
    String? title}) {
  return _sheet<DateTime>(
      context,
      _Calendar(
          initial: initial,
          first: first ?? DateTime(1900),
          last: last ?? DateTime.now(),
          title: title ?? tr('Doğum tarihi')));
}

class _Calendar extends StatefulWidget {
  final DateTime initial, first, last;
  final String title;
  const _Calendar(
      {required this.initial,
      required this.first,
      required this.last,
      required this.title});
  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  late DateTime sel = widget.initial;
  late DateTime month = DateTime(sel.year, sel.month);
  bool years = false;

  bool _ok(DateTime d) =>
      !d.isBefore(DateTime(widget.first.year, widget.first.month, widget.first.day)) &&
      !d.isAfter(widget.last);

  void _shift(int k) {
    final m = DateTime(month.year, month.month + k);
    if (m.isBefore(DateTime(widget.first.year, widget.first.month)) ||
        m.isAfter(DateTime(widget.last.year, widget.last.month))) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => month = m);
  }

  @override
  Widget build(BuildContext context) {
    final dd = sel.day.toString().padLeft(2, '0');
    final mm = sel.month.toString().padLeft(2, '0');
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const SizedBox(height: 10),
      Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
              color: C.greyLight, borderRadius: BorderRadius.circular(2))),
      _sheetHeader(context, widget.title, () => Navigator.pop(context, sel)),
      // seçili tarih kartı
      Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6C51A8), Color(0xFF3A2770)]),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF6C51A8).withValues(alpha: .35),
                blurRadius: 18,
                offset: const Offset(0, 8))
          ],
        ),
        child: Column(children: [
          FittedBox(
              fit: BoxFit.scaleDown,
              child: DotText('$dd.$mm.${sel.year}', pitch: 5.2, glow: .4)),
          const SizedBox(height: 8),
          Text(dayName(sel.weekday),
              style: const TextStyle(
                  fontFamily: 'Figtree', color: Colors.white70, fontSize: 13)),
        ]),
      ),
      // ay / yıl başlığı
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          TextButton.icon(
            onPressed: () => setState(() => years = !years),
            icon: Icon(years ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                color: C.accent),
            label: Text('${monthName(month.month)} ${month.year}',
                style: T.heading.copyWith(fontSize: 16)),
          ),
          const Spacer(),
          if (!years) ...[
            IconButton(
                onPressed: () => _shift(-1),
                icon: Icon(Icons.chevron_left_rounded, color: C.accent)),
            IconButton(
                onPressed: () => _shift(1),
                icon: Icon(Icons.chevron_right_rounded, color: C.accent)),
          ],
        ]),
      ),
      SizedBox(
        height: 300,
        child: years ? _yearGrid() : _monthGrid(),
      ),
      const SizedBox(height: 18),
    ]);
  }

  Widget _yearGrid() {
    final ys = [for (var y = widget.last.year; y >= widget.first.year; y--) y];
    final ctl = ScrollController(
        initialScrollOffset: ((ys.indexOf(month.year)) ~/ 4) * 52.0 - 104);
    return GridView.builder(
      controller: ctl,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4, mainAxisExtent: 52),
      itemCount: ys.length,
      itemBuilder: (_, i) {
        final y = ys[i];
        final on = y == month.year;
        return GestureDetector(
          onTap: () => setState(() {
            month = DateTime(y, month.month);
            years = false;
          }),
          child: Container(
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: on ? C.accent : C.panel,
                borderRadius: BorderRadius.circular(14)),
            child: Center(
                child: Text('$y',
                    style: T.heading.copyWith(
                        fontSize: 15, color: on ? Colors.white : C.ink))),
          ),
        );
      },
    );
  }

  Widget _monthGrid() {
    final firstDay = DateTime(month.year, month.month, 1);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final lead = firstDay.weekday - 1;
    final today = DateTime.now();
    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() > 80) _shift(v < 0 ? 1 : -1);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(children: [
          Row(children: [
            for (var i = 1; i <= 7; i++)
              Expanded(
                child: Center(
                  child: Text(dayShort(i).substring(0, L.en ? 2 : 3),
                      style: T.body.copyWith(
                          fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ),
          ]),
          const SizedBox(height: 6),
          Expanded(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7, mainAxisExtent: 44),
              itemCount: lead + days,
              itemBuilder: (_, i) {
                if (i < lead) return const SizedBox.shrink();
                final d = DateTime(month.year, month.month, i - lead + 1);
                final ok = _ok(d);
                final on = d.year == sel.year && d.month == sel.month && d.day == sel.day;
                final isToday = d.year == today.year && d.month == today.month && d.day == today.day;
                return GestureDetector(
                  onTap: ok
                      ? () {
                          HapticFeedback.selectionClick();
                          setState(() => sel = d);
                        }
                      : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: on
                          ? const LinearGradient(
                              colors: [Color(0xFF9C7BFF), Color(0xFF5B3BD6)])
                          : null,
                      border: isToday && !on
                          ? Border.all(color: C.accent, width: 1.2)
                          : null,
                    ),
                    child: Center(
                      child: Text('${d.day}',
                          style: T.heading.copyWith(
                              fontSize: 15,
                              fontWeight: on ? FontWeight.w800 : FontWeight.w500,
                              color: on
                                  ? Colors.white
                                  : ok
                                      ? C.ink
                                      : C.greyLight)),
                    ),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
