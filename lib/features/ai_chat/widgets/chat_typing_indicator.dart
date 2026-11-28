import 'package:flutter/material.dart';

import '../../../core/widgets/ui_kit.dart';

class ChatTypingIndicator extends StatefulWidget {
  const ChatTypingIndicator({super.key});
  @override
  State<ChatTypingIndicator> createState() => _ChatTypingIndicatorState();
}

class _ChatTypingIndicatorState extends State<ChatTypingIndicator>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.primary;
    return Align(
      alignment: Alignment.centerLeft,
      child: AppSurfaceCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Semantics(
          liveRegion: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [
              ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, _) => Row(
                    spacing: 3,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Opacity(
                          opacity:
                              .4 +
                              .6 *
                                  (1 -
                                      ((_pulse.value * 3 - i).abs().clamp(
                                        0,
                                        1,
                                      ))),
                          child: Icon(Icons.circle, size: 6, color: ink),
                        ),
                    ],
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  'EcoBot sedang memproses…',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
