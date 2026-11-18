import 'dart:async';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zerosampah_flutter/core/auth/user_role_provider.dart';
import 'package:zerosampah_flutter/core/offline/offline_queue_service.dart';

class MemoryStore implements OfflineQueueStore {
  final data = <String, String>{};
  bool failWrites = false;
  @override
  Future<String?> read(String userId) async => data[userId];
  @override
  Future<void> write(String userId, String json) async {
    if (failWrites) throw StateError('disk unavailable');
    data[userId] = json;
  }
}

class TestSender implements OfflineActionSender {
  Object? failure;
  Completer<Object?>? waiting;
  final calls = <OfflineAction>[];
  final committed = <String>{};
  @override
  Future<Object?> send(OfflineAction action) async {
    calls.add(action);
    if (failure != null) throw failure!;
    if (waiting != null) return waiting!.future;
    committed.add('${action.userId}:${action.id}');
    return {'id': action.id};
  }
}

OfflineAction deposit(String id, [String user = 'user_a']) =>
    OfflineAction.deposit(
      id: id,
      userId: user,
      dropPointId: 'point',
      estimatedItems: [
        {'category_id': 'plastik_pet', 'estimated_weight_kg': 2.4},
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryStore store;
  late TestSender sender;
  setUp(() {
    dotenv.loadFromString(envString: 'DEMO_MODE=false');
    store = MemoryStore();
    sender = TestSender();
  });
  tearDown(dotenv.clean);
  ProviderContainer session([String user = 'user_a']) {
    final c = ProviderContainer(
      overrides: [
        offlineQueueStoreProvider.overrideWithValue(store),
        offlineActionSenderProvider.overrideWithValue(sender),
      ],
    );
    c
        .read(authenticatedUserProfileProvider.notifier)
        .update(UserProfile(id: user, name: 'Warga', email: ''));
    addTearDown(c.dispose);
    return c;
  }

  test(
    'network failure persists the draft across restart and retries once',
    () async {
      final c = session();
      final queue = c.read(offlineQueueProvider.notifier);
      sender.failure = TimeoutException('offline');
      await expectLater(
        queue.sendOrQueue(deposit('stable-request')),
        throwsA(isA<OfflineQueuedException>()),
      );
      expect(c.read(offlineQueueProvider).pendingSyncCount, 1);
      final restarted = session();
      final restored = restarted.read(offlineQueueProvider.notifier);
      await restored.ready;
      expect(
        restarted.read(offlineQueueProvider).actions.single.id,
        'stable-request',
      );
      sender.failure = null;
      await Future.wait([restored.retrySyncAll(), restored.retrySyncAll()]);
      expect(restarted.read(offlineQueueProvider).pendingSyncCount, 0);
      expect(sender.committed, {'user_a:stable-request'});
      expect(jsonDecode(store.data['user_a']!), isEmpty);
    },
  );
  test(
    'authorization rejection never masquerades as an offline success',
    () async {
      final c = session();
      sender.failure = const PostgrestException(
        message: 'denied',
        code: '42501',
      );
      await expectLater(
        c.read(offlineQueueProvider.notifier).sendOrQueue(deposit('blocked')),
        throwsA(isA<PostgrestException>()),
      );
      expect(c.read(offlineQueueProvider).pendingSyncCount, 0);
      expect(store.data, isEmpty);
    },
  );
  test(
    'pending photos and metadata survive a real preferences store roundtrip',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = PreferencesOfflineQueueStore();
      final report = OfflineAction(
        id: 'report1',
        userId: 'user_a',
        kind: OfflineActionKind.report,
        payload: {
          'image_url': 'data:image/jpeg;base64,/9j/',
          'after_image_url': 'data:image/jpeg;base64,/9j/',
          'location': 'Purwokerto',
        },
      );
      await preferences.write('user_a', jsonEncode([report.toJson()]));
      final restored = OfflineAction.fromJson(
        (jsonDecode((await preferences.read('user_a'))!) as List).single
            as Map<String, dynamic>,
      );
      expect(restored.payload, report.payload);
      expect(await preferences.read('user_b'), isNull);
    },
  );
  test(
    'account switch keeps old work private and never sends it under new account',
    () async {
      final c = session();
      final queue = c.read(offlineQueueProvider.notifier);
      await queue.enqueue(deposit('old'));
      c
          .read(authenticatedUserProfileProvider.notifier)
          .update(const UserProfile(id: 'user_b', name: 'B', email: ''));
      final next = c.read(offlineQueueProvider.notifier);
      await next.ready;
      await next.retrySyncAll();
      expect(c.read(offlineQueueProvider).pendingSyncCount, 0);
      expect(sender.calls, isEmpty);
      expect(jsonDecode(store.data['user_a']!), hasLength(1));
      await expectLater(next.enqueue(deposit('spoof')), throwsStateError);
      c
          .read(authenticatedUserProfileProvider.notifier)
          .update(const UserProfile(id: 'user_a', name: 'A', email: ''));
      await c.read(offlineQueueProvider.notifier).ready;
      expect(c.read(offlineQueueProvider).pendingSyncCount, 1);
    },
  );
  test(
    'disk failure or corrupted history never reports saved data or overwrites it',
    () async {
      store.failWrites = true;
      sender.failure = TimeoutException('offline');
      final c = session();
      await expectLater(
        c.read(offlineQueueProvider.notifier).sendOrQueue(deposit('new')),
        throwsStateError,
      );
      expect(c.read(offlineQueueProvider).pendingSyncCount, 0);
      store.failWrites = false;
      store.data['user_a'] = 'damaged json';
      final restored = session();
      final queue = restored.read(offlineQueueProvider.notifier);
      await queue.ready;
      await expectLater(queue.enqueue(deposit('another')), throwsStateError);
      expect(store.data['user_a'], 'damaged json');
      expect(restored.read(offlineQueueProvider).error, isNotNull);
    },
  );
  test(
    'rejected retries stay visible and stop automatic retry loops',
    () async {
      final c = session();
      final queue = c.read(offlineQueueProvider.notifier);
      await queue.enqueue(deposit('permission-change'));
      sender.failure = const PostgrestException(
        message: 'denied',
        code: '42501',
      );
      await queue.retrySyncAll();
      expect(c.read(offlineQueueProvider).actions.single.needsReview, true);
      final calls = sender.calls.length;
      await queue.retrySyncAll(includeBlocked: false);
      expect(sender.calls.length, calls);
      expect(jsonDecode(store.data['user_a']!), hasLength(1));
    },
  );
}
