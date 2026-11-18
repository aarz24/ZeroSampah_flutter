import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../auth/user_role_provider.dart';
import '../config/env_config.dart';
import '../utils/image_optimizer.dart';
import 'supabase_client_provider.dart';

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(
    client: ref.watch(supabaseClientProvider),
    userId: ref.watch(userProfileProvider).id,
  ),
);

class StorageService {
  const StorageService({required this.client, required this.userId});
  final SupabaseClient? client;
  final String userId;
  Future<String> uploadPhoto(CapturedPhotoMeta photo) =>
      uploadBytes(photo.bytes);

  /// A stable object ID makes a retried offline report reuse its first upload.
  Future<String> uploadBytes(Uint8List bytes, {String? objectId}) async {
    if (bytes.isEmpty || bytes.lengthInBytes > ImageOptimizer.maxBytes) {
      throw StateError('Foto melebihi batas 300 KB.');
    }
    if (EnvConfig.isDemoMode) {
      return 'data:image/jpeg;base64,${base64Encode(bytes)}';
    }
    final backend = client;
    if (backend == null || userId.isEmpty) {
      throw StateError('Masuk dan hubungkan backend untuk mengunggah foto.');
    }
    final id = objectId ?? const Uuid().v4();
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,100}$').hasMatch(id)) {
      throw ArgumentError('Nama foto tidak valid.');
    }
    final path = '$userId/$id.jpg';
    try {
      await backend.storage
          .from('waste-photos')
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );
    } on StorageException catch (error) {
      // The previous request may have uploaded successfully before disconnecting.
      // Only a collision for this stable owner-scoped path is safe to reuse.
      if (objectId == null ||
          (error.statusCode != '409' && error.error != 'Duplicate')) {
        rethrow;
      }
    }
    return backend.storage.from('waste-photos').getPublicUrl(path);
  }
}
