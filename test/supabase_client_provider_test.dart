import 'dart:async';
import 'dart:convert';

import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zerosampah_flutter/core/supabase/supabase_client_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(dotenv.clean);

  group('Supabase client selection', () {
    for (final config in [
      '',
      'DEMO_MODE=false',
      'SUPABASE_URL=https://example.supabase.co\nDEMO_MODE=false',
      'SUPABASE_ANON_KEY=sb_publishable_test\nDEMO_MODE=false',
      'SUPABASE_URL=https://example.supabase.co\n'
          'SUPABASE_ANON_KEY=sb_publishable_test\nDEMO_MODE=true',
    ]) {
      test(
        'missing configuration or demo selects local mode: $config',
        () async {
          dotenv.loadFromString(envString: config, isOptional: true);
          final client = _client();
          final container = ProviderContainer(
            overrides: [
              initializedSupabaseClientProvider.overrideWithValue(client),
            ],
          );
          addTearDown(client.dispose);
          addTearDown(container.dispose);
          expect(container.read(supabaseClientProvider), isNull);
        },
      );
    }

    test(
      'configured mode returns only a successfully initialized client',
      () async {
        dotenv.loadFromString(
          envString:
              'SUPABASE_URL=https://example.supabase.co\n'
              'SUPABASE_ANON_KEY=sb_publishable_test\nDEMO_MODE=false',
        );
        final uninitialized = ProviderContainer();
        addTearDown(uninitialized.dispose);
        expect(uninitialized.read(supabaseClientProvider), isNull);

        final client = _client();
        final initialized = ProviderContainer(
          overrides: [
            initializedSupabaseClientProvider.overrideWithValue(client),
          ],
        );
        addTearDown(client.dispose);
        addTearDown(initialized.dispose);
        expect(initialized.read(supabaseClientProvider), same(client));
      },
    );

    test(
      'explicit live account session enables Supabase client even in demo-capable builds',
      () async {
        dotenv.loadFromString(
          envString:
              'SUPABASE_URL=https://example.supabase.co\n'
              'SUPABASE_ANON_KEY=sb_publishable_test\nDEMO_MODE=true',
        );
        final client = _client();
        final container = ProviderContainer(
          overrides: [
            liveAccountSessionProvider.overrideWithValue(true),
            initializedSupabaseClientProvider.overrideWithValue(client),
          ],
        );
        addTearDown(client.dispose);
        addTearDown(container.dispose);
        expect(container.read(supabaseClientProvider), same(client));
      },
    );
  });

  group('Clerk JWT and profile bridge', () {
    late _FakeClerkAuth auth;
    late ClerkSupabaseAuthHelper helper;

    setUp(() {
      auth = _FakeClerkAuth();
      helper = ClerkSupabaseAuthHelper();
    });

    tearDown(() async {
      helper.dispose();
      await auth.tokens.close();
      auth.dispose();
    });

    test(
      'REST requests use renewed tokens and discard them after sign-out',
      () async {
        final authorizations = <String?>[];
        final client = _client(
          accessToken: helper.accessToken,
          handler: (request) async {
            authorizations.add(request.headers['authorization']);
            return http.Response('[]', 200);
          },
        );
        addTearDown(client.dispose);
        helper.attach(auth);
        expect(await helper.accessToken(), isNull);

        auth.setSignedIn();
        await client.from('drop_points').select();
        auth.jwt = 'refreshed-clerk-jwt';
        await client.from('drop_points').select();
        auth.signOutLocally();
        await client.from('drop_points').select();

        expect(authorizations, [
          'Bearer initial-clerk-jwt',
          'Bearer refreshed-clerk-jwt',
          'Bearer sb_publishable_test',
        ]);
      },
    );

    test('an in-flight token from an old session is never returned', () async {
      auth.setSignedIn();
      final pending = Completer<clerk.SessionToken>();
      auth.tokenReader = () => pending.future;
      helper.attach(auth);
      final result = helper.accessToken();
      auth.setSignedIn(userId: 'user_other', sessionId: 'session_other');
      pending.complete(clerk.SessionToken(jwt: 'old-session-token'));
      expect(await result, isNull);
    });

    test(
      'token refresh errors fail the request instead of using anonymous auth',
      () async {
        auth.setSignedIn();
        auth.tokenReader = () =>
            Future.error(StateError('refresh unavailable'));
        helper.attach(auth);
        await expectLater(helper.accessToken(), throwsStateError);
      },
    );

    test(
      'profile upsert is authenticated, deduplicated, and mapped to profiles.id',
      () async {
        final requests = <http.Request>[];
        final client = _client(
          accessToken: helper.accessToken,
          handler: (request) async {
            requests.add(request);
            return http.Response('', 201);
          },
        );
        addTearDown(client.dispose);
        auth.setSignedIn(role: 'operator');
        helper.attach(auth, client: client);
        expect(await helper.syncProfile(), isTrue);
        expect(await helper.syncProfile(), isTrue);
        expect(requests, hasLength(1));
        expect(requests.single.method, 'POST');
        expect(requests.single.url.path, '/rest/v1/profiles');
        expect(requests.single.url.queryParameters['on_conflict'], 'id');
        expect(
          requests.single.headers['authorization'],
          'Bearer initial-clerk-jwt',
        );
        expect(jsonDecode(requests.single.body), {
          'id': 'user_rina',
          'full_name': 'Rina',
          'email': 'rina@example.test',
          'avatar_url': 'https://example.test/avatar.png',
          'role': 'operator',
        });
        expect(helper.lastSyncError, isNull);
      },
    );

    test('unknown public roles fall back to warga', () {
      auth.setSignedIn(role: 'superuser');
      helper.attach(auth);
      expect(helper.profilePayload?['role'], 'warga');
    });

    test('failed profile sync does not crash and can be retried', () async {
      var fail = true;
      final client = _client(
        accessToken: helper.accessToken,
        handler: (_) async => fail
            ? http.Response('{"message":"sensitive backend error"}', 503)
            : http.Response('', 201),
      );
      addTearDown(client.dispose);
      auth.setSignedIn();
      helper.attach(auth, client: client);
      expect(await helper.syncProfile(), isFalse);
      expect(helper.lastSyncError, isNotNull);
      expect(helper.lastSyncError, isNot(contains('sensitive backend error')));
      fail = false;
      expect(await helper.retryProfileSync(), isTrue);
      expect(helper.lastSyncError, isNull);
    });

    test(
      'a new session for the same user is not blocked by old pending sync',
      () async {
        final oldToken = Completer<clerk.SessionToken>();
        final started = Completer<void>();
        final requests = <http.Request>[];
        final client = _client(
          accessToken: helper.accessToken,
          handler: (request) async {
            requests.add(request);
            return http.Response('', 201);
          },
        );
        addTearDown(client.dispose);
        auth.setSignedIn();
        auth.tokenReader = () {
          if (!started.isCompleted) started.complete();
          return oldToken.future;
        };
        helper.attach(auth, client: client);
        final oldSync = helper.syncProfile();
        await started.future;
        auth.tokenReader = null;
        auth.jwt = 'new-session-jwt';
        auth.setSignedIn(sessionId: 'session_new');
        final newSync = helper.syncProfile();
        oldToken.complete(clerk.SessionToken(jwt: 'stale-token'));
        expect(await oldSync, isFalse);
        expect(await newSync, isTrue);
        expect(requests, hasLength(1));
        expect(
          requests.single.headers['authorization'],
          'Bearer new-session-jwt',
        );
      },
    );

    test(
      'detaching removes listeners and clears the current identity',
      () async {
        auth.setSignedIn();
        helper.attach(auth);
        expect(auth.hasAuthListeners, isTrue);
        helper.detach();
        expect(auth.hasAuthListeners, isFalse);
        expect(helper.profilePayload, isNull);
        expect(await helper.accessToken(), isNull);
        expect(await helper.syncProfile(), isFalse);
      },
    );
  });
}

