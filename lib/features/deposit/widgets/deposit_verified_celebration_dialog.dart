import 'package:flutter/material.dart';
import '../../../core/widgets/ui_kit.dart';
import '../deposit_models.dart';

class DepositVerifiedCelebrationDialog extends StatelessWidget {
  const DepositVerifiedCelebrationDialog({
    super.key,
    required this.ticket,
    required this.communityName,
  });
  final DepositTicket ticket;
  final String communityName;
  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(16),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: AppRadius.circular(AppRadius.xl),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _VerifiedHeader(points: ticket.totalPoints),
            Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  ResponsiveMetricGrid(
                    children: [
                      StatTile(
                        'Nilai tabungan',
                        formatRupiah(ticket.totalRp),
                        Icons.savings_outlined,
                        tone: StatusTone.success,
                      ),
                      StatTile(
                        'Berat terverifikasi',
                        formatKg(ticket.totalWeightKg),
                        Icons.scale_outlined,
                      ),
                      StatTile(
                        'Estimasi CO₂e',
                        formatKg(ticket.totalCo2eKg),
                        Icons.eco_outlined,
                        tone: StatusTone.info,
                      ),
                      StatTile(
                        communityName,
                        '+${formatKg(ticket.totalWeightKg)}',
                        Icons.groups_outlined,
                      ),
                    ],
                  ),
                  if (ticket.isDemo)
                    const Align(
                      alignment: Alignment.center,
                      child: DemoPill(label: 'Transaksi simulasi'),
                    ),
                  GradientButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Lanjutkan aksi baik'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _VerifiedHeader extends StatelessWidget {
  const _VerifiedHeader({required this.points});
  final int points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onPrimary;
    final highContrast = context.semanticColors.isHighContrast;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        gradient: highContrast ? null : AppColors.heroGradient,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!highContrast)
            const Positioned(
              right: 0,
              bottom: 0,
              width: 124,
              height: 130,
              child: BotanicalPrint(),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              spacing: AppSpacing.sm,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: .8, end: 1),
                  duration: AppMotion.effectiveDuration(
                    context,
                    AppMotion.normal,
                  ),
                  curve: AppMotion.curve,
                  builder: (_, value, child) =>
                      Transform.scale(scale: value, child: child),
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: ink.withValues(alpha: .12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ink.withValues(alpha: highContrast ? 1 : .65),
                      ),
                    ),
                    child: Icon(Icons.check_rounded, size: 38, color: ink),
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text(
                    'Setoran terverifikasi!',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall!.copyWith(color: ink),
                  ),
                ),
                StatusBadge(
                  '+${formatPoints(points)}',
                  Icons.stars_rounded,
                  tone: StatusTone.gold,
                ),
                Text(
                  points > 0
                      ? 'Poin ditambahkan ke saldo poinmu.'
                      : 'Penimbangan ini sudah tercatat.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium!.copyWith(color: ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
