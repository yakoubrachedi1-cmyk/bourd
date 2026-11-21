part of 'main.dart';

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
  double scale;
  String shape;
  int? color;
  bool hasTime;
  NoteData({
    required this.id,
    required this.title,
    required this.when,
    required this.repeat,
    required this.x,
    required this.y,
    this.done = false,
    this.scale = 1.0,
    this.shape = 'paper',
    this.color,
    this.hasTime = true,
  });

  Color get paper => color != null ? Color(color!) : paperFor(repeat);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'when': when.toIso8601String(),
        'repeat': repeat,
        'x': x,
        'y': y,
        'done': done,
        'scale': scale,
        'shape': shape,
        'color': color,
        'hasTime': hasTime,
      };

  factory NoteData.fromJson(Map<String, dynamic> j) => NoteData(
        id: j['id'] as String,
        title: j['title'] as String,
        when: DateTime.parse(j['when'] as String),
        repeat: j['repeat'] as String,
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        done: (j['done'] as bool?) ?? false,
        scale: (j['scale'] as num?)?.toDouble() ?? 1.0,
        shape: (j['shape'] as String?) ?? 'paper',
        color: j['color'] as int?,
        hasTime: (j['hasTime'] as bool?) ?? true,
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
  if (!n.hasTime) return '';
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