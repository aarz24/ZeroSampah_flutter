import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/user_role_provider.dart';
import '../../../core/services/points_ledger_service.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../deposit/deposit_models.dart';
import '../../deposit/deposit_service.dart';

class DemoPassbook extends ConsumerWidget {
  const DemoPassbook({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final points = ref.watch(pointsBalanceProvider);
    final now = ref.watch(depositClockProvider)();
    final pending = ref
        .watch(depositsProvider)
        .where(
          (ticket) =>
              ticket.userId == profile.id &&
              ticket.effectiveStatus(now) == DepositStatus.pending,
        )
        .length;
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Icon(Icons.menu_book_outlined, size: 16, color: colors.textMuted),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Buku tabungan simulasi',
                style: theme.textTheme.labelMedium!.copyWith(
                  color: colors.textMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xxs,
          children: [
            Text(profile.name, style: theme.textTheme.titleLarge),
            if (profile.communityName case final name?)
              Text(
                name,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: colors.textMuted,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.sm,
          children: [
            _PassbookEntry('Saldo poin', formatPoints(points)),
            _PassbookEntry('Menunggu timbang', '$pending tiket'),
          ],
        ),
      ],
    );
  }
}

class _PassbookEntry extends StatelessWidget {
  const _PassbookEntry(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodySmall),
          Text(value, style: tabularNumbers(text.titleLarge!)),
        ],
      ),
    );
  }
}
