import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// The ZeroSampah mark on its forest tile, optionally with the wordmark.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 34, this.wordmark = false});
  final double size;
  final bool wordmark;
  @override
  Widget build(BuildContext context) {
    final mark = DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: size >= 40 ? AppShadows.hero(context) : null,
        borderRadius: BorderRadius.circular(size * BrandMarkPainter.tileRadius),
      ),
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: BrandMarkPainter(
            gradient: !context.semanticColors.isHighContrast,
          ),
        ),
      ),
    );
    if (!wordmark) return ExcludeSemantics(child: mark);
    // A lockup keeps one line: enlarged text shrinks the name to fit instead
    // of breaking it under the mark.
    return LayoutBuilder(
      builder: (context, constraints) {
        final name = BrandWordmark(size: size * .78);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: mark),
            SizedBox(width: size * .3),
            if (constraints.hasBoundedWidth)
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: name,
                ),
              )
            else
              name,
          ],
        );
      },
    );
  }
}

/// "ZeroSampah" set in the serif of the app's headings.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.size = 22});
  final double size;
  @override
  Widget build(BuildContext context) => Text(
    'ZeroSampah',
    style: Theme.of(context).textTheme.titleLarge!.copyWith(
      fontFamily: 'DM Serif Text',
      fontSize: size,
      fontWeight: FontWeight.w400,
      letterSpacing: -.3,
      height: 1.1,
      color: context.semanticColors.onSuccessContainer,
    ),
  );
}

enum BrandMarkFrame { none, square, rounded, circle }

/// Paints the ZeroSampah mark: a serif zero struck through by a leaf, in
/// cream and gold on forest. The leaf is cut out of the zero with a narrow
/// gap so the two shapes stay apart at launcher sizes.
///
/// The same painter renders the in-app logo and every platform icon
/// (see `tool/generate_app_icons_test.dart`).
class BrandMarkPainter extends CustomPainter {
  const BrandMarkPainter({
    this.frame = BrandMarkFrame.rounded,
    this.cornerRadius = tileRadius,
    this.inset = 0,
    this.glyphScale = 1,
    this.gradient = true,
    this.glyph = true,
    this.monochrome,
    this.shadow = false,
  });

  /// Corner radius of the in-app tile as a fraction of its side.
  static const tileRadius = .26;

  /// The background shape. [BrandMarkFrame.none] paints the glyph alone.
  final BrandMarkFrame frame;

  /// Corner radius of [BrandMarkFrame.rounded] as a fraction of the frame.
  final double cornerRadius;

  /// Empty margin around the frame as a fraction of the canvas side.
  final double inset;

  /// Size of the 100-unit design box relative to the frame.
  final double glyphScale;

  /// A lit forest gradient, or flat forest for high contrast.
  final bool gradient;

  /// False paints only the background, as for an adaptive icon layer.
  final bool glyph;

  /// Paints the glyph alone in this single ink, as for themed icons.
  final Color? monochrome;

  /// A soft drop shadow under the frame, as macOS icons have.
  final bool shadow;

