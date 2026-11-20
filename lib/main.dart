import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

String whenLabel(NoteData n) {
  final t = fmtTime(n.when);
  switch (n.repeat) {
    case 'daily':
      return 'كل يوم · $t';
    case 'weekly':
      return 'كل ${kDays[n.when.weekday - 1]} · $t';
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
      home: const BoardScreen(),
    );
  }
}

class BoardScreen extends StatefulWidget {
  const BoardScreen({super.key});
  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  static const double noteW = 150;
  static const double noteH = 96;
  List<NoteData> notes = [];
  List<List<String>> links = [];
  String? linkFrom;
  Size cork = Size.zero;
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString('bourd_v1');
    if (s != null) {
      try {
        final j = jsonDecode(s) as Map<String, dynamic>;
        notes = (j['notes'] as List)
            .map((e) => NoteData.fromJson(e as Map<String, dynamic>))
            .toList();
        links = (j['links'] as List)
            .map((e) => (e as List).map((x) => x as String).toList())
            .toList();
      } catch (_) {}
    }
    if (mounted) setState(() => loaded = true);
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      'bourd_v1',
      jsonEncode({'notes': notes.map((n) => n.toJson()).toList(), 'links': links}),
    );
  }

  Future<void> addNote() async {
    final r = await showDialog<NoteData>(
        context: context, builder: (_) => const AddDialog());
    if (r == null || !mounted) return;
    final rnd = math.Random();
    r.x = 30 + rnd.nextDouble() * math.max(0.0, cork.width - noteW - 60);
    r.y = 30 + rnd.nextDouble() * math.max(0.0, cork.height - noteH - 130);
    setState(() => notes.add(r));
    save();
  }

  Future<void> openNote(NoteData n) async {
    final a = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(n.title),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'done'),
            child: Text(n.done ? 'إلغاء علامة تم' : 'وضع علامة تم'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'delete'),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (a == 'done') {
      setState(() => n.done = !n.done);
      save();
    } else if (a == 'delete') {
      setState(() {
        notes.remove(n);
        links.removeWhere((l) => l.contains(n.id));
      });
      save();
    }
  }

  void toggleLink(String a, String b) {
    final i = links.indexWhere(
        (l) => (l[0] == a && l[1] == b) || (l[0] == b && l[1] == a));
    setState(() {
      if (i >= 0) {
        links.removeAt(i);
      } else {
        links.add([a, b]);
      }
    });
    save();
  }

  void onTapNote(NoteData n) {
    if (linkFrom != null) {
      if (linkFrom != n.id) toggleLink(linkFrom!, n.id);
      setState(() => linkFrom = null);
      return;
    }
    openNote(n);
  }

  @override
  Widget build(BuildContext context) {
    final byId = {for (final n in notes) n.id: n};
    final pairs = <List<Offset>>[];
    for (final l in links) {
      final a = byId[l[0]];
      final b = byId[l[1]];
      if (a != null && b != null) {
        pairs.add([
          Offset(a.x + noteW / 2, a.y + 2),
          Offset(b.x + noteW / 2, b.y + 2),
        ]);
      }
    }
    final open = notes.where((n) => !n.done).length;

    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  color: kWood,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const RadialGradient(
                      colors: [Color(0xFFC39466), Color(0xFFA47649)],
                      radius: 1.0,
                    ),
                    border: Border.all(color: const Color(0xFF2E1B0C), width: 2),
                  ),
                  child: ClipRect(
                    child: LayoutBuilder(builder: (context, c) {
                      cork = Size(c.maxWidth, c.maxHeight);
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(painter: StringPainter(pairs)),
                            ),
                          ),
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (linkFrom != null) {
                                  setState(() => linkFrom = null);
                                }
                              },
                            ),
                          ),
                          for (final n in notes)
                            Positioned(
                              left: n.x,
                              top: n.y,
                              child: GestureDetector(
                                onTap: () => onTapNote(n),
                                onLongPress: () {
                                  HapticFeedback.mediumImpact();
                                  setState(() => linkFrom = n.id);
                                },
                                onPanUpdate: (d) => setState(() {
                                  n.x = (n.x + d.delta.dx)
                                      .clamp(0.0, math.max(0.0, cork.width - noteW))
                                      .toDouble();
                                  n.y = (n.y + d.delta.dy)
                                      .clamp(0.0, math.max(0.0, cork.height - noteH))
                                      .toDouble();
                                }),
                                onPanEnd: (_) => save(),
                                child: NoteCard(n: n, linking: linkFrom == n.id),
                              ),
                            ),
                          if (loaded && notes.length < 2)
                            Positioned(
                              left: 90,
                              right: 90,
                              bottom: 20,
                              child: IgnorePointer(
                                child: Text(
                                  notes.isEmpty
                                      ? 'اضغط + لتعليق أول قضية. اضغط مطولًا على بطاقة لربطها بخيط مع بطاقة أخرى.'
                                      : 'اضغط مطولًا على بطاقة ثم اضغط بطاقة أخرى لربطهما بخيط أحمر.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: kInk, fontSize: 14),
                                ),
                              ),
                            ),
                          if (linkFrom != null)
                            Positioned(
                              top: 10,
                              left: 0,
                              right: 0,
                              child: IgnorePointer(
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 6),
                                    color: kPaper,
                                    child: const Text(
                                      'اضغط بطاقة أخرى لربطها بالخيط، أو اضغط اللوحة للإلغاء',
                                      style: TextStyle(color: kInk, fontSize: 14),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            right: 14,
                            bottom: 14,
                            child: IgnorePointer(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                color: const Color(0xFFF4EBD0),
                                child: Text(
                                  ar('المهام المفتوحة: $open'),
                                  style: const TextStyle(color: kInk, fontSize: 13),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 16,
                            bottom: 16,
                            child: Semantics(
                              label: 'إضافة مهمة جديدة',
                              button: true,
                              child: Material(
                                color: kRed,
                                elevation: 4,
                                shape: const CircleBorder(
                                    side: BorderSide(color: kPaper, width: 3)),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: addNote,
                                  child: const SizedBox(
                                    width: 56,
                                    height: 56,
                                    child: Icon(Icons.add,
                                        color: Colors.white, size: 30),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 2,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 160,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFE0BC63), Color(0xFFB98F38)],
                    ),
                  ),
                  child: const Text('البيت',
                      style: TextStyle(
                          color: kInk, fontSize: 14, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}