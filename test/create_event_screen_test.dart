import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/widgets/ui_kit.dart';
import 'package:zerosampah_flutter/features/events/create_event_screen.dart';
import 'package:zerosampah_flutter/features/events/event_detail_screen.dart';
import 'package:zerosampah_flutter/features/events/event_service.dart';
import 'package:zerosampah_flutter/features/events/events_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, file) in [
      (AppTheme.fontFamily, 'PlusJakartaSans.ttf'),
      ('DM Serif Text', 'DMSerifText-Regular.ttf'),
    ]) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$file'))).load();
    }
  });
  setUp(() => dotenv.loadFromString(envString: 'DEMO_MODE=true'));
  tearDown(dotenv.clean);

  testWidgets(
    'agenda creation validates fields and saves the selected schedule',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 680);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.highContrast,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: const EventsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final count = container.read(eventsProvider).length;

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      Future<void> enter(String label, String value) async {
        final input = find.byWidgetPredicate(
          (widget) =>
              widget is TextField && widget.decoration?.labelText == label,
        );
        await tester.ensureVisible(input);
        await tester.enterText(input, value);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Buat kegiatan').first);
      expect(find.byType(CreateEventScreen), findsOneWidget);
      final submit = find.widgetWithText(BusyFilledButton, 'Buat kegiatan');
      await enter('Nama kegiatan', '  ');
      await enter('Kapasitas peserta', '1');
      await tap(submit);
      expect(find.text('Isi nama kegiatan.'), findsOneWidget);
      expect(find.text('Isi deskripsi kegiatan.'), findsOneWidget);
      expect(find.text('Isi lokasi kegiatan.'), findsOneWidget);
      expect(find.text('Masukkan jumlah peserta, minimal 2.'), findsOneWidget);
      expect(container.read(eventsProvider), hasLength(count));
      expect(tester.takeException(), isNull);

      await enter('Nama kegiatan', '  Aksi bersih lapangan  ');
      await enter('Deskripsi', ' Membawa sarung tangan. ');
      await enter('Lokasi', ' Balai warga ');
      await enter('Kapasitas peserta', '12');
      await tap(find.text('Tanggal'));
      final day = DateTime.now().add(const Duration(days: 14));
      Navigator.of(tester.element(find.byType(DatePickerDialog))).pop(day);
      await tester.pumpAndSettle();

      Future<void> chooseEnd(TimeOfDay time) async {
        await tap(find.text('Selesai'));
        Navigator.of(tester.element(find.byType(TimePickerDialog))).pop(time);
        await tester.pumpAndSettle();
      }

      await chooseEnd(const TimeOfDay(hour: 6, minute: 0));
      await tap(submit);
      expect(find.text('Jam selesai harus setelah jam mulai.'), findsOneWidget);
      expect(container.read(eventsProvider), hasLength(count));
      await chooseEnd(const TimeOfDay(hour: 9, minute: 30));
      await tap(submit);

      final events = container.read(eventsProvider);
      expect(events, hasLength(count + 1));
      final created = events.singleWhere(
        (event) => event.title == 'Aksi bersih lapangan',
      );
      expect(created.description, 'Membawa sarung tangan.');
      expect(created.location, 'Balai warga');
      expect(created.maxParticipants, 12);
      expect(created.date, DateTime(day.year, day.month, day.day, 7));
      expect(created.endsAt, DateTime(day.year, day.month, day.day, 9, 30));
      expect(created.time, '07.00 – 09.30');
      expect(created.isDemo, isTrue);
      expect(find.byType(CreateEventScreen), findsNothing);
      expect(
        tester
            .widget<EventDetailScreen>(find.byType(EventDetailScreen))
            .eventId,
        created.id,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
