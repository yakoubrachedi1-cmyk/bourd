part of 'main.dart';

class NoteEditor extends StatefulWidget {
  final NoteData? initial;
  const NoteEditor({super.key, this.initial});
  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late final TextEditingController ctrl;
  final TextEditingController itemCtrl = TextEditingController();
  late DateTime date;
  late TimeOfDay time;
  late String repeat;
  late String shape;
  late bool timed;
  late String kind;
  late int nag;
  late Set<int> days;
  late List<DateTime> extra;
  late List<CheckItem> items;
  int? color;
  String? image;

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
    image = i?.image;
    timed = i?.hasTime ?? true;
    kind = i?.kind ?? 'note';
    nag = i?.nag ?? 0;
    days = Set<int>.from(i?.days ?? const <int>[]);
    extra = List<DateTime>.from(i?.extra ?? const <DateTime>[]);
    items = [
      for (final e in i?.items ?? const <CheckItem>[]) CheckItem(e.text, e.done)
    ];
  }

  @override
  void dispose() {
    ctrl.dispose();
    itemCtrl.dispose();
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

  Future<void> addExtra() async {
    final d = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: time);
    if (t == null) return;
    setState(() => extra.add(DateTime(d.year, d.month, d.day, t.hour, t.minute)));
  }

  Future<void> pickImage() async {
    try {
      final x = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 1000, imageQuality: 85);
      if (x == null) return;
      final dir = await getApplicationDocumentsDirectory();
      imagesDir = dir.path;
      final name = 'img_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(x.path).copy('${dir.path}/$name');
      if (mounted) setState(() => image = name);
    } catch (_) {}
  }

  void addItem() {
    final t = itemCtrl.text.trim();
    if (t.isEmpty) return;
    setState(() {
      items.add(CheckItem(t));
      itemCtrl.clear();
    });
  }

  void presetWeeks() => setState(() {
        for (var i = 1; i <= 4; i++) {
          items.add(CheckItem('الأسبوع ${ar('$i')}'));
        }
      });

  void presetDays() => setState(() {
        for (final d in kDays) {
          items.add(CheckItem(d));
        }
      });

  NoteData build0(bool forSave) {
    final isCheck = kind == 'check';
    var sh = shape;
    if (isCheck && !const ['paper', 'fold', 'index', 'ticket'].contains(sh)) {
      sh = 'paper';
    }
    final rep = timed ? repeat : 'once';
    var dd = days.toList()..sort();
    if (rep == 'days' && dd.isEmpty) dd = [date.weekday];
    final i = widget.initial;
    final t = ctrl.text.trim();
    return NoteData(
      id: i?.id ??
          (forSave
              ? DateTime.now().microsecondsSinceEpoch.toString()
              : '1234567890123456'),
      title: t.isEmpty ? 'عنوان المهمة' : t,
      when: timed ? when : DateTime.now(),
      repeat: rep,
      x: i?.x ?? 0,
      y: i?.y ?? 0,
      done: isCheck
          ? (items.isNotEmpty && items.every((e) => e.done))
          : (i?.done ?? false),
      scale: i?.scale ?? 1.0,
      shape: sh,
      color: color,
      hasTime: timed,
      days: dd,
      items: isCheck ? items : <CheckItem>[],
      image: image,
      nag: timed ? nag : 0,
      kind: kind,
      items: isCheck ? items : <CheckItem>[],
    );
  }

  void submit() {
    if (ctrl.text.trim().isEmpty) return;
    Navigator.pop(context, build0(true));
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

  Widget label(String t) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(t,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF5A4630))),
      );

  Widget panel(Widget child) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF4EBD0),
          borderRadius: BorderRadius.circular(14),
        ),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final isCheck = kind == 'check';
    final outline = OutlinedButton.styleFrom(
      foregroundColor: kInk,
      side: const BorderSide(color: Color(0xFF8B7355)),
      minimumSize: const Size(0, 44),
    );
    final cur = color != null ? Color(color!) : paperFor(timed ? repeat : 'once');
    final shapes = isCheck ? const ['paper', 'fold', 'index', 'ticket'] : kShapes;
    const deco = InputDecoration(
      filled: true,
      fillColor: kPaper,
      border: OutlineInputBorder(),
      isDense: true,
    );

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            chip('ملاحظة', !isCheck, () => setState(() => kind = 'note')),
            chip('قائمة مهام', isCheck, () => setState(() => kind = 'check')),
          ],
        ),
        label('العنوان'),
        TextField(
          controller: ctrl,
          style: const TextStyle(color: kInk, fontSize: 17),
          onChanged: (_) => setState(() {}),
          decoration: deco.copyWith(hintText: 'ما المطلوب؟ مثال: موعد مع الطبيب'),
        ),
        label('صورة (اختياري)'),
        Row(
          children: [
            OutlinedButton.icon(
              style: outline,
              onPressed: pickImage,
              icon: const Icon(Icons.image_outlined),
              label: Text(image == null ? 'اختيار صورة' : 'تغيير الصورة'),
            ),
            if (image != null) ...[
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'إزالة الصورة',
                onPressed: () => setState(() => image = null),
                icon: const Icon(Icons.delete_outline, color: kRed),
              ),
            ],
          ],
        ),
        if (isCheck) ...[
          label('المهام داخل البطاقة'),
          for (var i = 0; i < items.length; i++)
            Row(
              children: [
                const Icon(Icons.check_box_outline_blank, size: 18, color: kInk),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(items[i].text,
                      style: const TextStyle(fontSize: 14, color: kInk)),
                ),
                IconButton(
                  tooltip: 'حذف',
                  onPressed: () => setState(() => items.removeAt(i)),
                  icon: const Icon(Icons.close, size: 18, color: kInk),
                ),
              ],
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: itemCtrl,
                  style: const TextStyle(color: kInk, fontSize: 15),
                  onSubmitted: (_) => addItem(),
                  decoration: deco.copyWith(hintText: 'مهمة جديدة'),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: addItem, child: const Text('إضافة')),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                  style: outline,
                  onPressed: presetWeeks,
                  child: const Text('٤ أسابيع')),
              OutlinedButton(
                  style: outline,
                  onPressed: presetDays,
                  child: const Text('أيام الأسبوع')),
            ],
          ),
        ],
        label('الموعد'),
        Wrap(
          spacing: 8,
          children: [
            chip('بموعد وتذكير', timed, () => setState(() => timed = true)),
            chip('بدون موعد', !timed, () => setState(() => timed = false)),
          ],
        ),
        if (timed) ...[
          const SizedBox(height: 8),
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
                  child: Text(fmtTime(when)),
                ),
              ),
            ],
          ),
          label('التكرار'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final r in ['once', 'daily', 'weekly', 'monthly', 'days'])
                chip(repeatName(r), repeat == r, () => setState(() => repeat = r)),
            ],
          ),
          if (repeat == 'days') ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (var d = 1; d <= 7; d++)
                  chip(
                    kDays[d - 1],
                    days.contains(d),
                    () => setState(() {
                      if (days.contains(d)) {
                        days.remove(d);
                      } else {
                        days.add(d);
                      }
                    }),
                  ),
              ],
            ),
          ],
          label('كرّر التنبيه حتى تضع «تم»'),
          Wrap(
            spacing: 8,
            children: [
              for (final m in [0, 5, 10, 30])
                chip(m == 0 ? 'بدون' : ar('كل $m د'), nag == m,
                    () => setState(() => nag = m)),
            ],
          ),
          label('مواعيد إضافية'),
          for (var i = 0; i < extra.length; i++)
            Row(
              children: [
                const Icon(Icons.alarm, size: 18, color: kInk),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${ar('${extra[i].year}/${extra[i].month}/${extra[i].day}')}  ${fmtTime(extra[i])}',
                    style: const TextStyle(fontSize: 14, color: kInk),
                  ),
                ),
                IconButton(
                  tooltip: 'حذف',
                  onPressed: () => setState(() => extra.removeAt(i)),
                  icon: const Icon(Icons.close, size: 18, color: kInk),
                ),
              ],
            ),
          OutlinedButton.icon(
            style: outline,
            onPressed: addExtra,
            icon: const Icon(Icons.add),
            label: const Text('إضافة موعد'),
          ),
        ],
      ],
    );

    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 130,
          child: Center(
            child: FittedBox(
              child: NoteCard(n: build0(false), linking: false),
            ),
          ),
        ),
        label('الشكل'),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final s in shapes)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    label: Text(shapeName(s),
                        style: TextStyle(
                            fontSize: 12, color: shape == s ? kPaper : kInk)),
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
        label('اللون'),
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
                      color: cur == c ? kInk : const Color(0xFF8B7355),
                      width: cur == c ? 3 : 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );

    return Scaffold(
      backgroundColor: kWall,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'إغلاق',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
                Expanded(
                  child: Text(
                    widget.initial == null ? 'قضية جديدة' : 'تعديل القضية',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kRed,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: ctrl.text.trim().isEmpty ? null : submit,
                  child: Text(widget.initial == null ? 'علّق على اللوحة' : 'حفظ'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 6, child: panel(SingleChildScrollView(child: form))),
                  const SizedBox(width: 10),
                  Expanded(flex: 4, child: panel(SingleChildScrollView(child: side))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}