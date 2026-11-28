import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/ui_kit.dart';
import '../event_service.dart';
import 'agenda_event.dart';

class AgendaToolbar extends StatefulWidget {
  const AgendaToolbar({
    super.key,
    required this.mine,
    required this.filter,
    required this.count,
    required this.joinedCount,
    required this.allDemo,
    required this.onSelectScope,
    required this.onSelectFilter,
    required this.onCreate,
  });

  final bool mine, allDemo;
  final int count, joinedCount;
  final EventFilter filter;
  final ValueChanged<bool> onSelectScope;
  final ValueChanged<EventFilter> onSelectFilter;
  final VoidCallback? onCreate;

  static const labels = {
    EventFilter.all: 'Semua status',
    EventFilter.upcoming: 'Mendatang',
    EventFilter.ongoing: 'Berlangsung',
    EventFilter.completed: 'Selesai',
  };

  @override
  State<AgendaToolbar> createState() => _AgendaToolbarState();
}

class _AgendaToolbarState extends State<AgendaToolbar> {
  late final _allFocus = FocusNode(skipTraversal: widget.mine);
  late final _mineFocus = FocusNode(skipTraversal: !widget.mine);

  @override
  void didUpdateWidget(AgendaToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _allFocus.skipTraversal = widget.mine;
    _mineFocus.skipTraversal = !widget.mine;
  }

  void _selectScope(bool mine) {
    (mine ? _mineFocus : _allFocus).requestFocus();
    if (mine != widget.mine) {
      widget.onSelectScope(mine);
    }
  }

  @override
  void dispose() {
    _allFocus.dispose();
    _mineFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final border = BorderSide(
      color: colors.borderSubtle,
      width: colors.borderWidth,
    );

    final scopes = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _selectScope(!widget.mine),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _selectScope(!widget.mine),
        const SingleActivator(LogicalKeyboardKey.home): () =>
            _selectScope(false),
        const SingleActivator(LogicalKeyboardKey.end): () => _selectScope(true),
      },
      child: Semantics(
        role: SemanticsRole.tabBar,
        container: true,
        explicitChildNodes: true,
        label: 'Cakupan kegiatan',
        child: Wrap(
          children: [
            for (final (value, label) in const [
              (false, 'Semua kegiatan'),
              (true, 'Saya ikuti'),
            ])
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      width: 3,
                      color: value == widget.mine
                          ? colors.onSuccessContainer
                          : Colors.transparent,
                    ),
                  ),
                ),
                child: TextButton(
                  isSemanticButton: false,
                  focusNode: value ? _mineFocus : _allFocus,
                  onPressed: () => _selectScope(value),
                  style: TextButton.styleFrom(
                    shape: const RoundedRectangleBorder(),
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    foregroundColor: value == widget.mine
                        ? colors.onSuccessContainer
                        : colors.textMuted,
                    textStyle: text.labelLarge!.copyWith(
                      fontWeight: value == widget.mine
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  child: Semantics(
                    role: SemanticsRole.tab,
                    selected: value == widget.mine,
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xxs,
                      children: [
                        Text(label),
                        if (value && widget.joinedCount > 0)
                          Text(
                            '(${widget.joinedCount})',
                            style: tabularNumbers(text.labelSmall!).copyWith(
                              color: value == widget.mine
                                  ? colors.onSuccessContainer
                                  : colors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    final activeFilter = widget.filter != EventFilter.all;
    final menu = PopupMenuButton<EventFilter>(
      tooltip: 'Filter status kegiatan',
      initialValue: widget.filter,
      onSelected: widget.onSelectFilter,
      position: PopupMenuPosition.under,
      itemBuilder: (menuContext) {
        final menuColors = menuContext.semanticColors;
        final menuText = Theme.of(menuContext).textTheme;
        return [
          for (final entry in AgendaToolbar.labels.entries)
            PopupMenuItem<EventFilter>(
              value: entry.key,
              child: Semantics(
                checked: entry.key == widget.filter,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check,
                      size: 18,
                      color: entry.key == widget.filter
                          ? menuColors.onSuccessContainer
                          : Colors.transparent,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        entry.value,
                        style: menuText.bodyMedium!.copyWith(
                          fontWeight: entry.key == widget.filter
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: entry.key == widget.filter
                              ? menuColors.onSuccessContainer
                              : menuColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ];
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.tune,
                size: 16,
                color: activeFilter
                    ? colors.onSuccessContainer
                    : colors.textMuted,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Flexible(
                child: Text(
                  activeFilter
                      ? AgendaToolbar.labels[widget.filter]!
                      : 'Status',
                  style: text.labelMedium!.copyWith(
                    color: activeFilter
                        ? colors.onSuccessContainer
                        : colors.textPrimary,
                    fontWeight: activeFilter
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_drop_down,
                size: 18,
                color: activeFilter
                    ? colors.onSuccessContainer
                    : colors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, bounds) {
        final compact = bounds.maxWidth / scale < 340;
        final countSummary = Semantics(
          liveRegion: true,
          child: Text(
            widget.mine
                ? '${widget.count} kegiatan diikuti'
                : '${widget.count} kegiatan terjadwal',
            style: text.bodySmall,
          ),
        );
        final demoNote = Text(
          'Jadwal simulasi',
          style: text.labelSmall!.copyWith(color: colors.textMuted),
        );

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Agenda warga',
                      style: agendaHeading(context, compact ? 24 : 28),
                    ),
                  ),
                  if (widget.onCreate != null)
                    OutlinedButton.icon(
                      onPressed: widget.onCreate,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Buat kegiatan'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 42),
                        backgroundColor: colors.surfaceCard,
                        foregroundColor: colors.onSuccessContainer,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        side: BorderSide(
                          color: colors.isHighContrast
                              ? colors.textPrimary
                              : colors.borderSubtle,
                          width: colors.borderWidth,
                        ),
                        textStyle: text.labelMedium!.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              DecoratedBox(
                decoration: BoxDecoration(border: Border(bottom: border)),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [scopes, menu],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: !widget.allDemo
                    ? countSummary
                    : compact
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [countSummary, demoNote],
                      )
                    : Row(
                        children: [
                          Expanded(child: countSummary),
                          demoNote,
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
