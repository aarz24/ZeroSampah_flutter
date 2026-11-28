import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/widgets/ui_kit.dart';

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
    final controls = Material(
      color: colors.surfaceCard,
      borderRadius: AppRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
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
      ),
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        final overlayControls =
            bounds.maxWidth >= 320 &&
            MediaQuery.textScalerOf(context).scale(16) < 21;
        return AppSurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ClipRRect(
                borderRadius: AppRadius.circular(20),
                child: SizedBox(
                  height: overlayControls ? 288 : 232,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        controller: controller,
                        onDetect: (capture) {
                          final code = capture.barcodes.firstOrNull?.rawValue;
                          if (code != null) onCode(code);
                        },
                        overlayBuilder: (_, _) => Padding(
                          padding: EdgeInsets.only(
                            bottom: overlayControls ? 56 : 0,
                          ),
                          child: const Center(
                            child: SizedBox.square(
                              dimension: 158,
                              child: CustomPaint(painter: _QrCorners()),
                            ),
                          ),
                        ),
                        placeholderBuilder: (_) => ColoredBox(
                          color: colors.surfaceTinted,
                          child: const Center(child: Text('Membuka kamera…')),
                        ),
                        errorBuilder: (_, error) => ColoredBox(
                          color: colors.surfaceTinted,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              16,
                              16,
                              overlayControls ? 68 : 16,
                            ),
                            child: Center(
                              child: Text(
                                error.errorCode ==
                                        MobileScannerErrorCode.permissionDenied
                                    ? 'Izinkan akses kamera untuk memindai QR, atau masukkan kode manual.'
                                    : 'Kamera belum tersedia. Gunakan kode manual atau pilih tiket.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (overlayControls)
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: 8,
                          child: Center(child: controls),
                        ),
                    ],
                  ),
                ),
              ),
              if (!overlayControls) controls,
            ],
          ),
        );
      },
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

class _QrCorners extends CustomPainter {
  const _QrCorners();

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 20.0;
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(0, arm)
      ..lineTo(0, 0)
      ..lineTo(arm, 0)
      ..moveTo(w - arm, 0)
      ..lineTo(w, 0)
      ..lineTo(w, arm)
      ..moveTo(w, h - arm)
      ..lineTo(w, h)
      ..lineTo(w - arm, h)
      ..moveTo(arm, h)
      ..lineTo(0, h)
      ..lineTo(0, h - arm);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      path,
      stroke
        ..color = AppColors.ink
        ..strokeWidth = 6,
    );
    canvas.drawPath(
      path,
      stroke
        ..color = AppColors.green400
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_QrCorners oldDelegate) => false;
}
