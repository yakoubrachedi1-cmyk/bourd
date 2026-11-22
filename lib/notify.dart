part of 'main.dart';

final FlutterLocalNotificationsPlugin notifPlugin =
    FlutterLocalNotificationsPlugin();
bool notifReady = false;
VoidCallback? appReload;

int noteBase(String id) {
  final s = id.length > 6 ? id.substring(id.length - 6) : id;
  return int.tryParse(s) ?? 1;
}

String notifBody(NoteData n) {
  final b = StringBuffer();
  final lab = whenLabel(n);
  if (lab.isNotEmpty) b.writeln(lab);
  if (n.kind == 'check') {
    final left = n.items.where((e) => !e.done).toList();
    for (final it in left.take(6)) {
      b.writeln('• ${it.text}');
    }
    if (left.length > 6) b.writeln(ar('+${left.length - 6}'));
    b.write(ar('أُنجز ${n.items.length - left.length} من ${n.items.length}'));
  } else {
    b.write(repeatName(n.repeat));
  }
  return b.toString().trim();
}

NotificationDetails detailsFor(NoteData n) {
  return NotificationDetails(
    android: AndroidNotificationDetails(
      'bourd_tasks',
      'تذكيرات المهام',
      channelDescription: 'تذكير بالمهام في وقتها',
      importance: Importance.max,
      priority: Priority.high,
      icon: 'ic_notif',
      color: const Color(0xFF8B5A2B),
      largeIcon: const DrawableResourceAndroidBitmap('ic_large'),
      subText: 'بورد',
      styleInformation: BigTextStyleInformation(
        notifBody(n),
        contentTitle: n.title,
        summaryText: 'بورد',
      ),
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction('done', 'تم', cancelNotification: true),
        AndroidNotificationAction('snooze', 'بعد ١٠ دقائق',
            cancelNotification: true),
      ],
    ),
  );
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
    await notifPlugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (r) async {
        await handleNotifResponse(r);
        appReload?.call();
      },
      onDidReceiveBackgroundNotificationResponse: notifTapBackground,
    );
    final android = notifPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    notifReady = true;
  } catch (_) {}
}

@pragma('vm:entry-point')
void notifTapBackground(NotificationResponse r) {
  handleNotifResponse(r);
}

bool isNagSlot(int slot) {
  if (slot >= 21 && slot <= 32) return true;
  if (slot >= 101) {
    final k = (slot - 100) % 20;
    return k >= 1 && k <= 12;
  }
  return false;
}

Future<void> handleNotifResponse(NotificationResponse r) async {
  final id = r.payload;
  final act = r.actionId;
  if (id == null || act == null || act.isEmpty) return;
  try {
    DartPluginRegistrant.ensureInitialized();
  } catch (_) {}
  try {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    final s = p.getString('bourd_v2');
    if (s == null) return;
    final j = jsonDecode(s) as Map<String, dynamic>;
    final boards = (j['boards'] as List)
        .map((e) => BoardData.fromJson(e as Map<String, dynamic>))
        .toList();
    NoteData? found;
    for (final b in boards) {
      for (final n in b.notes) {
        if (n.id == id) found = n;
      }
    }
    if (found == null) return;
    final n = found;
    final base = noteBase(id);
    final pending = await notifPlugin.pendingNotificationRequests();
    final once = n.repeat == 'once';
    for (final q in pending) {
      if (q.id ~/ 1000 != base) continue;
      if ((act == 'done' && once) || isNagSlot(q.id % 1000)) {
        await notifPlugin.cancel(q.id);
      }
    }
    if (act == 'done') {
      if (once) {
        n.done = true;
        for (final it in n.items) {
          it.done = true;
        }
        await p.setString(
          'bourd_v2',
          jsonEncode({
            'boards': boards.map((b) => b.toJson()).toList(),
            'current': j['current'],
          }),
        );
      }
    } else if (act == 'snooze') {
      final at = tz.TZDateTime.now(tz.UTC).add(const Duration(minutes: 10));
      await notifPlugin.zonedSchedule(
        base * 1000 + 990,
        n.title,
        notifBody(n),
        at,
        detailsFor(n),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: id,
      );
    }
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
    final det = detailsFor(n);
    final body = notifBody(n);

    Future<void> schedNag(int slot, tz.TZDateTime t) async {
      if (n.nag <= 0) return;
      for (var k = 1; k <= 12; k++) {
        await notifPlugin.zonedSchedule(
          base + slot + k,
          n.title,
          body,
          t.add(Duration(minutes: n.nag * k)),
          det,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: n.id,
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
        n.title,
        body,
        e.value,
        det,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        matchDateTimeComponents: match,
        payload: n.id,
      );
      if (first == null || e.value.isBefore(first)) first = e.value;
    }
    if (first != null) await schedNag(20, first);

    for (var i = 0; i < n.extra.length && i < 10; i++) {
      final t = tzOf(n.extra[i]);
      if (!t.isAfter(now)) continue;
      await notifPlugin.zonedSchedule(
        base + 100 + i * 20,
        n.title,
        body,
        t,
        det,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        payload: n.id,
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