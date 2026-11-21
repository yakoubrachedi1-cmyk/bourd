part of 'main.dart';

class NoteDialog extends StatefulWidget {
  final NoteData? initial;
  const NoteDialog({super.key, this.initial});
  @override
  State<NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<NoteDialog> {
  late final TextEditingController ctrl;
  late DateTime date;
  late TimeOfDay time;
  late String repeat;
  late String shape;
  late bool timed;
  int? color;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    final now = DateTime.now();
    ctrl = TextEditingController(text: i?.title ?? '');
    date = i != null
        ? DateTime(i.when.year, i.when.month, i.when.day)
        : DateTime(now.year, now.month, now.day);
    time = i != null
        ? TimeOfDay(hour: i.when.hour, minute: i.when.minute)
        : TimeOfDay(hour: (now.hour + 1) % 24, minute: 0);
    repeat = i?.repeat ?? 'once';
    shape = i?.shape ?? 'paper';
    color = i?.color;
    timed = i?.hasTime ?? true;
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  DateTime get when =>
      DateTime(date.year, date.month, date.day, time.hour, time.minute);

  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (d != null) setState(() => date = d);
  }

  Future<void> pickTime() async {
    final t = await showTimePicker(context: context, initialTime: time);
    if (t != null) setState(() => time = t);
  }

  NoteData preview() => NoteData(
        id: widget.initial?.id ?? '1234567890123456',
        title: ctrl.text.trim().isEmpty ? 'عنوان المهمة' : ctrl.text.trim(),
        when: when,
        repeat: timed ? repeat : 'once',
        x: 0,
        y: 0,
        shape: shape,
        color: color,
        hasTime: timed,
      );

  void submit() {
    final t = ctrl.text.trim();
    if (t.isEmpty) return;
    final i = widget.initial;
    Navigator.pop(
      context,
      NoteData(
        id: i?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        title: t,
        when: timed ? when : DateTime.now(),
        repeat: timed ? repeat : 'once',
        x: i?.x ?? 0,
        y: i?.y ?? 0,
        done: i?.done ?? false,
        scale: i?.scale ?? 1.0,
        shape: shape,
        color: color,
        hasTime: timed,
      ),
    );
  }

  Widget chip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: kInk,
      backgroundColor: kPaper,
      labelStyle: TextStyle(color: selected ? kPaper : kInk),
      onSelected: (_) => onTap(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final outline = OutlinedButton.styleFrom(
      foregroundColor: kInk,
      side: const BorderSide(color: Color(0xFF8B7355)),
      minimumSize: const Size(0, 48),
    );
    final cur = color != null ? Color(color!) : paperFor(timed ? repeat : 'once');
    return Dialog(
      backgroundColor: const Color(0xFFF4EBD0),
      insetPadding: const EdgeInsets.symmetric(horizontal: 70, vertical: 8),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.initial == null ? 'قضية جديدة' : 'تعديل القضية',
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: kInk),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          chip('بموعد وتذكير', timed,
                              () => setState(() => timed = true)),
                          chip('بدون موعد', !timed,
                              () => setState(() => timed = false)),
                        ],
                      ),
                      if (timed) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: outline,
                                onPressed: pickDate,
                                child: Text(ar(
                                    '${date.year}/${date.month}/${date.day}')),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                style: outline,
                                onPressed: pickTime,
                                child: Text(fmtTime(when)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final r in ['once', 'daily', 'weekly', 'monthly'])
                              chip(repeatName(r), repeat == r,
                                  () => setState(() => repeat = r)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 112,
                        child: Center(
                          child: FittedBox(
                            child: NoteCard(n: preview(), linking: false),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 40,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final s in kShapes)
                              Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(end: 6),
                                child: ChoiceChip(
                                  label: Text(
                                    shapeName(s),
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: shape == s ? kPaper : kInk),
                                  ),
                                  selected: shape == s,
                                  showCheckmark: false,
                                  visualDensity: VisualDensity.compact,
                                  selectedColor: kInk,
                                  backgroundColor: kPaper,
                                  onSelected: (_) => setState(() => shape = s),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final c in kNoteColors)
                            GestureDetector(
                              onTap: () => setState(() => color = c.toARGB32()),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: c,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: cur == c
                                        ? kInk
                                        : const Color(0xFF8B7355),
                                    width: cur == c ? 3 : 1,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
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
                  child: Text(
                      widget.initial == null ? 'علّق على اللوحة' : 'حفظ'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}