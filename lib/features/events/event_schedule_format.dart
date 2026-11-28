import 'event_model.dart';

const _weekdays = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

String eventWeekday(DateTime date) => _weekdays[date.toLocal().weekday - 1];

final _clockRange = RegExp(r'^(\d{1,2})[:.](\d{2})\s*[-–]\s*(\d{1,2})[:.](\d{2})$');

String eventScheduleTime(CleanUpEvent event) {
  final range = event.time.trim();
  if (range.isNotEmpty) {
    final match = _clockRange.firstMatch(range);
    if (match == null) return range;
    return '${match[1]!.padLeft(2, '0')}.${match[2]}–${match[3]!.padLeft(2, '0')}.${match[4]}';
  }
  final date = event.date.toLocal();
  return '${date.hour.toString().padLeft(2, '0')}.${date.minute.toString().padLeft(2, '0')}';
}
