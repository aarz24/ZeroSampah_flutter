import 'dart:math' as math;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import '../../../core/widgets/ui_kit.dart';
import '../user_stats_service.dart'
    show CityImpactStats, CommunityImpactStats, PersonalImpactStats, weekStart;

class ImpactTrendChart extends StatefulWidget {
  const ImpactTrendChart({
    super.key,
    required this.personal,
    required this.community,
    required this.city,
    required this.onCommunity,
  });
  final PersonalImpactStats personal;
  final CommunityImpactStats? community;
  final CityImpactStats? city;
  final VoidCallback onCommunity;
  @override
  State<ImpactTrendChart> createState() => _ImpactTrendChartState();
}

class _ImpactTrendChartState extends State<ImpactTrendChart> {
  var scope = 'Pribadi';

  @override
  Widget build(BuildContext context) {
    final p = widget.personal, group = widget.community, city = widget.city;
    final own = scope == 'Pribadi';
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(
                'Tren dampak',
                style: text.headlineMedium!.copyWith(
                  fontFamily: 'DM Serif Text',
                  fontWeight: FontWeight.w400,
                  color: colors.onSuccessContainer,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xxs,
              children: [
                for (final s in ['Pribadi', 'Komunitas', 'Banyumas'])
                  ChoiceChip(
                    label: Text(s),
                    selected: s == scope,
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadius.circular(AppRadius.xs),
                    ),
                    backgroundColor: colors.canvas,
                    selectedColor: colors.onSuccessContainer,
                    labelStyle: text.labelLarge!.copyWith(
                      color: s == scope
                          ? colors.surfaceCard
                          : colors.textPrimary,
                    ),
                    side: BorderSide(
                      color: s == scope
                          ? colors.onSuccessContainer
                          : colors.borderSubtle,
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onSelected: (_) => setState(() => scope = s),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (scope == 'Banyumas') ...[
              if (city == null)
                const Text('Rekap Banyumas belum tersedia.')
              else ...[
                Text('Total setoran Banyumas', style: text.titleSmall),
                Text(
                  formatKg(city.totalKg),
                  style: _serifFigure(text, colors.onSuccessContainer),
                ),
                const SizedBox(height: AppSpacing.sm),
                LabelValueRow(
                  label: const Text('Penyetor aktif'),
                  value: Text(
                    '${city.activeHouseholds}',
                    style: tabularNumbers(text.titleSmall!),
                  ),
                ),
                const Divider(),
                LabelValueRow(
                  label: const Text('Estimasi emisi dihindari'),
                  value: Text(
                    formatCo2e(city.co2eKg),
                    style: tabularNumbers(text.titleSmall!),
                  ),
                ),
                if (city.isDemo) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: DemoPill(label: 'Agregat simulasi'),
                  ),
                ],
              ],
            ] else if (!own && group == null)
              AppEmptyView(
                'Pilih komunitasmu',
                'Lihat dampak setoran bersama warga lain.',
                action: TextButton(
                  onPressed: widget.onCommunity,
                  child: const Text('Pilih komunitas'),
                ),
              )
            else ...[
              if (!own) ...[
                Text(group!.communityName, style: text.titleMedium),
                Text(
                  [
                    '${formatKg(group.totalCommunityKg)} terkumpul',
                    '${group.activeHouseholds} penyetor aktif',
                    if (group.currentRank > 0)
                      'Peringkat #${group.currentRank}',
                  ].join(' · '),
                  style: text.bodyMedium,
                ),
                if (group.isDemo) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: DemoPill(label: 'Agregat simulasi'),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
              ],
              _WeeklyTrend(
                primaryKg: own ? p.weeklyOrganicKg : group!.weeklyKgTrend,
                recycledKg: own ? p.weeklyRecyclableKg : null,
                streak: own ? p.weeklyStreak : 0,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Headline weights share the passbook serif used for figures across Beranda.
TextStyle _serifFigure(TextTheme text, Color color) =>
    tabularNumbers(text.displaySmall!).copyWith(
      fontFamily: 'DM Serif Text',
      fontSize: 34,
      fontWeight: FontWeight.w400,
      letterSpacing: -.5,
      height: 1.1,
      color: color,
    );

typedef _Week = ({String label, double base, double recycled});

extension on _Week {
  double get total => base + recycled;
}

class _WeeklyTrend extends StatelessWidget {
  const _WeeklyTrend({
    required this.primaryKg,
    this.recycledKg,
    required this.streak,
  });
  // The primary series is organic weight for a resident and total weight for a community.
  final List<double> primaryKg;
  final List<double>? recycledKg;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final weeks = [
      for (var i = 0; i < 7; i++)
        (
          label: switch (6 - i) {
            0 => 'Minggu ini',
            1 => 'Minggu lalu',
            final n => '$n minggu lalu',
          },
          base: primaryKg.elementAtOrNull(i) ?? 0.0,
          recycled: recycledKg?.elementAtOrNull(i) ?? 0.0,
        ),
    ];
    final peak = weeks.map((week) => week.total).reduce(math.max);
    if (peak == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Text(
          'Belum ada setoran tercatat dalam tujuh minggu terakhir.',
          style: text.bodyMedium,
        ),
      );
    }
    final latest = weeks.last;
    final prior = weeks[weeks.length - 2];
    final power = math.pow(10, (math.log(peak) / math.ln10).floor()).toDouble();
    final ceiling =
        const [
          1,
          2,
          4,
          6,
          8,
          10,
        ].firstWhere((step) => step * power >= peak, orElse: () => 10) *
        power;
    final axisStyle = tabularNumbers(
      text.labelSmall!,
    ).copyWith(color: colors.textMuted);
    final tickHeight =
        MediaQuery.textScalerOf(context).scale(axisStyle.fontSize!) *
        (axisStyle.height ?? 1.35);
    final plotHeight = 96 + tickHeight;
    // The weekly totals roll over at midnight on Monday in Banyumas (WIB).
    final monday = weekStart(DateTime.now()).add(const Duration(hours: 7));
    String tick(double value) => value
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'\.?0+$'), '')
        .replaceAll('.', ',');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: formatKg(latest.total),
                style: _serifFigure(text, colors.onSuccessContainer),
              ),
              TextSpan(text: ' minggu ini', style: text.bodyMedium),
            ],
          ),
        ),
        Text(
          [
            'Minggu lalu ${formatKg(prior.total)}',
            if (streak > 0) '$streak minggu beruntun',
          ].join(' · '),
          style: tabularNumbers(text.bodySmall!),
        ),
        Semantics(
          container: true,
          image: true,
          label:
              'Berat setoran selama 7 minggu, skala 0 sampai ${tick(ceiling)} kg. Nilai tertinggi ${formatKg(peak)}.',
          excludeSemantics: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: plotHeight,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${tick(ceiling)} kg', style: axisStyle),
                    Text(tick(ceiling / 2), style: axisStyle),
                    Text('0', style: axisStyle),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: plotHeight,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: tickHeight / 2),
                        child: CustomPaint(
                          painter: _WeeklyBars(weeks, ceiling, colors),
                        ),
                      ),
                    ),
                    LayoutBuilder(
                      builder: (context, bounds) {
                        if (bounds.maxWidth <
                            MediaQuery.textScalerOf(context).scale(300)) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  weeks.first.label,
                                  style: axisStyle,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  weeks.last.label,
                                  style: axisStyle,
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            for (var index = 0; index < weeks.length; index++)
                              Expanded(
                                child: Text(
                                  formatTanggal(
                                    monday.subtract(
                                      Duration(days: 7 * (6 - index)),
                                    ),
                                  ).split(' ').take(2).join(' '),
                                  style: axisStyle,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xxs,
          children: [
            _Legend(
              recycledKg == null ? 'Total setoran' : 'Organik',
              colors.chartOrganic,
            ),
            if (recycledKg != null)
              _Legend('Daur ulang', colors.chartInorganic, patterned: true),
          ],
        ),
        const Divider(),
        Semantics(
          container: true,
          explicitChildNodes: true,
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text('Rincian per minggu', style: text.titleMedium),
            children: [
              for (final week in weeks.reversed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Semantics(
                    container: true,
                    excludeSemantics: true,
                    label: [
                      week.label,
                      'Total ${formatKg(week.total)}',
                      if (recycledKg != null)
                        'Organik ${formatKg(week.base)}. Daur ulang ${formatKg(week.recycled)}',
                    ].join('. '),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.xxs,
                      children: [
                        LabelValueRow(
                          label: Text(week.label, style: text.titleSmall),
                          value: Text(
                            formatKg(week.total),
                            style: tabularNumbers(text.titleSmall!),
                          ),
                        ),
                        if (recycledKg != null)
                          Text(
                            'Organik ${formatKg(week.base)} • Daur ulang ${formatKg(week.recycled)}',
                            style: text.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeeklyBars extends CustomPainter {
  const _WeeklyBars(this.weeks, this.peak, this.colors);
  final List<_Week> weeks;
  final double peak;
  final AppSemanticColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = colors.borderSubtle
      ..strokeWidth = colors.borderWidth;
    final fill = Paint();
    final hatch = Paint()
      ..color = colors.surfaceCard
      ..strokeWidth = 1.5;
    final bottom = size.height - grid.strokeWidth / 2;
    final height = bottom - grid.strokeWidth / 2;
    for (final y in [bottom, bottom - height / 2, bottom - height]) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final slot = size.width / weeks.length;
    final barWidth = math.min(slot * .60, 36.0);
    for (var i = 0; i < weeks.length; i++) {
      final week = weeks[i];
      if (week.total == 0) continue;
      final left = slot * (i + .5) - barWidth / 2;
      final top = bottom - height * week.total / peak;
      final bar = Rect.fromLTRB(left, top, left + barWidth, bottom);
      const corner = Radius.circular(AppSpacing.xxs);
      canvas.save();
      canvas.clipRRect(
        RRect.fromRectAndCorners(bar, topLeft: corner, topRight: corner),
      );
      canvas.drawRect(bar, fill..color = colors.chartOrganic);
      if (week.recycled > 0) {
        final recycled = Rect.fromLTWH(
          left,
          top,
          barWidth,
          height * week.recycled / peak,
        );
        canvas.clipRect(recycled);
        canvas.drawRect(recycled, fill..color = colors.chartInorganic);
        for (
          var x = left - recycled.height;
          x < recycled.right;
          x += AppSpacing.xs
        ) {
          canvas.drawLine(
            Offset(x, recycled.bottom),
            Offset(x + recycled.height, top),
            hatch,
          );
        }
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_WeeklyBars old) =>
      colors != old.colors || peak != old.peak || !listEquals(weeks, old.weeks);
}

class _Legend extends StatelessWidget {
  const _Legend(this.label, this.color, {this.patterned = false});
  final String label;
  final Color color;
  final bool patterned;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      Icon(
        patterned ? Icons.texture_rounded : Icons.square_rounded,
        color: color,
        size: 16,
      ),
      Flexible(
        child: Text(label, style: Theme.of(context).textTheme.bodySmall),
      ),
    ],
  );
}
