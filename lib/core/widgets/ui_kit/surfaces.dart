import 'package:flutter/material.dart';
import '../../constants/waste_taxonomy.dart';
import '../../theme/app_theme.dart';
import '../page_layout.dart';

enum StatusTone { neutral, info, success, warning, danger, gold }

extension StatusToneColors on StatusTone {
  (Color, Color) colors(AppSemanticColors c) => switch (this) {
    StatusTone.neutral => (c.surfaceTinted, c.textMuted),
    StatusTone.info => (c.infoContainer, c.onInfoContainer),
    StatusTone.success => (c.successContainer, c.onSuccessContainer),
    StatusTone.warning => (c.warningContainer, c.onWarningContainer),
    StatusTone.danger => (c.dangerContainer, c.onDangerContainer),
    StatusTone.gold => (c.rewardGoldContainer, c.onRewardGoldContainer),
  };
}

class AppSurfaceCard extends InfoCard {
  const AppSurfaceCard({
    super.key,
    required super.child,
    super.padding,
    super.backgroundColor,
    super.borderColor,
    super.radius,
    super.onTap,
    super.semanticLabel,
  });
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    super.key,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String? subtitle, actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final heading = Semantics(
      header: true,
      child: Text(title, style: text.titleLarge),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (actionLabel == null)
          heading
        else
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              children: [
                heading,
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                  ),
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ),
          ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: text.bodySmall),
        ],
      ],
    );
  }
}

class IconStamp extends StatelessWidget {
  const IconStamp(
    this.icon, {
    super.key,
    this.color,
    this.background,
    this.size = 36,
  });
  final IconData icon;
  final Color? color, background;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: background ?? context.semanticColors.surfaceTinted,
      borderRadius: AppRadius.circular(AppRadius.sm),
    ),
    child: Icon(
      icon,
      size: size * .54,
      color: color ?? Theme.of(context).colorScheme.primary,
    ),
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(
    this.label,
    this.icon, {
    super.key,
    this.tone = StatusTone.neutral,
  });
  final String label;
  final IconData icon;
  final StatusTone tone;
  @override
  Widget build(BuildContext context) {
    final (bg, ink) = tone.colors(context.semanticColors);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.circular(14),
        border: context.semanticColors.isHighContrast
            ? Border.all(color: ink)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: ink),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium!.copyWith(color: ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DemoPill extends StatusBadge {
  const DemoPill({Key? key, String label = 'Mode simulasi'})
    : super(label, Icons.science_outlined, tone: StatusTone.info, key: key);
}

class WasteCategoryBadge extends StatelessWidget {
  const WasteCategoryBadge(
    this.category, {
    super.key,
    this.title,
    this.subtitle,
  });
  final WasteStreamCategory category;
  final String? title, subtitle;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconStamp(
        category.icon,
        color: context.semanticColors.isHighContrast
            ? context.semanticColors.textPrimary
            : category.color,
        background: category.tintColor,
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title ?? category.label,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (subtitle != null)
              Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    ],
  );
}

class StatTile extends StatelessWidget {
  const StatTile(
    this.label,
    this.value,
    this.icon, {
    super.key,
    this.tone = StatusTone.neutral,
    this.embedded = false,
  });
  final String label, value;
  final IconData icon;
  final StatusTone tone;
  final bool embedded;
  @override
  Widget build(BuildContext context) {
    final (bg, ink) = tone.colors(context.semanticColors);
    final text = Theme.of(context).textTheme;
    if (embedded) {
      return MergeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.semanticColors.borderSubtle)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xxs,
              children: [
                Text(value, style: tabularNumbers(text.headlineSmall!)),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xxs,
                  children: [
                    Icon(icon, size: 16, color: ink),
                    Expanded(child: Text(label, style: text.bodySmall)),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconStamp(icon, background: bg, color: ink, size: 32),
          const SizedBox(height: 10),
          Text(value, style: tabularNumbers(text.headlineSmall!)),
          const SizedBox(height: 2),
          Text(label, style: text.bodySmall),
        ],
      ),
    );
  }
}

