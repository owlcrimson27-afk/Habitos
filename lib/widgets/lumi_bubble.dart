import 'dart:math' as math;

import 'package:flutter/material.dart';

class LumiBubble extends StatelessWidget {
  const LumiBubble({super.key, required this.message, this.onTap});
  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20), onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFFEAF2E4), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFD2E3C8))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(
            width: 44,
            height: 44,
            child: CustomPaint(painter: _LumiSprite()),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('LUMI · Tu guía', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF24452F))),
            const SizedBox(height: 4), Text(message, style: const TextStyle(height: 1.35)),
          ])),
        ]),
      ),
    );
  }
}

class _LumiSprite extends CustomPainter {
  const _LumiSprite();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, size.width * .48, Paint()..color = const Color(0xFFD6E9C8));
    final wing = Paint()..color = const Color(0x99FFFFFF);
    canvas.drawOval(Rect.fromCenter(center: center.translate(-10, 1), width: 15, height: 23), wing);
    canvas.drawOval(Rect.fromCenter(center: center.translate(10, 1), width: 15, height: 23), wing);
    canvas.drawCircle(center.translate(0, -5), 7, Paint()..color = const Color(0xFFFFE2AD));
    canvas.drawOval(Rect.fromCenter(center: center.translate(0, 9), width: 13, height: 17), Paint()..color = const Color(0xFF56845C));
    canvas.drawCircle(center.translate(-2.5, -5), 1, Paint()..color = const Color(0xFF173A2E));
    canvas.drawCircle(center.translate(2.5, -5), 1, Paint()..color = const Color(0xFF173A2E));
    final star = Paint()..color = const Color(0xFFD2A84F);
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final radius = i.isEven ? 4.0 : 1.7;
      final angle = -math.pi / 2 + i * math.pi / 4;
      final point = center.translate(15 + math.cos(angle) * radius, -14 + math.sin(angle) * radius);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, star);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
