import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/widgets/ui_kit.dart';
import 'counter_palette.dart';

/// The open camera, framed like the counter panel: forest cloth around the
/// picture, a gold reticle over a dimmed edge and cream controls.
class QrScannerViewfinder extends StatelessWidget {
  const QrScannerViewfinder({
    super.key,
    required this.controller,
    required this.onCode,
    required this.onClose,
  });

  final MobileScannerController controller;
  final ValueChanged<String> onCode;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final palette = CounterPalette.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 21;
    final controls = TextButtonTheme(
      data: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.paper,
          disabledForegroundColor: palette.paper.withValues(alpha: .55),
          overlayColor: palette.paper,
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.xxs,
        children: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: controller,
            builder: (_, state, _) => ScannerTorchButton(
              state: state,
              onToggle: controller.toggleTorch,
            ),
          ),
          TextButton.icon(
            onPressed: onClose,
            icon: const Icon(Icons.close),
            label: const Text('Tutup kamera'),
          ),
        ],
      ),
    );
    // Before the picture arrives, the window stays a dark screen with the
    // aiming frame so the panel never looks empty.
    Widget notice(String message) => SizedBox.expand(
      child: ColoredBox(
        color: Color.lerp(palette.cloth, Colors.black, .45)!,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const QrScanReticle(dim: false),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl + AppSpacing.md),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium!.copyWith(color: palette.paper),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Material(
      color: palette.cloth,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: colors.isHighContrast
            ? BorderSide(color: colors.textPrimary, width: colors.borderWidth)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Row(
              spacing: AppSpacing.xs,
              children: [
                Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 17,
                  color: palette.gold,
                ),
                Expanded(
                  child: Text(
                    largeText ? 'Kamera aktif' : 'KAMERA AKTIF',
                    style: largeText
                        ? text.labelLarge!.copyWith(color: palette.gold)
                        : counterEyebrow(context, palette.gold),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: ClipRRect(
              borderRadius: AppRadius.circular(AppRadius.xs),
              child: SizedBox(
                height: largeText ? 232 : 288,
                child: MobileScanner(
                  controller: controller,
                  onDetect: (capture) {
                    final code = capture.barcodes.firstOrNull?.rawValue;
                    if (code != null) onCode(code);
                  },
                  overlayBuilder: (_, _) => const QrScanReticle(),
                  placeholderBuilder: (_) => notice('Membuka kamera…'),
                  errorBuilder: (_, error) => notice(
                    error.errorCode == MobileScannerErrorCode.permissionDenied
                        ? 'Izinkan akses kamera untuk memindai QR, atau masukkan kode manual.'
                        : 'Kamera belum tersedia. Gunakan kode manual atau pilih tiket.',
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.xxs,
            ),
            child: Text(
              'Tahan QR warga di dalam bingkai. Tiket terbuka otomatis.',
              textAlign: TextAlign.center,
              style: text.bodySmall!.copyWith(color: palette.paper),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
            child: controls,
          ),
        ],
      ),
    );
  }
}

class ScannerTorchButton extends StatelessWidget {
  const ScannerTorchButton({
    super.key,
    required this.state,
    required this.onToggle,
  });

  final MobileScannerState state;
  final Future<void> Function() onToggle;

  @override
  Widget build(BuildContext context) {
    final on = state.torchState == TorchState.on;
    final available =
        state.isRunning && state.torchState != TorchState.unavailable;
    final label = switch (state.torchState) {
      TorchState.on => 'Matikan lampu',
      TorchState.unavailable when state.isRunning => 'Tanpa lampu',
      _ => 'Nyalakan lampu',
    };
    return Semantics(
      toggled: available ? on : null,
      child: TextButton.icon(
        onPressed: available
            ? () async {
                try {
                  await onToggle();
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Lampu kamera belum bisa diubah.'),
                      ),
                    );
                  }
                }
              }
            : null,
        icon: Icon(on ? Icons.flash_on : Icons.flash_off),
        label: Text(label),
      ),
    );
  }
}

/// The aiming frame drawn over the camera picture.
class QrScanReticle extends StatelessWidget {
  const QrScanReticle({super.key, this.dim = true});

  /// Shades the picture outside the frame.
  final bool dim;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      size: Size.infinite,
      painter: _Reticle(gold: CounterPalette.of(context).gold, dim: dim),
    ),
  );
}

/// Dims the picture outside a centred square and marks its corners in gold.
class _Reticle extends CustomPainter {
  const _Reticle({required this.gold, required this.dim});

  final Color gold;
  final bool dim;

  @override
  void paint(Canvas canvas, Size size) {
    final side = (size.shortestSide * .66).clamp(120.0, 220.0);
    final window = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );
    const corner = Radius.circular(AppRadius.sm);
    if (dim) {
      canvas.drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRRect(RRect.fromRectAndRadius(window, corner)),
        Paint()..color = const Color(0x66000000),
      );
    }
    const arm = 26.0;
    final l = window.left, t = window.top, r = window.right, b = window.bottom;
    final path = Path()
      ..moveTo(l, t + arm)
      ..lineTo(l, t)
      ..lineTo(l + arm, t)
      ..moveTo(r - arm, t)
      ..lineTo(r, t)
      ..lineTo(r, t + arm)
      ..moveTo(r, b - arm)
      ..lineTo(r, b)
      ..lineTo(r - arm, b)
      ..moveTo(l + arm, b)
      ..lineTo(l, b)
      ..lineTo(l, b - arm);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      path,
      stroke
        ..color = const Color(0x8C000000)
        ..strokeWidth = 7,
    );
    canvas.drawPath(
      path,
      stroke
        ..color = gold
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(_Reticle oldDelegate) =>
      gold != oldDelegate.gold || dim != oldDelegate.dim;
}
