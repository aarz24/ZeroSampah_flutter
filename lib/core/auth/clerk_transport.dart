import 'dart:async';

import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:http/http.dart' as http;

final _failureScopeKey = Object();

/// Clerk's Flutter error listener consumes transport exceptions and replaces
/// them with noSessionTokenRetrieved. Keep the original error for this request
/// so the offline queue can distinguish lost connectivity from a server denial.
Future<T> preserveClerkTransportErrors<T>(Future<T> Function() request) {
  final scope = _TransportFailureScope();
  return runZoned(() async {
    try {
      return await request();
    } on clerk.ClerkError catch (error) {
      final failure = scope.failure;
      if (error.code == clerk.ClerkErrorCode.noSessionTokenRetrieved &&
          failure != null) {
        Error.throwWithStackTrace(failure.$1, failure.$2);
      }
      rethrow;
    } finally {
      // Poll timers inherit the zone, but must not retain later failures here.
      scope.active = false;
      scope.failure = null;
    }
  }, zoneValues: {_failureScopeKey: scope});
}

class _TransportFailureScope {
  bool active = true;
  (Object, StackTrace)? failure;
}

class ClerkTransport implements clerk.HttpService {
  ClerkTransport(this._inner);

  final clerk.HttpService _inner;
  static final _tokenPath = RegExp(
    r'/client/sessions/[^/]+/tokens(?:/[^/]+)?$',
  );

  @override
  Future<void> initialize() => _inner.initialize();

  @override
  void terminate() => _inner.terminate();

  @override
  Future<bool> ping(Uri uri, {required Duration timeout}) =>
      _inner.ping(uri, timeout: timeout);

  @override
  Future<http.Response> send(
    clerk.HttpMethod method,
    Uri uri, {
    Map<String, String>? headers,
    Map<String, dynamic>? params,
    String? body,
  }) async {
    final scope = _tokenPath.hasMatch(uri.path)
        ? Zone.current[_failureScopeKey] as _TransportFailureScope?
        : null;
    try {
      final response = await _inner.send(
        method,
        uri,
        headers: headers,
        params: params,
        body: body,
      );
      // Even a rejected HTTP response proves this attempt reached the server.
      // A preceding failed retry must not turn a 401/403 into an offline draft.
      if (scope?.active == true) scope!.failure = null;
      return response;
    } catch (error, stack) {
      if (scope?.active == true) scope!.failure = (error, stack);
      rethrow;
    }
  }

  @override
  Future<http.Response> sendByteStream(
    clerk.HttpMethod method,
    Uri uri,
    http.ByteStream byteStream,
    int length,
    Map<String, String> headers,
  ) => _inner.sendByteStream(method, uri, byteStream, length, headers);
}
