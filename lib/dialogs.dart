part of 'main.dart';

Future<String?> showNoteActions(
    BuildContext context, NoteData n, VoidCallback onResize) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) {
        void resize(double d) {
          n.scale = (n.scale + d).clamp(0.7, 1.8).toDouble();
          onResize();
          setSt(() {});
        }

        return Dialog(
          backgroundColor: kPaper,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 120, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  n.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold, color: kInk),
                ),
                const SizedBox(height: 4),
                Text(
                  whenLabel(n),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF7A2A1E)),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ActionBtn(
                        icon: n.done ? Icons.undo : Icons.check_circle_outline,
                        label: n.done ? 'إلغاء تم' : 'تم',
                        color: const Color(0xFF2F5D3A),
                        onTap: () => Navigator.pop(ctx, 'done'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ActionBtn(
                        icon: Icons.edit_outlined,
                        label: 'تعديل',
                        color: const Color(0xFF3B4A55),
                        onTap: () => Navigator.pop(ctx, 'edit'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ActionBtn(
                        icon: Icons.delete_outline,
                        label: 'حذف',
                        color: kRed,
                        onTap: () => Navigator.pop(ctx, 'delete'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: () => resize(-0.1),
                      tooltip: 'تصغير',
                      icon: const Icon(Icons.remove_circle_outline, color: kInk),
                    ),
                    SizedBox(
                      width: 100,
                      child: Text(
                        ar('الحجم ${(n.scale * 100).round()}%'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, color: kInk),
                      ),
                    ),
                    IconButton(
                      onPressed: () => resize(0.1),
                      tooltip: 'تكبير',
                      icon: const Icon(Icons.add_circle_outline, color: kInk),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const ActionBtn({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}