part of 'main.dart';

const kShapes = ['paper', 'fold', 'index', 'ticket', 'round'];

const kNoteColors = [
  Color(0xFFF4EBD0),
  Color(0xFFF2D45C),
  Color(0xFFF4C58A),
  Color(0xFFF2C4C4),
  Color(0xFFD8CCEB),
  Color(0xFFCFE1EC),
  Color(0xFFB9D8AE),
];

String shapeName(String s) {
  switch (s) {
    case 'fold':
      return 'ورقة مطوية';
    case 'index':
      return 'بطاقة مخطّطة';
    case 'ticket':
      return 'تذكرة';
    case 'round':
      return 'دائرية';
    default:
      return 'ورقة';
  }
}

class StringPainter extends CustomPainter {
  final List<List<Offset>> pairs;
  StringPainter(this.pairs);

  @override
  void paint(Canvas canvas, Size size) {
    final shadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x40000000);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = kRed;
    for (final p in pairs) {
      final a = p[0];
      final b = p[1];
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + 26);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
      canvas.drawPath(path.shift(const Offset(0, 3)), shadow);
      canvas.drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(covariant StringPainter oldDelegate) => true;
}

class ShapeClipper extends CustomClipper<Path> {
  final String shape;
  ShapeClipper(this.shape);

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final p = Path();
    if (shape == 'fold') {
      p.moveTo(0, 0);
      p.lineTo(w, 0);
      p.lineTo(w, h - 28);
      p.lineTo(w - 28, h);
      p.lineTo(0, h);
      p.close();
    } else if (shape == 'ticket') {
      const r = 9.0;
      p.moveTo(0, 0);
      p.lineTo(w, 0);
      p.lineTo(w, h / 2 - r);
      p.arcToPoint(Offset(w, h / 2 + r),
          radius: const Radius.circular(r), clockwise: false);
      p.lineTo(w, h);
      p.lineTo(0, h);
      p.lineTo(0, h / 2 + r);
      p.arcToPoint(Offset(0, h / 2 - r),
          radius: const Radius.circular(r), clockwise: false);
      p.close();
    } else if (shape == 'round') {
      p.addOval(Rect.fromLTWH(0, 0, w, h));
    } else {
      p.addRect(Rect.fromLTWH(0, 0, w, h));
    }
    return p;
  }

  @override
  bool shouldReclip(covariant ShapeClipper oldClipper) =>
      oldClipper.shape != shape;
}

class DecoPainter extends CustomPainter {
  final String shape;
  final Color paper;
  DecoPainter(this.shape, this.paper);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (shape == 'index') {
      canvas.drawRect(
          Rect.fromLTWH(0, 0, w, 7), Paint()..color = const Color(0xFFB3261E));
      final line = Paint()
        ..color = const Color(0x333C6482)
        ..strokeWidth = 1;
      for (var y = 44.0; y < h - 6; y += 20) {
        canvas.drawLine(Offset(0, y), Offset(w, y), line);
      }
    } else if (shape == 'fold') {
      final dark = Paint()..color = Color.lerp(paper, Colors.black, 0.2)!;
      final t = Path()
        ..moveTo(w - 28, h)
        ..lineTo(w, h - 28)
        ..lineTo(w - 28, h - 28)
        ..close();
      canvas.drawPath(t, dark);
    } else if (shape == 'ticket') {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0x662A2118);
      final path = Path()..addRect(Rect.fromLTWH(6, 6, w - 12, h - 12));
      for (final m in path.computeMetrics()) {
        var d = 0.0;
        while (d < m.length) {
          canvas.drawPath(m.extractPath(d, d + 5), p);
          d += 9;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant DecoPainter oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.paper != paper;
}

class NoteCard extends StatelessWidget {
  final NoteData n;
  final bool linking;
  const NoteCard({super.key, required this.n, required this.linking});

  @override
  Widget build(BuildContext context) {
    final angle = ((n.id.hashCode % 7) - 3) * 0.012;
    final paper = n.paper;
    final round = n.shape == 'round';
    final side = n.shape == 'ticket' ? 18.0 : 12.0;
    final top = n.shape == 'index' ? 24.0 : 20.0;
    final bottom = n.shape == 'fold' ? 20.0 : 12.0;
    final align = round ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final tAlign = round ? TextAlign.center : TextAlign.start;

    final column = Opacity(
      opacity: n.done ? 0.6 : 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: align,
        children: [
          Text(whenLabel(n),
              textAlign: tAlign,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7A2A1E))),
          const SizedBox(height: 4),
          Text(
            n.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: tAlign,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: kInk,
              decoration:
                  n.done ? TextDecoration.lineThrough : TextDecoration.none,
            ),
          ),
          const SizedBox(height: 6),
          Text(repeatName(n.repeat),
              textAlign: tAlign,
              style: const TextStyle(fontSize: 12, color: Color(0xFF5A4630))),
        ],
      ),
    );

    final content = round
        ? SizedBox(
            width: 150,
            height: 150,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Center(child: column),
            ),
          )
        : Container(
            width: 150,
            padding: EdgeInsets.fromLTRB(side, top, side, bottom),
            child: column,
          );

    return Transform.rotate(
      angle: angle,
      child: SizedBox(
        width: 150,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            PhysicalShape(
              clipper: ShapeClipper(n.shape),
              elevation: 5,
              color: paper,
              shadowColor: Colors.black,
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: DecoPainter(n.shape, paper)),
                  ),
                  content,
                ],
              ),
            ),
            Positioned(
              top: -6,
              left: 67,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: linking ? const Color(0xFF1E6BB8) : kRed,
                  border:
                      linking ? Border.all(color: Colors.white, width: 2) : null,
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x73000000),
                        blurRadius: 3,
                        offset: Offset(0, 2)),
                  ],
                ),
              ),
            ),
            if (n.done)
              Positioned(
                left: round ? 40 : 10,
                bottom: round ? 28 : 8,
                child: Transform.rotate(
                  angle: -0.2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      border:
                          Border.all(color: const Color(0xFF2F5D3A), width: 3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('تم',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2F5D3A))),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}