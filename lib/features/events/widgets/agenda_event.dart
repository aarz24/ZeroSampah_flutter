import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';
import '../event_model.dart';
import '../event_schedule_format.dart';

TextStyle agendaHeading(BuildContext context, double size, {Color? color}) =>
    Theme.of(context).textTheme.headlineSmall!.copyWith(
      fontFamily: 'DM Serif Text',
      fontWeight: FontWeight.w400,
      fontSize: size,
      height: 1.12,
      letterSpacing: -.4,
      color: color,
    );

class AgendaEvent extends StatelessWidget {
  const AgendaEvent({
    super.key,
    required this.event,
    required this.joined,
    required this.showDemo,
    required this.onOpen,
    this.featured = false,
    this.poster = false,
  });

  final CleanUpEvent event;
  final bool joined, showDemo, featured, poster;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final date = event.date.toLocal();
    final when = '${eventWeekday(date)}, ${formatTanggal(date)}';
    final time = eventScheduleTime(event);
    final location = event.location.trim().isEmpty
        ? 'Lokasi belum dicantumkan'
        : event.location;
    final detail = [
      event.title,
      event.statusLabel,
      when,
      time,
      location,
      '${event.currentParticipants} dari ${event.maxParticipants} peserta',
      if (joined) 'Kamu ikut' else if (event.isFull) 'Kuota penuh',
      if (showDemo) 'Simulasi',
    ].join(', ');

    if (featured) {
      return _FeaturedNoticeCard(
        event: event,
        joined: joined,
        showDemo: showDemo,
        poster: poster,
        when: when,
        time: time,
        location: location,
        semanticLabel: detail,
        onOpen: onOpen,
      );
    }

    return _AgendaLedgerRow(
      event: event,
      joined: joined,
      showDemo: showDemo,
      date: date,
      time: time,
      location: location,
      semanticLabel: detail,
      onOpen: onOpen,
    );
  }
}

class _FeaturedNoticeCard extends StatelessWidget {
  const _FeaturedNoticeCard({
    required this.event,
    required this.joined,
    required this.showDemo,
    required this.poster,
    required this.when,
    required this.time,
    required this.location,
    required this.semanticLabel,
    required this.onOpen,
  });

  final CleanUpEvent event;
  final bool joined, showDemo, poster;
  final String when, time, location, semanticLabel;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    const paper = Color(0xFFFFF8E8);
    const gold = Color(0xFFF3D18D);
    final forest = colors.isHighContrast ? Colors.black : const Color(0xFF163D32);
    final onForest = colors.isHighContrast ? Colors.white : paper;
    final accentOnForest = colors.isHighContrast ? Colors.white : gold;
    final ongoing = event.status == EventStatus.ongoing;

    final art = Image.asset(
      'assets/images/kegiatan-banyumas.webp',
      fit: BoxFit.cover,
      alignment: const Alignment(0, -.15),
      excludeFromSemantics: true,
    );

