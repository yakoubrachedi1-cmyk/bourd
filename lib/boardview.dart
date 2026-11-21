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
  double startScale = 1;

  List<NoteData> get notes => widget.board.notes;
  List<List<String>> get links => widget.board.links;

  double wOf(NoteData n) => shapeW(n.shape) * n.scale;
  double hOf(NoteData n) => shapeH(n.shape) * n.scale;

  void fit(NoteData n) {
    n.x = n.x.clamp(0.0, math.max(0.0, cork.width - wOf(n))).toDouble();
    n.y = n.y.clamp(16.0, math.max(16.0, cork.height - hOf(n))).toDouble();
  }

  Future<void> save() => widget.onChanged();

  Future<void> addNote() async {
    final r = await showDialog<NoteData>(
        context: context, builder: (_) => const NoteDialog());
    if (r == null || !mounted) return;
    final rnd = math.Random();
    r.x = 30 + rnd.nextDouble() * math.max(0.0, cork.width - noteW - 60);
    r.y = 16 + rnd.nextDouble() * math.max(0.0, cork.height - noteH - 90);
    setState(() => notes.add(r));
    save();
    scheduleNote(r);
  }

  Future<void> openNote(NoteData n) async {
    final a = await showNoteActions(context, n, () => setState(() => fit(n)));
    if (!mounted) return;
    save();
     if (a == 'edit') {
      final r = await showDialog<NoteData>(
          context: context, builder: (_) => NoteDialog(initial: n));
      if (r != null && mounted) {
        setState(() {
          n.title = r.title;
          n.when = r.when;
          n.repeat = r.repeat;
          n.shape = r.shape;
          n.color = r.color;
          n.hasTime = r.hasTime;
          fit(n);
        });
        save();
        scheduleNote(n);
      }
      return;
    }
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
          Offset(a.x + wOf(a) / 2, a.y + 2),
          Offset(b.x + wOf(b) / 2, b.y + 2),
        ]);
      }
    }
    final open = notes.where((n) => !n.done).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF7A4E28),
                    Color(0xFF4A2E16),
                    Color(0xFF63401F),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x80000000),
                    blurRadius: 34,
                    spreadRadius: -2,
                    offset: Offset(0, 16),
                  ),
                ],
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
                              onScaleStart: (_) => startScale = n.scale,
                              onScaleUpdate: (d) => setState(() {
                                if (d.pointerCount > 1) {
                                  n.scale = (startScale * d.scale)
                                      .clamp(0.7, 1.8)
                                      .toDouble();
                                }
                                n.x += d.focalPointDelta.dx;
                                n.y += d.focalPointDelta.dy;
                                fit(n);
                              }),
                              onScaleEnd: (_) => save(),
                              child: SizedBox(
                                width: wOf(n),
                                child: FittedBox(
                                  child: NoteCard(
                                      n: n, linking: linkFrom == n.id),
                                ),
                              ),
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
                            top: 16,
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
                                ar('المهام المفتوحة: $open · بناء ${const String.fromEnvironment('BUILD', defaultValue: '0')}'),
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
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onPlateTap,
                child: Container(
                  width: 170,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFE0BC63), Color(0xFFB98F38)],
                    ),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x66000000),
                          blurRadius: 4,
                          offset: Offset(0, 2)),
                    ],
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
                      const Icon(Icons.arrow_drop_down, size: 18, color: kInk),
                    ],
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