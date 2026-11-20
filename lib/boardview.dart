part of 'main.dart';

class BoardView extends StatefulWidget {
  final BoardData board;
  final Future<void> Function() onChanged;
  final VoidCallback onPlateTap;
  const BoardView({
    super.key,
    required this.board,
    required this.onChanged,
    required this.onPlateTap,
  });
  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView> {
  static const double noteW = 150;
  static const double noteH = 125;
  String? linkFrom;
  Size cork = Size.zero;

  List<NoteData> get notes => widget.board.notes;
  List<List<String>> get links => widget.board.links;

  Future<void> save() => widget.onChanged();

  Future<void> addNote() async {
    final r = await showDialog<NoteData>(
        context: context, builder: (_) => const AddDialog());
    if (r == null || !mounted) return;
    final rnd = math.Random();
    r.x = 30 + rnd.nextDouble() * math.max(0.0, cork.width - noteW - 60);
    r.y = 14 + rnd.nextDouble() * math.max(0.0, cork.height - noteH - 90);
    setState(() => notes.add(r));
    save();
    scheduleNote(r);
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
      scheduleNote(n);
    } else if (a == 'delete') {
      setState(() {
        notes.remove(n);
        links.removeWhere((l) => l.contains(n.id));
      });
      save();
      cancelNote(n);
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

    return Padding(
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
                                    .clamp(12.0, math.max(12.0, cork.height - noteH))
                                    .toDouble();
                              }),
                              onPanEnd: (_) => save(),
                              child: NoteCard(n: n, linking: linkFrom == n.id),
                            ),
                          ),
                        if (notes.length < 2)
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
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onPlateTap,
                child: SizedBox(
                  width: 190,
                  height: 36,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: 160,
                      height: 22,
                      margin: const EdgeInsets.only(top: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFE0BC63), Color(0xFFB98F38)],
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              widget.board.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: kInk,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down,
                              size: 18, color: kInk),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}