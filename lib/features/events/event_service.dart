import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/supabase/supabase_client_provider.dart';
import '../../core/data/banyumas_seed_data.dart';
import '../../core/config/env_config.dart';
import 'event_model.dart';

// Provider for events list with state management (Riverpod v3 Notifier)
final eventsProvider = NotifierProvider<EventsNotifier, List<CleanUpEvent>>(
  EventsNotifier.new,
);

// Provider for event filter (Riverpod v3 Notifier)
final eventFilterProvider = NotifierProvider<EventFilterNotifier, EventFilter>(
  EventFilterNotifier.new,
);

enum EventFilter { all, upcoming, ongoing, completed }

class EventFilterNotifier extends Notifier<EventFilter> {
  @override
  EventFilter build() => EventFilter.all;

  void set(EventFilter filter) {
    state = filter;
  }
}

final filteredEventsProvider = Provider<List<CleanUpEvent>>((ref) {
  final events = ref.watch(eventsProvider);
  final filter = ref.watch(eventFilterProvider);

  switch (filter) {
    case EventFilter.all:
      return events;
    case EventFilter.upcoming:
      return events.where((e) => e.status == EventStatus.upcoming).toList();
    case EventFilter.ongoing:
      return events.where((e) => e.status == EventStatus.ongoing).toList();
    case EventFilter.completed:
      return events.where((e) => e.status == EventStatus.completed).toList();
  }
});

class EventsNotifier extends Notifier<List<CleanUpEvent>> {
  int _generation = 0;
  @override
  List<CleanUpEvent> build() {
    ref.watch(userProfileProvider.select((p) => p.id));
    ref.watch(supabaseClientProvider);
    final generation = ++_generation;
    if (!EnvConfig.isDemoMode) {
      Future.microtask(() {
        if (ref.mounted && generation == _generation) refresh();
      });
    }
    return banyumasEvents;
  }

  Future<void> refresh() async {
    if (EnvConfig.isDemoMode) return;
    final client = ref.read(supabaseClientProvider);
    if (client == null) return;
    final generation = _generation;
    try {
      final rows = await client.from('events').select().order('starts_at');
      final mine = await client
          .from('event_participants')
          .select('event_id,user_id');
      final counts = await client.from('v_event_counts').select();
      if (!ref.mounted || generation != _generation) return;
      state = rows
          .map(
            (row) => CleanUpEvent.fromJson({
              ...row,
              'participant_count':
                  counts
                      .where((r) => r['event_id'] == row['id'])
                      .firstOrNull?['participant_count'] ??
                  0,
              'participants': mine
                  .where((r) => r['event_id'] == row['id'])
                  .map((r) => r['user_id'])
                  .toList(),
            }),
          )
          .toList();
    } catch (_) {
      /* Keep explicitly labelled seed/cache while offline. */
    }
  }

  Future<void> addEvent(CleanUpEvent event) async {
    if (!EnvConfig.isDemoMode) {
      throw StateError('Kegiatan live dibuat oleh pengelola.');
    }
    state = [event, ...state];
  }

  Future<void> joinEvent(String eventId, String userId) async {
    if (userId.isEmpty || userId != ref.read(userProfileProvider).id) {
      throw StateError('Masuk terlebih dahulu.');
    }
    final event = state.firstWhere((e) => e.id == eventId);
    if (event.isJoined(userId)) return;
    if (event.isFull || event.status == EventStatus.completed) {
      throw StateError('Kegiatan sudah penuh atau selesai.');
    }
    if (!EnvConfig.isDemoMode) {
      final client = ref.read(supabaseClientProvider);
      if (client == null) throw StateError('Backend belum terhubung.');
      await client.rpc('join_event', params: {'p_event_id': eventId});
      await refresh();
      return;
    }
    state = [
      for (final e in state)
        if (e.id == eventId)
          e.copyWith(participants: [...e.participants, userId])
        else
          e,
    ];
  }

  Future<void> leaveEvent(String eventId, String userId) async {
    if (userId.isEmpty || userId != ref.read(userProfileProvider).id) {
      throw StateError('Sesi berubah.');
    }
    if (!EnvConfig.isDemoMode) {
      final client = ref.read(supabaseClientProvider);
      if (client == null) throw StateError('Backend belum terhubung.');
      await client
          .from('event_participants')
          .delete()
          .eq('event_id', eventId)
          .eq('user_id', userId);
      await refresh();
      return;
    }
    state = [
      for (final e in state)
        if (e.id == eventId)
          e.copyWith(
            participants: e.participants.where((id) => id != userId).toList(),
          )
        else
          e,
    ];
  }

  CleanUpEvent? getEventById(String id) =>
      state.where((e) => e.id == id).firstOrNull;
}
