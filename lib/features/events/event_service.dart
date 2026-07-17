import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  List<CleanUpEvent> build() => _dummyEvents;

  void addEvent(CleanUpEvent event) {
    state = [...state, event];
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

// Dummy data for demonstration
final List<CleanUpEvent> _dummyEvents = [
  CleanUpEvent(
    id: '1',
    title: 'Bersih-Bersih Pantai Ancol',
    description:
        'Mari bergotong-royong membersihkan pesisir Pantai Ancol dari sampah plastik dan limbah laut. '
        'Kegiatan ini bertujuan untuk menjaga kelestarian ekosistem laut dan memberikan edukasi '
        'tentang pentingnya menjaga kebersihan pantai.\n\n'
        'Perlengkapan yang disediakan:\n'
        '• Sarung tangan\n'
        '• Kantong sampah\n'
        '• Air minum\n\n'
        'Peserta diharapkan membawa: topi, sunscreen, dan semangat!',
    date: DateTime.now().add(const Duration(days: 3)),
    time: '07:00 - 11:00 WIB',
    location: 'Pantai Ancol, Jakarta Utara',
    locationCoords: '-6.1234, 106.8456',
    organizerName: 'Komunitas Laut Bersih',
    maxParticipants: 50,
    participants: ['user1', 'user2', 'user3'],
  ),
  CleanUpEvent(
    id: '2',
    title: 'Kerja Bakti Sungai Ciliwung',
    description:
        'Kegiatan pembersihan bantaran Sungai Ciliwung bersama warga sekitar. '
        'Fokus pada pengangkatan sampah rumah tangga yang menumpuk di bantaran sungai.\n\n'
        'Agenda:\n'
        '• 06:30 - Kumpul & briefing\n'
        '• 07:00 - Mulai bersih-bersih\n'
        '• 10:00 - Istirahat & makan bersama\n'
        '• 11:00 - Selesai',
    date: DateTime.now().add(const Duration(days: 7)),
    time: '06:30 - 11:00 WIB',
    location: 'Bantaran Sungai Ciliwung, Bogor',
    locationCoords: '-6.5950, 106.7970',
    organizerName: 'Gerakan Ciliwung Bersih',
    maxParticipants: 30,
    participants: ['user1'],
  ),
  CleanUpEvent(
    id: '3',
    title: 'Aksi Pilah Sampah RT 05',
    description:
        'Sosialisasi dan praktik pemilahan sampah di lingkungan RT 05. '
        'Warga akan diajarkan cara memilah sampah organik, anorganik, dan B3 dengan benar.\n\n'
        'Selain itu akan ada demo pembuatan kompos dari sampah dapur.',
    date: DateTime.now().subtract(const Duration(hours: 2)),
    time: '08:00 - 12:00 WIB',
    location: 'Balai RW 02, Kelurahan Menteng',
    organizerName: 'Pengurus RT 05',
    maxParticipants: 25,
    participants: ['user1', 'user2', 'user3', 'user4', 'user5'],
  ),
  CleanUpEvent(
    id: '4',
    title: 'Clean Up Day - Taman Suropati',
    description:
        'Rangkaian kegiatan World Cleanup Day di Taman Suropati. '
        'Mari bersama-sama menjaga taman kota agar tetap asri dan bersih untuk generasi mendatang.',
    date: DateTime.now().subtract(const Duration(days: 5)),
    time: '07:00 - 10:00 WIB',
    location: 'Taman Suropati, Menteng, Jakarta Pusat',
    locationCoords: '-6.1980, 106.8350',
    organizerName: 'ZeroSampah Community',
    maxParticipants: 40,
    participants: [
      'user1', 'user2', 'user3', 'user4', 'user5',
      'user6', 'user7', 'user8', 'user9', 'user10',
    ],
    status: EventStatus.completed,
  ),
  CleanUpEvent(
    id: '5',
    title: 'Bersih Kampung Hijau',
    description:
        'Program rutin bulanan membersihkan lingkungan kampung dan menanam tanaman hijau. '
        'Setiap peserta akan mendapatkan bibit tanaman untuk ditanam di rumah masing-masing.',
    date: DateTime.now().add(const Duration(days: 14)),
    time: '07:00 - 12:00 WIB',
    location: 'Kampung Hijau, Tangerang Selatan',
    organizerName: 'Karang Taruna Kampung Hijau',
    maxParticipants: 35,
    participants: [],
  ),
];
