import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

/// The same reference number identifies a destination on the map and in the index.
class AtlasSymbol extends StatelessWidget {
  const AtlasSymbol({super.key, required this.number, required this.bank});

  final int number;
  final bool bank;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return ExcludeSemantics(
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: bank ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: bank ? null : BorderRadius.circular(6),
          color: bank ? colors.onSuccessContainer : colors.info,
          border: Border.all(color: colors.surfaceCard, width: 2),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            number.toString().padLeft(2, '0'),
            style: tabularNumbers(
              Theme.of(context).textTheme.titleSmall!,
            ).copyWith(color: colors.surfaceCard, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }
}
