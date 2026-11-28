import 'package:flutter/material.dart';

import '../../../core/config/env_config.dart';
import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../../maps/drop_point_models.dart';
import 'deposit_material_picker.dart';

class DepositDraftForm extends StatelessWidget {
  const DepositDraftForm({
    super.key,
    required this.formKey,
    required this.points,
    required this.point,
    required this.weights,
    required this.busy,
    required this.onPointChanged,
    required this.onCategoryChanged,
    required this.onWeightChanged,
    required this.onCreate,
  });

  final GlobalKey<FormState> formKey;
  final List<DropPoint> points;
  final DropPoint point;
  final Map<WasteStreamCategory, TextEditingController> weights;
  final bool busy;
  final ValueChanged<String> onPointChanged;
  final void Function(WasteStreamCategory, bool) onCategoryChanged;
  final VoidCallback onWeightChanged, onCreate;

  Future<void> _choosePoint(BuildContext context) async {
    final next = await _choose<String>(
      context,
      'Pilih tujuan setoran',
      (sheetContext) => [
        for (final candidate in points)
          ListTile(
            selected: candidate.id == point.id,
            title: Text(candidate.name),
            subtitle: Text(candidate.address),
            trailing: candidate.id == point.id ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(sheetContext, candidate.id),
          ),
      ],
    );
    if (context.mounted && next != null && next != point.id) {
      onPointChanged(next);
    }
  }

  String _rate(WasteStreamCategory category) {
    final price = point.pricePerKg[category];
    if (price == null || (!point.ratesFromServer && !EnvConfig.isDemoMode)) {
      return 'Tarif belum tersedia';
    }
    return price == 0 ? 'Tanpa nilai jual' : '${formatRupiah(price)}/kg';
  }

