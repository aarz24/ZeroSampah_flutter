import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/env_config.dart';
import '../../core/widgets/page_layout.dart';
import 'event_service.dart';
import 'event_detail_screen.dart';
import 'create_event_screen.dart';

class EventsScreen extends ConsumerWidget {
  const EventsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(filteredEventsProvider);
    final filter = ref.watch(eventFilterProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kegiatan komunitas'),
        actions: [
          IconButton(
            tooltip: 'Perbarui kegiatan',
            onPressed: () => ref.read(eventsProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: PageLayout(
        children: [
          const Text(
            'Jelajahi aksi bersih',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Ikuti edukasi dan kegiatan pemilahan bersama warga Purwokerto.',
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final f in EventFilter.values)
                ChoiceChip(
                  label: Text(switch (f) {
                    EventFilter.all => 'Semua',
                    EventFilter.upcoming => 'Mendatang',
                    EventFilter.ongoing => 'Berlangsung',
                    EventFilter.completed => 'Selesai',
                  }),
                  selected: f == filter,
                  onSelected: (_) =>
                      ref.read(eventFilterProvider.notifier).set(f),
                ),
            ],
          ),
          if (EnvConfig.isDemoMode)
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateEventScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Buat kegiatan simulasi'),
            ),
          if (events.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Belum ada kegiatan pada pilihan ini.'),
            ),
          for (final event in events)
            Card(
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EventDetailScreen(eventId: event.id),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(event.location),
                      Text(
                        '${event.date.day}/${event.date.month}/${event.date.year} - ${event.time}',
                      ),
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(event.statusIcon),
                          Text(event.statusLabel),
                          Text(
                            '${event.currentParticipants}/${event.maxParticipants} peserta',
                          ),
                        ],
                      ),
                      if (event.isDemo)
                        const Text('Simulasi - bukan undangan kegiatan nyata'),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
