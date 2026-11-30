import 'dart:async';
import 'dart:convert';

import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env_config.dart';
import '../auth/clerk_transport.dart';

/// Overridden at startup only after Supabase.initialize succeeds.
final initializedSupabaseClientProvider = Provider<SupabaseClient?>(
  (ref) => null,
);

/// True only inside an explicitly opened live Clerk session launched from
/// DemoEntryApp ("Masuk ke akun saya"), keeping offline demo routes isolated.
final liveAccountSessionProvider = Provider<bool>((ref) => false);

/// A null client selects the local/demo repositories without touching a singleton.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  final liveSession = ref.watch(liveAccountSessionProvider);
  if ((!liveSession && EnvConfig.isDemoMode) ||
      EnvConfig.supabaseUrl.isEmpty ||
      EnvConfig.supabaseAnonKey.isEmpty) {
    return null;
  }
  return ref.watch(initializedSupabaseClientProvider);
});

/// Supplies Clerk tokens on demand and synchronizes the signed-in profile.
/// Server RLS must verify the JWT subject and protect role changes; a profile
/// field sent by a mobile client is never authorization evidence.
class ClerkSupabaseAuthHelper extends ChangeNotifier {
  ClerkAuthState? _auth;
  SupabaseClient? _client;
  StreamSubscription<String>? _tokenSubscription;
  String? _identity;
  int _revision = 0;
  String? _lastSyncedProfile;
  String? _pendingProfile;
  Future<bool>? _pendingSync;
  String? _lastSyncError;

  /// Safe to show in UI. Raw backend errors and credentials are never exposed.
  String? get lastSyncError => _lastSyncError;

  Future<String?> accessToken() async {
    final auth = _auth;
    final userId = auth?.user?.id;
    final sessionId = auth?.session?.id;
    final revision = _revision;
    if (auth == null || userId == null || sessionId == null) return null;

    // Clerk refreshes expired tokens. Do not cache a bearer header separately.
    final token = await preserveClerkTransportErrors(() => auth.sessionToken());
    if (revision != _revision ||
        !identical(auth, _auth) ||
        userId != auth.user?.id ||
        sessionId != auth.session?.id) {
      return null;
    }
    return token.jwt;
  }

  void attach(ClerkAuthState auth, {SupabaseClient? client}) {
    if (identical(auth, _auth) && identical(client, _client)) return;
    detach();
    _auth = auth;
    _client = client;
    auth.addListener(_onAuthChanged);
    _tokenSubscription = auth.sessionTokenStream
        .map((token) => token.jwt)
        .listen((_) => unawaited(_refreshRealtime()), onError: (Object _) {});
    _onAuthChanged();
  }

  void detach() {
    final oldClient = _client;
    _auth?.removeListener(_onAuthChanged);
    unawaited(_tokenSubscription?.cancel());
    _tokenSubscription = null;
    _auth = null;
    _client = null;
    _identity = null;
    _revision++;
    _lastSyncedProfile = null;
    _pendingProfile = null;
    _pendingSync = null;
    _lastSyncError = null;
    if (oldClient != null) unawaited(_clearRealtime(oldClient));
  }

  void _onAuthChanged() {
    final auth = _auth;
    final identity = auth?.user == null || auth?.session == null
        ? null
        : '${auth!.user!.id}:${auth.session!.id}';
    if (identity != _identity) {
      final hadIdentity = _identity != null;
      _identity = identity;
      _revision++;
      _lastSyncedProfile = null;
      _pendingProfile = null;
      _pendingSync = null;
      _lastSyncError = null;
      if (hadIdentity && _client != null) {
        unawaited(_clearRealtime(_client!));
      }
      notifyListeners();
    }
    if (identity != null) unawaited(syncProfile());
  }

