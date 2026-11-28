import 'package:flutter/material.dart';

import 'app_semantic_colors.dart';

abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  static const pagePadding = EdgeInsets.fromLTRB(md, sm, md, 28);
  static const cardPadding = EdgeInsets.all(md);
  static const sheetPadding = EdgeInsets.fromLTRB(xl, sm, xl, xl);
}

abstract final class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;

  static BorderRadius circular(double radius) => BorderRadius.circular(radius);
}

abstract final class AppShadows {
  static List<BoxShadow> card(BuildContext context) =>
      context.semanticColors.isHighContrast
      ? const []
      : const [
          BoxShadow(
            color: Color(0x0D14532D),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ];

  static List<BoxShadow> hero(BuildContext context) =>
      context.semanticColors.isHighContrast
      ? const []
      : const [
          BoxShadow(
            color: Color(0x1814532D),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ];

  static List<BoxShadow> stickyBar(BuildContext context) =>
      context.semanticColors.isHighContrast
      ? const []
      : const [
          BoxShadow(
            color: Color(0x0D14532D),
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ];
}

abstract final class AppMotion {
  static const fast = Duration(milliseconds: 160);
  static const normal = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 400);
  static const curve = Curves.easeOutCubic;

  static Duration effectiveDuration(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
