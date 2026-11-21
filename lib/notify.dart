part of 'main.dart';

final FlutterLocalNotificationsPlugin notifPlugin =
    FlutterLocalNotificationsPlugin();
bool notifReady = false;

const NotificationDetails kNotifDetails = NotificationDetails(
  android: AndroidNotificationDetails(
    'bourd_tasks',
    'تذكيرات المهام',
    channelDescription: 'تذكير بالمهام في وقتها',
    importance: Importance.max,
    priority: Priority.high,
    icon: 'ic_notif',
    color: Color(0xFF8B5A2B),
  ),
);

int noteBase(String id) {
  final s = id.length > 6 ? id.substring(id.length - 6) : id;
  return int.tryParse(s) ?? 1;
}

Future<void> initNotifications() async {
  if (notifReady) return;
  try {
    tzdata.initializeTimeZones();
    try {
      final dynamic info = await FlutterTimezone.getLocalTimezone();
      final String name = info is String ? info : info.identifier as String;
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {}
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_notif'),
    );
    await notifPlugin.initialize(settings);
    final android = notifPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    notifReady = true;
  } catch (_) {}
}

tz.TZDateTime tzOf(DateTime d) => tz.TZDateTime.from(d, tz.local);

tz.TZDateTime nextFire(NoteData n) {
  final now = tz.TZDateTime.now(tz.local);
  final w = n.when;
  var t = tzOf(w);
  if (n.repeat == 'once' || t.isAfter(now)) return t;
  if (n.repeat == 'daily') {
    t = tz.TZDateTime(tz.local, now.year, now.month, now.day, w.hour, w.minute);
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
  } else if (n.repeat == 'weekly') {
    t = tz.TZDateTime(tz.local, now.year, now.month, now.day, w.hour, w.minute);
    while (t.weekday != w.weekday || !t.isAfter(now)) {
      t = t.add(const Duration(days: 1));
    }
  } else {
    t = tz.TZDateTime(tz.local, now.year, now.month, w.day, w.hour, w.minute);
    if (!t.isAfter(now)) {
      t = tz.TZDateTime(
          tz.local, now.year, now.month + 1, w.day, w.hour, w.minute);
    }
  }
  return t;
}

tz.TZDateTime nextWeekday(DateTime w, int weekday) {
  final now = tz.TZDateTime.now(tz.local);
  var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, w.hour, w.minute);
  while (t.weekday != weekday || !t.isAfter(now)) {
    t = t.add(const Duration(days: 1));
  }
  return t;
}

Future<void> scheduleNote(NoteData n) async {
  if (!notifReady) return;
  try {
    await cancelNote(n);
    if (n.done || !n.hasTime) return;
    final base = noteBase(n.id) * 1000;
    final now = tz.TZDateTime.now(tz.local);
    const head = 'قضية تحتاج تحرّكًا';

    Future<void> schedNag(int slot, tz.TZDateTime t) async {
      if (n.nag <= 0) return;
      for (var k = 1; k <= 12; k++) {
        await notifPlugin.zonedSchedule(
          base + slot + k,
          head,
          n.title,
          t.add(Duration(minutes: n.nag * k)),
          kNotifDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      }
    }

    final main = <MapEntry<int, tz.TZDateTime>>[];
    DateTimeComponents? match;
    if (n.repeat == 'days') {
      for (final d in n.days) {
        main.add(MapEntry(d, nextWeekday(n.when, d)));
      }
      match = DateTimeComponents.dayOfWeekAndTime;
    } else {
      main.add(MapEntry(0, nextFire(n)));
      if (n.repeat == 'daily') {
        match = DateTimeComponents.time;
      } else if (n.repeat == 'weekly') {
        match = DateTimeComponents.dayOfWeekAndTime;
      } else if (n.repeat == 'monthly') {
        match = DateTimeComponents.dayOfMonthAndTime;
      }
    }

    tz.TZDateTime? first;
    for (final e in main) {
      if (!e.value.isAfter(now)) continue;
      await notifPlugin.zonedSchedule(
        base + e.key,
        head,
        n.title,
        e.value,
        kNotifDetails,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        matchDateTimeComponents: match,
      );
      if (first == null || e.value.isBefore(first)) first = e.value;
    }
    if (first != null) await schedNag(20, first);

    for (var i = 0; i < n.extra.length && i < 10; i++) {
      final t = tzOf(n.extra[i]);
      if (!t.isAfter(now)) continue;
      await notifPlugin.zonedSchedule(
        base + 100 + i * 20,
        head,
        n.title,
        t,
        kNotifDetails,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
      );
      await schedNag(100 + i * 20, t);
    }
  } catch (_) {}
}

Future<void> cancelNote(NoteData n) async {
  if (!notifReady) return;
  try {
    final base = noteBase(n.id);
    final pending = await notifPlugin.pendingNotificationRequests();
    for (final r in pending) {
      if (r.id ~/ 1000 == base) await notifPlugin.cancel(r.id);
    }
  } catch (_) {}
}