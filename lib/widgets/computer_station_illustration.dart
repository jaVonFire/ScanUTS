import 'package:flutter/material.dart';

class ComputerStationIllustration extends StatelessWidget {
  const ComputerStationIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(160, 130),
      painter: _ComputerStationPainter(Theme.of(context).colorScheme.primary),
    );
  }
}

class _ComputerStationPainter extends CustomPainter {
  const _ComputerStationPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 160, size.height / 130);

    final outline = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Monitor frame and screen.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(18, 4, 124, 70),
        const Radius.circular(9),
      ),
      outline,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(25, 11, 110, 53),
        const Radius.circular(6),
      ),
      outline,
    );
    canvas.drawLine(const Offset(34, 22), const Offset(42, 14), outline);
    canvas.drawLine(const Offset(41, 29), const Offset(51, 18), outline);
    canvas.drawCircle(const Offset(129, 67), 2.5, outline);

    // Monitor stand and base.
    final stand = Path()
      ..moveTo(70, 74)
      ..lineTo(67, 85)
      ..lineTo(93, 85)
      ..lineTo(90, 74);
    canvas.drawPath(stand, outline);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(60, 85, 40, 8),
        const Radius.circular(4),
      ),
      outline,
    );

    // Desk mat with keyboard and mouse.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 94, 144, 29),
        const Radius.circular(8),
      ),
      outline,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 98, 79, 19),
        const Radius.circular(4),
      ),
      outline,
    );
    for (var row = 0; row < 2; row++) {
      for (var key = 0; key < 6; key++) {
        final left = 26.0 + key * 11;
        final top = 102.0 + row * 7;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, top, 7, 4),
            const Radius.circular(1),
          ),
          outline,
        );
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(111, 98, 19, 23),
        const Radius.circular(10),
      ),
      outline,
    );
    canvas.drawLine(
      const Offset(120.5, 100),
      const Offset(120.5, 108),
      outline,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ComputerStationPainter oldDelegate) =>
      oldDelegate.color != color;
}
