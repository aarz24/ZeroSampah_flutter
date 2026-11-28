import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../reward_catalog.dart';

class RewardCatalogCard extends StatelessWidget {
  const RewardCatalogCard({
    super.key,
    required this.reward,
    required this.balance,
    required this.busy,
    required this.onRedeem,
    this.alignActions = false,
  });

  final Reward reward;
  final int? balance;
  final bool busy;
  final bool alignActions;
  final VoidCallback? onRedeem;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 24;
    final stubWidth = largeText ? 36.0 : 64.0;
    final ink = colors.isHighContrast ? colors.textPrimary : _inkFor(reward);
    final paper = Color.alphaBlend(
      ink.withValues(alpha: .14),
      colors.surfaceWarm,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: AppRadius.circular(AppRadius.sm),
      side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
    );
    final missing = balance == null ? null : reward.pointsCost - balance!;
    final partner = reward.partner;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Material(
        color: colors.surfaceCard,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: alignActions ? StackFit.expand : StackFit.loose,
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: stubWidth,
              child: ExcludeSemantics(
                child: CustomPaint(
                  painter: _CouponStamp(ink: ink, paper: paper),
                  child: Icon(
                    _iconFor(reward),
                    color: ink,
                    size: largeText ? 16 : 25,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                stubWidth + AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (partner != null &&
                      !reward.title.toLowerCase().contains(
                        partner.toLowerCase(),
                      ))
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                      child: Text(
                        partner,
                        style: text.labelMedium!.copyWith(color: ink),
                      ),
                    ),
                  Text(reward.title, style: text.titleMedium),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(reward.description, style: text.bodySmall),
                  const SizedBox(height: AppSpacing.xs),
                  if (alignActions) const Spacer(),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      Text(
                        formatPoints(reward.pointsCost),
                        style: tabularNumbers(
                          text.titleSmall!.copyWith(
                            color: colors.onRewardGoldContainer,
                          ),
                        ),
                      ),
                      if (busy || (missing != null && missing <= 0))
                        TextButton(
                          onPressed: busy ? null : onRedeem,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 36),
                            tapTargetSize: MaterialTapTargetSize.padded,
                            foregroundColor: colors.onSuccessContainer,
                            backgroundColor: colors.surfaceTinted,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            textStyle: text.labelMedium!.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.circular(AppRadius.xs),
                            ),
                          ),
                          child: Text(
                            busy ? 'Sedang menukar…' : 'Tukar sekarang',
                            semanticsLabel: busy
                                ? 'Sedang menukar ${reward.title}'
                                : 'Tukar sekarang, ${reward.title}',
                          ),
                        )
                      else if (missing != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          child: Text(
                            'Kurang ${formatPoints(missing)} lagi',
                            style: text.labelMedium!.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _inkFor(Reward reward) => switch (reward.id) {
  'v_gopay_10' => const Color(0xFF1D6674),
  'v_ovo_15' => const Color(0xFF64517D),
  'v_shopee_20' => const Color(0xFF954B2D),
  'v_grab_25' => AppColors.green800,
  _ => switch (reward.category) {
    RewardCategory.voucher => AppColors.teal700,
    RewardCategory.eco => const Color(0xFF566337),
    RewardCategory.donation => const Color(0xFF246552),
    RewardCategory.badge => AppColors.bronzeInk,
  },
};

IconData _iconFor(Reward reward) => switch (reward.id) {
  'v_gopay_10' => Icons.account_balance_wallet_outlined,
  'v_ovo_15' => Icons.credit_card_outlined,
  'v_shopee_20' => Icons.shopping_cart_outlined,
  'v_grab_25' => Icons.restaurant_outlined,
  'p_tas_lipat' => Icons.shopping_bag_outlined,
  'p_sedotan' => Icons.local_drink_outlined,
  'p_botol' => Icons.water_drop_outlined,
  'p_totebag' => Icons.work_outline,
  'p_lunchbox' => Icons.lunch_dining_outlined,
  'd_tanam_pohon' => Icons.park_outlined,
  'd_bersih_pantai' => Icons.waves_outlined,
  'd_adopsi_pohon' => Icons.spa_outlined,
  'd_bank_sampah' => Icons.recycling_outlined,
  'b_eco_warrior' => Icons.emoji_events_outlined,
  'b_zero_waste' => Icons.stars_outlined,
  _ => reward.category.icon,
};

/// A two-ink stamp with a rosette and the tear line of a paper coupon.
class _CouponStamp extends CustomPainter {
  const _CouponStamp({required this.ink, required this.paper});

  final Color ink;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(paper, BlendMode.srcOver);
    final center = size.center(Offset.zero);
    final radius = size.width * .38;
    final fineRule = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = ink.withValues(alpha: .19);
    // Parallel engraved arcs run off the paper on either end of the stub.
    for (final anchor in [Offset.zero, Offset(size.width, size.height)]) {
      for (var r = 8.0; r < radius * 2.1; r += 4) {
        canvas.drawCircle(anchor, r, fineRule);
      }
    }
    final seal = Path();
    const segments = 120;
    for (var i = 0; i < segments; i++) {
      final angle = 2 * math.pi * i / segments;
      final r = radius * (.93 + .07 * math.cos(12 * angle));
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        seal.moveTo(x, y);
      } else {
        seal.lineTo(x, y);
      }
    }
    seal.close();
    canvas.drawPath(seal, Paint()..color = paper);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ink.withValues(alpha: .73);
    canvas.drawPath(seal, outline);
    canvas.drawCircle(center, radius * .78, outline);
    final edge = size.width - .7;
    for (var y = 3.0; y < size.height; y += 7) {
      canvas.drawLine(Offset(edge, y), Offset(edge, y + 3), outline);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CouponStamp oldDelegate) =>
      ink != oldDelegate.ink || paper != oldDelegate.paper;
}
