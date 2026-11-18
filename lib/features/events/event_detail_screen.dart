import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/widgets/page_layout.dart';
import 'event_model.dart';
import 'event_service.dart';

class EventDetailScreen extends ConsumerStatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});
  final String eventId;
  @override
  ConsumerState<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends ConsumerState<EventDetailScreen> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final event = ref
        .watch(eventsProvider)
        .where((e) => e.id == widget.eventId)
        .firstOrNull;
    final userId = ref.watch(userProfileProvider).id;
    if (event == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kegiatan')),
        body: const Center(child: Text('Kegiatan tidak ditemukan.')),
      );
    }
    final joined = event.isJoined(userId);
    return Scaffold(
      appBar: AppBar(title: const Text('Detail kegiatan')),
      body: PageLayout(
        children: [
          Text(
            event.title,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          if (event.isDemo)
            const Text(
              'Kegiatan simulasi MVP; jadwal belum merupakan undangan nyata.',
            ),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [Icon(event.statusIcon), Text(event.statusLabel)],
          ),
          Text(event.location),
          Text(
            '${event.date.day}/${event.date.month}/${event.date.year} - ${event.time}',
          ),
          const SizedBox(height: 16),
          Text(event.description),
          const SizedBox(height: 16),
          Text('Penyelenggara: ${event.organizerName}'),
          Text('${event.currentParticipants}/${event.maxParticipants} peserta'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed:
                _busy ||
                    (!joined &&
                        (event.isFull || event.status == EventStatus.completed))
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      final service = ref.read(eventsProvider.notifier);
                      if (joined) {
                        await service.leaveEvent(event.id, userId);
                      } else {
                        await service.joinEvent(event.id, userId);
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              joined
                                  ? 'Kepesertaan dibatalkan.'
                                  : 'Anda sudah terdaftar.',
                            ),
                          ),
                        );
                      }
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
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
                  },
            child: Text(
              _busy
                  ? 'Memproses...'
                  : joined
                  ? 'Batalkan kepesertaan'
                  : event.isFull
                  ? 'Kuota penuh'
                  : 'Ikuti kegiatan',
            ),
          ),
        ],
      ),
    );
  }
}
