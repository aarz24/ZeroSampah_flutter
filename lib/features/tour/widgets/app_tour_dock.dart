import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env_config.dart';
import '../../../core/widgets/ui_kit.dart';
import '../app_tour_provider.dart';

/// Non-blocking passbook coach card docked right above [HomeNavigationBar]
/// while the interactive feature tour is active. Supports Escape to close,
/// live tab synchronization, High Contrast, and 320dp at 200% text scaling.
class AppTourDock extends ConsumerWidget {
  const AppTourDock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tour = ref.watch(appTourProvider);
    if (!tour.active) return const SizedBox.shrink();

    final notifier = ref.read(appTourProvider.notifier);
    final step = tour.currentStep;
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    const paper = Color(0xFFFFF8E8);
    const gold = Color(0xFFF3D18D);
    final forest = colors.isHighContrast ? Colors.black : const Color(0xFF163D32);
    final onForest = colors.isHighContrast ? Colors.white : paper;
    final accent = colors.isHighContrast ? Colors.white : gold;
    final tipBg = colors.isHighContrast
        ? Colors.black
        : Colors.white.withValues(alpha: .09);
    final canSwitchToOperator =
        tour.isLast &&
        tour.mode == TourMode.warga &&
        EnvConfig.isDemoMode;

    void finishTour() {
      notifier.close();
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Tur selesai. Buka kembali kapan saja lewat tombol Bantuan.',
            ),
          ),
        );
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): notifier.close,
      },
      child: FocusScope(
        autofocus: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 680,
                maxHeight: (viewportHeight * (textScale > 1.5 ? 0.56 : 0.46))
                    .clamp(210.0, 380.0),
              ),
              child: Semantics(
                container: true,
                liveRegion: true,
                label:
                    'Tur fitur langkah ${tour.stepIndex + 1} dari ${tour.steps.length}: ${step.tabLabel}, ${step.title}',
                child: Material(
                  color: forest,
                  elevation: colors.isHighContrast ? 0 : 4,
                  shadowColor: const Color(0x3314532D),
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.circular(AppRadius.md),
                    side: BorderSide(
                      color: colors.isHighContrast
                          ? Colors.white
                          : accent.withValues(alpha: .35),
                      width: colors.isHighContrast ? 2 : 1,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.xs,
                      AppSpacing.md,
                      AppSpacing.sm,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Pinned header + progress segments
                        Row(
                          children: [
                            Icon(step.icon, size: 16, color: accent),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                '${tour.mode == TourMode.operator ? 'TUR OPERATOR' : 'TUR FITUR'} · ${tour.stepIndex + 1}/${tour.steps.length} · ${step.tabLabel}',
                                style: tabularNumbers(text.labelSmall!)
                                    .copyWith(
                                      color: accent,
                                      letterSpacing: 0.9,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Tutup tur',
                              onPressed: notifier.close,
                              color: onForest,
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.close, size: 20),
                            ),
                          ],
                        ),
                        ExcludeSemantics(
                          child: Row(
                            spacing: 4,
                            children: [
                              for (var i = 0; i < tour.steps.length; i++)
                                Expanded(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: i <= tour.stepIndex
                                          ? accent
                                          : onForest.withValues(alpha: .22),
                                      borderRadius: AppRadius.circular(
                                        AppRadius.pill,
                                      ),
                                    ),
                                    child: const SizedBox(height: 3.5),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        // Scrollable narrative body (shrinks cleanly on tight viewports)
                        Flexible(
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: AppSpacing.xs,
                              children: [
                                Text(
                                  step.title,
                                  style: text.titleLarge!.copyWith(
                                    fontFamily: 'DM Serif Text',
                                    fontSize: textScale > 1.4 ? 19 : 21,
                                    fontWeight: FontWeight.w400,
                                    height: 1.15,
                                    color: onForest,
                                  ),
                                ),
                                Text(
                                  step.summary,
                                  style: text.bodySmall!.copyWith(
                                    color: onForest,
                                  ),
                                ),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: tipBg,
                                    borderRadius: AppRadius.circular(
                                      AppRadius.xs,
                                    ),
                                    border: Border.all(
                                      color: colors.isHighContrast
                                          ? Colors.white
                                          : onForest.withValues(alpha: .16),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: AppSpacing.xs,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      spacing: AppSpacing.xs,
                                      children: [
                                        Icon(
                                          Icons.tips_and_updates_outlined,
                                          size: 16,
                                          color: accent,
                                        ),
                                        Expanded(
                                          child: Text(
                                            step.actionTip,
                                            style: text.labelMedium!.copyWith(
                                              color: onForest,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        // Pinned navigation controls (always reachable without scrolling)
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            if (!tour.isFirst)
                              TextButton.icon(
                                onPressed: notifier.previous,
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 44),
                                  foregroundColor: onForest,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                ),
                                icon: const Icon(Icons.arrow_back, size: 17),
                                label: const Text('Sebelumnya'),
                              )
                            else
                              TextButton(
                                onPressed: notifier.close,
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 44),
                                  foregroundColor: onForest,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                  ),
                                ),
                                child: const Text('Lewati'),
                              ),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: [
                                if (canSwitchToOperator)
                                  OutlinedButton(
                                    onPressed: () => notifier.start(
                                      mode: TourMode.operator,
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(48, 44),
                                      foregroundColor: onForest,
                                      side: BorderSide(color: accent),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.sm,
                                      ),
                                    ),
                                    child: const Text('Tur Operator'),
                                  ),
                                FilledButton.icon(
                                  onPressed: tour.isLast
                                      ? finishTour
                                      : notifier.next,
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(48, 44),
                                    backgroundColor: colors.isHighContrast
                                        ? Colors.white
                                        : colors.surfaceWarm,
                                    foregroundColor: colors.isHighContrast
                                        ? Colors.black
                                        : colors.onSuccessContainer,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                    ),
                                  ),
                                  icon: Icon(
                                    tour.isLast
                                        ? Icons.check_rounded
                                        : Icons.arrow_forward,
                                    size: 17,
                                  ),
                                  iconAlignment: IconAlignment.end,
                                  label: Text(
                                    tour.isLast ? 'Selesai' : 'Lanjut',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
