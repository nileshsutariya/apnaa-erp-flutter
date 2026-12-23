import 'package:flutter/material.dart';

/// Apnaa ERP — Minimal geometric delta "A" emblem matching the web app.
class ApnaaBrandMark extends StatelessWidget {
  final double size;

  const ApnaaBrandMark({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ApnaaMarkPainter()),
    );
  }
}

class _ApnaaMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 40.0;
    final sy = size.height / 40.0;

    final bgRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(9.5 * sx),
    );
    canvas.drawRRect(bgRect, Paint()..color = const Color(0xFF0F172A));

    final borderRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5 * sx, 0.5 * sy, 39 * sx, 39 * sy),
      Radius.circular(9.0 * sx),
    );
    canvas.drawRRect(
      borderRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * sx
        ..color = Colors.white.withOpacity(0.10),
    );

    // Pure white symmetric architectural A arch
    final arch = Path()
      ..moveTo(9 * sx, 29.8 * sy)
      ..lineTo(17.8 * sx, 9.6 * sy)
      ..lineTo(22.2 * sx, 9.6 * sy)
      ..lineTo(31 * sx, 29.8 * sy)
      ..lineTo(25.3 * sx, 29.8 * sy)
      ..lineTo(20 * sx, 16.5 * sy)
      ..lineTo(14.7 * sx, 29.8 * sy)
      ..close();
    canvas.drawPath(arch, Paint()..color = Colors.white);

    // Royal blue upward delta
    final delta = Path()
      ..moveTo(20 * sx, 22 * sy)
      ..lineTo(23.7 * sx, 29.8 * sy)
      ..lineTo(16.3 * sx, 29.8 * sy)
      ..close();
    canvas.drawPath(delta, Paint()..color = const Color(0xFF3B82F6));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ApnaaBrandLogo extends StatelessWidget {
  final double size;
  final bool light;

  const ApnaaBrandLogo({
    super.key,
    this.size = 36,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ApnaaBrandMark(size: size),
        const SizedBox(width: 10),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: size >= 36 ? 21 : 18,
              letterSpacing: -0.4,
              height: 1.0,
            ),
            children: [
              TextSpan(
                text: 'Apnaa ',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: light ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              TextSpan(
                text: 'ERP',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: light
                      ? Colors.white.withOpacity(0.65)
                      : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
