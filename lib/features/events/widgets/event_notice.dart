import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../event_model.dart';
import '../event_schedule_format.dart';

/// The date, meeting point and organizer appear together like a posted notice.
class EventNotice extends StatelessWidget {
  const EventNotice({super.key, required this.event});

  final CleanUpEvent event;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
    final border = BorderSide(
      color: colors.borderSubtle,
      width: colors.borderWidth,
    );
    final description = event.description.trim();
    return Material(
      color: colors.surfaceWarm,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.md),
        side: border,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!largeText)
            AspectRatio(
              aspectRatio: 2.8,
              child: Image.asset(
                'assets/images/kegiatan-banyumas.webp',
                fit: BoxFit.cover,
                alignment: const Alignment(0, -.2),
                excludeFromSemantics: true,
              ),
            ),
          _Dateline(event: event),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(
                      event.statusLabel,
                      event.statusIcon,
                      tone: switch (event.status) {
                        EventStatus.ongoing => StatusTone.success,
                        EventStatus.upcoming => StatusTone.warning,
                        EventStatus.completed => StatusTone.neutral,
                      },
                    ),
                    if (event.isDemo)
                      Text(
                        'Kegiatan simulasi',
                        style: text.labelMedium!.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  header: true,
                  child: Text(
                    event.title,
                    style: text.headlineMedium!.copyWith(
                      fontFamily: 'DM Serif Text',
                      fontSize: largeText ? 25 : 30,
                      fontWeight: FontWeight.normal,
                      height: 1.14,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                _Fact(
                  icon: Icons.place_outlined,
                  label: 'Lokasi kumpul',
                  value: event.location.trim().isEmpty
                      ? 'Lokasi belum dicantumkan'
                      : event.location,
                ),
                const SizedBox(height: AppSpacing.md),
                _Fact(
                  icon: Icons.groups_outlined,
                  label: 'Penyelenggara',
                  value: event.organizerName.trim().isEmpty
                      ? 'Penyelenggara belum dicantumkan'
                      : event.organizerName,
                ),
                if (description.isNotEmpty) ...[
                  Divider(
                    height: AppSpacing.xxl,
                    color: colors.borderSubtle,
                    thickness: colors.borderWidth,
                  ),
                  Semantics(
                    header: true,
                    child: Text('Tentang kegiatan', style: text.titleMedium),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(description, style: text.bodyLarge),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dateline extends StatelessWidget {
  const _Dateline({required this.event});
  final CleanUpEvent event;

  @override
  Widget build(BuildContext context) {
    final date = event.date.toLocal();
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    const paper = Color(0xFFFFF8E8);
    const gold = Color(0xFFF3D18D);
    final onInk = colors.isHighContrast ? Colors.white : paper;
    final accent = colors.isHighContrast ? Colors.white : gold;
    final weekday = eventWeekday(date);
    final clock = eventScheduleTime(event);
    final dateLabel = '$weekday, ${formatTanggal(date, shortMonth: false)}';
    return Semantics(
      container: true,
      label: '$dateLabel, $clock',
      excludeSemantics: true,
      child: ColoredBox(
        color: colors.isHighContrast
            ? Colors.black
            : const Color(0xFF163D32),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              final time = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.schedule_outlined, color: accent, size: 16),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      '$clock WIB',
                      style: tabularNumbers(
                        text.labelLarge!,
                      ).copyWith(color: accent),
                    ),
                  ),
                ],
              );
              if (bounds.maxWidth / scale < 230) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      dateLabel,
                      style: text.titleMedium!.copyWith(color: onInk),
                    ),
                    time,
                  ],
                );
              }
              final calendar = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    date.day.toString().padLeft(2, '0'),
                    style: tabularNumbers(text.displaySmall!).copyWith(
                      color: onInk,
                      fontFamily: 'DM Serif Text',
                      fontSize: 42,
                      fontWeight: FontWeight.normal,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          weekday,
                          style: text.labelMedium!.copyWith(color: accent),
                        ),
                        Text(
                          formatBulanTahun(date),
                          style: text.titleMedium!.copyWith(color: onInk),
                        ),
                      ],
                    ),
                  ),
                ],
              );
              return Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                children: [calendar, time],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          IconStamp(
            icon,
            size: 36,
            color: colors.onSuccessContainer,
            background: colors.surfaceTinted,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: text.labelMedium!.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: 2),
                Text(value, style: text.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
