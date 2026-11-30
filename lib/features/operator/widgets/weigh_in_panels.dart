import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../deposit/deposit_models.dart';
import '../../deposit/widgets/deposit_material_picker.dart';
import 'counter_palette.dart';

/// The resident's ticket on forest cloth, as the QR pass shows it.
class WeighTicketHeader extends StatelessWidget {
  const WeighTicketHeader({super.key, required this.ticket});
  final DepositTicket ticket;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    final palette = CounterPalette.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 21;
    Widget fact(IconData icon, String label) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: palette.gold),
        ),
        Expanded(
          child: Text(
            label,
            style: text.bodyMedium!.copyWith(color: palette.paper),
          ),
        ),
      ],
    );
    return Material(
      color: palette.cloth,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: colors.isHighContrast
            ? BorderSide(color: colors.textPrimary, width: colors.borderWidth)
            : BorderSide.none,
      ),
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
                  Icon(Icons.qr_code_2_rounded, size: 17, color: palette.gold),
                Expanded(
                  child: Text(
                    largeText ? 'Tiket warga' : 'TIKET WARGA',
                    style: largeText
                        ? text.labelLarge!.copyWith(color: palette.gold)
                        : counterEyebrow(context, palette.gold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Semantics(
              header: true,
              child: Text(
                ticket.userName,
                style: counterSerif(
                  context,
                  largeText ? 26 : 30,
                  palette.paper,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            fact(Icons.place_outlined, ticket.dropPointName),
            const SizedBox(height: AppSpacing.xxs),
            fact(
              Icons.schedule_rounded,
              'Berlaku hingga ${formatTanggalWaktu(ticket.expiresAt.toLocal())}',
            ),
            const SizedBox(height: AppSpacing.xxs),
            fact(
              Icons.scale_outlined,
              'Perkiraan warga ${formatKg(ticket.totalEstimatedWeightKg)}',
            ),
          ],
        ),
      ),
    );
  }
}

/// One material on the scale: its print, rate, the measured weight and
/// quick corrections.
class WeighItemCard extends StatelessWidget {
  const WeighItemCard({
    super.key,
    required this.category,
    required this.controller,
    required this.rate,
    required this.estimateKg,
    required this.busy,
    required this.onChanged,
    required this.onStep,
    required this.onReset,
    this.onRemove,
  });

