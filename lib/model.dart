part of 'main.dart';

const kStringColors = [0xFFB3261E, 0xFF1E5F8C, 0xFF2A2118, 0xFFF2D45C, 0xFF2F5D3A];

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
    case 'days':
      return 'أيام محددة';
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
    case 'days':
      return const Color(0xFFD8CCEB);
    default:
      return const Color(0xFFF4EBD0);
  }
}

class CheckItem {
  String text;
  bool done;
  CheckItem(this.text, [this.done = false]);
  Map<String, dynamic> toJson() => {'t': text, 'd': done};
  factory CheckItem.fromJson(Map<String, dynamic> j) =>
      CheckItem(j['t'] as String, (j['d'] as bool?) ?? false);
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
  List<int> days;
  List<DateTime> extra;
  int nag;
  String kind;
  List<CheckItem> items;
  double? pinX;
  double? pinY;
  String? image;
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
    this.days = const <int>[],
    this.extra = const <DateTime>[],
    this.nag = 0,
    this.kind = 'note',
    this.items = const <CheckItem>[],
    this.pinX,
    this.pinY,
    this.image,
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
        'days': days,
        'extra': extra.map((e) => e.toIso8601String()).toList(),
        'nag': nag,
        'kind': kind,
        'items': items.map((e) => e.toJson()).toList(),
        'pinX': pinX,
        'pinY': pinY,
        'image': image,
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
        days: ((j['days'] as List?) ?? const []).map((e) => e as int).toList(),
        extra: ((j['extra'] as List?) ?? const [])
            .map((e) => DateTime.parse(e as String))
            .toList(),
        nag: (j['nag'] as int?) ?? 0,
        kind: (j['kind'] as String?) ?? 'note',
        pinX: (j['pinX'] as num?)?.toDouble(),
        pinY: (j['pinY'] as num?)?.toDouble(),
        image: j['image'] as String?,
        items: ((j['items'] as List?) ?? const [])
            .map((e) => CheckItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Cord {
  String a;
  String b;
  double? ax;
  double? ay;
  double? bx;
  double? by;
  int color;
  Cord(this.a, this.b,
      {this.ax, this.ay, this.bx, this.by, this.color = 0xFFB3261E});

  bool has(String id) => a == id || b == id;

  Map<String, dynamic> toJson() =>
      {'a': a, 'b': b, 'ax': ax, 'ay': ay, 'bx': bx, 'by': by, 'c': color};

  factory Cord.fromJson(dynamic j) {
    if (j is List) return Cord(j[0] as String, j[1] as String);
    final m = j as Map<String, dynamic>;
    return Cord(
      m['a'] as String,
      m['b'] as String,
      ax: (m['ax'] as num?)?.toDouble(),
      ay: (m['ay'] as num?)?.toDouble(),
      bx: (m['bx'] as num?)?.toDouble(),
      by: (m['by'] as num?)?.toDouble(),
      color: (m['c'] as int?) ?? 0xFFB3261E,
    );
  }
}

class Stroke {
  String type;
  int rgb;
  double opacity;
  double width;
  List<Offset> pts;
  Stroke(this.type, this.rgb, this.opacity, this.width, this.pts);

  Color get color => Color(((opacity * 255).round() << 24) | (rgb & 0xFFFFFF));

  Map<String, dynamic> toJson() => {
        't': type,
        'c': rgb,
        'o': opacity,
        'w': width,
        'p': [
          for (final p in pts) ...[p.dx, p.dy]
        ],
      };

  factory Stroke.fromJson(Map<String, dynamic> j) {
    final raw = (j['p'] as List).map((e) => (e as num).toDouble()).toList();
    final pts = <Offset>[];
    for (var i = 0; i + 1 < raw.length; i += 2) {
      pts.add(Offset(raw[i], raw[i + 1]));
    }
    return Stroke(j['t'] as String, j['c'] as int, (j['o'] as num).toDouble(),
        (j['w'] as num).toDouble(), pts);
  }
}

class BoardData {
  String id;
  String name;
  List<NoteData> notes;
  List<Cord> links;
  List<Stroke> strokes;
  BoardData({
    required this.id,
    required this.name,
    List<NoteData>? notes,
    List<Cord>? links,
    List<Stroke>? strokes,
  })  : notes = notes ?? [],
        links = links ?? [],
        strokes = strokes ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'notes': notes.map((n) => n.toJson()).toList(),
        'links': links.map((l) => l.toJson()).toList(),
        'strokes': strokes.map((s) => s.toJson()).toList(),
      };

  factory BoardData.fromJson(Map<String, dynamic> j) => BoardData(
        id: j['id'] as String,
        name: j['name'] as String,
        notes: (j['notes'] as List)
            .map((e) => NoteData.fromJson(e as Map<String, dynamic>))
            .toList(),
        links: ((j['links'] as List?) ?? const [])
            .map((e) => Cord.fromJson(e))
            .toList(),
        strokes: ((j['strokes'] as List?) ?? const [])
            .map((e) => Stroke.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

String whenLabel(NoteData n) {
  if (!n.hasTime) return '';
  final t = fmtTime(n.when);
  final more = n.extra.isEmpty ? '' : ar(' · +${n.extra.length}');
  switch (n.repeat) {
    case 'daily':
      return 'كل يوم · $t$more';
    case 'weekly':
      return 'كل ${kDays[n.when.weekday - 1].substring(2)} · $t$more';
    case 'monthly':
      return ar('كل شهر · يوم ${n.when.day} · ') + t + more;
    case 'days':
      return '${n.days.map((d) => kDays[d - 1]).join('، ')} · $t$more';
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
      return '$d · $t$more';
  }
}