    Widget titleBlock({required bool compact}) => Padding(
      padding: EdgeInsets.all(poster ? AppSpacing.lg : AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xxs,
            children: [
              Icon(
                ongoing
                    ? Icons.play_circle_outline
                    : Icons.event_available_outlined,
                size: 16,
                color: accentOnForest,
              ),
              Flexible(
                child: Text(
                  ongoing ? 'SEDANG BERLANGSUNG' : 'KEGIATAN TERDEKAT',
                  style: text.labelSmall!.copyWith(
                    color: accentOnForest,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            event.title,
            style: agendaHeading(
              context,
              poster ? 28 : (compact ? 22 : 25),
              color: onForest,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                when,
                style: text.labelLarge!.copyWith(color: onForest),
              ),
              Text(
                time,
                style: tabularNumbers(
                  text.labelMedium!,
                ).copyWith(color: accentOnForest),
              ),
            ],
          ),
        ],
      ),
    );

    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      hint: 'Lihat rincian kegiatan',
      onTap: onOpen,
      excludeSemantics: true,
      child: Material(
        color: joined ? colors.surfaceTinted : colors.surfaceWarm,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.circular(AppRadius.md),
          side: BorderSide(
            color: joined ? colors.onSuccessContainer : colors.borderSubtle,
            width: joined ? 1.5 : colors.borderWidth,
          ),
        ),
        child: InkWell(
          onTap: onOpen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (poster) AspectRatio(aspectRatio: 1.9, child: art),
              ColoredBox(
                color: forest,
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final scale =
                        MediaQuery.textScalerOf(context).scale(16) / 16;
                    final available = bounds.maxWidth / scale;
                    final compact = available < 285;
                    if (poster || compact) {
                      return titleBlock(compact: compact);
                    }
                    final artWidth = (bounds.maxWidth * .38).clamp(
                      108.0,
                      236.0,
                    );
                    return Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Positioned(
                          top: 0,
                          right: 0,
                          bottom: 0,
                          width: artWidth,
                          child: art,
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: 146,
                            maxWidth: bounds.maxWidth - artWidth,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: titleBlock(compact: false),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Divider(
                height: 1,
                thickness: colors.borderWidth,
                color: colors.borderSubtle,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final scale =
                        MediaQuery.textScalerOf(context).scale(16) / 16;
                    final showArrow = bounds.maxWidth / scale >= 210;
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: AppSpacing.xxs,
                            children: [
                              _MetaLine(
                                icon: Icons.place_outlined,
                                label: location,
                                strong: true,
                              ),
                              _SummaryMeta(
                                event: event,
                                time: time,
                                joined: joined,
                                showDemo: showDemo,
                                includeTime: false,
                              ),
                            ],
                          ),
                        ),
                        if (showArrow) ...[
                          const SizedBox(width: AppSpacing.sm),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.onSuccessContainer,
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(AppSpacing.xs),
                              child: Icon(
                                Icons.arrow_forward,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgendaLedgerRow extends StatelessWidget {
  const _AgendaLedgerRow({
    required this.event,
    required this.joined,
    required this.showDemo,
    required this.date,
    required this.time,
    required this.location,
    required this.semanticLabel,
    required this.onOpen,
  });

  final CleanUpEvent event;
  final bool joined, showDemo;
  final DateTime date;
  final String time, location, semanticLabel;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final completed = event.status == EventStatus.completed;

    return Semantics(
      container: true,
      button: true,
      label: semanticLabel,
      hint: 'Lihat rincian kegiatan',
      onTap: onOpen,
      excludeSemantics: true,
      child: Material(
        color: joined ? colors.surfaceTinted : Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: colors.borderSubtle,
                width: colors.borderWidth,
              ),
              left: BorderSide(
                color: joined ? colors.onSuccessContainer : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: InkWell(
            onTap: onOpen,
            child: LayoutBuilder(
              builder: (context, bounds) {
                final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                final info = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      event.title,
                      style: text.titleMedium!.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    _MetaLine(icon: Icons.place_outlined, label: location),
                    const SizedBox(height: AppSpacing.xs),
                    _SummaryMeta(
                      event: event,
                      time: time,
                      joined: joined,
                      showDemo: showDemo,
                      includeTime: true,
                    ),
                  ],
                );

                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    joined ? AppSpacing.sm : AppSpacing.xxs,
                    AppSpacing.md,
                    AppSpacing.xxs,
                    AppSpacing.md,
                  ),
                  child: bounds.maxWidth / scale < 250
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.xs,
                          children: [
                            Text(
                              '${eventWeekday(date)}, ${formatTanggal(date)}',
                              style: text.labelLarge!.copyWith(
                                color: colors.onSuccessContainer,
                              ),
                            ),
                            info,
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 52 * scale,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    eventWeekday(
                                      date,
                                    ).substring(0, 3).toUpperCase(),
                                    style: text.labelSmall!.copyWith(
                                      color: colors.textMuted,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  Text(
                                    date.day.toString().padLeft(2, '0'),
                                    style: tabularNumbers(
                                      agendaHeading(
                                        context,
                                        30,
                                        color: completed
                                            ? colors.textMuted
                                            : colors.onSuccessContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(child: info),
                            const SizedBox(width: AppSpacing.xs),
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.chevron_right,
                                size: 19,
                                color: colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryMeta extends StatelessWidget {
  const _SummaryMeta({
    required this.event,
    required this.time,
    required this.joined,
    required this.showDemo,
    required this.includeTime,
  });

  final CleanUpEvent event;
  final String time;
  final bool joined, showDemo, includeTime;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xxs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (includeTime)
          _MetaLine(icon: Icons.schedule_outlined, label: time, tabular: true),
        _MetaLine(
          icon: Icons.people_outline,
          label: event.isFull
              ? 'Kuota penuh'
              : '${event.currentParticipants}/${event.maxParticipants} peserta',
          tabular: true,
        ),
        if (joined)
          _MetaLine(
            icon: Icons.check_circle_outline,
            label: 'Kamu ikut',
            color: colors.onSuccessContainer,
            strong: true,
          ),
        if (showDemo)
          Text(
            'Simulasi',
            style: Theme.of(
              context,
            ).textTheme.labelSmall!.copyWith(color: colors.textMuted),
          ),
      ],
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({
    required this.icon,
    required this.label,
    this.color,
    this.strong = false,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final Color? color;
  final bool strong, tabular;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final ink =
        color ?? (strong ? colors.textPrimary : colors.textMuted);
    final baseStyle = Theme.of(context).textTheme.bodySmall!.copyWith(
      color: ink,
      fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: ink),
        const SizedBox(width: AppSpacing.xxs),
        Flexible(
          child: Text(
            label,
            style: tabular ? tabularNumbers(baseStyle) : baseStyle,
          ),
        ),
      ],
    );
  }
}
