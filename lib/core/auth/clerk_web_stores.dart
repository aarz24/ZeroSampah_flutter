import 'dart:async';
import 'dart:io' show File;

// ignore: depend_on_referenced_packages
import 'package:clerk_auth/clerk_auth.dart' as clerk;
// ClerkFileCache is not exported from the public library, so it must be
// imported from its source path.
// ignore: implementation_imports
import 'package:clerk_flutter/src/utils/clerk_file_cache.dart';

/// In-memory [clerk.Persistor] for platforms without a filesystem (Flutter web).
///
/// Clerk's default persistor writes the session to disk via `path_provider`,
/// which is unavailable on the web and throws a `MissingPluginException` at
/// startup. Keeping everything in memory lets the app run on the web instead.
///
/// Note: the session is not retained across a full page reload.
class InMemoryPersistor implements clerk.Persistor {
  final Map<String, dynamic> _store = <String, dynamic>{};

  @override
  Future<void> initialize() async {}

  @override
  void terminate() {}

  @override
  FutureOr<T?> read<T>(String key) => _store[key] as T?;

  @override
  FutureOr<void> write<T>(String key, T value) {
    _store[key] = value;
  }

  @override
  FutureOr<void> delete(String key) {
    _store.remove(key);
  }
}

/// A no-op [ClerkFileCache] for the web, where the default cache relies on
/// `dart:io`/`path_provider`. Remote files (e.g. avatars) simply aren't cached
/// and are loaded directly by the widgets that need them.
class NoopFileCache implements ClerkFileCache {
  @override
  Future<void> initialize() async {}

  @override
  void terminate() {}

  @override
  Stream<File> stream(
    Uri uri, {
    Duration ttl = ClerkFileCache.defaultTTL,
    Map<String, String>? headers,
  }) {
    return Stream<File>.empty();
  }
}
