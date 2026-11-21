part of 'main.dart';

const kDrawColors = [0x2A2118, 0xFFFFFF, 0xB3261E, 0x1E5F8C, 0x2F5D3A, 0xF2D45C, 0x6B4C9A];

class StringSpec {
  final Offset a;
  final Offset b;
  final Color color;
  final bool selected;
  StringSpec(this.a, this.b, this.color, this.selected);
}

Offset stringPoint(Offset a, Offset b, double t) {
  final m = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + 26);
  final u = 1 - t;
  return Offset(u * u * a.dx + 2 * u * t * m.dx + t * t * b.dx,
      u * u * a.dy + 2 * u * t * m.dy + t * t * b.dy);
}

class StringPainter extends CustomPainter {
  final List<StringSpec> specs;
  StringPainter(this.specs);

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in specs) {
      final m = Offset((s.a.dx + s.b.dx) / 2, (s.a.dy + s.b.dy) / 2 + 26);
      final path = Path()
        ..moveTo(s.a.dx, s.a.dy)
        ..quadraticBezierTo(m.dx, m.dy, s.b.dx, s.b.dy);
      final shadow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x40000000);
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.selected ? 3.8 : 2.2
        ..strokeCap = StrokeCap.round
        ..color = s.color;
      canvas.drawPath(path.shift(const Offset(0, 3)), shadow);
      canvas.drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(covariant StringPainter oldDelegate) => true;
}

class StrokePainter extends CustomPainter {
  final List<Stroke> strokes;
  final Stroke? live;
  StrokePainter(this.strokes, this.live);

  void drawOne(Canvas c, Stroke s) {
    if (s.pts.isEmpty) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = s.width
      ..color = s.color;
    if (s.type == 'free') {
      if (s.pts.length == 1) {
        c.drawCircle(s.pts[0], s.width / 2, Paint()..color = s.color);
        return;
      }
      final path = Path()..moveTo(s.pts[0].dx, s.pts[0].dy);
      for (var i = 1; i < s.pts.length; i++) {
        path.lineTo(s.pts[i].dx, s.pts[i].dy);
      }
      c.drawPath(path, p);
    } else {
      final a = s.pts.first;
      final b = s.pts.last;
      if (s.type == 'line') {
        c.drawLine(a, b, p);
      } else {
        final path = Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy);
        final dash = s.width * 2.5 + 4;
        final gap = s.width * 2.5 + 4;
        for (final m in path.computeMetrics()) {
          var d = 0.0;
          while (d < m.length) {
            c.drawPath(m.extractPath(d, d + dash), p);
            d += dash + gap;
          }
        }
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      drawOne(canvas, s);
    }
    if (live != null) drawOne(canvas, live!);
  }

  @override
  bool shouldRepaint(covariant StrokePainter oldDelegate) => true;
}

double segDist(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
  if (len2 == 0) return (p - a).distance;
  var t = ((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2;
  t = t.clamp(0.0, 1.0).toDouble();
  return (p - Offset(a.dx + ab.dx * t, a.dy + ab.dy * t)).distance;
}

bool strokeNear(Stroke s, Offset p, double r) {
  final lim = r + s.width / 2;
  if (s.pts.length == 1) return (s.pts[0] - p).distance < lim;
  for (var i = 0; i + 1 < s.pts.length; i++) {
    if (segDist(p, s.pts[i], s.pts[i + 1]) < lim) return true;
  }
  return false;
}

class DrawBar extends StatelessWidget {
  final String tool;
  final int rgb;
  final double width;
  final double opacity;
  final ValueChanged<String> onTool;
  final ValueChanged<int> onColor;
  final ValueChanged<double> onWidth;
  final ValueChanged<double> onOpacity;
  final VoidCallback onUndo;
  const DrawBar({
    super.key,
    required this.tool,
    required this.rgb,
    required this.width,
    required this.opacity,
    required this.onTool,
    required this.onColor,
    required this.onWidth,
    required this.onOpacity,
    required this.onUndo,
  });

  Widget toolBtn(IconData icon, String t, String tip) => IconButton(
        tooltip: tip,
        onPressed: () => onTool(t),
        style: IconButton.styleFrom(
            backgroundColor: tool == t ? kInk : Colors.transparent),
        icon: Icon(icon, color: tool == t ? kPaper : kInk),
      );

  Widget slider(String label, double v, double min, double max,
          ValueChanged<double> f) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: kInk)),
          SizedBox(
            width: 100,
            height: 24,
            child: Slider(value: v, min: min, max: max, onChanged: f),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kPaper,
      elevation: 6,
      borderRadius: BorderRadius.circular(14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            toolBtn(Icons.brush, 'free', 'قلم حر'),
            toolBtn(Icons.horizontal_rule, 'line', 'خط مستقيم'),
            toolBtn(Icons.more_horiz, 'dash', 'خط متقطع'),
            toolBtn(Icons.backspace_outlined, 'erase', 'ممحاة'),
            const SizedBox(width: 6),
            for (final c in kDrawColors)
              GestureDetector(
                onTap: () => onColor(c),
                child: Container(
                  width: 28,
                  height: 28,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: Color(0xFF000000 | c),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: rgb == c ? const Color(0xFF1E6BB8) : const Color(0xFF8B7355),
                      width: rgb == c ? 3 : 1,
                    ),
                  ),
                ),
              ),
            const SizedBox(width: 6),
            slider('السماكة', width, 1, 14, onWidth),
            slider('الشفافية', opacity, 0.2, 1, onOpacity),
            IconButton(
              tooltip: 'تراجع',
              onPressed: onUndo,
              icon: const Icon(Icons.undo, color: kInk),
            ),
          ],
        ),
      ),
    );
  }
}