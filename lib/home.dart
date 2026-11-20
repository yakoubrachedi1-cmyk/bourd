part of 'main.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<BoardData> boards = [];
  int current = 0;
  bool loaded = false;
  PageController pc = PageController();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final s2 = p.getString('bourd_v2');
    final s1 = p.getString('bourd_v1');
    try {
      if (s2 != null) {
        final j = jsonDecode(s2) as Map<String, dynamic>;
        boards = (j['boards'] as List)
            .map((e) => BoardData.fromJson(e as Map<String, dynamic>))
            .toList();
        current = (j['current'] as int?) ?? 0;
      } else if (s1 != null) {
        final j = jsonDecode(s1) as Map<String, dynamic>;
        boards = [
          BoardData.fromJson({
            'id': 'b1',
            'name': 'البيت',
            'notes': j['notes'],
            'links': j['links'],
          })
        ];
      }
    } catch (_) {}
    if (boards.isEmpty) boards = [BoardData(id: 'b1', name: 'البيت')];
    if (current < 0 || current >= boards.length) current = 0;
    pc.dispose();
    pc = PageController(initialPage: current);
    if (mounted) setState(() => loaded = true);
    await initNotifications();
    for (final b in boards) {
      for (final n in b.notes) {
        await scheduleNote(n);
      }
    }
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      'bourd_v2',
      jsonEncode({
        'boards': boards.map((b) => b.toJson()).toList(),
        'current': current,
      }),
    );
  }

  double pageValue() {
    try {
      if (pc.hasClients) {
        final p = pc.page;
        if (p != null) return p;
      }
    } catch (_) {}
    return current.toDouble();
  }

  void jumpSoon(int i, {bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !pc.hasClients) return;
      if (animate) {
        pc.animateToPage(
          i,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutQuart,
        );
      } else {
        pc.jumpToPage(i);
      }
    });
  }

  Future<String?> askName(String title, String initial) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: const Color(0xFFF4EBD0),
        title: Text(title),
        content: TextField(
          controller: c,
          autofocus: true,
          style: const TextStyle(color: kInk, fontSize: 17),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: kRed, foregroundColor: Colors.white),
            onPressed: () {
              final t = c.text.trim();
              if (t.isNotEmpty) Navigator.pop(ctx, t);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Future<void> boardMenu() async {
    final b = boards[current];
    final a = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(b.name),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'new'),
            child: const Text('لوحة جديدة'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 'rename'),
            child: const Text('إعادة تسمية اللوحة'),
          ),
          if (boards.length > 1)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, 'delete'),
              child: const Text('حذف هذه اللوحة'),
            ),
        ],
      ),
    );
    if (!mounted) return;
    if (a == 'new') {
      final name = await askName('اسم اللوحة الجديدة', '');
      if (name == null || !mounted) return;
      setState(() {
        boards.add(BoardData(
            id: DateTime.now().microsecondsSinceEpoch.toString(), name: name));
        current = boards.length - 1;
      });
      save();
      jumpSoon(current);
    } else if (a == 'rename') {
      final name = await askName('اسم اللوحة', b.name);
      if (name == null || !mounted) return;
      setState(() => b.name = name);
      save();
    } else if (a == 'delete') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFFF4EBD0),
          title: Text('حذف «${b.name}» بكل ما فيها؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: kRed, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      for (final n in b.notes) {
        cancelNote(n);
      }
      setState(() {
        boards.remove(b);
        if (current >= boards.length) current = boards.length - 1;
      });
      save();
      jumpSoon(current, animate: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded) {
      return const Scaffold(backgroundColor: Color(0xFF14100C));
    }
    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      body: Stack(
        children: [
          PageView.builder(
            controller: pc,
            itemCount: boards.length,
            onPageChanged: (i) {
              setState(() => current = i);
              save();
            },
            itemBuilder: (context, i) {
              final b = boards[i];
              return AnimatedBuilder(
                animation: pc,
                builder: (context, child) {
                  final t = (pageValue() - i).abs().clamp(0.0, 1.0).toDouble();
                  return Opacity(
                    opacity: 1 - 0.4 * t,
                    child: Transform.scale(scale: 1 - 0.06 * t, child: child),
                  );
                },
                child: BoardView(
                  key: ValueKey(b.id),
                  board: b,
                  onChanged: save,
                  onPlateTap: boardMenu,
                ),
              );
            },
          ),
          Positioned(
            bottom: 23,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < boards.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == current ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: i == current
                            ? const Color(0xFFE0BC63)
                            : const Color(0xFF8F6236),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}