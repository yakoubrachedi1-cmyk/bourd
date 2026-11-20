import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

part 'boardview.dart';
part 'home.dart';
part 'notify.dart';
part 'widgets.dart';

const kWood = Color(0xFF5C3A1E);
const kRed = Color(0xFFB3261E);
const kInk = Color(0xFF2A2118);
const kPaper = Color(0xFFFBF6E4);
const kDays = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

String ar(String s) => s.replaceAllMapped(
    RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

String fmtTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return ar('$h:$m ${d.hour < 12 ? 'ص' : 'م'}');
}

String repeatName(String r) {
  switch (r) {
    case 'daily':
      return 'كل يوم';
    case 'weekly':
      return 'كل أسبوع';
    case 'monthly':
      return 'كل شهر';
    default:
      return 'مرة واحدة';
  }
}

Color paperFor(String r) {
  switch (r) {
    case 'daily':
      return const Color(0xFFF2D45C);
    case 'weekly':
      return const Color(0xFFCFE1EC);
    case 'monthly':
      return const Color(0xFFB9D8AE);
    default:
      return const Color(0xFFF4EBD0);
  }
}

class NoteData {
  String id;
  String title;
  DateTime when;
  String repeat;
  double x;
  double y;
  bool done;
  NoteData({
    required this.id,
    required this.title,
    required this.when,
    required this.repeat,
    required this.x,
    required this.y,
    this.done = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'when': when.toIso8601String(),
        'repeat': repeat,
        'x': x,
        'y': y,
        'done': done,
      };

  factory NoteData.fromJson(Map<String, dynamic> j) => NoteData(
        id: j['id'] as String,
        title: j['title'] as String,
        when: DateTime.parse(j['when'] as String),
        repeat: j['repeat'] as String,
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        done: (j['done'] as bool?) ?? false,
      );
}

class BoardData {
  String id;
  String name;
  List<NoteData> notes;
  List<List<String>> links;
  BoardData({
    required this.id,
    required this.name,
    List<NoteData>? notes,
    List<List<String>>? links,
  })  : notes = notes ?? [],
        links = links ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'notes': notes.map((n) => n.toJson()).toList(),
        'links': links,
      };

  factory BoardData.fromJson(Map<String, dynamic> j) => BoardData(
        id: j['id'] as String,
        name: j['name'] as String,
        notes: (j['notes'] as List)
            .map((e) => NoteData.fromJson(e as Map<String, dynamic>))
            .toList(),
        links: (j['links'] as List)
            .map((e) => (e as List).map((x) => x as String).toList())
            .toList(),
      );
}

String whenLabel(NoteData n) {
  final t = fmtTime(n.when);
  switch (n.repeat) {
    case 'daily':
      return 'كل يوم · $t';
    case 'weekly':
      return 'كل ${kDays[n.when.weekday - 1].substring(2)} · $t';
    case 'monthly':
      return ar('كل شهر · يوم ${n.when.day} · ') + t;
    default:
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final day = DateTime(n.when.year, n.when.month, n.when.day);
      final diff = day.difference(today).inDays;
      final d = diff == 0
          ? 'اليوم'
          : diff == 1
              ? 'غدًا'
              : ar('${n.when.day}/${n.when.month}');
      return '$d · $t';
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const BoardApp());
}

class BoardApp extends StatelessWidget {
  const BoardApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kRed),
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const HomeScreen(),
    );
  }
}