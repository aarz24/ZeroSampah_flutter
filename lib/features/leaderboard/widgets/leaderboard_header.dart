import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/ui_kit.dart';
import 'leaderboard_standing.dart';

class LeaderboardHeader extends StatefulWidget {
  const LeaderboardHeader({
    super.key,
    required this.individual,
    required this.balance,
    required this.onSelect,
  });

  final bool individual;
  final int balance;
  final ValueChanged<bool> onSelect;

  @override
  State<LeaderboardHeader> createState() => _LeaderboardHeaderState();
}

class _LeaderboardHeaderState extends State<LeaderboardHeader> {
  late final _communityFocus = FocusNode(skipTraversal: widget.individual);
  late final _individualFocus = FocusNode(skipTraversal: !widget.individual);

  @override
  void didUpdateWidget(LeaderboardHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    _communityFocus.skipTraversal = widget.individual;
    _individualFocus.skipTraversal = !widget.individual;
  }

  void _select(bool individual) {
    (individual ? _individualFocus : _communityFocus).requestFocus();
    widget.onSelect(individual);
  }

  @override
  void dispose() {
    _communityFocus.dispose();
    _individualFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final points = formatPoints(widget.balance);
    final individual = widget.individual;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Klasemen Banyumas',
                style: standingsSerif(context, 27),
              ),
            ),
            Semantics(
              label: 'Poin aktifmu, $points',
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Poin aktifmu',
                    style: text.labelSmall!.copyWith(color: colors.textMuted),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.xxs,
                    children: [
                      Icon(
                        Icons.toll_outlined,
                        color: colors.onRewardGoldContainer,
                        size: 16,
                      ),
                      Flexible(
                        child: Text(
                          points,
                          style: tabularNumbers(text.titleSmall!),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: colors.borderSubtle,
                width: colors.borderWidth,
              ),
            ),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                    _select(!individual),
                const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                    _select(!individual),
                const SingleActivator(LogicalKeyboardKey.home): () =>
                    _select(false),
                const SingleActivator(LogicalKeyboardKey.end): () =>
                    _select(true),
              },
              child: Semantics(
                role: SemanticsRole.tabBar,
                container: true,
                explicitChildNodes: true,
                label: 'Jenis peringkat',
                child: Wrap(
                  children: [
                    for (final (value, label) in const [
                      (false, 'Komunitas'),
                      (true, 'Warga individu'),
                    ])
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: value == individual
                                  ? colors.onSuccessContainer
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                        child: TextButton(
                          isSemanticButton: false,
                          focusNode: value ? _individualFocus : _communityFocus,
                          onPressed: () => _select(value),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            foregroundColor: value == individual
                                ? colors.onSuccessContainer
                                : colors.textMuted,
                            textStyle: text.labelLarge!.copyWith(
                              fontWeight: value == individual
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                            shape: const RoundedRectangleBorder(),
                          ),
                          child: Semantics(
                            role: SemanticsRole.tab,
                            selected: value == individual,
                            child: Text(label),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class StandingsCaption extends StatelessWidget {
  const StandingsCaption({
    super.key,
    required this.individual,
    required this.demo,
  });

  final bool individual, demo;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final note = Text(
      individual
          ? 'Warga memakai nama samaran. Urutan mengikuti saldo poin.'
          : 'Berat setoran per 100 warga',
      style: text.bodySmall,
    );
    final source = Text(
      'Data simulasi',
      style: text.labelSmall!.copyWith(color: colors.textMuted),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: !demo
          ? note
          : LayoutBuilder(
              builder: (context, bounds) {
                if (bounds.maxWidth /
                        (MediaQuery.textScalerOf(context).scale(14) / 14) <
                    260) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xxs,
                    children: [note, source],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.sm,
                  children: [
                    Expanded(child: note),
                    source,
                  ],
                );
              },
            ),
    );
  }
}
