import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/widgets/ui_kit.dart';
import 'package:zerosampah_flutter/features/events/create_event_screen.dart';
import 'package:zerosampah_flutter/features/events/event_model.dart';
import 'package:zerosampah_flutter/features/events/event_service.dart';
import 'package:zerosampah_flutter/features/events/events_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, asset) in [
      (AppTheme.fontFamily, 'PlusJakartaSans.ttf'),
      ('DM Serif Text', 'DMSerifText-Regular.ttf'),
    ]) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$asset'))).load();
    }
  });
  setUp(() => dotenv.loadFromString(envString: 'DEMO_MODE=true'));
  tearDown(dotenv.clean);

  testWidgets(
    'the nearest activity is featured once and the agenda follows date order',
    (tester) async {
      final near = event('Bersih Sungai Kranji', day: 1);
      final middle = event('Pilah di Pabuaran', day: 2);
      final late = event('Kebun warga', day: 8);
      await openEvents(tester, [
        late,
        near,
        middle,
      ], size: const Size(420, 1600));

      expect(find.text('Agenda warga'), findsOneWidget);
      for (final activity in [near, middle, late]) {
        expect(find.text(activity.title), findsOneWidget);
      }
      final top = tester.getTopLeft(find.text(near.title)).dy;
      final second = tester.getTopLeft(find.text(middle.title)).dy;
      final third = tester.getTopLeft(find.text(late.title)).dy;
      expect(top, lessThan(second));
      expect(second, lessThan(third));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the status menu filters each state and restores the full agenda',
    (tester) async {
      final future = event('Jadwal berikutnya', day: 1);
      final current = event(
        'Aksi hari ini',
        day: 0,
        status: EventStatus.ongoing,
      );
      final past = event(
        'Aksi pekan lalu',
        day: -7,
        status: EventStatus.completed,
      );
      await openEvents(tester, [
        future,
        past,
        current,
      ], size: const Size(420, 1600));
      for (final selected in [future, current, past]) {
        await chooseStatus(tester, selected.statusLabel);
        expect(find.text(selected.title), findsOneWidget);
        for (final other in [
          future,
          current,
          past,
        ].where((activity) => activity.id != selected.id)) {
          expect(find.text(other.title), findsNothing);
        }
      }
      await chooseStatus(tester, 'Semua status');
      for (final activity in [future, current, past]) {
        expect(find.text(activity.title), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('join and leave update Saya ikuti at 320dp and 200% text', (
    tester,
  ) async {
    final target = event('Bersih bantaran Sungai Kranji bersama warga', day: 2);
    final container = await openEvents(
      tester,
      [target],
      size: const Size(320, 640),
      large: true,
    );
    bool joined() =>
        container.read(eventsProvider).single.isJoined('demo-rina');

    await tapText(tester, 'Saya ikuti');
    await tapText(tester, 'Lihat semua kegiatan');
    await tapText(tester, target.title);
    expect(find.text('Detail kegiatan'), findsOneWidget);
    await tapText(tester, 'Ikuti kegiatan');
    expect(joined(), isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapText(tester, 'Saya ikuti');
    await tapText(tester, target.title);
    await tapText(tester, 'Batalkan kepesertaan');
    await tapText(tester, 'Batal');
    expect(joined(), isTrue);
    await tapText(tester, 'Batalkan kepesertaan');
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Batalkan kepesertaan'),
    );
    await reveal(tester, confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(joined(), isFalse);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Lihat semua kegiatan'));
    expect(find.text(target.title), findsNothing);
    await tapText(tester, 'Lihat semua kegiatan');
    await reveal(tester, find.text(target.title));
    expect(tester.takeException(), isNull);
  });

  for (final demo in [true, false]) {
    testWidgets('create entry follows demo mode ($demo)', (tester) async {
      dotenv.loadFromString(envString: 'DEMO_MODE=$demo');
      await openEvents(tester, [
        event('Lokakarya warga', day: 2),
      ], size: const Size(390, 1200));
      if (demo) {
        await tapText(tester, 'Buat kegiatan');
        expect(find.byType(CreateEventScreen), findsOneWidget);
      } else {
        expect(find.text('Buat kegiatan'), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}

CleanUpEvent event(
  String title, {
  required int day,
  EventStatus status = EventStatus.upcoming,
}) => CleanUpEvent(
  id: title,
  isDemo: true,
  title: title,
  description: 'Kerja bakti bersama warga sekitar sungai.',
  date: DateTime.now().add(Duration(days: day)),
  time: '08:00 - 11:00',
  location: 'Purwokerto, Banyumas',
  organizerName: 'Komunitas Kranji',
  maxParticipants: 8,
  status: status,
);

class FixtureEvents extends EventsNotifier {
  FixtureEvents(this.events);
  final List<CleanUpEvent> events;
  @override
  List<CleanUpEvent> build() => events;
}

Future<ProviderContainer> openEvents(
  WidgetTester tester,
  List<CleanUpEvent> events, {
  required Size size,
  bool large = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [eventsProvider.overrideWith(() => FixtureEvents(events))],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: large ? AppTheme.highContrast : AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(large ? 2 : 1),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: const EventsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    final vertical = find
        .byWidgetPredicate(
          (w) =>
              w is Scrollable &&
              axisDirectionToAxis(w.axisDirection) == Axis.vertical,
        )
        .last;
    final scroll = tester.state<ScrollableState>(vertical).position;
    scroll.jumpTo(scroll.minScrollExtent);
    await tester.pumpAndSettle();
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(target, 240, scrollable: vertical);
    }
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String label) async {
  final target = find.text(label);
  await reveal(tester, target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> chooseStatus(WidgetTester tester, String label) async {
  final menu = find.byTooltip('Filter status kegiatan');
  await reveal(tester, menu);
  await tester.tap(menu);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).hitTestable().last);
  await tester.pumpAndSettle();
}
