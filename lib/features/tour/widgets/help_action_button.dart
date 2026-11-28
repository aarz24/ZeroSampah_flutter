import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/ui_kit.dart';
import '../app_tour_provider.dart';
import 'app_help_sheet.dart';

/// Top-bar "Bantuan" trigger that opens the ZeroSampah Passbook Field Guide
/// and interactive feature tour. Automatically collapses to a 48dp icon button
/// on narrow screens or enlarged text scales so headers never crowd or wrap.
class HelpActionButton extends ConsumerWidget {
  const HelpActionButton({super.key, this.iconOnly = false});

  final bool iconOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final tourActive = ref.watch(appTourProvider.select((s) => s.active));
    final width = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final compact = iconOnly || width < 380 || textScale > 1.25;

    void openHelp() => showAppHelpSheet(context);

    if (compact) {
      return IconButton(
        tooltip: 'Bantuan dan tur fitur',
        onPressed: openHelp,
        icon: Icon(
          tourActive ? Icons.explore_rounded : Icons.help_outline_rounded,
          color: colors.onSuccessContainer,
        ),
      );
    }

    return Tooltip(
      message: 'Bantuan dan tur fitur',
      child: OutlinedButton.icon(
        onPressed: openHelp,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 38),
          backgroundColor: tourActive
              ? colors.onSuccessContainer
              : (colors.isHighContrast
                    ? colors.surfaceCard
                    : colors.surfaceWarm),
          foregroundColor: tourActive
              ? Colors.white
              : colors.onSuccessContainer,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 6,
          ),
          side: BorderSide(
            color: tourActive || colors.isHighContrast
                ? colors.onSuccessContainer
                : colors.borderSubtle,
            width: colors.borderWidth,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.circular(AppRadius.sm),
          ),
          textStyle: text.labelMedium!.copyWith(fontWeight: FontWeight.w700),
        ),
        icon: Icon(
          tourActive ? Icons.explore_outlined : Icons.help_outline_rounded,
          size: 17,
        ),
        label: const Text('Bantuan'),
      ),
    );
  }
}
