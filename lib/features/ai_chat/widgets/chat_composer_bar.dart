import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

class ChatComposerBar extends StatelessWidget {
  const ChatComposerBar({
    super.key,
    required this.input,
    required this.busy,
    required this.suggestionsVisible,
    required this.onSuggestions,
    required this.onAttach,
    required this.onSend,
  });

  final TextEditingController input;
  final bool busy, suggestionsVisible;
  final VoidCallback onSuggestions, onAttach;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final stacked = MediaQuery.textScalerOf(context).scale(16) >= 24;
    final field = TextField(
      controller: input,
      textInputAction: TextInputAction.send,
      onSubmitted: onSend,
      decoration: const InputDecoration(
        hintText: 'Tanya cara pilah…',
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.sm,
        ),
      ),
    );
    final controls = [
      IconButton(
        tooltip: 'Lampirkan foto',
        onPressed: busy ? null : onAttach,
        icon: const Icon(Icons.add_a_photo_outlined),
      ),
      IconButton(
        tooltip: suggestionsVisible ? 'Sembunyikan saran' : 'Tampilkan saran',
        isSelected: suggestionsVisible,
        onPressed: onSuggestions,
        icon: const Icon(Icons.lightbulb_outline),
        selectedIcon: Icon(
          Icons.lightbulb,
          color: colors.onRewardGoldContainer,
        ),
      ),
    ];
    final send = ValueListenableBuilder(
      valueListenable: input,
      builder: (context, value, _) => IconButton.filled(
        tooltip: 'Kirim pesan',
        onPressed: busy || value.text.trim().isEmpty
            ? null
            : () => onSend(value.text),
        icon: const Icon(Icons.arrow_upward_rounded),
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.circular(AppRadius.lg),
          color: colors.surfaceCard,
          border: Border.all(
            color: colors.borderSubtle,
            width: colors.borderWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxs),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    field,
                    Row(children: [...controls, const Spacer(), send]),
                  ],
                )
              : Row(
                  children: [
                    ...controls,
                    Expanded(child: field),
                    send,
                  ],
                ),
        ),
      ),
    );
  }
}
