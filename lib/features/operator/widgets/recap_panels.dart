import 'package:flutter/material.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../deposit/widgets/deposit_material_picker.dart';
import 'counter_ledger.dart';
import 'counter_palette.dart';

const _weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// The day's book at the counter: the bank sampah print, the date and
/// drop-point on forest cloth, and the day's totals on a paper ledger.
class RecapHeader extends StatelessWidget {
  const RecapHeader({
    super.key,
    required this.date,
    required this.pointName,
    required this.deposits,
    required this.weightKg,
    required this.rupiah,
    this.onChangePoint,
  });

  final DateTime date;
  final String pointName;
  final int deposits, rupiah;
  final double weightKg;

  /// Offers another drop-point, as in the simulation.
  final VoidCallback? onChangePoint;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final palette = CounterPalette.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 21;
    final day =
        '${_weekdays[date.weekday - 1]}, '
        '${formatTanggal(date, shortMonth: false)}';
    final change = onChangePoint;
    return Material(
      color: colors.surfaceWarm,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!largeText)
            AspectRatio(
              aspectRatio: 2.9,
              child: Image.asset(
                'assets/images/banyumas-passbook.webp',
                fit: BoxFit.cover,
                alignment: const Alignment(0, .55),
                excludeFromSemantics: true,
              ),
            ),
          ColoredBox(
            color: palette.cloth,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: AppSpacing.xs,
                    children: [
                      if (!largeText)
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 17,
                          color: palette.gold,
                        ),
                      Expanded(
                        child: Text(
                          largeText ? 'Rekap harian' : 'REKAP HARIAN',
                          style: largeText
                              ? text.labelLarge!.copyWith(
                                  color: palette.gold,
                                  fontWeight: FontWeight.w700,
                                )
                              : counterEyebrow(context, palette.gold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Semantics(
                    header: true,
                    // Display type grows less than body text, as with
                    // Android's nonlinear font scaling, so "Operasional"
                    // still fits a 320dp phone at 200%.
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.4,
                      child: Text(
                        'Operasional hari ini',
                        style: counterSerif(context, 30, palette.paper),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _Fact(Icons.event_outlined, day, palette: palette),
                  if (change == null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    _Fact(Icons.place_outlined, pointName, palette: palette),
                  ] else ...[
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      container: true,
                      button: true,
                      label: 'Drop-point simulasi, $pointName',
                      hint: 'Ganti drop-point',
                      excludeSemantics: true,
                      onTap: change,
                      child: OutlinedButton(
                        onPressed: change,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: palette.cloth,
                          backgroundColor: palette.paper,
                          side: BorderSide.none,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppRadius.circular(AppRadius.xs),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: AppSpacing.xs,
                          children: [
                            const Icon(Icons.place_outlined, size: 17),
                            Flexible(
                              child: Text(
                                pointName,
                                style: text.labelLarge!.copyWith(
                                  color: palette.cloth,
                                ),
                              ),
                            ),
                            const Icon(Icons.expand_more, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          CounterLedger(
            figures: [
              CounterFigure(
                icon: Icons.receipt_long_outlined,
                label: 'Setoran',
                value: '$deposits',
                unit: 'tiket',
              ),
              CounterFigure(
                icon: Icons.scale_outlined,
                label: 'Berat',
                value: formatKg(weightKg, decimals: 1).split(' ').first,
                unit: 'kg',
              ),
              CounterFigure(
                icon: Icons.payments_outlined,
                label: 'Disalurkan',
                value: formatRupiah(rupiah),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label, {required this.palette});
  final IconData icon;
  final String label;
  final CounterPalette palette;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.xs,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 1),
        child: Icon(icon, size: 17, color: palette.gold),
      ),
      Expanded(
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelLarge!.copyWith(color: palette.paper),
        ),
      ),
    ],
  );
}

/// Today's verified weight by material: one bar split by material ink, then
/// a row per material with its print, weight and share.
class RecapComposition extends StatelessWidget {
  const RecapComposition({super.key, required this.weights});

  final Map<WasteStreamCategory, double> weights;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final total = weights.values.fold<double>(0, (n, kg) => n + kg);
    final rows = weights.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (rows.isEmpty || total <= 0) return const _EmptyIntake();
    int share(double kg) => (100 * kg / total).round();
    // High contrast draws every material in one ink; the gaps split the bar
    // and the rows keep its order, so the legend swatches are left out.
    final mono = colors.isHighContrast;
    return Material(
      color: colors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
      ),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              label: [
                'Komposisi ${formatKg(total)}',
                for (final e in rows) '${e.key.label} ${share(e.value)} persen',
              ].join(', '),
              excludeSemantics: true,
              child: ClipRRect(
                borderRadius: AppRadius.circular(AppRadius.pill),
                child: SizedBox(
                  height: 16,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 2,
                    children: [
                      for (final e in rows)
                        Expanded(
                          flex: (1000 * e.value / total).round().clamp(1, 1000),
                          child: ColoredBox(
                            color: mono ? colors.textPrimary : e.key.color,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final (i, e) in rows.indexed) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: colors.borderWidth,
                  color: colors.borderSubtle,
                ),
              _ShareRow(
                category: e.key,
                kg: e.value,
                share: share(e.value),
                swatch: mono ? null : e.key.color,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One material of the day: its print, name, weight and share. Enlarged
/// text moves the share under the name so the name keeps the full width.
class _ShareRow extends StatelessWidget {
  const _ShareRow({
    required this.category,
    required this.kg,
    required this.share,
    required this.swatch,
  });

  final WasteStreamCategory category;
  final double kg;
  final int share;

  /// The material's ink in the bar above, when the bar has colours.
  final Color? swatch;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final tone = swatch;
    final name = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        if (tone != null)
          // Set in a line of the name's type so the swatch centres on the
          // first line when the name wraps.
          ExcludeSemantics(
            child: Text.rich(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tone,
                    borderRadius: AppRadius.circular(3),
                  ),
                  child: const SizedBox.square(dimension: 10),
                ),
              ),
              style: text.titleSmall,
            ),
          ),
        Expanded(child: Text(category.label, style: text.titleSmall)),
      ],
    );
    final weight = Text(formatKg(kg), style: tabularNumbers(text.bodySmall!));
    final percent = Text(
      '$share%',
      style: tabularNumbers(
        counterSerif(context, 24, colors.onSuccessContainer),
      ),
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final stacked = bounds.maxWidth / scale < 200;
            return Row(
              spacing: AppSpacing.sm,
              children: [
                if (scale < 1.5)
                  CounterMaterialTile(
                    DepositMaterialImage(category, size: 40),
                    size: 48,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      name,
                      if (stacked)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          spacing: AppSpacing.xs,
                          children: [
                            Expanded(child: weight),
                            percent,
                          ],
                        )
                      else
                        weight,
                    ],
                  ),
                ),
                if (!stacked) percent,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyIntake extends StatelessWidget {
  const _EmptyIntake();

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 24;
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Belum ada setoran hari ini', style: text.titleMedium),
        const SizedBox(height: 2),
        Text(
          'Setoran terverifikasi akan masuk ke rekap lokasi ini.',
          style: text.bodySmall,
        ),
      ],
    );
    return Material(
      color: colors.surfaceWarm,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
      ),
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: largeText
            ? copy
            : Row(
                spacing: AppSpacing.sm,
                children: [
                  SizedBox(
                    width: 96,
                    height: 64,
                    child: Image.asset(
                      'assets/images/setoran-scale.webp',
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  Expanded(child: copy),
                ],
              ),
      ),
    );
  }
}

/// The counter's price board: what the drop-point pays per kilogram.
class PriceBoard extends StatelessWidget {
  const PriceBoard({
    super.key,
    required this.categories,
    required this.priceFor,
    required this.pointsFor,
    required this.onEdit,
  });

  final List<WasteStreamCategory> categories;
  final int? Function(WasteStreamCategory) priceFor, pointsFor;
  final ValueChanged<WasteStreamCategory>? onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Material(
      color: colors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, c) in categories.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: colors.borderWidth,
                indent: AppSpacing.md,
                endIndent: AppSpacing.md,
                color: colors.borderSubtle,
              ),
            _PriceRow(
              category: c,
              price: priceFor(c),
              points: pointsFor(c),
              onEdit: onEdit == null ? null : () => onEdit!(c),
            ),
          ],
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.category,
    required this.price,
    required this.points,
    required this.onEdit,
  });

  final WasteStreamCategory category;
  final int? price, points;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final rate = price;
    final reward = points;
    final amount = Text.rich(
      TextSpan(
        text: rate == null ? 'Belum diatur' : formatRupiah(rate),
        children: [
          if (rate != null)
            TextSpan(
              text: '/kg',
              style: text.labelMedium!.copyWith(color: colors.textMuted),
            ),
        ],
      ),
      style: rate == null
          ? text.bodySmall
          : tabularNumbers(
              counterSerif(context, 22, colors.onSuccessContainer),
            ),
    );
    final name = Text(
      category.label,
      style: text.titleSmall!.copyWith(fontWeight: FontWeight.w700),
    );
    final bonus = reward == null
        ? null
        : StatusBadge(
            '${formatPoints(reward)}/kg',
            Icons.toll_outlined,
            tone: StatusTone.gold,
          );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xxs,
          AppSpacing.sm,
        ),
        child: LayoutBuilder(
          builder: (context, bounds) {
            // A board wide enough sets the rates in their own column; a
            // phone puts the rate under the name so the name stays whole.
            final board = bounds.maxWidth / scale >= 420;
            return Row(
              spacing: AppSpacing.sm,
              children: [
                if (scale < 1.5)
                  CounterMaterialTile(
                    DepositMaterialImage(category, size: 40),
                    size: 48,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xxs,
                    children: [
                      name,
                      if (board)
                        ?bonus
                      else
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xxs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [amount, ?bonus],
                        ),
                    ],
                  ),
                ),
                if (board) amount,
                IconButton(
                  tooltip: 'Ubah harga ${category.label}',
                  onPressed: onEdit,
                  color: colors.onSuccessContainer,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
