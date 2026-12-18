import 'dart:math' as math;

import 'package:flutter/material.dart';

class CoffeeBackground extends StatelessWidget {
  const CoffeeBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: CustomPaint(
      painter: _Branches(
        Theme.of(context).brightness == Brightness.dark
            ? const Color(0x26FFE2BC)
            : const Color(0xFFDCCDBC),
      ),
      child: child,
    ),
  );
}

void drawBean(Canvas canvas, Paint pen) {
  canvas.drawOval(const Rect.fromLTWH(-16, -10, 32, 20), pen);
  canvas.drawPath(
    Path()
      ..moveTo(-15, 0)
      ..cubicTo(-5, 6, 4, -6, 15, 0),
    pen,
  );
}

class _Branches extends CustomPainter {
  const _Branches(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (double top = 0; top < size.height + 120; top += 300) {
      canvas.save();
      canvas.translate(top % 600 == 0 ? size.width : 0, top);
      if (top % 600 == 0) canvas.scale(-1, 1);
      canvas.drawPath(
        Path()
          ..moveTo(-8, -16)
          ..quadraticBezierTo(36, 43, 96, 66)
          ..moveTo(38, 30)
          ..quadraticBezierTo(27, 50, 43, 85)
          ..moveTo(56, 43)
          ..quadraticBezierTo(77, 25, 120, 26),
        pen,
      );
      for (final (x, y, angle) in [
        (38.0, 33.0, 0.0),
        (34.0, 54.0, 1.15),
        (-12.0, 102.0, -0.6),
      ]) {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(angle);
        canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..cubicTo(21, -30, 62, -20, 86, 7)
            ..cubicTo(53, -4, 39, 32, 0, 0)
            ..quadraticBezierTo(35, -10, 76, 3),
          pen,
        );
        canvas.restore();
      }
      for (final center in const [
        Offset(60, 58),
        Offset(85, 74),
        Offset(59, 86),
        Offset(106, 56),
      ]) {
        canvas.drawOval(
          Rect.fromCenter(center: center, width: 23, height: 25),
          pen,
        );
      }
      canvas.translate(152, 109);
      canvas.rotate(0.6);
      drawBean(canvas, pen);
      canvas.restore();
      canvas.save();
      canvas.translate(top % 600 == 0 ? 12 : size.width - 12, top + 166);
      canvas.rotate(-0.8);
      drawBean(canvas, pen);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Branches old) => old.color != color;
}

class CoffeeCup extends CustomPainter {
  const CoffeeCup({this.logo = false, this.dark = false});
  final bool logo, dark;
  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 100;
    canvas.scale(scale);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = logo ? 6 : 1.6
      ..color = logo
          ? (dark ? const Color(0xFFFFE3AC) : const Color(0xFF321B11))
          : const Color(0x886E410D);
    final bowl = Path()
      ..moveTo(13, 47)
      ..cubicTo(18, 100, 76, 100, 81, 47)
      ..close();
    if (logo) canvas.drawPath(bowl, Paint()..color = const Color(0xFFFFD94F));
    canvas.drawPath(bowl, pen);
    canvas.drawPath(
      Path()
        ..moveTo(81, 51)
        ..cubicTo(103, 44, 98, 72, 73, 69)
        ..moveTo(39, 34)
        ..cubicTo(23, 14, 59, 20, 46, 3)
        ..moveTo(53, 34)
        ..cubicTo(37, 15, 74, 21, 60, 4),
      pen,
    );
    if (logo) {
      canvas.drawLine(const Offset(10, 88), const Offset(82, 88), pen);
    } else {
      canvas.drawOval(const Rect.fromLTWH(13, 42, 68, 10), pen);
      canvas.drawPath(
        Path()
          ..moveTo(26, 76)
          ..cubicTo(-55, 91, 125, 107, 94, 82)
          ..quadraticBezierTo(87, 77, 68, 76),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(CoffeeCup old) => old.logo != logo || old.dark != dark;
}

class BeanStamp extends CustomPainter {
  const BeanStamp(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.72);
    canvas.scale(size.width / 40);
    drawBean(
      canvas,
      Paint()
        ..color = color
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(BeanStamp old) => old.color != color;
}
