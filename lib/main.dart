import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const BoardApp());
}

class BoardApp extends StatelessWidget {
  const BoardApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const BoardScreen(),
    );
  }
}

class BoardScreen extends StatelessWidget {
  const BoardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14100C),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: const Color(0xFF5C3A1E),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFB98B5C),
              border: Border.all(color: const Color(0xFF2E1B0C), width: 2),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 60,
                  top: 40,
                  child: Transform.rotate(
                    angle: -0.05,
                    child: const Note(
                      title: 'اجتماع الفريق',
                      time: 'اليوم · ٠٩:٠٠ ص',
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

class Note extends StatelessWidget {
  final String title;
  final String time;
  const Note({super.key, required this.title, required this.time});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
      decoration: const BoxDecoration(
        color: Color(0xFFF4EBD0),
        boxShadow: [
          BoxShadow(
              color: Color(0x73000000), blurRadius: 10, offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(time,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7A2A1E))),
          const SizedBox(height: 4),
          Text(title,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2A2118))),
        ],
      ),
    );
  }
}