SupabaseClient _client({
  Future<String?> Function()? accessToken,
  Future<http.Response> Function(http.Request)? handler,
}) => SupabaseClient(
  'https://example.supabase.co',
  'sb_publishable_test',
  accessToken: accessToken ?? () async => null,
  httpClient: MockClient((request) async {
    final response =
        await (handler?.call(request) ??
            Future.value(http.Response('[]', 200)));
    return http.Response.bytes(
      response.bodyBytes,
      response.statusCode,
      request: request,
      headers: {'content-type': 'application/json', ...response.headers},
    );
  }),
);

class _FakeClerkAuth extends ChangeNotifier implements ClerkAuthState {
  @override
  clerk.User? user;
  @override
  clerk.Session? session;
  final tokens = StreamController<clerk.SessionToken>.broadcast();
  String jwt = 'initial-clerk-jwt';
  Future<clerk.SessionToken> Function()? tokenReader;

  bool get hasAuthListeners => hasListeners;

  @override
  Stream<clerk.SessionToken> get sessionTokenStream => tokens.stream;

  @override
  Future<clerk.SessionToken> sessionToken({
    clerk.Organization? organization,
    String? templateName,
  }) => tokenReader?.call() ?? Future.value(clerk.SessionToken(jwt: jwt));

  void setSignedIn({
    String userId = 'user_rina',
    String sessionId = 'session_rina',
    String role = 'warga',
  }) {
    user = _FakeUser(userId, role);
    session = _FakeSession(sessionId);
    notifyListeners();
  }

  void signOutLocally() {
    user = null;
    session = null;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUser implements clerk.User {
  _FakeUser(this.id, String role) : publicMetadata = {'role': role};
  @override
  final String id;
  @override
  final Map<String, dynamic> publicMetadata;
  @override
  String get name => 'Rina';
  @override
  String get email => 'rina@example.test';
  @override
  String get imageUrl => 'https://example.test/avatar.png';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSession implements clerk.Session {
  _FakeSession(this.id);
  @override
  final String id;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
