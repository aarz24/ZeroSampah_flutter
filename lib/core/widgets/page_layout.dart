import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'responsive_content_shell.dart';

export '../utils/formatters.dart' show formatRupiah;

/// Scrollable forms remain usable on small displays and with large text.
class PageLayout extends StatelessWidget {
  const PageLayout({
    super.key,
    required this.children,
    this.maxWidth = 680,
    this.gap = AppSpacing.md,
    this.padding = AppSpacing.pagePadding,
    this.physics,
    this.controller,
    this.header,
    this.onRefresh,
  });

  final List<Widget> children;
  final double maxWidth;
  final double gap;
  final EdgeInsetsGeometry padding;
  final ScrollPhysics? physics;
  final ScrollController? controller;
  final Widget? header;
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final items = [?header, ...children];
    final list = ListView.separated(
      controller: controller,
      padding: padding,
      physics: onRefresh == null
          ? physics
          : AlwaysScrollableScrollPhysics(parent: physics),
      itemCount: items.length,
      separatorBuilder: (_, _) => SizedBox(height: gap),
      itemBuilder: (context, index) =>
          ResponsiveContentShell(maxWidth: maxWidth, child: items[index]),
    );
    return SafeArea(
      child: onRefresh == null
          ? list
          : RefreshIndicator(onRefresh: onRefresh!, child: list),
    );
  }
}

class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.child,
    this.padding,
    this.backgroundColor,
    this.borderColor,
    this.radius = AppRadius.md,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double radius;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final shape = RoundedRectangleBorder(
      borderRadius: AppRadius.circular(radius),
      side: BorderSide(
        color: borderColor ?? colors.borderSubtle,
        width: colors.borderWidth,
      ),
    );
    final content = Padding(
      padding: padding ?? AppSpacing.cardPadding,
      child: child,
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: AppShadows.card(context),
      ),
      child: Material(
        color: backgroundColor ?? colors.surfaceCard,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? content
            : Semantics(
                button: true,
                label: semanticLabel,
                child: InkWell(
                  onTap: onTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 48,
                      minWidth: 48,
                    ),
                    child: content,
                  ),
                ),
              ),
      ),
    );
  }
}
