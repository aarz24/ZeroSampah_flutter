import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env_config.dart';
import 'offline_queue_service.dart';
import '../widgets/ui_kit.dart';

/// Keep one instance mounted in Home so pending writes retry after app resume.
class OfflineSyncDriver extends ConsumerStatefulWidget {
  const OfflineSyncDriver({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<OfflineSyncDriver> createState() => _OfflineSyncDriverState();
}

class _OfflineSyncDriverState extends ConsumerState<OfflineSyncDriver>
    with WidgetsBindingObserver {
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!EnvConfig.isDemoMode) {
      _retryTimer = Timer.periodic(
        const Duration(seconds: 20),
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
  Widget build(BuildContext context) => widget.child;
}

class OfflineQueueBanner extends ConsumerWidget {
  const OfflineQueueBanner({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(offlineQueueProvider);
    ref.listen(offlineQueueProvider, (prev, next) {
      if (!EnvConfig.isDemoMode &&
          (prev?.pendingSyncCount ?? 0) > 0 &&
          next.pendingSyncCount == 0 &&
          next.error == null &&
          next.syncRevision > (prev?.syncRevision ?? 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Semua data tertunda berhasil disinkronkan'),
          ),
        );
      }
    });
    final visible =
        !EnvConfig.isDemoMode &&
        (queue.pendingSyncCount > 0 || queue.error != null);
    return AnimatedSize(
      duration: AppMotion.effectiveDuration(context, AppMotion.fast),
      child: !visible
          ? const SizedBox.shrink()
          : SafeArea(
              bottom: false,
              child: Semantics(
                liveRegion: true,
                child: InfoBanner(
                  queue.error != null
                      ? 'Sinkronisasi belum berhasil. Data masih tersimpan di perangkat.'
                      : '${queue.pendingSyncCount} data menunggu koneksi',
                  tone: queue.error != null
                      ? StatusTone.danger
                      : StatusTone.warning,
                  icon: Icons.cloud_upload_outlined,
                  action: TextButton(
                    onPressed: queue.isSyncing
                        ? null
                        : () => ref
                              .read(offlineQueueProvider.notifier)
                              .retrySyncAll(),
                    child: Text(
                      queue.isSyncing
                          ? 'Menyinkronkan…'
                          : queue.error != null
                          ? 'Coba lagi'
                          : 'Sinkronkan',
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
