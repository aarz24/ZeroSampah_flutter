import 'dart:convert';

import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:zerosampah_flutter/core/auth/clerk_config.dart';
import 'package:zerosampah_flutter/core/auth/clerk_web_stores.dart';
import 'package:zerosampah_flutter/core/offline/offline_queue_service.dart';
import 'package:zerosampah_flutter/core/supabase/supabase_client_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late clerk.Auth auth;
  late _OfflineHttp transport;
  late InMemoryPersistor store;

  setUp(() {
    transport = _OfflineHttp();
    store = InMemoryPersistor();
    auth = clerk.Auth(
      config: createClerkAuthConfig(
        publishableKey: _publishableKey,
        persistor: store,
        httpService: transport,
        fileCache: NoopFileCache(),
      ),
    );
  });

  tearDown(() => auth.terminate());

  Future<ClerkSupabaseAuthHelper> listenToFlutterAuth() async {
    _rememberSession(store);
    final flutterAuth = await ClerkAuthState.create(
      config: createClerkAuthConfig(
        publishableKey: _publishableKey,
        persistor: store,
        httpService: transport,
        fileCache: NoopFileCache(),
      ),
    );
    auth = flutterAuth;
    final errors = flutterAuth.errorStream.listen((_) {});
    final helper = ClerkSupabaseAuthHelper()..attach(flutterAuth);
    addTearDown(() async {
      helper.dispose();
      await errors.cancel();
    });
    return helper;
  }

  test('cached signed-in session starts when all auth requests fail', () async {
    _rememberSession(store);

    await auth.initialize().timeout(const Duration(seconds: 3));

    expect(auth.isSignedIn, isTrue);
    expect(auth.user?.id, 'user_offline_fixture');
    expect(auth.session?.id, 'session_offline_fixture');
    expect(transport.tokenRequests, 0);
    // Rendering a cached identity does not issue a usable server credential.
    await expectLater(
      auth.sessionToken(),
      throwsA(isA<http.ClientException>()),
    );
    expect(transport.tokenRequests, 1);
  });

  test('cold start without a cached session remains signed out', () async {
    await auth.initialize().timeout(const Duration(seconds: 3));

    expect(auth.isSignedIn, isFalse);
    expect(auth.user, isNull);
    expect(auth.session, isNull);
    expect(transport.tokenRequests, 0);
  });

  test(
    'Flutter error listeners preserve offline token failures for the queue',
    () async {
      final helper = await listenToFlutterAuth();

      await expectLater(
        helper.accessToken(),
        throwsA(predicate<Object>(isOfflineNetworkError)),
      );
      transport.online = true;
      expect(await helper.accessToken(), isNotEmpty);
      expect(transport.tokenRequests, 2);
    },
  );

  test(
    'concurrent token denial does not inherit another request network error',
    () async {
      final helper = await listenToFlutterAuth();
      transport.rejectEvenTokenRequests = true;

      Future<Object> result() => helper.accessToken().then<Object>(
        (value) => value!,
        onError: (Object error) => error,
      );
      final results = await Future.wait([result(), result()]);

      expect(results.first, isA<http.ClientException>());
      expect(results.last, isA<clerk.ClerkError>());
      expect(isOfflineNetworkError(results.last), isFalse);
      // A later denial also cannot pick up a previous request's transport error.
      transport.tokenRequests = 1;
      await expectLater(helper.accessToken(), throwsA(isA<clerk.ClerkError>()));
    },
  );

  test('reconnection refreshes and emits a new token on demand', () async {
    _rememberSession(store);
    await auth.initialize().timeout(const Duration(seconds: 3));
    final refreshed = auth.sessionTokenStream.first;
    transport.online = true;

    final token = await auth.sessionToken();

    expect(token.isNotExpired, isTrue);
    expect((await refreshed).jwt, token.jwt);
    expect(transport.tokenRequests, 1);
    expect((await auth.sessionToken()).jwt, token.jwt);
    expect(transport.tokenRequests, 1);
  });
}

final _publishableKey =
    'pk_test_${base64Encode(utf8.encode('offline-fixture.clerk.accounts.dev\$'))}';

void _rememberSession(InMemoryPersistor store) {
  final now = DateTime.now().toUtc();
  store.write(r'$client', {
    'id': 'client_offline_fixture',
    'last_active_session_id': 'session_offline_fixture',
    'sessions': [
      {
        'id': 'session_offline_fixture',
        'status': 'active',
        'last_active_at': now.millisecondsSinceEpoch,
        'expire_at': now.add(const Duration(days: 1)).millisecondsSinceEpoch,
        'abandon_at': now.add(const Duration(days: 7)).millisecondsSinceEpoch,
        'public_user_data': <String, dynamic>{},
        'user': {
          'id': 'user_offline_fixture',
          'first_name': 'Fixture',
          'create_organization_enabled': false,
        },
      },
    ],
  });
  store.write(r'$env', <String, dynamic>{});
  // Synthetic SDK cache keys; no account credentials or network are used.
  final cacheId = _publishableKey.hashCode;
  store.write('_clerkSession_Id_$cacheId', 'session_offline_fixture');
  store.write('_clerkClient_Id_$cacheId', 'client_offline_fixture');
  store.write('_clerkClient_Token_$cacheId', 'synthetic-client-fixture');
}

class _OfflineHttp implements clerk.HttpService {
  bool online = false;
  bool rejectEvenTokenRequests = false;
  int tokenRequests = 0;

  @override
  Future<void> initialize() async {}

  @override
  void terminate() {}

  @override
  Future<bool> ping(Uri uri, {required Duration timeout}) async => online;

  @override
  Future<http.Response> send(
    clerk.HttpMethod method,
    Uri uri, {
    Map<String, String>? headers,
    Map<String, dynamic>? params,
    String? body,
  }) async {
    if (uri.path.endsWith('/tokens')) {
      tokenRequests++;
      if (rejectEvenTokenRequests && tokenRequests.isEven) {
        return http.Response(
          jsonEncode({
            'errors': [
              {'code': 'session_ended', 'message': 'Session ended'},
            ],
          }),
          403,
        );
      }
      if (online) {
        String part(Map<String, Object> value) => base64Url
            .encode(utf8.encode(jsonEncode(value)))
            .replaceAll('=', '');
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        final claims = {
          'sub': 'user_offline_fixture',
          'sid': 'session_offline_fixture',
          'nbf': now - 1,
          'iat': now,
          'exp': now + 120,
        };
        final jwt =
            '${part({'alg': 'RS256'})}.'
            '${part(claims)}.synthetic-signature';
        return http.Response(jsonEncode({'jwt': jwt}), 200);
      }
    }
    throw http.ClientException('Offline test transport');
  }

  @override
  Future<http.Response> sendByteStream(
    clerk.HttpMethod method,
    Uri uri,
    http.ByteStream byteStream,
    int length,
    Map<String, String> headers,
  ) async => throw http.ClientException('Offline test transport');
}
