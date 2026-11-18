import 'package:clerk_auth/clerk_auth.dart' as clerk;
import 'package:clerk_flutter/clerk_flutter.dart';
// The SDK does not export its file-cache interface from the public library.
// ignore: implementation_imports
import 'package:clerk_flutter/src/utils/clerk_file_cache.dart';
import 'package:flutter/foundation.dart';

import 'clerk_localizations_id.dart';
import 'clerk_transport.dart';
import 'clerk_web_stores.dart';

ClerkAuthConfig createClerkAuthConfig({
  required String publishableKey,
  clerk.Persistor? persistor,
  clerk.HttpService? httpService,
  ClerkFileCache? fileCache,
}) => ClerkAuthConfig(
  publishableKey: publishableKey,
  // The SDK awaits its first token poll during initialization. Offline, that
  // prevents an already cached session (and its local drafts) from rendering.
  // Server requests still refresh through ClerkSupabaseAuthHelper.accessToken;
  // the SDK's on-demand sessionToken also starts subsequent token polling.
  sessionTokenPolling: false,
  localizations: {'id': ClerkSdkLocalizationsId()},
  fallbackLocalization: ClerkSdkLocalizationsId(),
  persistor: persistor ?? (kIsWeb ? InMemoryPersistor() : null),
  fileCache: fileCache ?? (kIsWeb ? NoopFileCache() : null),
  httpService: ClerkTransport(httpService ?? const clerk.DefaultHttpService()),
);
