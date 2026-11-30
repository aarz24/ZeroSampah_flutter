import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import 'counter_ledger.dart';
import 'counter_palette.dart';

/// The weighing counter: the counter print, the scan call to action on
/// forest cloth and a paper ledger with the day's queue.
class ScanCounterCard extends StatelessWidget {
  const ScanCounterCard({
    super.key,
    required this.counterName,
    required this.waiting,
    required this.incomingKg,
    required this.weighedToday,
    required this.onOpenCamera,
  });

  /// The drop-point this operator weighs for, when known.
  final String? counterName;
  final int waiting, weighedToday;
  final double incomingKg;
  final VoidCallback? onOpenCamera;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final palette = CounterPalette.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final largeText = scale > 1.3;
    final name = counterName;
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
                'assets/images/setor-counter.webp',
                fit: BoxFit.cover,
                alignment: const Alignment(0, -.35),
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
                          Icons.storefront_outlined,
                          size: 17,
                          color: palette.gold,
                        ),
                      Expanded(
                        child: Text(
                          largeText ? 'Meja timbang' : 'MEJA TIMBANG',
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
                    child: Text(
                      'Pindai tiket warga',
                      style: counterSerif(
                        context,
                        largeText ? 26 : 30,
                        palette.paper,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Arahkan kamera ke QR setoran sebelum menimbang sampah.',
                    style: text.bodyMedium!.copyWith(color: palette.paper),
                  ),
                  if (name != null && name.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.xs,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.place_outlined,
                            size: 17,
                            color: palette.gold,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            name,
                            style: text.labelLarge!.copyWith(
                              color: palette.paper,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onOpenCamera,
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.paper,
                        foregroundColor: palette.cloth,
                        disabledBackgroundColor: palette.paper.withValues(
                          alpha: .5,
                        ),
                        disabledForegroundColor: palette.cloth.withValues(
                          alpha: .7,
                        ),
                        overlayColor: palette.cloth,
                        textStyle: text.labelLarge!.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      label: const Text('Buka kamera pemindai'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _CounterLedger(
            waiting: waiting,
            incomingKg: incomingKg,
            weighedToday: weighedToday,
          ),
        ],
      ),
    );
  }
}

class _CounterLedger extends StatelessWidget {
  const _CounterLedger({
    required this.waiting,
    required this.incomingKg,
    required this.weighedToday,
  });

  final int waiting, weighedToday;
  final double incomingKg;

  @override
  Widget build(BuildContext context) => CounterLedger(
    figures: [
      CounterFigure(
        icon: Icons.confirmation_number_outlined,
        label: 'Antrean',
        value: '$waiting',
        unit: 'tiket',
      ),
      CounterFigure(
        icon: Icons.scale_outlined,
        label: 'Perkiraan',
        value: formatKg(incomingKg).split(' ').first,
        unit: 'kg',
      ),
      CounterFigure(
        icon: Icons.task_alt_rounded,
        label: 'Hari ini',
        value: '$weighedToday',
        unit: 'ditimbang',
      ),
    ],
  );
}