/// Rows share their intrinsic height. Enlarged text gets the full content width.
class ResponsiveMetricGrid extends StatelessWidget {
  const ResponsiveMetricGrid({
    super.key,
    required this.children,
    this.columns = 2,
    this.minTileWidth = 138,
  });
  final List<Widget> children;
  final int columns;
  final double minTileWidth;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final cols =
          MediaQuery.textScalerOf(context).scale(16) >= 24 ||
              MediaQuery.sizeOf(context).width < 360
          ? 1
          : ((bounds.maxWidth + 8) / (minTileWidth + 8)).floor().clamp(
              1,
              columns,
            );
      return Column(
        spacing: 8,
        children: [
          for (var start = 0; start < children.length; start += cols)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  for (var i = start; i < start + cols; i++)
                    Expanded(
                      child: i < children.length
                          ? children[i]
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class LabelValueRow extends StatelessWidget {
  const LabelValueRow({super.key, required this.label, required this.value});
  final Widget label, value;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(16) >= 25) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [label, value],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 12,
      children: [
        Flexible(flex: 3, child: label),
        Flexible(flex: 2, child: value),
      ],
    );
  }
}

class InfoBanner extends StatelessWidget {
  const InfoBanner(
    this.message, {
    super.key,
    this.tone = StatusTone.info,
    this.icon = Icons.info_outline,
    this.action,
  });
  final String message;
  final StatusTone tone;
  final IconData icon;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final (bg, ink) = tone.colors(context.semanticColors);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 19, color: ink),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium!.copyWith(color: ink),
                  ),
                ),
              ],
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

class AppEmptyView extends StatelessWidget {
  const AppEmptyView(
    this.title,
    this.description, {
    super.key,
    this.icon = Icons.inbox_outlined,
    this.action,
  });
  final String title, description;
  final IconData icon;
  final Widget? action;
  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        IconStamp(icon),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        Text(description, style: Theme.of(context).textTheme.bodyMedium),
        ?action,
      ],
    ),
  );
}

class AppErrorView extends StatelessWidget {
  const AppErrorView(this.message, {super.key, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => InfoBanner(
    message,
    tone: StatusTone.warning,
    icon: Icons.cloud_off_outlined,
    action: TextButton.icon(
      onPressed: onRetry,
      icon: const Icon(Icons.refresh),
      label: const Text('Coba lagi'),
    ),
  );
}

class SkeletonCardList extends StatefulWidget {
  const SkeletonCardList({super.key, this.count = 2});
  final int count;
  @override
  State<SkeletonCardList> createState() => _SkeletonCardListState();
}

class _SkeletonCardListState extends State<SkeletonCardList>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
    lowerBound: .60,
    value: 1,
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat data',
    child: FadeTransition(
      opacity: _pulse,
      child: Column(
        spacing: 8,
        children: [
          for (var i = 0; i < widget.count; i++)
            AppSurfaceCard(
              child: Row(
                children: [
                  const SizedBox(width: 36, height: 36, child: SkeletonBox()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        const FractionallySizedBox(
                          widthFactor: .68,
                          child: SizedBox(height: 10, child: SkeletonBox()),
                        ),
                        const FractionallySizedBox(
                          widthFactor: .42,
                          child: SizedBox(height: 8, child: SkeletonBox()),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.semanticColors.surfaceTinted,
      borderRadius: AppRadius.circular(6),
    ),
  );
}

class WasteRow extends StatelessWidget {
  const WasteRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.tone = StatusTone.neutral,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final StatusTone tone;
  @override
  Widget build(BuildContext context) {
    final (bg, ink) = tone.colors(context.semanticColors);
    return Row(
      children: [
        IconStamp(icon, background: bg, color: ink),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              if (subtitle != null)
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
