part of 'main.dart';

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

class NoteCard extends StatelessWidget {
  final NoteData n;
  final bool linking;
  const NoteCard({super.key, required this.n, required this.linking});

  @override
  Widget build(BuildContext context) {
    final angle = ((n.id.hashCode % 7) - 3) * 0.012;
    return Transform.rotate(
      angle: angle,
      child: SizedBox(
        width: 150,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 150,
              padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
              decoration: BoxDecoration(
                color: paperFor(n.repeat),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x73000000),
                      blurRadius: 10,
                      offset: Offset(0, 5)),
                ],
              ),
              child: Opacity(
                opacity: n.done ? 0.6 : 1,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(whenLabel(n),
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF7A2A1E))),
                    const SizedBox(height: 4),
                    Text(
                      n.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF5A4630))),
                  ],
                ),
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
                  border: linking ? Border.all(color: Colors.white, width: 2) : null,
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
                left: 10,
                bottom: 8,
                child: Transform.rotate(
                  angle: -0.2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFF2F5D3A), width: 3),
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

class AddDialog extends StatefulWidget {
  const AddDialog({super.key});
  @override
  State<AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<AddDialog> {
  final ctrl = TextEditingController();
  late DateTime date;
  late TimeOfDay time;
  String repeat = 'once';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    date = DateTime(now.year, now.month, now.day);
    time = TimeOfDay(hour: (now.hour + 1) % 24, minute: 0);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (d != null) setState(() => date = d);
  }

  Future<void> pickTime() async {
    final t = await showTimePicker(context: context, initialTime: time);
    if (t != null) setState(() => time = t);
  }

  void submit() {
    final title = ctrl.text.trim();
    if (title.isEmpty) return;
    final when = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    Navigator.pop(
      context,
      NoteData(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        when: when,
        repeat: repeat,
        x: 0,
        y: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    final outline = OutlinedButton.styleFrom(
      foregroundColor: kInk,
      side: const BorderSide(color: Color(0xFF8B7355)),
      minimumSize: const Size(0, 48),
    );
    return Dialog(
      backgroundColor: const Color(0xFFF4EBD0),
      insetPadding: const EdgeInsets.symmetric(horizontal: 120, vertical: 12),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('قضية جديدة',
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold, color: kInk)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              style: const TextStyle(color: kInk, fontSize: 17),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'ما المطلوب؟ مثال: موعد مع الطبيب',
                filled: true,
                fillColor: kPaper,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: outline,
                    onPressed: pickDate,
                    child: Text(ar('${date.year}/${date.month}/${date.day}')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: outline,
                    onPressed: pickTime,
                    child: Text(fmtTime(preview)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final r in ['once', 'daily', 'weekly', 'monthly'])
                  ChoiceChip(
                    label: Text(repeatName(r)),
                    selected: repeat == r,
                    showCheckmark: false,
                    selectedColor: kInk,
                    backgroundColor: kPaper,
                    labelStyle: TextStyle(color: repeat == r ? kPaper : kInk),
                    onSelected: (_) => setState(() => repeat = r),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('إلغاء'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kRed,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: ctrl.text.trim().isEmpty ? null : submit,
                  child: const Text('علّق على اللوحة'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}