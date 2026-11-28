import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

/// Primary bottom navigation shell styled in the app's Banyumas Passbook motif:
/// warm paper ground, crisp forest-ink active stamp, centered desktop dock,
/// and scrollable full-width targets when text is enlarged.
class HomeNavigationBar extends StatelessWidget {
  const HomeNavigationBar({
    super.key,
    required this.isOperator,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.pendingCount = 0,
  });

  final bool isOperator;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(12) / 12;

    Widget navGlyph(
      IconData icon, {
      required bool selected,
      int badgeCount = 0,
    }) {
      final glyph = Icon(
        icon,
        size: 21,
        color: selected ? Colors.white : colors.textMuted,
      );
      if (badgeCount <= 0) return glyph;
      final badgeFill = selected
          ? (colors.isHighContrast ? Colors.white : const Color(0xFFF3D18D))
          : colors.onSuccessContainer;
      final badgeInk = selected
          ? (colors.isHighContrast ? Colors.black : const Color(0xFF14532D))
          : Colors.white;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          glyph,
          Positioned(
            right: -9,
            top: -5,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: badgeFill,
                  borderRadius: AppRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: selected
                        ? colors.onSuccessContainer
                        : (colors.isHighContrast
                              ? Colors.black
                              : colors.surfaceWarm),
                    width: 1.5,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4.5,
                    vertical: 1,
                  ),
                  child: Text(
                    badgeCount > 9 ? '9+' : '$badgeCount',
                    style: tabularNumbers(text.labelSmall!).copyWith(
                      fontSize: 9.5,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: badgeInk,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    final destinations = isOperator
        ? [
            NavigationDestination(
              icon: navGlyph(
                Icons.qr_code_scanner_outlined,
                selected: false,
                badgeCount: pendingCount,
              ),
              selectedIcon: navGlyph(
                Icons.qr_code_scanner,
                selected: true,
                badgeCount: pendingCount,
              ),
              label: 'Scan Setoran',
            ),
            NavigationDestination(
              icon: navGlyph(Icons.receipt_long_outlined, selected: false),
              selectedIcon: navGlyph(Icons.receipt_long, selected: true),
              label: 'Rekap & Harga',
            ),
            NavigationDestination(
              icon: navGlyph(Icons.home_outlined, selected: false),
              selectedIcon: navGlyph(Icons.home_rounded, selected: true),
              label: 'Beranda Warga',
            ),
          ]
        : [
            NavigationDestination(
              icon: navGlyph(Icons.home_outlined, selected: false),
              selectedIcon: navGlyph(Icons.home_rounded, selected: true),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: navGlyph(Icons.center_focus_weak_outlined, selected: false),
              selectedIcon: navGlyph(Icons.center_focus_strong, selected: true),
              label: 'Pilah AI',
            ),
            NavigationDestination(
              icon: navGlyph(
                Icons.qr_code_2_outlined,
                selected: false,
                badgeCount: pendingCount,
              ),
              selectedIcon: navGlyph(
                Icons.qr_code_2,
                selected: true,
                badgeCount: pendingCount,
              ),
              label: 'Setor QR',
            ),
            NavigationDestination(
              icon: navGlyph(Icons.map_outlined, selected: false),
              selectedIcon: navGlyph(Icons.map_rounded, selected: true),
              label: 'Peta',
            ),
            NavigationDestination(
              icon: navGlyph(Icons.groups_outlined, selected: false),
              selectedIcon: navGlyph(Icons.groups_rounded, selected: true),
              label: 'Komunitas',
            ),
          ];

    final barSurface = colors.isHighContrast
        ? colors.surfaceCard
        : colors.surfaceWarm;

    return LayoutBuilder(
      builder: (context, constraints) {
        final logicalWidth = constraints.maxWidth / textScale;
        final docked = logicalWidth >= 680;
        final showOperatorTag = isOperator && logicalWidth >= 780;
        final maxDockWidth = isOperator ? 560.0 : 680.0;
        final barHeight = textScale > 1.3 ? 86.0 : (docked ? 64.0 : 68.0);

        Widget buildBar(double availableWidth) {
          final minItemWidth = (isOperator ? 104.0 : 68.0) * textScale;
          final requiredWidth = destinations.length * minItemWidth;
          final contentWidth = requiredWidth > availableWidth
              ? requiredWidth
              : availableWidth;

          final navBar = NavigationBarTheme(
            data: NavigationBarTheme.of(context).copyWith(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              indicatorColor: colors.onSuccessContainer,
              indicatorShape: RoundedRectangleBorder(
                borderRadius: AppRadius.circular(10),
                side: colors.isHighContrast
                    ? BorderSide(color: colors.textPrimary, width: 1.5)
                    : BorderSide.none,
              ),
              overlayColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.focused)) {
                  return colors.onSuccessContainer.withValues(alpha: .16);
                }
                if (states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.pressed)) {
                  return colors.onSuccessContainer.withValues(alpha: .08);
                }
                return null;
              }),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final active = states.contains(WidgetState.selected);
                return text.labelSmall!.copyWith(
                  fontSize: 11.5,
                  letterSpacing: active ? 0.1 : 0.15,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? colors.onSuccessContainer : colors.textMuted,
                );
              }),
            ),
            child: SizedBox(
              width: contentWidth,
              child: NavigationBar(
                height: barHeight,
                backgroundColor: Colors.transparent,
                selectedIndex: selectedIndex,
                onDestinationSelected: onDestinationSelected,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: destinations,
              ),
            ),
          );

          if (contentWidth <= availableWidth) return navBar;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: navBar,
          );
        }

        if (!docked) {
          return DecoratedBox(
            decoration: BoxDecoration(
              color: barSurface,
              border: Border(
                top: BorderSide(
                  color: colors.isHighContrast
                      ? colors.textPrimary
                      : colors.borderSubtle,
                  width: colors.borderWidth,
                ),
              ),
              boxShadow: AppShadows.stickyBar(context),
            ),
            child: SafeArea(
              top: false,
              child: buildBar(constraints.maxWidth),
            ),
          );
        }

        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.canvas,
            border: Border(
              top: BorderSide(
                color: colors.borderSubtle,
                width: colors.borderWidth,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: Align(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxDockWidth),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: barSurface,
                      borderRadius: AppRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: colors.isHighContrast
                            ? colors.textPrimary
                            : colors.borderSubtle,
                        width: colors.borderWidth,
                      ),
                      boxShadow: AppShadows.card(context),
                    ),
                    child: ClipRRect(
                      borderRadius: AppRadius.circular(AppRadius.md),
                      child: LayoutBuilder(
                        builder: (context, dockBounds) {
                          if (!showOperatorTag) {
                            return buildBar(dockBounds.maxWidth);
                          }
                          const tagWidth = 124.0;
                          return Row(
                            children: [
                              ExcludeSemantics(
                                child: SizedBox(
                                  width: tagWidth,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      spacing: AppSpacing.xxs,
                                      children: [
                                        Icon(
                                          Icons.storefront_outlined,
                                          size: 16,
                                          color: colors.onSuccessContainer,
                                        ),
                                        Flexible(
                                          child: Text(
                                            'Operator',
                                            style: text.labelMedium!.copyWith(
                                              color: colors.onSuccessContainer,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: 32,
                                child: VerticalDivider(
                                  width: 1,
                                  thickness: colors.borderWidth,
                                  color: colors.borderSubtle,
                                ),
                              ),
                              Expanded(
                                child: buildBar(
                                  dockBounds.maxWidth - tagWidth - 1,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
