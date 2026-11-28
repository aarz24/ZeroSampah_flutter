import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({
    super.key,
    required this.onScan,
    required this.onDeposit,
    required this.onMap,
    required this.onChat,
  });

  final VoidCallback onScan, onDeposit, onMap, onChat;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    const actionPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    );
    final scan = FilledButton.icon(
      onPressed: onScan,
      style: FilledButton.styleFrom(
        backgroundColor: colors.onSuccessContainer,
        padding: actionPadding,
      ),
      icon: const Icon(Icons.document_scanner_outlined, size: 20),
      label: const Text('Pilah dengan AI'),
    );
    final deposit = OutlinedButton.icon(
      onPressed: onDeposit,
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.onSuccessContainer,
        backgroundColor: colors.surfaceCard,
        side: BorderSide(
          color: colors.onSuccessContainer,
          width: colors.borderWidth,
        ),
        padding: actionPadding,
      ),
      icon: const Icon(Icons.qr_code_2_rounded, size: 20),
      label: const Text('Setor QR'),
    );

    final links = [
      for (final (label, icon, open) in [
        ('Cari lokasi setor', Icons.place_outlined, onMap),
        ('Tanya EcoBot', Icons.chat_bubble_outline_rounded, onChat),
      ])
        TextButton.icon(
          onPressed: open,
          style: TextButton.styleFrom(
            foregroundColor: colors.textPrimary,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          ),
          icon: Icon(icon, color: colors.onSuccessContainer, size: 18),
          label: Text(label),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final wide = constraints.maxWidth >= scaler.scale(680);
        if (wide) {
          return Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [scan, deposit, ...links],
          );
        }
        final stack = constraints.maxWidth < scaler.scale(278);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xxs,
          children: [
            if (stack) ...[
              scan,
              const SizedBox(height: AppSpacing.xxs),
              deposit,
            ] else
              Row(
                spacing: AppSpacing.xs,
                children: [
                  Expanded(flex: 3, child: scan),
                  Expanded(flex: 2, child: deposit),
                ],
              ),
            Wrap(
              alignment: WrapAlignment.start,
              spacing: AppSpacing.xs,
              children: links,
            ),
          ],
        );
      },
    );
  }
}
