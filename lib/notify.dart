part of 'main.dart';

final FlutterLocalNotificationsPlugin notifPlugin =
    FlutterLocalNotificationsPlugin();
bool notifReady = false;

int notifId(String id) =>
    int.tryParse(id.length > 9 ? id.substring(id.length - 9) : id) ?? 1;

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
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await notifPlugin.initialize(settings);
    final android = notifPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    notifReady = true;
  } catch (_) {}
}

tz.TZDateTime nextFire(NoteData n) {
  final now = tz.TZDateTime.now(tz.local);
  final w = n.when;
  var t = tz.TZDateTime.from(w, tz.local);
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

Future<void> scheduleNote(NoteData n) async {
  if (!notifReady) return;
  try {
    await notifPlugin.cancel(notifId(n.id));
    if (n.done) return;
    final when = nextFire(n);
    if (!when.isAfter(tz.TZDateTime.now(tz.local))) return;
    DateTimeComponents? match;
    if (n.repeat == 'daily') {
      match = DateTimeComponents.time;
    } else if (n.repeat == 'weekly') {
      match = DateTimeComponents.dayOfWeekAndTime;
    } else if (n.repeat == 'monthly') {
      match = DateTimeComponents.dayOfMonthAndTime;
    }
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'bourd_tasks',
        'تذكيرات المهام',
        channelDescription: 'تذكير بالمهام في وقتها',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    await notifPlugin.zonedSchedule(
      notifId(n.id),
      'قضية تحتاج تحرّكًا',
      n.title,
      when,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: match,
    );
  } catch (_) {}
}

Future<void> cancelNote(NoteData n) async {
  if (!notifReady) return;
  try {
    await notifPlugin.cancel(notifId(n.id));
  } catch (_) {}
}