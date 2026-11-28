import 'package:flutter/material.dart';

import 'app_colors.dart';

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.canvas,
    required this.surfaceCard,
    required this.surfaceTinted,
    required this.surfaceWarm,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textMuted,
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.danger,
    required this.dangerContainer,
    required this.onDangerContainer,
    required this.info,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.rewardGold,
    required this.rewardGoldContainer,
    required this.onRewardGoldContainer,
    required this.chartOrganic,
    required this.chartInorganic,
    required this.isHighContrast,
  });

  final Color canvas;
  final Color surfaceCard;
  final Color surfaceTinted;
  final Color surfaceWarm;
  final Color borderSubtle;
  final Color textPrimary;
  final Color textMuted;
  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color danger;
  final Color dangerContainer;
  final Color onDangerContainer;
  final Color info;
  final Color infoContainer;
  final Color onInfoContainer;
  final Color rewardGold;
  final Color rewardGoldContainer;
  final Color onRewardGoldContainer;
  final Color chartOrganic;
  final Color chartInorganic;
  final bool isHighContrast;

  double get borderWidth => isHighContrast ? 1.5 : 1;

  static const light = AppSemanticColors(
    canvas: AppColors.canvas,
    surfaceCard: Colors.white,
    surfaceTinted: AppColors.surfaceTinted,
    surfaceWarm: AppColors.surfaceWarm,
    borderSubtle: AppColors.borderSubtle,
    textPrimary: AppColors.ink,
    textMuted: AppColors.slateMuted,
    success: AppColors.green700,
    successContainer: AppColors.green100,
    onSuccessContainer: AppColors.green900,
    warning: Color(0xFFB45309),
    warningContainer: AppColors.amber100,
    onWarningContainer: Color(0xFF78350F),
    danger: Color(0xFFDC2626),
    dangerContainer: Color(0xFFFEE2E2),
    onDangerContainer: Color(0xFF7F1D1D),
    info: AppColors.teal700,
    infoContainer: Color(0xFFCCFBF1),
    onInfoContainer: Color(0xFF134E4A),
    rewardGold: AppColors.amber600,
    rewardGoldContainer: AppColors.amber100,
    onRewardGoldContainer: Color(0xFF78350F),
    chartOrganic: AppColors.green700,
    chartInorganic: AppColors.teal600,
    isHighContrast: false,
  );

  static const highContrast = AppSemanticColors(
    canvas: Colors.white,
    surfaceCard: Colors.white,
    surfaceTinted: Color(0xFFF2F7F3),
    surfaceWarm: Color(0xFFFFFBEB),
    borderSubtle: AppColors.green900,
    textPrimary: Colors.black,
    textMuted: Color(0xFF1F2937),
    success: Color(0xFF065F46),
    successContainer: Color(0xFFD1FAE5),
    onSuccessContainer: Color(0xFF052E16),
    warning: Color(0xFF78350F),
    warningContainer: Color(0xFFFDE68A),
    onWarningContainer: Color(0xFF451A03),
    danger: Color(0xFF991B1B),
    dangerContainer: Color(0xFFFECACA),
    onDangerContainer: Color(0xFF450A0A),
    info: Color(0xFF115E59),
    infoContainer: Color(0xFF99F6E4),
    onInfoContainer: Color(0xFF042F2E),
    rewardGold: Color(0xFF92400E),
    rewardGoldContainer: Color(0xFFFDE68A),
    onRewardGoldContainer: Color(0xFF451A03),
    chartOrganic: Color(0xFF065F46),
    chartInorganic: Color(0xFF0F5B54),
    isHighContrast: true,
  );

  @override
  AppSemanticColors copyWith({
    Color? canvas,
    Color? surfaceCard,
    Color? surfaceTinted,
    Color? surfaceWarm,
    Color? borderSubtle,
    Color? textPrimary,
    Color? textMuted,
    Color? success,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? danger,
    Color? dangerContainer,
    Color? onDangerContainer,
    Color? info,
    Color? infoContainer,
    Color? onInfoContainer,
    Color? rewardGold,
    Color? rewardGoldContainer,
    Color? onRewardGoldContainer,
    Color? chartOrganic,
    Color? chartInorganic,
    bool? isHighContrast,
  }) => AppSemanticColors(
    canvas: canvas ?? this.canvas,
    surfaceCard: surfaceCard ?? this.surfaceCard,
    surfaceTinted: surfaceTinted ?? this.surfaceTinted,
    surfaceWarm: surfaceWarm ?? this.surfaceWarm,
    borderSubtle: borderSubtle ?? this.borderSubtle,
    textPrimary: textPrimary ?? this.textPrimary,
    textMuted: textMuted ?? this.textMuted,
    success: success ?? this.success,
    successContainer: successContainer ?? this.successContainer,
    onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
    warning: warning ?? this.warning,
    warningContainer: warningContainer ?? this.warningContainer,
    onWarningContainer: onWarningContainer ?? this.onWarningContainer,
    danger: danger ?? this.danger,
    dangerContainer: dangerContainer ?? this.dangerContainer,
    onDangerContainer: onDangerContainer ?? this.onDangerContainer,
    info: info ?? this.info,
    infoContainer: infoContainer ?? this.infoContainer,
    onInfoContainer: onInfoContainer ?? this.onInfoContainer,
    rewardGold: rewardGold ?? this.rewardGold,
    rewardGoldContainer: rewardGoldContainer ?? this.rewardGoldContainer,
    onRewardGoldContainer: onRewardGoldContainer ?? this.onRewardGoldContainer,
    chartOrganic: chartOrganic ?? this.chartOrganic,
    chartInorganic: chartInorganic ?? this.chartInorganic,
    isHighContrast: isHighContrast ?? this.isHighContrast,
  );

  @override
  AppSemanticColors lerp(AppSemanticColors? other, double t) {
    if (other == null) return this;
    Color blend(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppSemanticColors(
      canvas: blend(canvas, other.canvas),
      surfaceCard: blend(surfaceCard, other.surfaceCard),
      surfaceTinted: blend(surfaceTinted, other.surfaceTinted),
      surfaceWarm: blend(surfaceWarm, other.surfaceWarm),
      borderSubtle: blend(borderSubtle, other.borderSubtle),
      textPrimary: blend(textPrimary, other.textPrimary),
      textMuted: blend(textMuted, other.textMuted),
      success: blend(success, other.success),
      successContainer: blend(successContainer, other.successContainer),
      onSuccessContainer: blend(onSuccessContainer, other.onSuccessContainer),
      warning: blend(warning, other.warning),
      warningContainer: blend(warningContainer, other.warningContainer),
      onWarningContainer: blend(onWarningContainer, other.onWarningContainer),
      danger: blend(danger, other.danger),
      dangerContainer: blend(dangerContainer, other.dangerContainer),
      onDangerContainer: blend(onDangerContainer, other.onDangerContainer),
      info: blend(info, other.info),
      infoContainer: blend(infoContainer, other.infoContainer),
      onInfoContainer: blend(onInfoContainer, other.onInfoContainer),
      rewardGold: blend(rewardGold, other.rewardGold),
      rewardGoldContainer: blend(
        rewardGoldContainer,
        other.rewardGoldContainer,
      ),
      onRewardGoldContainer: blend(
        onRewardGoldContainer,
        other.onRewardGoldContainer,
      ),
      chartOrganic: blend(chartOrganic, other.chartOrganic),
      chartInorganic: blend(chartInorganic, other.chartInorganic),
      isHighContrast: t < 0.5 ? isHighContrast : other.isHighContrast,
    );
  }
}

extension SemanticColorsContext on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ??
      (MediaQuery.highContrastOf(this)
          ? AppSemanticColors.highContrast
          : AppSemanticColors.light);
}
