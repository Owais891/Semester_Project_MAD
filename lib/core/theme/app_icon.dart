import 'dart:math' as math;

import 'package:flutter/material.dart';

enum AppIconType {
  home,
  favorite,
  cart,
  orders,
  profile,
  location,
  search,
  tune,
  bag,
  star,
  arrow,
  add,
}

class AppIcon extends StatelessWidget {
  const AppIcon(
    this.type, {
    super.key,
    required this.size,
    required this.color,
  });

  final AppIconType type;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _AppIconPainter(type, color),
      ),
    );
  }
}

class _AppIconPainter extends CustomPainter {
  _AppIconPainter(this.type, this.color);

  final AppIconType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.09
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (type) {
      case AppIconType.home:
        final w = size.width;
        final h = size.height;
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.12, h * 0.48)
            ..lineTo(w * 0.50, h * 0.16)
            ..lineTo(w * 0.88, h * 0.48)
            ..lineTo(w * 0.88, h * 0.86)
            ..lineTo(w * 0.58, h * 0.86)
            ..lineTo(w * 0.58, h * 0.62)
            ..lineTo(w * 0.42, h * 0.62)
            ..lineTo(w * 0.42, h * 0.86)
            ..lineTo(w * 0.12, h * 0.86)
            ..close(),
          paint,
        );
      case AppIconType.favorite:
        final path = Path()
          ..moveTo(size.width * 0.50, size.height * 0.88)
          ..cubicTo(
            size.width * 0.44,
            size.height * 0.82,
            size.width * 0.14,
            size.height * 0.62,
            size.width * 0.14,
            size.height * 0.36,
          )
          ..cubicTo(
            size.width * 0.14,
            size.height * 0.20,
            size.width * 0.28,
            size.height * 0.12,
            size.width * 0.40,
            size.height * 0.18,
          )
          ..cubicTo(
            size.width * 0.46,
            size.height * 0.21,
            size.width * 0.50,
            size.height * 0.28,
            size.width * 0.50,
            size.height * 0.28,
          )
          ..cubicTo(
            size.width * 0.50,
            size.height * 0.28,
            size.width * 0.54,
            size.height * 0.21,
            size.width * 0.60,
            size.height * 0.18,
          )
          ..cubicTo(
            size.width * 0.72,
            size.height * 0.12,
            size.width * 0.86,
            size.height * 0.20,
            size.width * 0.86,
            size.height * 0.36,
          )
          ..cubicTo(
            size.width * 0.86,
            size.height * 0.62,
            size.width * 0.56,
            size.height * 0.82,
            size.width * 0.50,
            size.height * 0.88,
          );
        canvas.drawPath(path, paint);
      case AppIconType.cart:
        canvas.drawLine(
          Offset(size.width * 0.12, size.height * 0.22),
          Offset(size.width * 0.24, size.height * 0.22),
          paint,
        );
        canvas.drawLine(
          Offset(size.width * 0.24, size.height * 0.22),
          Offset(size.width * 0.34, size.height * 0.72),
          paint,
        );
        canvas.drawLine(
          Offset(size.width * 0.34, size.height * 0.72),
          Offset(size.width * 0.78, size.height * 0.72),
          paint,
        );
        canvas.drawLine(
          Offset(size.width * 0.78, size.height * 0.72),
          Offset(size.width * 0.88, size.height * 0.36),
          paint,
        );
        canvas.drawLine(
          Offset(size.width * 0.88, size.height * 0.36),
          Offset(size.width * 0.28, size.height * 0.36),
          paint,
        );
        canvas.drawCircle(
          Offset(size.width * 0.38, size.height * 0.86),
          size.width * 0.05,
          fill,
        );
        canvas.drawCircle(
          Offset(size.width * 0.74, size.height * 0.86),
          size.width * 0.05,
          fill,
        );
      case AppIconType.orders:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              size.width * 0.20,
              size.height * 0.12,
              size.width * 0.60,
              size.height * 0.76,
            ),
            Radius.circular(size.width * 0.08),
          ),
          paint,
        );
        for (var i = 0; i < 3; i++) {
          final y = size.height * (0.38 + i * 0.15);
          canvas.drawLine(
            Offset(size.width * 0.34, y),
            Offset(size.width * 0.66, y),
            paint,
          );
        }
      case AppIconType.profile:
        canvas.drawCircle(
          Offset(size.width * 0.50, size.height * 0.32),
          size.width * 0.18,
          paint,
        );
        canvas.drawArc(
          Rect.fromLTWH(
            size.width * 0.20,
            size.height * 0.55,
            size.width * 0.60,
            size.height * 0.32,
          ),
          3.14,
          3.14,
          false,
          paint,
        );
      case AppIconType.location:
        canvas.drawCircle(
          Offset(size.width * 0.50, size.height * 0.42),
          size.width * 0.28,
          paint,
        );
        canvas.drawCircle(
          Offset(size.width * 0.50, size.height * 0.42),
          size.width * 0.09,
          fill,
        );
        canvas.drawLine(
          Offset(size.width * 0.50, size.height * 0.70),
          Offset(size.width * 0.50, size.height * 0.88),
          paint,
        );
      case AppIconType.search:
        canvas.drawCircle(
          Offset(size.width * 0.42, size.height * 0.42),
          size.width * 0.28,
          paint,
        );
        canvas.drawLine(
          Offset(size.width * 0.62, size.height * 0.62),
          Offset(size.width * 0.84, size.height * 0.84),
          paint,
        );
      case AppIconType.tune:
        for (var i = 0; i < 3; i++) {
          final y = size.height * (0.28 + i * 0.22);
          canvas.drawLine(
            Offset(size.width * 0.18, y),
            Offset(size.width * 0.82, y),
            paint,
          );
        }
        for (var i = 0; i < 3; i++) {
          final x = size.width * (i.isEven ? 0.38 : 0.66);
          final y = size.height * (0.28 + i * 0.22);
          canvas.drawCircle(Offset(x, y), size.width * 0.07, fill);
        }
      case AppIconType.bag:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              size.width * 0.18,
              size.height * 0.32,
              size.width * 0.64,
              size.height * 0.52,
            ),
            Radius.circular(size.width * 0.08),
          ),
          paint,
        );
        canvas.drawArc(
          Rect.fromLTWH(
            size.width * 0.34,
            size.height * 0.12,
            size.width * 0.32,
            size.height * 0.34,
          ),
          3.14,
          3.14,
          false,
          paint,
        );
      case AppIconType.star:
        final cx = size.width / 2;
        final cy = size.height / 2;
        final outer = size.width * 0.46;
        final inner = outer * 0.44;
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final radius = i.isEven ? outer : inner;
          final angle = -1.5708 + i * 3.14159 / 5;
          final x = cx + radius * math.cos(angle);
          final y = cy + radius * math.sin(angle);
          if (i == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        path.close();
        canvas.drawPath(path, fill);
      case AppIconType.arrow:
        canvas.drawLine(
          Offset(size.width * 0.20, size.height * 0.50),
          Offset(size.width * 0.78, size.height * 0.50),
          paint,
        );
        canvas.drawLine(
          Offset(size.width * 0.78, size.height * 0.50),
          Offset(size.width * 0.58, size.height * 0.30),
          paint,
        );
        canvas.drawLine(
          Offset(size.width * 0.78, size.height * 0.50),
          Offset(size.width * 0.58, size.height * 0.70),
          paint,
        );
      case AppIconType.add:
        canvas.drawLine(
          Offset(size.width * 0.50, size.height * 0.20),
          Offset(size.width * 0.50, size.height * 0.80),
          paint,
        );
        canvas.drawLine(
          Offset(size.width * 0.20, size.height * 0.50),
          Offset(size.width * 0.80, size.height * 0.50),
          paint,
        );
    }
  }
  @override
  bool shouldRepaint(covariant _AppIconPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}
