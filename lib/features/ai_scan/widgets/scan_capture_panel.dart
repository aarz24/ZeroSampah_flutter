import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

class ScanCapturePanel extends StatelessWidget {
  const ScanCapturePanel({
    super.key,
    required this.busy,
    required this.retry,
    required this.photo,
    required this.onCamera,
    required this.onGallery,
  });

  final bool busy, retry;
  final Uint8List? photo;
  final VoidCallback onCamera, onGallery;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final picture = _FramingExample(photo: photo);
    final instructions = Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              busy
                  ? 'Membaca foto'
                  : retry
                  ? 'Coba foto lagi'
                  : 'Pilah dari foto',
              style: text.displaySmall!.copyWith(
                fontFamily: 'DM Serif Text',
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (busy) ...[
            Semantics(
              container: true,
              liveRegion: true,
              child: const Text(
                'Mengenali foto dan menyiapkan panduan pilah...',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (!MediaQuery.disableAnimationsOf(context))
              const ExcludeSemantics(child: LinearProgressIndicator()),
          ] else ...[
            Text(
              'Letakkan satu jenis sampah di tempat terang. Pastikan seluruh benda terlihat.',
              style: text.bodyLarge!.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            OverflowBar(
              alignment: MainAxisAlignment.start,
              overflowAlignment: OverflowBarAlignment.start,
              spacing: AppSpacing.xs,
              overflowSpacing: AppSpacing.xs,
              children: [
                FilledButton.icon(
                  onPressed: onCamera,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Foto sampah'),
                ),
                OutlinedButton.icon(
                  onPressed: onGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galeri'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
    return Material(
      color: colors.surfaceWarm,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
        borderRadius: AppRadius.circular(AppRadius.sm),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, bounds) {
          if (busy && photo == null) return instructions;
          if (bounds.maxWidth >= 620 &&
              MediaQuery.textScalerOf(context).scale(16) <= 24) {
            return Row(
              children: [
                Expanded(
                  flex: 9,
                  child: AspectRatio(aspectRatio: 1.5, child: picture),
                ),
                Expanded(flex: 11, child: instructions),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: bounds.maxWidth < 380 ? 152 : 196,
                child: picture,
              ),
              instructions,
            ],
          );
        },
      ),
    );
  }
}

class _FramingExample extends StatelessWidget {
  const _FramingExample({required this.photo});

  final Uint8List? photo;

  @override
  Widget build(BuildContext context) {
    // Match the ink at the edge of the print so the full object fits any frame.
    const ink = Color(0xFF034631);
    return ColoredBox(
      color: ink,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: photo == null
                ? Image.asset(
                    'assets/images/pilah-botol.webp',
                    fit: BoxFit.contain,
                    semanticLabel:
                        'Contoh pembingkaian satu botol plastik utuh.',
                  )
                : Image.memory(
                    photo!,
                    fit: BoxFit.contain,
                    semanticLabel: 'Foto sampah pilihan Anda',
                  ),
          ),
          const IgnorePointer(child: CustomPaint(painter: _FrameCorners())),
        ],
      ),
    );
  }
}

class _FrameCorners extends CustomPainter {
  const _FrameCorners();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF5E9C9)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    const inset = AppSpacing.sm, arm = AppSpacing.sm;
    final edge = Offset(size.width - inset, size.height - inset);
    final path = Path();
    for (final x in [inset, edge.dx]) {
      for (final y in [inset, edge.dy]) {
        path
          ..moveTo(x + (x == inset ? arm : -arm), y)
          ..lineTo(x, y)
          ..lineTo(x, y + (y == inset ? arm : -arm));
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_FrameCorners oldDelegate) => false;
}

class ScanEntryAction extends StatelessWidget {
  const ScanEntryAction({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title, detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: title,
      hint: detail,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.xs,
          ),
          child: Row(
            children: [
              Icon(icon, color: colors.onSuccessContainer),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleMedium),
                    Text(
                      detail,
                      style: text.bodyMedium!.copyWith(color: colors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.arrow_forward_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