  static final _geometry = _MarkGeometry();

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    final area = Offset.zero & Size.square(side);
    final framed = area.deflate(side * inset);
    if (frame != BrandMarkFrame.none && monochrome == null) {
      final outline = switch (frame) {
        BrandMarkFrame.square => Path()..addRect(framed),
        BrandMarkFrame.circle => Path()..addOval(framed),
        _ =>
          Path()..addRRect(
            RRect.fromRectAndRadius(
              framed,
              Radius.circular(framed.width * cornerRadius),
            ),
          ),
      };
      if (shadow) {
        canvas.drawPath(
          outline.shift(Offset(0, framed.width * .012)),
          Paint()
            ..color = const Color(0x4D000000)
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              framed.width * .012,
            ),
        );
      }
      final paint = Paint()..color = AppColors.brandForest;
      if (gradient) paint.shader = AppColors.markGradient.createShader(framed);
      canvas.drawPath(outline, paint);
    }
    if (glyph) {
      final box = framed.width * glyphScale;
      canvas.translate(
        framed.left + (framed.width - box) / 2,
        framed.top + (framed.height - box) / 2,
      );
      canvas.scale(box / 100);
      _paintGlyph(canvas);
    }
    canvas.restore();
  }

  void _paintGlyph(Canvas canvas) {
    final g = _geometry;
    const box = Rect.fromLTWH(0, 0, 100, 100);
    final ink = monochrome;
    final cut = Paint()
      ..blendMode = BlendMode.dstOut
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    Paint stem(Color color) => Paint()
      ..color = color
      ..strokeWidth = _MarkGeometry.stemWidth
      ..strokeCap = StrokeCap.round;

    // The zero, with the leaf and its stem cut out of it.
    canvas.saveLayer(box, Paint());
    canvas.drawPath(g.zero, Paint()..color = ink ?? AppColors.brandCream);
    canvas.drawPath(g.leaf, Paint()..blendMode = BlendMode.dstOut);
    canvas.drawPath(g.leaf, cut..strokeWidth = 2 * _MarkGeometry.gap);
    canvas.drawLine(
      _MarkGeometry.stemStart,
      _MarkGeometry.stemEnd,
      cut..strokeWidth = _MarkGeometry.stemWidth + 2 * _MarkGeometry.gap,
    );
    canvas.restore();

    if (ink != null) {
      // One ink: the midrib is cut through the leaf instead of drawn on it.
      canvas.saveLayer(box, Paint());
      canvas.drawLine(
        _MarkGeometry.stemStart,
        _MarkGeometry.stemEnd,
        stem(ink),
      );
      canvas.drawPath(g.leaf, Paint()..color = ink);
      canvas.drawPath(g.rib, cut..strokeWidth = 1.6);
      canvas.restore();
      return;
    }
    canvas.drawLine(
      _MarkGeometry.stemStart,
      _MarkGeometry.stemEnd,
      stem(AppColors.brandGoldDeep),
    );
    // The lit half fills the whole leaf first so no seam shows at the midrib.
    canvas.drawPath(g.leaf, Paint()..color = AppColors.brandGold);
    canvas.drawPath(g.shade, Paint()..color = AppColors.brandGoldDeep);
    canvas.drawPath(
      g.rib,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _MarkGeometry.ribWidth
        ..strokeCap = StrokeCap.round
        ..color = AppColors.brandForest.withValues(alpha: .55),
    );
  }

  @override
  bool shouldRepaint(BrandMarkPainter old) =>
      frame != old.frame ||
      cornerRadius != old.cornerRadius ||
      inset != old.inset ||
      glyphScale != old.glyphScale ||
      gradient != old.gradient ||
      glyph != old.glyph ||
      monochrome != old.monochrome ||
      shadow != old.shadow;
}

/// Outlines of the mark in a 100 × 100 design box.
class _MarkGeometry {
  _MarkGeometry() {
    final outer = _superellipse(23, 31, 2.15);
    final inner = _superellipse(11.5, 25.6, 2.4);
    zero = Path()
      ..fillType = PathFillType.evenOdd
      ..addPolygon(outer, true)
      ..addPolygon(inner, true);

    // A lanceolate leaf along a slightly bowed spine from base to tip.
    const base = stemStart, tip = Offset(75, 21);
    const width = 18.0, bend = 3.4, fullness = .62, asymmetry = .12;
    const steps = 120;
    final span = tip - base;
    final along = span / span.distance;
    final normal = Offset(-along.dy, along.dx);
    final lit = <Offset>[], shaded = <Offset>[], spine = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final centre = base + span * t + normal * (4 * bend * t * (1 - t));
      final swell = math.max(0.0, math.sin(math.pi * math.pow(t, fullness)));
      final half = width / 2 * math.pow(swell, 1.1);
      shaded.add(centre + normal * (half * (1 + asymmetry)));
      lit.add(centre - normal * (half * (1 - asymmetry)));
      spine.add(centre);
    }
    leaf = Path()..addPolygon([...shaded, ...lit.reversed], true);
    shade = Path()..addPolygon([...shaded, ...spine.reversed], true);
    // The midrib stops short of the base and well short of the tip.
    rib = Path()
      ..addPolygon(spine.sublist(steps ~/ 30, steps * 9 ~/ 10 + 1), false);
  }

  static const stemStart = Offset(33, 72);
  static const stemEnd = Offset(25.5, 81);
  static const stemWidth = 3.2;
  static const ribWidth = 1.1;

  /// Clearance between the leaf and the zero.
  static const gap = 3.0;

  late final Path zero, leaf, shade, rib;

  static List<Offset> _superellipse(double a, double b, double n) {
    const steps = 360;
    double bulge(double v) => v.sign * math.pow(v.abs(), 2 / n).toDouble();
    return [
      for (var i = 0; i < steps; i++)
        Offset(
          50 + a * bulge(math.cos(2 * math.pi * i / steps)),
          50 + b * bulge(math.sin(2 * math.pi * i / steps)),
        ),
    ];
  }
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
