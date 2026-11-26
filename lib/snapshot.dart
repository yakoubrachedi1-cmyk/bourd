part of 'main.dart';

Size corkSizeLast = const Size(742, 324);
String imagesDir = '';
Timer? widgetTimer;
bool widgetBusy = false;

Future<void> preloadImage(File f) async {
  if (!f.existsSync()) return;
  final c = Completer<void>();
  final stream = FileImage(f).resolve(ImageConfiguration.empty);
  late ImageStreamListener l;
  l = ImageStreamListener(
    (info, sync) {
      if (!c.isCompleted) c.complete();
      stream.removeListener(l);
    },
    onError: (e, st) {
      if (!c.isCompleted) c.complete();
      stream.removeListener(l);
    },
  );
  stream.addListener(l);
  await c.future.timeout(const Duration(seconds: 3), onTimeout: () {});
}

void scheduleWidgetRefresh(BoardData? b) {
  if (b == null) return;
  widgetTimer?.cancel();
  widgetTimer = Timer(const Duration(seconds: 2), () => refreshWidgetNow(b));
}

Future<void> refreshWidgetNow(BoardData b) async {
  if (widgetBusy) return;
  widgetBusy = true;
  try {
    for (final n in b.notes) {
      if (n.image != null && imagesDir.isNotEmpty) {
        await preloadImage(File('$imagesDir/${n.image}'));
      }
    }
    final cs = corkSizeLast;
    final path = await HomeWidget.renderFlutterWidget(
      BoardSnapshot(board: b, cork: cs),
      key: 'board_img',
      logicalSize: Size(cs.width + 32, cs.height + 32),
      pixelRatio: 1.2,
    );
    if (path is String) {
      await HomeWidget.saveWidgetData<String>('board_path', path);
    }
    await HomeWidget.updateWidget(androidName: 'BoardWidgetProvider');
    await HomeWidget.updateWidget(androidName: 'BoardWideProvider');
  } catch (_) {}
  widgetBusy = false;
}

class BoardSnapshot extends StatelessWidget {
  final BoardData board;
  final Size cork;
  const BoardSnapshot({super.key, required this.board, required this.cork});

  Offset anchor(NoteData n) => Offset(
        n.x + (n.pinX ?? shapeW(n.shape) / 2) * n.scale,
        n.y + (n.pinY ?? 6.0) * n.scale,
      );

  NoteData? byId(String id) {
    for (final n in board.notes) {
      if (n.id == id) return n;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final specs = <StringSpec>[];
    for (final l in board.links) {
      final a = byId(l.a);
      final b = byId(l.b);
      if (a != null && b != null) {
        specs.add(StringSpec(anchor(a), anchor(b), Color(l.color), false));
      }
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Theme(
        data: ThemeData(useMaterial3: true),
        child: Material(
          type: MaterialType.transparency,
          child: SizedBox(
            width: cork.width + 32,
            height: cork.height + 32,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF7A4E28),
                          Color(0xFF4A2E16),
                          Color(0xFF63401F),
                        ],
                        stops: [0.0, 0.55, 1.0],
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const RadialGradient(
                          colors: [Color(0xFFC39466), Color(0xFFA47649)],
                          radius: 1.0,
                        ),
                        border:
                            Border.all(color: const Color(0xFF2E1B0C), width: 2),
                      ),
                      child: ClipRect(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                  painter: StrokePainter(board.strokes, null)),
                            ),
                            for (final n in board.notes)
                              Positioned(
                                left: n.x,
                                top: n.y,
                                child: SizedBox(
                                  width: shapeW(n.shape) * n.scale,
                                  child: FittedBox(
                                    child: NoteCard(n: n, linking: false),
                                  ),
                                ),
                              ),
                            Positioned.fill(
                              child: CustomPaint(painter: StringPainter(specs)),
                            ),
                          ],
                        ),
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
                      ),
                      child: Text(
                        board.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: kInk,
                            fontSize: 14,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}