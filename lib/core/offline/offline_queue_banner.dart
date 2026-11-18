import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env_config.dart';
import 'offline_queue_service.dart';

/// Keep one instance mounted in Home so pending writes retry after app resume.
class OfflineQueueBanner extends ConsumerStatefulWidget {
  const OfflineQueueBanner({super.key});
  @override
  ConsumerState<OfflineQueueBanner> createState() => _OfflineQueueBannerState();
}

class _OfflineQueueBannerState extends ConsumerState<OfflineQueueBanner>
    with WidgetsBindingObserver {
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!EnvConfig.isDemoMode) {
      _retryTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => _retry(),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) => _retry());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _retry();
    }
  }

  void _retry() {
    if (!mounted || EnvConfig.isDemoMode) {
      return;
    }
    unawaited(
      ref
          .read(offlineQueueProvider.notifier)
          .retrySyncAll(includeBlocked: false),
    );
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final queue = ref.watch(offlineQueueProvider);
    final demo = EnvConfig.isDemoMode;
    if (!demo && queue.pendingSyncCount == 0 && queue.error == null) {
      return const SizedBox.shrink();
    }
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              demo
                  ? 'Mode Demo Lokal — data simulasi'
                  : '${queue.pendingSyncCount} aksi menunggu sinkronisasi',
            ),
            if (!demo && queue.error != null) Text(queue.error!),
            if (!demo && queue.pendingSyncCount > 0)
              TextButton.icon(
                onPressed: queue.isSyncing
                    ? null
                    : () => ref
                          .read(offlineQueueProvider.notifier)
                          .retrySyncAll(),
                icon: const Icon(Icons.sync),
                label: Text(queue.isSyncing ? 'Menyinkronkan…' : 'Sinkronkan'),
              ),
          ],
        ),
      ),
    );
  }
}
