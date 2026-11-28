import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

class TicketCountdownBadge extends StatefulWidget {
  const TicketCountdownBadge({
    super.key,
    required this.expires,
    required this.now,
  });

  final DateTime expires;
  final DateTime Function() now;

  @override
  State<TicketCountdownBadge> createState() => _TicketCountdownBadgeState();
}

class _TicketCountdownBadgeState extends State<TicketCountdownBadge> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleTick();
  }

  @override
  void didUpdateWidget(TicketCountdownBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expires != widget.expires || oldWidget.now != widget.now) {
      _scheduleTick();
    }
  }

  void _scheduleTick() {
    _timer?.cancel();
    final remaining = widget.expires.difference(widget.now());
    if (remaining <= Duration.zero) return;
    final stepMs = remaining.inHours >= 1 ? 60000 : 1000;
    final nextTick = remaining.inMilliseconds.remainder(stepMs) + 1;
    _timer = Timer(Duration(milliseconds: nextTick), () {
      setState(() {});
      _scheduleTick();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.expires.difference(widget.now());
    final label = switch (remaining) {
      <= Duration.zero => 'Kedaluwarsa',
      >= const Duration(hours: 1) =>
        'Sisa ${remaining.inHours} jam ${remaining.inMinutes.remainder(60)} menit',
      _ =>
        'Sisa ${remaining.inMinutes} menit ${remaining.inSeconds.remainder(60)} detik',
    };
    final ink = remaining < const Duration(hours: 2)
        ? context.semanticColors.onWarningContainer
        : context.semanticColors.textMuted;
    return Row(
      children: [
        Icon(Icons.schedule, size: 16, color: ink),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            label,
            style: tabularNumbers(
              Theme.of(context).textTheme.bodySmall!,
            ).copyWith(color: ink),
          ),
        ),
      ],
    );
  }
}
