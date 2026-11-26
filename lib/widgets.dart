part of 'main.dart';

const kShapes = [
  'paper',
  'fold',
  'index',
  'ticket',
  'wide',
  'square',
  'round',
  'diamond',
  'heart',
  'star',
];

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
    case 'wide':
      return 'مستطيل';
    case 'square':
      return 'مربع';
    case 'round':
      return 'دائرة';
    case 'diamond':
      return 'معيّن';
    case 'heart':
      return 'قلب';
    case 'star':
      return 'نجمة';
    default:
      return 'ورقة';
  }
}

double shapeW(String s) {
  switch (s) {
    case 'wide':
      return 210;
    case 'square':
      return 140;
    case 'diamond':
      return 160;
    case 'heart':
      return 160;
    case 'star':
      return 190;
    default:
      return 150;
  }
}

double? shapeFixedH(String s) {
  switch (s) {
    case 'square':
      return 140;
    case 'round':
      return 150;
    case 'diamond':
      return 160;
    case 'heart':
      return 150;
    case 'star':
      return 190;
    default:
      return null;
  }
}

double shapeH(String s) => shapeFixedH(s) ?? (s == 'wide' ? 95.0 : 125.0);

EdgeInsets shapePad(String s) {
  switch (s) {
    case 'square':
      return const EdgeInsets.fromLTRB(14, 18, 14, 14);
    case 'round':
      return const EdgeInsets.all(22);
    case 'diamond':
      return const EdgeInsets.symmetric(horizontal: 32, vertical: 48);
    case 'heart':
      return const EdgeInsets.fromLTRB(38, 44, 38, 38);
    case 'star':
      return const EdgeInsets.fromLTRB(56, 66, 56, 40);
    default:
      return const EdgeInsets.all(12);
  }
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
    } else if (shape == 'diamond') {
      p.moveTo(w / 2, 0);
      p.lineTo(w, h / 2);
      p.lineTo(w / 2, h);
      p.lineTo(0, h / 2);
      p.close();
    } else if (shape == 'star') {
      final big = math.min(w / 1.902, h / 1.809);
      final small = big * 0.5;
      final cx = w / 2;
      final cy = (h - 1.809 * big) / 2 + big;
      for (var i = 0; i < 10; i++) {
        final a = -math.pi / 2 + i * math.pi / 5;
        final rad = i.isEven ? big : small;
        final x = cx + rad * math.cos(a);
        final y = cy + rad * math.sin(a);
        if (i == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      p.close();
    } else if (shape == 'heart') {
      double px(double x) => (x - 2) / 20 * w;
      double py(double y) => (y - 3) / 18.35 * h;
      p.moveTo(px(12), py(21.35));
      p.lineTo(px(10.55), py(20.03));
      p.cubicTo(px(5.4), py(15.36), px(2), py(12.28), px(2), py(8.5));
      p.cubicTo(px(2), py(5.42), px(4.42), py(3), px(7.5), py(3));
      p.cubicTo(px(9.24), py(3), px(10.91), py(3.81), px(12), py(5.09));
      p.cubicTo(px(13.09), py(3.81), px(14.76), py(3), px(16.5), py(3));
      p.cubicTo(px(19.58), py(3), px(22), py(5.42), px(22), py(8.5));
      p.cubicTo(px(22), py(12.28), px(18.6), py(15.36), px(13.45), py(20.04));
      p.lineTo(px(12), py(21.35));
      p.close();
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
  final void Function(int)? onCheck;
  const NoteCard({
    super.key,
    required this.n,
    required this.linking,
    this.onCheck,
  });

  @override
  Widget build(BuildContext context) {
    final angle = ((n.id.hashCode % 7) - 3) * 0.012;
    final paper = n.paper;
    final s = n.shape;
    final w = shapeW(s);
    final fh = shapeFixedH(s);
    final fancy = s == 'diamond' || s == 'heart' || s == 'star';
    final center = s == 'round' || fancy;
    final align = center ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final tAlign = center ? TextAlign.center : TextAlign.start;
    final label = whenLabel(n);
    final isCheck = n.kind == 'check';
    final doneCount = n.items.where((e) => e.done).length;
    final titleSize = fancy ? 14.0 : (n.hasTime ? 17.0 : 19.0);

    final column = Opacity(
      opacity: n.done ? 0.6 : 1,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: align,
        children: [
          if (n.image != null && imagesDir.isNotEmpty && !fancy) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.file(
                File('$imagesDir/${n.image}'),
                height: 80,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (c, e, st) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 6),
          ],
          if (label.isNotEmpty && s != 'star') ...[
            Text(
              label,
              textAlign: tAlign,
              style: TextStyle(
                  fontSize: fancy ? 10.5 : 12,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF7A2A1E)),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            n.title,
            maxLines: s == 'star' ? 3 : 2,
            overflow: TextOverflow.ellipsis,
            textAlign: tAlign,
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: FontWeight.bold,
              color: kInk,
              decoration:
                  n.done && !isCheck ? TextDecoration.lineThrough : TextDecoration.none,
            ),
          ),
          if (isCheck) ...[
            for (var i = 0; i < n.items.length && i < 8; i++)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCheck == null ? null : () => onCheck!(i),
                child: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Row(
                    children: [
                      Icon(
                        n.items[i].done
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        size: 18,
                        color: n.items[i].done ? const Color(0xFF2F5D3A) : kInk,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          n.items[i].text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: kInk,
                            decoration: n.items[i].done
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (n.items.length > 8)
              Text(ar('+${n.items.length - 8}'),
                  style: const TextStyle(fontSize: 12, color: Color(0xFF5A4630))),
            const SizedBox(height: 6),
            Text(
              (n.items.isEmpty ? '' : ar('$doneCount/${n.items.length}')) +
                  (n.hasTime ? ' · ${repeatName(n.repeat)}' : ''),
              style: const TextStyle(fontSize: 12, color: Color(0xFF5A4630)),
            ),
          ] else if (n.hasTime && !fancy) ...[
            const SizedBox(height: 6),
            Text(
              repeatName(n.repeat),
              textAlign: tAlign,
              style: const TextStyle(fontSize: 12, color: Color(0xFF5A4630)),
            ),
          ],
        ],
      ),
    );

    final Widget content;
    if (fh == null) {
      final side = s == 'ticket' ? 18.0 : 12.0;
      final top = s == 'index' ? 24.0 : 20.0;
      final bottom = s == 'fold' ? 20.0 : 12.0;
      content = Container(
        width: w,
        padding: EdgeInsets.fromLTRB(side, top, side, bottom),
        child: column,
      );
    } else {
      final pad = shapePad(s);
      content = SizedBox(
        width: w,
        height: fh,
        child: Padding(
          padding: pad,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: w - pad.horizontal),
                child: column,
              ),
            ),
          ),
        ),
      );
    }

    return Transform.rotate(
      angle: angle,
      child: SizedBox(
        width: w,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            PhysicalShape(
              clipper: ShapeClipper(s),
              elevation: 5,
              color: paper,
              shadowColor: Colors.black,
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: DecoPainter(s, paper)),
                  ),
                  content,
                ],
              ),
            ),
            Positioned(
              top: (n.pinY ?? 6.0) - 8,
              left: (n.pinX ?? w / 2) - 8,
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
                left: fh != null ? w * 0.25 : 10,
                bottom: fh != null ? 24 : 8,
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