  Future<void> _addCategory(BuildContext context) async {
    final next = await _choose<WasteStreamCategory>(
      context,
      'Tambah jenis sampah',
      (sheetContext) => [
        for (final c in point.acceptedCategories)
          ListTile(
            leading: DepositMaterialImage(c, size: 48),
            title: Text(c.label),
            subtitle: Text(_rate(c)),
            enabled: !weights.containsKey(c),
            trailing: weights.containsKey(c)
                ? const Icon(Icons.check, semanticLabel: 'Sudah ditambahkan')
                : const Icon(Icons.add),
            onTap: () => Navigator.pop(sheetContext, c),
          ),
      ],
    );
    if (context.mounted && next != null && !weights.containsKey(next)) {
      onCategoryChanged(next, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final accepted = weights.keys.every(point.acceptedCategories.contains);
    final quantities = <WasteStreamCategory, double>{
      for (final entry in weights.entries)
        entry.key: ?parseWeightKg(entry.value.text),
    };
    final complete = weights.isNotEmpty && quantities.length == weights.length;
    final estimate = accepted && complete
        ? point.estimate(quantities, allowLocalRates: EnvConfig.isDemoMode)
        : null;
    final moreCategories = point.acceptedCategories.any(
      (c) => !weights.containsKey(c),
    );
    return Form(
      key: formKey,
      child: Material(
        color: colors.surfaceCard,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(AppRadius.sm),
          side: BorderSide(
            color: colors.borderSubtle,
            width: colors.borderWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    container: true,
                    header: true,
                    headingLevel: 3,
                    child: Text('Tujuan setoran', style: text.labelLarge),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    minVerticalPadding: 0,
                    onTap: busy ? null : () => _choosePoint(context),
                    title: Text(
                      point.name,
                      style: text.headlineSmall!.copyWith(
                        fontFamily: 'DM Serif Text',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    subtitle: Text(
                      [
                        point.address,
                        point.openingHours,
                      ].where((s) => s.isNotEmpty).join(' · '),
                      style: text.bodySmall!.copyWith(color: colors.textMuted),
                    ),
                    trailing: Tooltip(
                      message: 'Ganti tujuan',
                      child: Text(
                        'Ganti',
                        style: text.labelLarge!.copyWith(
                          color: colors.onSuccessContainer,
                        ),
                      ),
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    container: true,
                    header: true,
                    headingLevel: 3,
                    child: Text(
                      weights.isEmpty ? 'Tambah jenis sampah' : 'Isi setoran',
                      style: text.titleLarge,
                    ),
                  ),
                  if (weights.isEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      point.acceptedCategories.isEmpty
                          ? 'Belum ada jenis sampah yang diterima. Pilih tujuan lain.'
                          : 'Pilih bahan yang ingin ditimbang.',
                      style: text.bodyMedium!.copyWith(color: colors.textMuted),
                    ),
                    if (moreCategories) ...[
                      const SizedBox(height: AppSpacing.sm),
                      DepositMaterialPicker(
                        categories: point.acceptedCategories,
                        rateFor: _rate,
                        onSelected: busy
                            ? null
                            : (c) => onCategoryChanged(c, true),
                      ),
                    ],
                  ],
                  for (final item in weights.entries)
                    _WeightEntry(
                      key: ValueKey(item.key),
                      category: item.key,
                      controller: item.value,
                      rate: _rate(item.key),
                      accepted: point.acceptedCategories.contains(item.key),
                      busy: busy,
                      onChanged: onWeightChanged,
                      onRemove: () => onCategoryChanged(item.key, false),
                    ),
                  if (weights.isNotEmpty && moreCategories) ...[
                    const SizedBox(height: AppSpacing.sm),
                    BusyFilledButton(
                      'Tambah jenis sampah',
                      outlined: true,
                      onPressed: busy ? null : () => _addCategory(context),
                      icon: Icons.add,
                    ),
                  ],
                ],
              ),
            ),
            if (weights.isNotEmpty)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceWarm,
                  border: Border(top: BorderSide(color: colors.borderSubtle)),
                ),
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (estimate != null) ...[
                        Text('Perkiraan nilai setoran', style: text.labelLarge),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          formatRupiah(estimate.rupiah),
                          style: tabularNumbers(text.headlineMedium!).copyWith(
                            fontFamily: 'DM Serif Text',
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.xxs,
                          children: [
                            for (final value in [
                              formatKg(estimate.weightKg),
                              formatPoints(estimate.points),
                              formatCo2e(estimate.co2eKg),
                            ])
                              Text(
                                value,
                                style: tabularNumbers(text.bodyMedium!),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (!accepted)
                        const InfoBanner(
                          'Ganti tujuan atau hapus jenis sampah yang tidak diterima.',
                          tone: StatusTone.warning,
                        )
                      else if (!complete)
                        const Text(
                          'Isi berat setiap jenis untuk melihat estimasi.',
                        )
                      else if (estimate == null)
                        const Text(
                          'Tarif tujuan belum tersedia. Nilai setoran dihitung saat ditimbang.',
                        )
                      else
                        Text(
                          'Berat dan nilai akhir ditentukan setelah penimbangan operator.',
                          style: text.bodySmall!.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      BusyFilledButton(
                        'Buat QR setoran',
                        busy: busy,
                        busyLabel: 'Menyiapkan tiket…',
                        icon: Icons.qr_code_2_rounded,
                        onPressed: accepted ? onCreate : null,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WeightEntry extends StatelessWidget {
  const _WeightEntry({
    super.key,
    required this.category,
    required this.controller,
    required this.rate,
    required this.accepted,
    required this.busy,
    required this.onChanged,
    required this.onRemove,
  });

  final WasteStreamCategory category;
  final TextEditingController controller;
  final String rate;
  final bool accepted, busy;
  final VoidCallback onChanged, onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    final title = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: AppRadius.circular(AppRadius.xs),
          child: DepositMaterialImage(category, size: 48),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(category.label, style: text.titleMedium),
              Text(
                accepted ? rate : 'Tidak diterima di tujuan ini',
                style: text.bodySmall!.copyWith(
                  color: accepted ? colors.textMuted : colors.danger,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final field = Semantics(
      label: category.label,
      child: TextFormField(
        key: ValueKey('deposit-weight-${category.id}'),
        controller: controller,
        enabled: !busy,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: const InputDecoration(
          labelText: 'Berat (kg)',
          hintText: '0,00',
        ),
        validator: validateWeightKg,
        onChanged: (_) => onChanged(),
      ),
    );
    final remove = IconButton(
      tooltip: 'Hapus ${category.label}',
      onPressed: busy ? null : onRemove,
      icon: const Icon(Icons.close_rounded, size: 20),
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: LayoutBuilder(
        builder: (context, bounds) {
          if (bounds.maxWidth >= 460 &&
              MediaQuery.textScalerOf(context).scale(16) <= 22) {
            return Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(width: 124, child: field),
                remove,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: title),
                  remove,
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              field,
            ],
          );
        },
      ),
    );
  }
}

Future<T?> _choose<T>(
  BuildContext context,
  String title,
  List<Widget> Function(BuildContext) options,
) {
  final screen = MediaQuery.sizeOf(context);
  Widget content(BuildContext sheetContext) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Tutup',
              onPressed: () => Navigator.pop(sheetContext),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
      const Divider(height: 1),
      Flexible(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          children: options(sheetContext),
        ),
      ),
    ],
  );
  if (screen.width >= 680) {
    return showDialog<T>(
      context: context,
      builder: (sheetContext) =>
          Dialog(child: SizedBox(width: 510, child: content(sheetContext))),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * .84,
        ),
        child: content(sheetContext),
      ),
    ),
  );
}
