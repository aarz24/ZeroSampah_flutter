import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../../deposit/deposit_models.dart';
import '../../deposit/widgets/ticket_countdown_badge.dart';
import '../../impact/impact_models.dart';

// The passbook inks shared with the podium, the featured agenda notice and
// the event dateline: forest cloth, cream paper and gold foil.
const _forest = Color(0xFF163D32);
const _paper = Color(0xFFFFF8E8);
const _gold = Color(0xFFF3D18D);

TextStyle _serif(TextStyle base, double size, Color color) =>
    tabularNumbers(base).copyWith(
      fontFamily: 'DM Serif Text',
      fontSize: size,
      fontWeight: FontWeight.w400,
      letterSpacing: -.5,
      height: 1.05,
      color: color,
    );

/// The resident's passbook: the verified weight printed on forest cloth above
/// a paper ledger with the waste savings and the points balance.
class HomeDepositSummary extends StatelessWidget {
  const HomeDepositSummary({
    super.key,
    required this.stats,
    required this.onMethodology,
    this.onSavings,
    this.onPoints,
  });

  final PersonalImpactStats stats;
  final VoidCallback onMethodology;
  final VoidCallback? onSavings, onPoints;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final points = formatPoints(stats.pointsBalance);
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
          _WeightBand(stats: stats, onMethodology: onMethodology),
          LayoutBuilder(
            builder: (context, bounds) {
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              final savings = _BalanceEntry(
                icon: Icons.savings_outlined,
                label: 'Tabungan sampah',
                value: formatRupiah(stats.rupiahBalance),
                ink: colors.onSuccessContainer,
                action: 'Lihat rincian',
                hint: 'Buka Setor QR',
                onTap: onSavings,
              );
              final balance = _BalanceEntry(
                icon: Icons.toll_outlined,
                label: 'Saldo poin',
                value: points.split(' ').first,
                unit: ' poin',
                ink: colors.onRewardGoldContainer,
                action: 'Tukar hadiah',
                hint: 'Buka katalog hadiah',
                onTap: onPoints,
              );
              if (bounds.maxWidth / scale < 300) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    savings,
                    Divider(
                      height: 1,
                      thickness: colors.borderWidth,
                      indent: AppSpacing.md,
                      endIndent: AppSpacing.md,
                      color: colors.borderSubtle,
                    ),
                    balance,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: savings),
                    VerticalDivider(
                      width: 1,
                      thickness: colors.borderWidth,
                      indent: AppSpacing.sm,
                      endIndent: AppSpacing.sm,
                      color: colors.borderSubtle,
                    ),
                    Expanded(child: balance),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WeightBand extends StatelessWidget {
  const _WeightBand({required this.stats, required this.onMethodology});

  final PersonalImpactStats stats;
  final VoidCallback onMethodology;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final cloth = colors.isHighContrast ? Colors.black : _forest;
    final paper = colors.isHighContrast ? Colors.white : _paper;
    final gold = colors.isHighContrast ? Colors.white : _gold;
    final weight = formatKg(stats.totalDivertedKg);
    final amount = weight.split(' ').first;
    final count = stats.depositsCount;
    final source = count == 0
        ? 'Belum ada setoran ditimbang'
        : 'dari $count setoran';
    return ColoredBox(
      color: cloth,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final scaler = MediaQuery.textScalerOf(context);
          final scale = scaler.scale(16) / 16;
          final roomy = bounds.maxWidth >= 520;
          final figureStyle = _serif(
            text.displayLarge!,
            scale > 1.3 ? 34 : (roomy ? 60 : 52),
            paper,
          );
          final unitStyle = text.titleLarge!.copyWith(
            color: paper,
            fontWeight: FontWeight.w600,
          );
          final figure = TextSpan(
            text: amount,
            style: figureStyle,
            children: [TextSpan(text: ' kg', style: unitStyle)],
          );
          // The print stands on the ledger edge. Leave it out when the
          // figure or enlarged text needs the full width of the band.
          final artWidth = (bounds.maxWidth * .42).clamp(0.0, 240.0);
          final measure = TextPainter(
            text: figure,
            textDirection: Directionality.of(context),
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final showArt =
              scale <= 1.3 &&
              bounds.maxWidth / scale >= 300 &&
              bounds.maxWidth - AppSpacing.lg - artWidth >=
                  measure.width + AppSpacing.xs;
          measure.dispose();
          // Spaced capitals cannot break inside "terverifikasi", so enlarged
          // text gets the plain label and the full width of the row.
          final largeText = scale > 1.3;
          final heading = Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.xs,
              0,
            ),
            child: Row(
              spacing: AppSpacing.xs,
              children: [
                if (!largeText)
                  Icon(Icons.scale_outlined, size: 17, color: gold),
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(
                      largeText ? 'Berat terverifikasi' : 'BERAT TERVERIFIKASI',
                      style: (largeText ? text.labelLarge! : text.labelMedium!)
                          .copyWith(
                            color: gold,
                            fontWeight: FontWeight.w700,
                            letterSpacing: largeText ? 0 : 1.3,
                          ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Cara menghitung',
                  onPressed: onMethodology,
                  color: paper,
                  focusColor: Colors.white24,
                  hoverColor: Colors.white10,
                  highlightColor: Colors.white24,
                  icon: const Icon(Icons.info_outline_rounded, size: 20),
                ),
              ],
            ),
          );
          final reading = Semantics(
            container: true,
            label: 'Berat terverifikasi, $weight, $source',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xxs,
                AppSpacing.xs,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(figure),
                  const SizedBox(height: AppSpacing.xs),
                  Text(source, style: text.labelLarge!.copyWith(color: paper)),
                ],
              ),
            ),
          );
          return Semantics(
            container: true,
            explicitChildNodes: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                if (!showArt)
                  reading
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(child: reading),
                      SizedBox(
                        width: artWidth,
                        height: artWidth / 1.5,
                        child: Image.asset(
                          'assets/images/setoran-scale.webp',
                          fit: BoxFit.contain,
                          alignment: Alignment.bottomRight,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BalanceEntry extends StatelessWidget {
  const _BalanceEntry({
    required this.icon,
    required this.label,
    required this.value,
    required this.ink,
    required this.action,
    required this.hint,
    this.unit,
    this.onTap,
  });

  final IconData icon;
  final String label, value, action, hint;
  final String? unit;
  final Color ink;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            spacing: AppSpacing.xs,
            children: [
              Icon(icon, size: 17, color: ink),
              Expanded(
                child: Text(
                  label,
                  style: text.labelMedium!.copyWith(color: colors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                text: value,
                children: [
                  if (unit case final unit?)
                    TextSpan(
                      text: unit,
                      style: text.titleSmall!.copyWith(color: ink),
                    ),
                ],
              ),
              maxLines: 1,
              style: _serif(text.displaySmall!, 30, ink),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                Flexible(
                  child: Text(
                    action,
                    style: text.labelMedium!.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, size: 18, color: ink),
              ],
            ),
          ],
        ],
      ),
    );
    final spoken = '$label, $value${unit ?? ''}';
    if (onTap == null) {
      return Semantics(
        container: true,
        label: spoken,
        excludeSemantics: true,
        child: content,
      );
    }
    return Semantics(
      container: true,
      button: true,
      label: spoken,
      hint: hint,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

/// The open QR ticket, or the latest weighed receipt once no QR is active.
class HomeDepositTicket extends StatelessWidget {
  const HomeDepositTicket({
    super.key,
    required this.ticket,
    required this.onOpen,
    this.now,
  });

  final DepositTicket ticket;
  final VoidCallback onOpen;

  /// Shows the remaining validity of a pending QR when provided.
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final pending = ticket.status == DepositStatus.pending;
    final status = pending ? 'Menunggu timbang' : 'Setoran terakhir';
    final action = pending ? 'Buka tiket' : 'Lihat struk';
    final weight = formatKg(
      pending ? ticket.totalEstimatedWeightKg : ticket.totalWeightKg,
    );
    final detail = pending ? 'Estimasi $weight' : weight;
    final earnings = pending
        ? const <String>[]
        : [
            formatRupiah(ticket.totalRp),
            '+${formatPoints(ticket.totalPoints)}',
          ];
    final earned = earnings.isEmpty ? null : earnings.join(' · ');
    final accent = colors.onSuccessContainer;
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 24;
    final clock = now;
    return Semantics(
      container: true,
      button: true,
      label: [
        action,
        status,
        ticket.dropPointName,
        detail,
        ...earnings,
      ].join(', '),
      excludeSemantics: true,
      onTap: onOpen,
      child: Material(
        color: pending ? colors.surfaceTinted : colors.surfaceWarm,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(AppRadius.sm),
          side: BorderSide(
            color: pending || colors.isHighContrast
                ? accent
                : colors.borderSubtle,
            width: colors.borderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                if (!largeText) _TicketGlyph(pending: pending),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status,
                        style: text.labelLarge!.copyWith(color: accent),
                      ),
                      const SizedBox(height: 2),
                      Text(ticket.dropPointName, style: text.titleMedium),
                      const SizedBox(height: AppSpacing.xxs),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          Text(detail, style: tabularNumbers(text.bodySmall!)),
                          if (earned != null)
                            Text(
                              earned,
                              style: tabularNumbers(
                                text.labelMedium!,
                              ).copyWith(color: accent),
                            ),
                        ],
                      ),
                      if (pending && clock != null) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        TicketCountdownBadge(
                          expires: ticket.expiresAt,
                          now: clock,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpacing.xxs,
                        children: [
                          Flexible(
                            child: Text(
                              action,
                              style: text.labelLarge!.copyWith(color: accent),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: accent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketGlyph extends StatelessWidget {
  const _TicketGlyph({required this.pending});
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.isHighContrast ? Colors.black : _forest,
        borderRadius: AppRadius.circular(AppRadius.xs),
      ),
      child: SizedBox.square(
        dimension: 44,
        child: Icon(
          pending ? Icons.qr_code_2_rounded : Icons.receipt_long_outlined,
          size: 26,
          color: colors.isHighContrast ? Colors.white : _paper,
        ),
      ),
    );
  }
}