  Map<String, Object?>? get profilePayload {
    final user = _auth?.user;
    if (user == null) return null;
    final role = user.publicMetadata?['role'];
    final name = user.name.trim();
    return {
      // TASK-02's user_id is the Clerk identity stored in profiles.id (TASK-06).
      'id': user.id,
      'full_name': name.isNotEmpty
          ? name
          : (user.username ?? 'Warga ZeroSampah'),
      'email': user.email,
      'avatar_url': user.imageUrl ?? user.profileImageUrl,
      'role': const {'warga', 'operator', 'admin'}.contains(role)
          ? role
          : 'warga',
    };
  }

  /// Deduplicates unchanged profiles; failed writes can be retried explicitly.
  Future<bool> syncProfile({bool force = false}) {
    final client = _client;
    final payload = profilePayload;
    if (client == null || payload == null || _identity == null) {
      return Future.value(false);
    }
    final fingerprint = jsonEncode(payload);
    if (_pendingProfile == fingerprint && _pendingSync != null) {
      return _pendingSync!;
    }
    if (!force && _lastSyncedProfile == fingerprint) return Future.value(true);

    final revision = _revision;
    _pendingProfile = fingerprint;
    final future = (_pendingSync ?? Future.value(false)).then(
      (_) => _writeProfile(client, payload, fingerprint, revision),
    );
    _pendingSync = future;
    return future;
  }

  Future<bool> retryProfileSync() => syncProfile(force: true);

  Future<bool> _writeProfile(
    SupabaseClient client,
    Map<String, Object?> payload,
    String fingerprint,
    int revision,
  ) async {
    try {
      final token = await accessToken();
      if (token == null || revision != _revision) return false;
      await client.from('profiles').upsert(payload, onConflict: 'id');
      if (revision != _revision) return false;
      _lastSyncedProfile = fingerprint;
      _lastSyncError = null;
      notifyListeners();
      return true;
    } catch (_) {
      if (revision == _revision) {
        _lastSyncError =
            'Profil belum tersinkron. Coba lagi saat koneksi tersedia.';
        notifyListeners();
      }
      return false;
    } finally {
      if (_pendingProfile == fingerprint && revision == _revision) {
        _pendingProfile = null;
        _pendingSync = null;
      }
    }
  }

  Future<void> _clearRealtime(SupabaseClient client) async {
    try {
      await client.removeAllChannels();
      // setAuth(null) retains the old token in the Realtime SDK. Explicitly
      // restore the public key so an old user's token cannot survive sign-out.
      await client.realtime.setAuth(client.realtime.headers['apikey']);
    } catch (_) {
      // Disconnecting a network channel must not interrupt local sign-out.
    }
  }

  Future<void> _refreshRealtime() async {
    final client = _client;
    final revision = _revision;
    if (client == null || client.getChannels().isEmpty) return;
    try {
      final token = await accessToken();
      if (token != null &&
          revision == _revision &&
          identical(client, _client)) {
        await client.realtime.setAuth(token);
      }
    } catch (_) {
      // The SDK will retry using accessToken when it reconnects.
    }
  }

  @override
  void dispose() {
    detach();
    super.dispose();
  }
}

/// Lives below ClerkAuth and keeps its listener attached across route changes.
class ClerkSupabaseAuthBridge extends StatefulWidget {
  const ClerkSupabaseAuthBridge({
    super.key,
    required this.helper,
    required this.child,
    this.client,
  });

  final ClerkSupabaseAuthHelper helper;
  final SupabaseClient? client;
  final Widget child;

  @override
  State<ClerkSupabaseAuthBridge> createState() =>
      _ClerkSupabaseAuthBridgeState();
}

class _ClerkSupabaseAuthBridgeState extends State<ClerkSupabaseAuthBridge> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.helper.attach(ClerkAuth.of(context), client: widget.client);
  }

  @override
  void didUpdateWidget(ClerkSupabaseAuthBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.helper, widget.helper)) oldWidget.helper.detach();
    widget.helper.attach(ClerkAuth.of(context), client: widget.client);
  }

  @override
  void dispose() {
    widget.helper.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
