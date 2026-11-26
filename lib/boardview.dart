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
  Cord? selCord;
  Size cork = Size.zero;
  double startScale = 1;
  bool pinDrag = false;
  bool drawMode = false;
  String tool = 'free';
  int rgb = 0x2A2118;
  double pw = 4;
  double po = 1;
  Stroke? live;
  final Map<String, GlobalKey> keys = {};

  List<NoteData> get notes => widget.board.notes;
  List<Cord> get links => widget.board.links;
  List<Stroke> get strokes => widget.board.strokes;

  GlobalKey keyFor(String id) => keys.putIfAbsent(id, () => GlobalKey());

  double wOf(NoteData n) => shapeW(n.shape) * n.scale;

  double hOf(NoteData n) {
    final s = keys[n.id]?.currentContext?.size;
    return s != null ? s.height : shapeH(n.shape) * n.scale;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || cork.width == 0) return;
      setState(() {
        for (final n in notes) {
          fit(n);
        }
      });
      save();
    });
  }

  NoteData? noteById(String id) {
    for (final n in notes) {
      if (n.id == id) return n;
    }
    return null;
  }

  void fit(NoteData n) {
    n.x = n.x.clamp(0.0, math.max(0.0, cork.width - wOf(n))).toDouble();
    n.y = n.y.clamp(6.0, math.max(6.0, cork.height - hOf(n))).toDouble();
  }

  Future<void> save() => widget.onChanged();

  Offset pinOf(NoteData n) =>
      Offset(n.pinX ?? shapeW(n.shape) / 2, n.pinY ?? 6.0);

  Offset anchor(NoteData n) {
    final p = pinOf(n);
    return Offset(n.x + p.dx * n.scale, n.y + p.dy * n.scale);
  }

  void movePin(NoteData n, Offset delta) {
    final w = shapeW(n.shape);
    final h = hOf(n) / n.scale;
    final cur = pinOf(n);
    final nx = (cur.dx + delta.dx / n.scale).clamp(0.0, w).toDouble();
    final ny = (cur.dy + delta.dy / n.scale).clamp(0.0, h).toDouble();
    final path = ShapeClipper(n.shape).getClip(Size(w, h));
    if (path.contains(Offset(nx, ny)) || !path.contains(cur)) {
      n.pinX = nx;
      n.pinY = ny;
    }
  }

  Future<void> addNote() async {
    final r = await Navigator.of(context).push<NoteData>(
        MaterialPageRoute(builder: (_) => const NoteEditor()));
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
      final r = await Navigator.of(context).push<NoteData>(
          MaterialPageRoute(builder: (_) => NoteEditor(initial: n)));
      if (r != null && mounted) {
        setState(() {
          if (n.shape != r.shape) {
            n.pinX = null;
            n.pinY = null;
          }
          n.title = r.title;
          n.when = r.when;
          n.repeat = r.repeat;
          n.shape = r.shape;
          n.color = r.color;
          n.hasTime = r.hasTime;
          n.days = r.days;
          n.extra = r.extra;
          n.nag = r.nag;
          n.kind = r.kind;
          n.items = r.items;
          n.image = r.image;
          n.done = r.done;
          fit(n);
        });
        save();
        scheduleNote(n);
      }
      return;
    }
    if (a == 'done') {
      final v = !n.done;
      setState(() {
        if (n.kind == 'check') {
          for (final it in n.items) {
            it.done = v;
          }
        }
        n.done = v;
      });
      save();
      scheduleNote(n);
    } else if (a == 'delete') {
      setState(() {
        notes.remove(n);
        links.removeWhere((l) => l.has(n.id));
        selCord = null;
      });
      save();
      cancelNote(n);
    }
  }

  void toggleItem(NoteData n, int i) {
    setState(() {
      n.items[i].done = !n.items[i].done;
      n.done = n.items.isNotEmpty && n.items.every((e) => e.done);
    });
    save();
    scheduleNote(n);
  }

  void toggleLink(String a, String b) {
    final i = links.indexWhere(
        (l) => (l.a == a && l.b == b) || (l.a == b && l.b == a));
    setState(() {
      if (i >= 0) {
        links.removeAt(i);
        selCord = null;
      } else {
        final l = Cord(a, b);
        links.add(l);
        selCord = l;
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

  void onBgTap(Offset p) {
    if (linkFrom != null) {
      setState(() => linkFrom = null);
      return;
    }
    Cord? best;
    var bd = 16.0;
    for (final l in links) {
      final a = noteById(l.a);
      final b = noteById(l.b);
      if (a == null || b == null) continue;
      final pa = anchor(a);
      final pb = anchor(b);
      for (var i = 0; i <= 24; i++) {
        final d = (stringPoint(pa, pb, i / 24) - p).distance;
        if (d < bd) {
          bd = d;
          best = l;
        }
      }
    }
    setState(() => selCord = best);
  }

  void cycleColor(Cord l) {
    final i = kStringColors.indexOf(l.color);
    setState(() => l.color = kStringColors[(i + 1) % kStringColors.length]);
    save();
  }

  void deleteCord(Cord l) {
    setState(() {
      links.remove(l);
      selCord = null;
    });
    save();
  }

  void drawStart(Offset p) {
    if (tool == 'erase') {
      eraseAt(p);
      return;
    }
    setState(() => live = Stroke(tool, rgb, po, pw, [p]));
  }

  void drawMove(Offset p) {
    if (tool == 'erase') {
      eraseAt(p);
      return;
    }
    final s = live;
    if (s == null) return;
    setState(() {
      if (tool == 'free') {
        if ((p - s.pts.last).distance > 2) s.pts.add(p);
      } else {
        s.pts = [s.pts.first, p];
      }
    });
  }

  void drawEnd() {
    final s = live;
    if (s != null) {
      setState(() {
        strokes.add(s);
        live = null;
      });
      save();
    }
  }

  void eraseAt(Offset p) {
    final before = strokes.length;
    strokes.removeWhere((s) => strokeNear(s, p, 14));
    if (strokes.length != before) {
      setState(() {});
      save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final specs = <StringSpec>[];
    for (final l in links) {
      final a = noteById(l.a);
      final b = noteById(l.b);
      if (a != null && b != null) {
        specs.add(StringSpec(
            anchor(a), anchor(b), Color(l.color), identical(l, selCord)));
      }
    }
    final sel = selCord;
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
                    corkSizeLast = cork;
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapUp: (d) => onBgTap(d.localPosition),
                          ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                                painter: StrokePainter(strokes, live)),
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
                              onScaleStart: (d) {
                                startScale = n.scale;
                                pinDrag = (d.localFocalPoint -
                                            pinOf(n) * n.scale)
                                        .distance <
                                    24;
                              },
                              onScaleUpdate: (d) => setState(() {
                                if (pinDrag) {
                                  movePin(n, d.focalPointDelta);
                                  return;
                                }
                                if (d.pointerCount > 1) {
                                  n.scale = (startScale * d.scale)
                                      .clamp(0.7, 1.8)
                                      .toDouble();
                                }
                                n.x += d.focalPointDelta.dx;
                                n.y += d.focalPointDelta.dy;
                                fit(n);
                              }),
                              onScaleEnd: (_) {
                                pinDrag = false;
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) {
                                  if (mounted) setState(() => fit(n));
                                });
                                save();
                              },
                              child: SizedBox(
                                key: keyFor(n.id),
                                width: wOf(n),
                                child: FittedBox(
                                  child: NoteCard(
                                    n: n,
                                    linking: linkFrom == n.id,
                                    onCheck: (i) => toggleItem(n, i),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(painter: StringPainter(specs)),
                          ),
                        ),
                        if (!drawMode && notes.length < 2)
                          Positioned(
                            left: 90,
                            right: 90,
                            bottom: 20,
                            child: IgnorePointer(
                              child: Text(
                                notes.isEmpty
                                    ? 'اضغط + لتعليق أول قضية. اضغط مطولًا على بطاقة لربطها بخيط مع بطاقة أخرى.'
                                    : 'اضغط مطولًا على بطاقة ثم اضغط بطاقة أخرى لربطهما بخيط. واسحب الدبوس الأحمر لتغيير بداية الخيط.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: kInk, fontSize: 14),
                              ),
                            ),
                          ),
                        if (!drawMode && linkFrom != null)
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
                        if (!drawMode && sel != null && linkFrom == null)
                          Positioned(
                            top: 12,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Material(
                                color: kPaper,
                                elevation: 4,
                                borderRadius: BorderRadius.circular(12),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'لون الخيط',
                                      onPressed: () => cycleColor(sel),
                                      icon: Icon(Icons.palette_outlined,
                                          color: Color(sel.color)),
                                    ),
                                    IconButton(
                                      tooltip: 'حذف الخيط',
                                      onPressed: () => deleteCord(sel),
                                      icon: const Icon(Icons.delete_outline,
                                          color: kRed),
                                    ),
                                    IconButton(
                                      tooltip: 'تم',
                                      onPressed: () =>
                                          setState(() => selCord = null),
                                      icon: const Icon(Icons.check, color: kInk),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        if (!drawMode)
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
                        if (drawMode)
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (d) => drawStart(d.localPosition),
                              onPanUpdate: (d) => drawMove(d.localPosition),
                              onPanEnd: (_) => drawEnd(),
                              onTapUp: (d) {
                                if (tool == 'erase') eraseAt(d.localPosition);
                              },
                            ),
                          ),
                        if (drawMode)
                          Positioned(
                            top: 8,
                            left: 8,
                            right: 8,
                            child: Center(
                              child: DrawBar(
                                tool: tool,
                                rgb: rgb,
                                width: pw,
                                opacity: po,
                                onTool: (t) => setState(() => tool = t),
                                onColor: (c) => setState(() => rgb = c),
                                onWidth: (v) => setState(() => pw = v),
                                onOpacity: (v) => setState(() => po = v),
                                onUndo: () {
                                  if (strokes.isNotEmpty) {
                                    setState(() => strokes.removeLast());
                                    save();
                                  }
                                },
                              ),
                            ),
                          ),
                        if (!drawMode)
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
                        Positioned(
                          left: drawMode ? 16 : 84,
                          bottom: drawMode ? 16 : 22,
                          child: Semantics(
                            label: 'الرسم على اللوحة',
                            button: true,
                            child: Material(
                              color: drawMode
                                  ? const Color(0xFF1E6BB8)
                                  : const Color(0xFF3B4A55),
                              elevation: 4,
                              shape: const CircleBorder(side: BorderSide(color: kPaper, width: 2)),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => setState(() {
                                  drawMode = !drawMode;
                                  selCord = null;
                                  linkFrom = null;
                                  live = null;
                                }),
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Icon(
                                    drawMode ? Icons.check : Icons.draw,
                                    color: Colors.white,
                                  ),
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
           