import 'package:flutter/material.dart';

import '../../../core/constants/waste_taxonomy.dart';
import '../../../core/widgets/ui_kit.dart';
import '../scan_models.dart';

class ScanItemEditor extends StatefulWidget {
  const ScanItemEditor({super.key, this.item});

  final DetectedWasteItem? item;

  @override
  State<ScanItemEditor> createState() => _ScanItemEditorState();
}

class _ScanItemEditorState extends State<ScanItemEditor> {
  final _form = GlobalKey<FormState>();
  late WasteStreamCategory _category =
      widget.item?.category ?? WasteStreamCategory.plastikPet;
  late final _weight = TextEditingController(
    text: widget.item?.estimatedWeightKg.toString().replaceAll('.', ',') ?? '',
  );

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final kg = parseWeightKg(_weight.text)!;
    final original = widget.item;
    Navigator.pop(
      context,
      original != null && original.category == _category
          ? original.copyWith(estimatedWeightKg: kg)
          : DetectedWasteItem(
              itemName: _category.label,
              category: _category,
              estimatedWeightKg: kg,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Scroll the title with the fields when the keyboard and large text share a small screen.
    return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      title: Text(
        widget.item == null ? 'Tambah jenis sampah' : 'Koreksi hasil',
        style: text.headlineMedium!.copyWith(
          fontFamily: 'DM Serif Text',
          fontWeight: FontWeight.w400,
        ),
      ),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Kategori', style: text.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                label: 'Kategori',
                child: DropdownButtonFormField<WasteStreamCategory>(
                  initialValue: _category,
                  isExpanded: true,
                  itemHeight: null,
                  items: [
                    for (final category in WasteStreamCategory.values)
                      DropdownMenuItem(
                        value: category,
                        child: Text(category.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Perkiraan berat', style: text.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                label: 'Perkiraan berat',
                child: TextFormField(
                  controller: _weight,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  decoration: const InputDecoration(
                    hintText: 'Contoh 2,4',
                    suffixText: 'kg',
                  ),
                  validator: validateWeightKg,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}
