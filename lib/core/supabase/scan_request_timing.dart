import 'dart:async';

/// Measures the part of a photo request spent waiting for its Clerk token.
/// The scope follows this invocation across awaits and excludes other requests.
class ScanRequestTiming {
  static const enabled = bool.fromEnvironment('MEASURE_PHOTO_SCAN');
  static final _scope = Object();

  final _elapsed = Stopwatch();
  int? tokenStartMs;
  int? tokenEndMs;

  Future<T> run<T>(Future<T> Function() request) {
    _elapsed.start();
    return runZoned(request, zoneValues: {_scope: this});
  }

  static Future<String?> readToken(Future<String?> Function() read) async {
    final timing = Zone.current[_scope] as ScanRequestTiming?;
    if (timing == null) return read();
    timing.tokenStartMs = timing._elapsed.elapsedMilliseconds;
    try {
      return await read();
    } finally {
      timing.tokenEndMs = timing._elapsed.elapsedMilliseconds;
    }
  }
}
