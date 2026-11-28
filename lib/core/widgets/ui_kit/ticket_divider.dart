import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class TicketDivider extends StatelessWidget {
  const TicketDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return SizedBox(
      width: double.infinity,
      height: AppSpacing.md,
      child: CustomPaint(
        painter: _Perforation(
          colors.canvas,
          colors.borderSubtle,
          colors.borderWidth,
        ),
      ),
    );
  }
}

class _Perforation extends CustomPainter {
  const _Perforation(this.paper, this.outline, this.stroke);
  final Color paper, outline;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.height / 2;
    final fill = Paint()..color = paper;
    final line = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.clipRect(Offset.zero & size);
    for (final x in [0.0, size.width]) {
      final circle = Rect.fromCircle(
        center: Offset(x, radius),
        radius: radius - stroke / 2,
      );
      canvas.drawOval(circle, fill);
      canvas.drawArc(
        circle,
        x == 0 ? -math.pi / 2 : math.pi / 2,
        math.pi,
        false,
        line,
      );
    }
    for (var x = radius + 5; x < size.width - radius - 5; x += 10) {
      canvas.drawLine(
        Offset(x, radius),
        Offset(math.min(x + 5, size.width - radius - 5), radius),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_Perforation old) =>
      old.paper != paper || old.outline != outline || old.stroke != stroke;
}