  final WasteStreamCategory category;
  final TextEditingController controller;
  final String rate;
  final double? estimateKg;
  final bool busy;
  final VoidCallback onChanged, onReset;
  final ValueChanged<double> onStep;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 24;
    final estimate = estimateKg;
    return Material(
      color: colors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                if (!largeText)
                  CounterMaterialTile(DepositMaterialImage(category, size: 44)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.label,
                          style: text.titleMedium!.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(rate, style: text.bodySmall),
                        if (estimate != null)
                          Text(
                            'Perkiraan warga ${formatKg(estimate)}',
                            style: tabularNumbers(
                              text.labelMedium!,
                            ).copyWith(color: colors.onSuccessContainer),
                          ),
                      ],
                    ),
                  ),
                ),
                if (onRemove != null)
                  IconButton(
                    tooltip: 'Hapus ${category.label}',
                    onPressed: busy ? null : onRemove,
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: TextFormField(
                controller: controller,
                enabled: !busy,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: tabularNumbers(text.titleLarge!),
                decoration: const InputDecoration(
                  labelText: 'Berat aktual',
                  suffixText: 'kg',
                  prefixIcon: Icon(Icons.scale_outlined),
                ),
                onChanged: (_) => onChanged(),
                validator: validateWeightKg,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final step in [.5, 1.0])
                  OutlinedButton(
                    onPressed: busy ? null : () => onStep(step),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.onSuccessContainer,
                      side: BorderSide(
                        color: colors.isHighContrast
                            ? colors.textPrimary
                            : colors.borderSubtle,
                        width: colors.borderWidth,
                      ),
                      backgroundColor: colors.surfaceWarm,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                    ),
                    child: Text(
                      '+${step.toStringAsFixed(1).replaceAll(".", ",")} kg',
                      style: tabularNumbers(text.labelLarge!),
                    ),
                  ),
                TextButton(
                  onPressed: busy ? null : onReset,
                  child: const Text('Reset'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Optional photo of the scale reading, drawn with the scale print until a
/// photo is taken.
class WeighPhotoPanel extends StatelessWidget {
  const WeighPhotoPanel({
    super.key,
    required this.photo,
    required this.onCamera,
    required this.onRemove,
  });

  final Uint8List? photo;
  final VoidCallback? onCamera, onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final palette = CounterPalette.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 24;
    final shot = photo;
    final camera = FilledButton.icon(
      onPressed: onCamera,
      style: FilledButton.styleFrom(backgroundColor: palette.cloth),
      icon: const Icon(Icons.photo_camera_outlined),
      label: Text(shot == null ? 'Ambil foto' : 'Ambil ulang'),
    );
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Bukti timbangan',
            style: counterSerif(context, 21, colors.onSuccessContainer),
          ),
        ),
        Text(
          'Foto opsional. Pastikan angka timbangan terlihat jelas.',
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
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            if (shot == null && !largeText)
              Row(
                spacing: AppSpacing.sm,
                children: [
                  SizedBox(
                    width: 104,
                    height: 70,
                    child: Image.asset(
                      'assets/images/setoran-scale.webp',
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  Expanded(child: heading),
                ],
              )
            else
              heading,
            if (shot != null)
              ClipRRect(
                borderRadius: AppRadius.circular(AppRadius.xs),
                child: Stack(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 176,
                      child: Image.memory(
                        shot,
                        fit: BoxFit.cover,
                        semanticLabel: 'Bukti timbangan',
                      ),
                    ),
                    const Positioned(
                      left: AppSpacing.xs,
                      top: AppSpacing.xs,
                      child: StatusBadge(
                        'Foto siap',
                        Icons.check,
                        tone: StatusTone.success,
                      ),
                    ),
                  ],
                ),
              ),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                camera,
                if (shot != null && onRemove != null)
                  TextButton.icon(
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What the resident receives, set like the Beranda passbook: the savings
/// on forest cloth and the weight and emissions on a paper ledger.
class WeighReceipt extends StatelessWidget {
  const WeighReceipt({super.key, required this.quote});
  final WasteImpact quote;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final palette = CounterPalette.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 21;
    final ink = colors.onSuccessContainer;
    Widget entry(IconData icon, String label, String value) => Semantics(
      container: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: Padding(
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
              spacing: AppSpacing.xxs,
              children: [
                Icon(icon, size: 15, color: ink),
                Expanded(
                  child: Text(
                    label,
                    style: text.labelMedium!.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: tabularNumbers(counterSerif(context, 24, ink)),
              ),
            ),
          ],
        ),
      ),
    );
    final weight = entry(
      Icons.scale_outlined,
      'Total berat',
      formatKg(quote.weightKg),
    );
    final co2e = entry(
      Icons.eco_outlined,
      'Estimasi CO₂e',
      formatKg(quote.co2eKg),
    );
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
          ColoredBox(
            color: palette.cloth,
            child: Semantics(
              container: true,
              label:
                  'Saldo warga ${formatRupiah(quote.rupiah)}, poin warga ${formatPoints(quote.points)}',
              excludeSemantics: true,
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
                    Text(
                      largeText ? 'Diterima warga' : 'DITERIMA WARGA',
                      style: largeText
                          ? text.labelLarge!.copyWith(color: palette.gold)
                          : counterEyebrow(context, palette.gold),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatRupiah(quote.rupiah),
                        maxLines: 1,
                        style: tabularNumbers(
                          counterSerif(
                            context,
                            largeText ? 36 : 46,
                            palette.paper,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      spacing: AppSpacing.xs,
                      children: [
                        Icon(
                          Icons.toll_outlined,
                          size: 18,
                          color: palette.gold,
                        ),
                        Flexible(
                          child: Text(
                            '+${formatPoints(quote.points)}',
                            style: tabularNumbers(text.titleMedium!).copyWith(
                              color: palette.gold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          LayoutBuilder(
            builder: (context, bounds) {
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              if (bounds.maxWidth / scale < 300) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    weight,
                    Divider(
                      height: 1,
                      thickness: colors.borderWidth,
                      indent: AppSpacing.md,
                      endIndent: AppSpacing.md,
                      color: colors.borderSubtle,
                    ),
                    co2e,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: weight),
                    VerticalDivider(
                      width: 1,
                      thickness: colors.borderWidth,
                      indent: AppSpacing.sm,
                      endIndent: AppSpacing.sm,
                      color: colors.borderSubtle,
                    ),
                    Expanded(child: co2e),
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
