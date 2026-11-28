import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'surfaces.dart';

class PhotoCaptureCard extends StatelessWidget {
  const PhotoCaptureCard({
    super.key,
    required this.title,
    required this.hint,
    required this.onCamera,
    this.photo,
    this.cameraLabel = 'Ambil foto',
    this.onGallery,
    this.onRemove,
    this.secondary,
    this.extra,
    this.busy = false,
    this.busyLabel = 'Memproses foto…',
  });
  final String title, hint, cameraLabel, busyLabel;
  final Uint8List? photo;
  final VoidCallback? onCamera, onGallery, onRemove;
  final Widget? secondary, extra;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    final c = context.semanticColors;
    final t = Theme.of(context).textTheme;
    final secondaryActions = [
      if (onGallery != null)
        OutlinedButton.icon(
          onPressed: onGallery,
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Galeri'),
        ),
      ?secondary,
      if (photo != null && onRemove != null)
        TextButton.icon(
          onPressed: onRemove,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Hapus'),
        ),
    ];
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          if (photo == null && !busy)
            CustomPaint(
              foregroundPainter: _DashFrame(
                c.isHighContrast ? c.textPrimary : c.success,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: c.surfaceTinted,
                  borderRadius: AppRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 24,
                ),
                child: Column(
                  children: [
                    IconStamp(
                      Icons.center_focus_strong_rounded,
                      background: Theme.of(context).colorScheme.primary,
                      color: Theme.of(context).colorScheme.onPrimary,
                      size: 46,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: t.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hint,
                      style: t.bodyMedium!.copyWith(color: c.textMuted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          if (photo != null)
            ClipRRect(
              borderRadius: AppRadius.circular(12),
              child: Stack(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 176,
                    child: Image.memory(
                      photo!,
                      fit: BoxFit.cover,
                      semanticLabel: title,
                    ),
                  ),
                  if (busy)
                    Positioned.fill(
                      child: ColoredBox(
                        color: c.textPrimary.withValues(alpha: .28),
                      ),
                    )
                  else
                    const Positioned(
                      left: 8,
                      top: 8,
                      child: StatusBadge(
                        'Foto siap',
                        Icons.check,
                        tone: StatusTone.success,
                      ),
                    ),
                ],
              ),
            ),
          if (busy)
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.surfaceTinted,
                borderRadius: AppRadius.circular(AppRadius.sm),
              ),
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    Row(
                      spacing: AppSpacing.sm,
                      children: [
                        const IconStamp(Icons.document_scanner_outlined),
                        Expanded(
                          child: Semantics(
                            container: true,
                            liveRegion: true,
                            child: Text(busyLabel, style: t.titleMedium),
                          ),
                        ),
                      ],
                    ),
                    if (!MediaQuery.disableAnimationsOf(context))
                      const ExcludeSemantics(child: LinearProgressIndicator()),
                  ],
                ),
              ),
            )
          else ...[
            GradientButton.icon(
              label: photo == null ? cameraLabel : 'Ambil ulang',
              icon: Icons.photo_camera_outlined,
              onPressed: onCamera,
            ),
            if (secondaryActions.isNotEmpty)
              ResponsiveMetricGrid(
                columns: secondaryActions.length,
                minTileWidth: 120,
                children: secondaryActions,
              ),
            ?extra,
          ],
        ],
      ),
    );
  }
}

class _DashFrame extends CustomPainter {
  const _DashFrame(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.6),
          const Radius.circular(12),
        ),
      );
    final p = Paint()
      ..color = color.withValues(alpha: .59)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final m in outline.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 4), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashFrame old) => color != old.color;
}
