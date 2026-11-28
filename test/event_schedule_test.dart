import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/data/banyumas_seed_data.dart';
import 'package:zerosampah_flutter/features/events/event_model.dart';

void main() {
  final now = DateTime.now().toUtc();
  CleanUpEvent reported(int startHours, {int? endHours, String? status}) =>
      CleanUpEvent.fromJson({
        'starts_at': now.add(Duration(hours: startHours)).toIso8601String(),
        if (endHours != null)
          'ends_at': now.add(Duration(hours: endHours)).toIso8601String(),
        'status': ?status,
      });

  test('the stated end governs short and long activities', () {
    expect(reported(-3, endHours: -1).status, EventStatus.completed);
    expect(reported(-6, endHours: 1).status, EventStatus.ongoing);
    final upcoming = reported(1, endHours: 3);
    expect(upcoming.status, EventStatus.upcoming);
    expect(upcoming.copyWith(title: 'Nama baru').endsAt, upcoming.endsAt);
    expect(
      upcoming.copyWith(date: now.subtract(const Duration(hours: 1))).status,
      EventStatus.ongoing,
    );
  });

  test('older records retain the four-hour activity window', () {
    expect(reported(-3).status, EventStatus.ongoing);
    expect(reported(-5).status, EventStatus.completed);
    expect(reported(1).status, EventStatus.upcoming);
  });

  test(
    'server status honors early starts and closures, and expires stale rows',
    () {
      expect(reported(1, status: 'completed').status, EventStatus.completed);
      final early = reported(1, status: 'ongoing');
      expect(early.status, EventStatus.ongoing);
      expect(early.copyWith(title: 'Lokakarya').status, EventStatus.ongoing);
      expect(reported(-5, status: 'ongoing').status, EventStatus.completed);
      expect(reported(-5, status: 'upcoming').status, EventStatus.completed);
      expect(reported(-1, status: 'upcoming').status, EventStatus.ongoing);
    },
  );

  test('the simulated agenda starts and ends at its printed local times', () {
    final events = banyumasEvents;
    expect(events, isNotEmpty);
    for (final event in events) {
      expect(event.date.isUtc, isFalse);
      expect(event.date.hour, 8);
      expect(event.date.minute, 0);
      expect(event.endsAt!.difference(event.date), const Duration(hours: 3));
      expect(event.time, '08:00 - 11:00');
    }
  });
}
