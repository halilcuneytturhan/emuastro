import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../astro/interpret.dart';
import '../data/sample.dart';
import '../astro/extra.dart';
import '../l10n.dart';

/// Cihazda planlanan bildirimler: önümüzdeki 7 gün için her sabah 09:00
/// kişisel günlük skor + gökyüzü olaylarından bir gün önce 19:00 uyarısı.
class Notifications {
  static final _p = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      await _p.initialize(
          settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ));
      _ready = true;
    } catch (e) {
      debugPrint('NOTIFICATIONS INIT ERROR: $e');
    }
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails('daily', 'Günlük harita',
        channelDescription: 'Günlük skor ve gökyüzü uyarıları',
        importance: Importance.defaultImportance),
    iOS: DarwinNotificationDetails(),
  );

  static Future<void> reschedule() async {
    if (!_ready) return;
    try {
      await _p.cancelAll();
      if (!app.onboarded || !app.notificationsOn) return;
      await _p
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _p
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      final now = tz.TZDateTime.now(tz.local);
      for (var k = 0; k < 7; k++) {
        final day = DateTime.now().add(Duration(days: k));
        final at = tz.TZDateTime(tz.local, day.year, day.month, day.day, 9);
        if (at.isBefore(now)) continue;
        final d = daily(app.chart, day);
        await _p.zonedSchedule(
          id: 100 + k,
          scheduledDate: at,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: 'Bugünün kodu: %${d.scores[0]} ${scoreLabel(d.scores[0])}',
          body: d.todo,
        );
      }
      for (final (i, e) in skyEvents(app.chart, DateTime.now()).indexed) {
        final before = e.date.subtract(const Duration(days: 1));
        final at = tz.TZDateTime(tz.local, before.year, before.month, before.day, 19);
        if (at.isBefore(now)) continue;
        await _p.zonedSchedule(
          id: 200 + i,
          scheduledDate: at,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: '${l('Yarın', 'Tomorrow')}: ${e.title}',
          body: e.body,
        );
      }
      // Pazartesi 09:30 haftalık bülten (önümüzdeki 2 pazartesi)
      var mon = DateTime.now();
      for (var k = 0; k < 2; k++) {
        mon = mon.add(Duration(days: (8 - mon.weekday) % 7 == 0 ? 7 : (8 - mon.weekday) % 7));
        final at = tz.TZDateTime(tz.local, mon.year, mon.month, mon.day, 9, 30);
        if (at.isBefore(now)) continue;
        final w = weekly(app.chart, mon);
        await _p.zonedSchedule(
          id: 300 + k,
          scheduledDate: at,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: l('Haftalık bültenin hazır', 'Your weekly bulletin is ready'),
          body: w.theme,
        );
      }
      // Dolunay/yeniay akşamı 20:00 ritüel hatırlatması
      for (final (i, x) in lunations(app.chart, DateTime.now(), days: 30).indexed) {
        final at = tz.TZDateTime(tz.local, x.date.year, x.date.month, x.date.day, 20);
        if (at.isBefore(now)) continue;
        await _p.zonedSchedule(
          id: 400 + i,
          scheduledDate: at,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: x.full ? l('Bu akşam dolunay', 'Full Moon tonight') : l('Bu akşam yeniay', 'New Moon tonight'),
          body: lunationRitual(x),
        );
      }
      // Retro başlamadan 2 gün önce
      for (final (i, r) in retroPeriods(app.chart, DateTime.now(), days: 60).indexed) {
        final b = r.start.subtract(const Duration(days: 2));
        final at = tz.TZDateTime(tz.local, b.year, b.month, b.day, 10);
        if (at.isBefore(now)) continue;
        await _p.zonedSchedule(
          id: 500 + i,
          scheduledDate: at,
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: l('2 gün sonra ${planetName[r.planet]} retrosu', '${planetName[r.planet]} retrograde in 2 days'),
          body: retroAdvice(r),
        );
      }
    } catch (e) {
      debugPrint('NOTIFICATIONS SCHEDULE ERROR: $e');
    }
  }
}
