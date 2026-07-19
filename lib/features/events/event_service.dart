import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import 'event_model.dart';

// Provider for events list with state management (Riverpod v3 Notifier)
final eventsProvider =
    NotifierProvider<EventsNotifier, List<CleanUpEvent>>(EventsNotifier.new);

// Provider for event filter (Riverpod v3 Notifier)
final eventFilterProvider =
    NotifierProvider<EventFilterNotifier, EventFilter>(EventFilterNotifier.new);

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
      return events
          .where((e) => e.status == EventStatus.upcoming)
          .toList();
    case EventFilter.ongoing:
      return events
          .where((e) => e.status == EventStatus.ongoing)
          .toList();
    case EventFilter.completed:
      return events
          .where((e) => e.status == EventStatus.completed)
          .toList();
  }
});

class EventsNotifier extends Notifier<List<CleanUpEvent>> {
  @override
  List<CleanUpEvent> build() {
    // Fetch real events from the backend asynchronously.
    _loadFromApi();
    return [];
  }

  /// Fetches events from `/api/events` and updates the state.
  /// Falls back to sample events if the API returns an empty list
  /// so the screen is never blank.
  Future<void> _loadFromApi() async {
    try {
      final dio = ref.read(dioProvider);
      final res = await dio.get('/api/events');
      final List<dynamic> data = res.data is List ? res.data : [];
      if (data.isEmpty) {
        state = _sampleEvents;
      } else {
        state = data
            .map((j) => CleanUpEvent.fromJson(j as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      // If the API call fails, show sample events as fallback.
      if (state.isEmpty) {
        state = _sampleEvents;
      }
    }
  }

  /// Re-fetches events from the backend (pull-to-refresh, etc.).
  Future<void> refresh() => _loadFromApi();

  /// Creates a new event on the backend, then refreshes the list.
  Future<void> addEvent(CleanUpEvent event) async {
    try {
      final dio = ref.read(dioProvider);
      await dio.post('/api/events', data: {
        'title': event.title,
        'description': event.description,
        'date': event.date.toIso8601String(),
        'time': event.time,
        'location': event.location,
        'organizerName': event.organizerName,
        'maxParticipants': event.maxParticipants,
      });
      await _loadFromApi();
    } catch (_) {
      // Fallback: add locally so the user still sees it.
      state = [...state, event];
    }
  }

  void joinEvent(String eventId, String userId) {
    state = state.map((event) {
      if (event.id == eventId && !event.isFull && !event.isJoined(userId)) {
        return event.copyWith(
          participants: [...event.participants, userId],
        );
      }
      return event;
    }).toList();
  }

  void leaveEvent(String eventId, String userId) {
    state = state.map((event) {
      if (event.id == eventId && event.isJoined(userId)) {
        return event.copyWith(
          participants:
              event.participants.where((p) => p != userId).toList(),
        );
      }
      return event;
    }).toList();
  }

  CleanUpEvent? getEventById(String id) {
    try {
      return state.firstWhere((event) => event.id == id);
    } catch (_) {
      return null;
    }
  }
}

/// Sample events shown as fallback when the backend has no events yet.
final List<CleanUpEvent> _sampleEvents = [
  CleanUpEvent(
    id: 'sample_1',
    title: 'Kerja Bakti Sungai Ciliwung',
    description:
        'Bergabunglah dalam kegiatan pembersihan bantaran Sungai Ciliwung. Peralatan sudah disediakan panitia. Yuk jaga lingkungan untuk masa depan yang lebih bersih!',
    date: DateTime.now().add(const Duration(days: 7)),
    time: '08:00 - 12:00',
    location: 'Bantaran Sungai Ciliwung, Jakarta Timur',
    organizerName: 'Komunitas Eco Ciliwung',
    maxParticipants: 50,
    participants: List.filled(18, 'user'),
  ),
  CleanUpEvent(
    id: 'sample_2',
    title: 'Bersih Pantai Pantai Indah Kapuk',
    description:
        'Kegiatan pembersihan pantai bersama relawan lingkungan. Ajak keluarga dan teman-teman untuk ikut menjaga kebersihan pantai kita.',
    date: DateTime.now().add(const Duration(days: 14)),
    time: '07:00 - 11:00',
    location: 'Pantai Indah Kapuk, Jakarta Utara',
    organizerName: 'Beach Clean Community',
    maxParticipants: 80,
    participants: List.filled(32, 'user'),
  ),
  CleanUpEvent(
    id: 'sample_3',
    title: 'Bank Sampah Lingkungan RT 05',
    description:
        'Kegiatan pengumpulan dan pemilahan sampah warga. Dapatkan poin tambahan untuk setiap kg sampah yang dikumpulkan!',
    date: DateTime.now().add(const Duration(days: 3)),
    time: '16:00 - 18:00',
    location: 'Halaman RT 05, Kelurahan Sukamaju',
    organizerName: 'Pengurus RT 05',
    maxParticipants: 30,
    participants: List.filled(12, 'user'),
  ),
  CleanUpEvent(
    id: 'sample_4',
    title: 'Aksi Tanam Pohon Komunitas',
    description:
        'Tanam pohon untuk masa depan bumi yang lebih hijau. Setiap peserta akan mendapatkan sertifikat partisipasi dan bibit pohon gratis.',
    date: DateTime.now().subtract(const Duration(days: 5)),
    time: '08:00 - 12:00',
    location: 'Taman Kota Hijau, Depok',
    organizerName: 'Green Earth Indonesia',
    maxParticipants: 100,
    participants: List.filled(75, 'user'),
  ),
  CleanUpEvent(
    id: 'sample_5',
    title: 'Lomba Kreativitas Daur Ulang Sampah',
    description:
        'Lomba membuat karya kreatif dari barang bekas. Total hadiah jutaan rupiah menanti! Buka untuk umum, gratis pendaftaran.',
    date: DateTime.now().add(const Duration(days: 21)),
    time: '09:00 - 15:00',
    location: 'Balai Kota, Jakarta Pusat',
    organizerName: 'Dinas Lingkungan Hidup',
    maxParticipants: 60,
    participants: List.filled(25, 'user'),
  ),
];
