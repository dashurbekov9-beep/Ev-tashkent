import 'package:flutter/material.dart';

class GoogleLogo extends StatelessWidget {
  final double size;
  const GoogleLogo({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleLogoPainter(),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final sw = size.width * 0.21;
    final r = (size.width - sw) / 2;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    Paint arcPaint(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(rect, -0.05, 1.10, false, arcPaint(const Color(0xFF4285F4)));
    canvas.drawArc(rect, 1.05, 1.35, false, arcPaint(const Color(0xFF34A853)));
    canvas.drawArc(rect, 2.40, 1.20, false, arcPaint(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, 3.60, 1.95, false, arcPaint(const Color(0xFFEA4335)));

    canvas.drawLine(
      Offset(cx, cy),
      Offset(cx + r + sw * 0.45, cy),
      arcPaint(const Color(0xFF4285F4)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}