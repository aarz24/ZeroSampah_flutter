import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zerosampah_flutter/core/auth/user_role_provider.dart';
import 'package:zerosampah_flutter/core/offline/offline_queue_service.dart';

/// Real file IO lets a new provider container restore the serialized draft.
/// The directory contains synthetic fixtures only and is removed after each test.
class _DiskStore implements OfflineQueueStore {
  _DiskStore(this.directory);

  final Directory directory;

  File _file(String userId) =>
      File('${directory.path}/${base64Url.encode(utf8.encode(userId))}.json');

  @override
  Future<String?> read(String userId) async {
    final file = _file(userId);
    return await file.exists() ? file.readAsString() : null;
  }

  @override
  Future<void> write(String userId, String json) =>
      _file(userId).writeAsString(json, flush: true);
}

/// A loopback HTTP fixture, never the hosted database. This exercises the
/// installed Supabase/PostgREST transport instead of injecting sender errors.
class _DepositEndpoint {
  bool disconnect = true;
  bool commitBeforeDisconnect = false;
  bool deny = false;
  final requests = <Map<String, dynamic>>[];
  final committed = <String, Map<String, dynamic>>{};

  Future<void> handle(HttpRequest request) async {
    expect(request.method, 'POST');
    expect(request.uri.path, '/rest/v1/rpc/create_deposit_for_user');
    final payload =
        jsonDecode(await utf8.decoder.bind(request).join())
            as Map<String, dynamic>;
    requests.add(payload);

    if (deny) {
      request.response
        ..statusCode = HttpStatus.forbidden
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'code': '42501', 'message': 'Access denied'}));
      await request.response.close();
      return;
    }

    Map<String, dynamic>? row;
    if (!disconnect || commitBeforeDisconnect) {
      final key = '${payload['p_user_id']}:${payload['p_client_request_id']}';
      row = committed.putIfAbsent(
        key,
        () => {
          'id': 'ticket-${committed.length + 1}',
          'client_request_id': payload['p_client_request_id'],
          'status': 'pending',
        },
      );
    }

    if (disconnect) {
      final socket = await request.response.detachSocket(writeHeaders: false);
      socket.destroy();
      return;
    }
    request.response
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(row));
    await request.response.close();
  }
}

void main() {
  late Directory directory;
  late HttpServer server;
  late _DepositEndpoint endpoint;
  late _DiskStore store;
  late SupabaseClient client;
  late SupabaseOfflineActionSender sender;
  final containers = <ProviderContainer>[];

  setUp(() async {
    dotenv.loadFromString(envString: 'DEMO_MODE=false');
    directory = await Directory.systemTemp.createTemp('zerosampah-transport-');
    store = _DiskStore(directory);
    endpoint = _DepositEndpoint();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(endpoint.handle);
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic-public-key',
      accessToken: () async => 'synthetic-session',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    sender = SupabaseOfflineActionSender(
      client: client,
      currentUserId: () => 'user_transport',
    );
  });

  tearDown(() async {
    for (final container in containers) {
      container.dispose();
    }
    containers.clear();
    await client.dispose();
    await server.close(force: true);
    // Remove only fixture files; an unexpected nested directory must not be
    // recursively deleted by test cleanup.
    await for (final entry in directory.list(followLinks: false)) {
      if (entry is File) await entry.delete();
    }
    await directory.delete();
    dotenv.clean();
  });

  ProviderContainer session() {
    final container = ProviderContainer(
      overrides: [
        offlineQueueStoreProvider.overrideWithValue(store),
        offlineActionSenderProvider.overrideWithValue(sender),
      ],
    );
    containers.add(container);
    container
        .read(authenticatedUserProfileProvider.notifier)
        .update(
          const UserProfile(
            id: 'user_transport',
            name: 'Transport fixture',
            email: '',
          ),
        );
    return container;
  }

  final action = OfflineAction.deposit(
    id: '30000000-0000-4000-8000-000000000001',
    userId: 'user_transport',
    dropPointId: '20000000-0000-4000-8000-000000000005',
    estimatedItems: [
      {'category_id': 'plastik_pet', 'estimated_weight_kg': 2.4},
    ],
  );

  for (final acceptedBeforeDisconnect in [false, true]) {
    test(
      'socket loss ${acceptedBeforeDisconnect ? 'after' : 'before'} acceptance '
      'survives restart and retries with the same request identity',
      () async {
        endpoint.commitBeforeDisconnect = acceptedBeforeDisconnect;
        final initial = session();
        await expectLater(
          initial.read(offlineQueueProvider.notifier).sendOrQueue(action),
          throwsA(isA<OfflineQueuedException>()),
        );
        expect(initial.read(offlineQueueProvider).pendingSyncCount, 1);
        expect(endpoint.committed, hasLength(acceptedBeforeDisconnect ? 1 : 0));
        expect(jsonDecode((await store.read(action.userId))!), hasLength(1));
        initial.dispose();
        containers.remove(initial);

        final restored = session();
        final queue = restored.read(offlineQueueProvider.notifier);
        await queue.ready;
        expect(
          restored.read(offlineQueueProvider).actions.single.id,
          action.id,
        );
        expect(await store.read('user_other'), isNull);

        endpoint.disconnect = false;
        await Future.wait([queue.retrySyncAll(), queue.retrySyncAll()]);
        expect(restored.read(offlineQueueProvider).pendingSyncCount, 0);
        expect(restored.read(offlineQueueProvider).isSyncing, isFalse);
        expect(endpoint.committed, hasLength(1));
        expect(endpoint.requests, hasLength(2));
        expect(endpoint.requests[1], endpoint.requests[0]);
        expect(jsonDecode((await store.read(action.userId))!), isEmpty);

        await queue.retrySyncAll();
        expect(endpoint.requests, hasLength(2));
      },
    );
  }

  test('HTTP permission denial is not saved as an offline success', () async {
    endpoint.deny = true;
    final container = session();
    await expectLater(
      container.read(offlineQueueProvider.notifier).sendOrQueue(action),
      throwsA(
        isA<PostgrestException>().having(
          (error) => error.code,
          'code',
          '42501',
        ),
      ),
    );
    expect(container.read(offlineQueueProvider).pendingSyncCount, 0);
    expect(await store.read(action.userId), isNull);
    expect(endpoint.committed, isEmpty);
  });
}
