import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 34, this.wordmark = false});
  final double size;
  final bool wordmark;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mark = DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.primary,
        gradient: context.semanticColors.isHighContrast
            ? null
            : AppColors.brandGradient,
        boxShadow: size >= 40 ? AppShadows.hero(context) : null,
        borderRadius: BorderRadius.circular(size * .31),
      ),
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _SeedMark(scheme.onPrimary)),
      ),
    );
    if (!wordmark) return ExcludeSemantics(child: mark);
    return Wrap(
      spacing: 9,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        mark,
        Text('ZeroSampah', style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}

class _SeedMark extends CustomPainter {
  const _SeedMark(this.ink);
  final Color ink;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40, size.height / 40);
    final paint = Paint()..color = ink;
    canvas.drawPath(
      Path()
        ..moveTo(9, 27)
        ..quadraticBezierTo(8, 9, 30, 8)
        ..quadraticBezierTo(32, 25, 17, 28)
        ..quadraticBezierTo(23, 18, 27, 13)
        ..quadraticBezierTo(17, 18, 12, 30)
        ..close(),
      paint,
    );
    canvas.drawCircle(const Offset(28, 29), 2, paint);
  }

  @override
  bool shouldRepaint(_SeedMark old) => ink != old.ink;
}

/// A two-ink botanical print clipped to the edge of the card.
class BotanicalPrint extends StatelessWidget {
  const BotanicalPrint({super.key, this.light = false});
  final bool light;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      painter: _BotanicalPainter(
        light ? AppColors.green800 : AppColors.green100,
        light,
      ),
      size: Size.infinite,
    ),
  );
}

class _BotanicalPainter extends CustomPainter {
  const _BotanicalPainter(this.ink, this.light);
  final Color ink;
  final bool light;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final scale = math.min(size.height / 152, size.width / 158);
    canvas.translate(size.width - 157 * scale, size.height - 149 * scale);
    canvas.scale(scale);
    final fill = Paint()..color = ink.withValues(alpha: light ? .17 : .14);
    final line = Paint()
      ..color = ink.withValues(alpha: light ? .72 : .29)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.25;
    void leaf(double x, double y, double angle, double length, double width) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final blade = Path()
        ..moveTo(0, 0)
        ..cubicTo(-width, -length * .35, -width * .6, -length * .7, 0, -length)
        ..cubicTo(width * .75, -length * .66, width, -length * .3, 0, 0)
        ..close();
      canvas.drawPath(blade, fill);
      canvas.drawPath(blade, line);
      canvas.drawLine(Offset.zero, Offset(0, -length * .92), line);
      for (var i = 1; i <= 5; i++) {
        final t = i / 7;
        final w = width * math.sin(t * math.pi) * .55;
        canvas.drawLine(
          Offset(0, -length * t),
          Offset(-w, -length * t - 5),
          line,
        );
        canvas.drawLine(
          Offset(0, -length * t),
          Offset(w, -length * t - 6),
          line,
        );
      }
      canvas.restore();
    }

    canvas.drawPath(
      Path()
        ..moveTo(59, 162)
        ..quadraticBezierTo(84, 92, 143, 20),
      line,
    );
    leaf(79, 119, -.77, 67, 19);
    leaf(86, 104, 1.13, 68, 20);
    leaf(101, 82, -.56, 63, 17);
    leaf(113, 65, 1.01, 51, 15);
    leaf(127, 43, .51, 47, 13);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BotanicalPainter old) =>
      ink != old.ink || light != old.light;
}

class HeroSummaryCard extends StatelessWidget {
  const HeroSummaryCard({
    super.key,
    this.eyebrow,
    required this.title,
    this.metric,
    this.metricBadge,
    this.subtitle,
    this.footer,
    this.gold = false,
    this.botanicalAccent = false,
  });
  final String? eyebrow, metric, subtitle;
  final String title;
  final Widget? metricBadge;
  final Widget? footer;
  final bool gold, botanicalAccent;
  @override
  Widget build(BuildContext context) {
    final c = context.semanticColors;
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onPrimary;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: gold ? c.onRewardGoldContainer : AppColors.green900,
        gradient: c.isHighContrast
            ? null
            : gold
            ? AppColors.goldGradient
            : AppColors.heroGradient,
        borderRadius: AppRadius.circular(AppRadius.lg),
        boxShadow: AppShadows.hero(context),
      ),
      child: Stack(
        children: [
          if (botanicalAccent && !c.isHighContrast)
            const Positioned(
              right: 0,
              bottom: 0,
              width: 158,
              height: 156,
              child: BotanicalPrint(),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null) ...[
                  Text(
                    eyebrow!,
                    style: theme.textTheme.labelMedium!.copyWith(color: ink),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  title,
                  style: theme.textTheme.headlineMedium!.copyWith(color: ink),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodyMedium!.copyWith(color: ink),
                  ),
                ],
                if (metric != null) ...[
                  const SizedBox(height: 3),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        Text(
                          metric!,
                          style: theme.textTheme.displaySmall!.copyWith(
                            color: ink,
                          ),
                        ),
                        ?metricBadge,
                      ],
                    ),
                  ),
                ],
                if (footer != null) ...[const SizedBox(height: 14), footer!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
