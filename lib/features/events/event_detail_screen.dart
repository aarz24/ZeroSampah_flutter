import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/user_role_provider.dart';
import '../../core/widgets/ui_kit.dart';
import 'event_model.dart';
import 'event_service.dart';
import 'widgets/event_notice.dart';

class EventDetailScreen extends ConsumerStatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});
  final String eventId;

  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  bool _busy = false;

  Future<void> _toggle(CleanUpEvent event, String userId, bool joined) async {
    if (_busy) return;
    if (joined) {
      final ok = await showAppConfirmDialog(
        context,
        title: 'Batalkan kepesertaan?',
        message: 'Tempatmu di ${event.title} akan tersedia untuk warga lain.',
        confirm: 'Batalkan kepesertaan',
        icon: Icons.event_busy_outlined,
        destructive: true,
      );
      if (!ok || !mounted || _busy) return;
    }
    setState(() => _busy = true);
    try {
      final service = ref.read(eventsProvider.notifier);
      if (joined) {
        await service.leaveEvent(event.id, userId);
      } else {
        await service.joinEvent(event.id, userId);
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                joined ? 'Kepesertaan dibatalkan.' : 'Kamu sudah terdaftar.',
              ),
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Kepesertaan belum berubah. Periksa koneksi, sesi, atau kuota kegiatan.',
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = ref
        .watch(eventsProvider)
        .where((e) => e.id == widget.eventId)
        .firstOrNull;
    final userId = ref.watch(
      userProfileProvider.select((profile) => profile.id),
    );
    if (event == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kegiatan')),
        body: PageLayout(
          children: [
            AppEmptyView(
              'Kegiatan tidak ditemukan',
              'Jadwal ini mungkin sudah dihapus.',
              icon: Icons.event_busy_outlined,
              action: TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('Kembali'),
              ),
            ),
          ],
        ),
      );
    }
    final joined = event.isJoined(userId);
    final action = event.status == EventStatus.completed
        ? const InfoBanner(
            'Kegiatan ini telah selesai.',
            icon: Icons.event_available_outlined,
          )
        : BusyFilledButton(
            joined
                ? 'Batalkan kepesertaan'
                : event.isFull
                ? 'Kuota penuh'
                : 'Ikuti kegiatan',
            icon: joined
                ? Icons.event_busy_outlined
                : Icons.event_available_outlined,
            outlined: joined,
            busy: _busy,
            busyLabel: joined ? 'Membatalkan…' : 'Mendaftar…',
            onPressed: !joined && event.isFull
                ? null
                : () => _toggle(event, userId, joined),
          );
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
        }
      },
      child: LayoutBuilder(
        builder: (context, bounds) {
          final wide = bounds.maxWidth / textScale >= 820;
          // A short viewport needs its action in the scrollable document.
          final sticky = !wide && bounds.maxHeight / textScale >= 240;
          final notice = EventNotice(event: event);
          final roster = _Attendance(
            event: event,
            joined: joined,
            action: sticky ? null : action,
          );
          return Scaffold(
            appBar: AppBar(title: const Text('Detail kegiatan')),
            body: PageLayout(
              maxWidth: wide ? 1080 : 680,
              padding: EdgeInsets.fromLTRB(
                wide ? AppSpacing.xl : AppSpacing.md,
                AppSpacing.sm,
                wide ? AppSpacing.xl : AppSpacing.md,
                AppSpacing.xl,
              ),
              gap: AppSpacing.lg,
              children: wide
                  ? [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.xl,
                        children: [
                          Expanded(flex: 2, child: notice),
                          Expanded(child: roster),
                        ],
                      ),
                    ]
                  : [notice, roster],
            ),
            bottomNavigationBar: sticky
                ? StickyBottomActionBar(child: action)
                : null,
          );
        },
      ),
    );
  }
}

class _Attendance extends StatelessWidget {
  const _Attendance({required this.event, required this.joined, this.action});

  final CleanUpEvent event;
  final bool joined;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final remaining = math.max(
      0,
      event.maxParticipants - event.currentParticipants,
    );
    final completed = event.status == EventStatus.completed;
    final ratio = event.maxParticipants > 0
        ? (event.currentParticipants / event.maxParticipants).clamp(0.0, 1.0)
        : 0.0;

    return Material(
      color: colors.surfaceCard,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.md),
        side: BorderSide(
          color: joined ? colors.onSuccessContainer : colors.borderSubtle,
          width: joined ? 1.5 : colors.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: colors.onSuccessContainer,
            child: const SizedBox(height: 4),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Semantics(
                      header: true,
                      child: Text('Kepesertaan', style: text.titleLarge),
                    ),
                    if (joined)
                      const StatusBadge(
                        'Kamu ikut',
                        Icons.check_circle_outline,
                        tone: StatusTone.success,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    completed
                        ? '${event.currentParticipants} peserta terdaftar'
                        : '$remaining tempat tersedia',
                    style: tabularNumbers(text.headlineMedium!).copyWith(
                      fontFamily: 'DM Serif Text',
                      fontWeight: FontWeight.normal,
                      color: colors.onSuccessContainer,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: colors.borderSubtle,
                        width: colors.borderWidth,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: AppRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 8,
                        color: colors.onSuccessContainer,
                        backgroundColor: colors.surfaceTinted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  completed
                      ? 'Kapasitas ${event.maxParticipants} peserta'
                      : '${event.currentParticipants} / ${event.maxParticipants} peserta terdaftar',
                  style: tabularNumbers(text.bodySmall!),
                ),
                if (joined && !completed) ...[
                  const SizedBox(height: AppSpacing.md),
                  const InfoBanner(
                    'Hadir 10 menit sebelum jadwal dimulai di titik kumpul.',
                    tone: StatusTone.success,
                    icon: Icons.task_alt_outlined,
                  ),
                ],
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  action!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
