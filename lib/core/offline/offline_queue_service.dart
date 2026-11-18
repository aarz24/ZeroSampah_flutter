import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/user_role_provider.dart';
import '../config/env_config.dart';
import '../supabase/storage_service.dart';
import '../supabase/supabase_client_provider.dart';
import '../utils/image_optimizer.dart';
import 'network_error_stub.dart' if (dart.library.io) 'network_error_io.dart';

/// Validation, authorization, and database errors must never look like offline
/// success. Only transport failures are eligible for saving as pending work.
bool isOfflineNetworkError(Object error) =>
    error is TimeoutException ||
    error is http.ClientException ||
    isPlatformNetworkError(error) ||
    (error is DioException &&
        const {
          DioExceptionType.connectionError,
          DioExceptionType.connectionTimeout,
          DioExceptionType.sendTimeout,
          DioExceptionType.receiveTimeout,
        }.contains(error.type));

class OfflineQueuedException implements Exception {
  const OfflineQueuedException(this.actionId);
  final String actionId;
  @override
  String toString() =>
      'Tersimpan di perangkat. Menunggu sinkronisasi saat koneksi kembali.';
}

enum OfflineActionKind { deposit, report }

class OfflineAction {
  OfflineAction({
    required this.id,
    required this.userId,
    required this.kind,
    required Map<String, dynamic> payload,
    DateTime? createdAt,
    this.needsReview = false,
  }) : payload = Map.unmodifiable(
         jsonDecode(jsonEncode(payload)) as Map<String, dynamic>,
       ),
       createdAt = createdAt ?? DateTime.now().toUtc();

  factory OfflineAction.deposit({
    required String id,
    required String userId,
    required String dropPointId,
    required List<Map<String, dynamic>> estimatedItems,
  }) => OfflineAction(
    id: id,
    userId: userId,
    kind: OfflineActionKind.deposit,
    payload: {'drop_point_id': dropPointId, 'estimated_items': estimatedItems},
  );

  factory OfflineAction.fromJson(Map<String, dynamic> json) => OfflineAction(
    id: json['id'] as String,
    userId: json['user_id'] as String,
    kind: OfflineActionKind.values.byName(json['kind'] as String),
    payload: Map<String, dynamic>.from(json['payload'] as Map),
    createdAt: DateTime.parse(json['created_at'] as String),
    needsReview: json['needs_review'] == true,
  );

  final String id, userId;
  final OfflineActionKind kind;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final bool needsReview;

  OfflineAction requiringReview() => OfflineAction(
    id: id,
    userId: userId,
    kind: kind,
    payload: payload,
    createdAt: createdAt,
    needsReview: true,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'kind': kind.name,
    'payload': payload,
    'created_at': createdAt.toIso8601String(),
    'needs_review': needsReview,
  };
}

class OfflineQueueState {
  const OfflineQueueState({
    this.actions = const [],
    this.isLoading = false,
    this.isSyncing = false,
    this.error,
    this.syncRevision = 0,
  });
  final List<OfflineAction> actions;
  final bool isLoading, isSyncing;
  final String? error;
  final int syncRevision;
  int get pendingSyncCount => actions.length;

  OfflineQueueState copyWith({
    List<OfflineAction>? actions,
    bool? isLoading,
    bool? isSyncing,
    String? error,
    int? syncRevision,
  }) => OfflineQueueState(
    actions: actions ?? this.actions,
    isLoading: isLoading ?? this.isLoading,
    isSyncing: isSyncing ?? this.isSyncing,
    error: error,
    syncRevision: syncRevision ?? this.syncRevision,
  );
}

abstract interface class OfflineQueueStore {
  Future<String?> read(String userId);
  Future<void> write(String userId, String json);
}

class PreferencesOfflineQueueStore implements OfflineQueueStore {
  String _key(String id) =>
      'zerosampah.offline.v1.${base64Url.encode(utf8.encode(id))}';

  @override
  Future<String?> read(String userId) async =>
      (await SharedPreferences.getInstance()).getString(_key(userId));

  @override
  Future<void> write(String userId, String json) async {
    final saved = await (await SharedPreferences.getInstance()).setString(
      _key(userId),
      json,
    );
    if (!saved) {
      throw StateError('Penyimpanan perangkat belum berhasil.');
    }
  }
}

abstract interface class OfflineActionSender {
  Future<Object?> send(OfflineAction action);
}

class SupabaseOfflineActionSender implements OfflineActionSender {
  const SupabaseOfflineActionSender({
    required this.client,
    required this.currentUserId,
  });
  final SupabaseClient? client;
  final String Function() currentUserId;

  void _checkUser(OfflineAction action) {
    if (action.userId.isEmpty || currentUserId() != action.userId) {
      throw StateError('Sesi berubah. Masuk dengan akun pemilik antrean.');
    }
    if (client == null) {
      throw StateError('Backend belum dikonfigurasi.');
    }
  }

  @override
  Future<Object?> send(OfflineAction action) async {
    _checkUser(action);
    if (action.kind == OfflineActionKind.deposit) {
      // The RPC compares this expected actor to the *signed* current JWT,
      // including an account switch during token refresh.
      return client!.rpc(
        'create_deposit_for_user',
        params: {
          'p_user_id': action.userId,
          'p_drop_point_id': action.payload['drop_point_id'],
          'p_estimated_items': action.payload['estimated_items'],
          'p_client_request_id': action.id,
        },
      );
    }
    final existing = await _existingReport(action);
    if (existing != null) {
      return existing;
    }
    final payload = Map<String, dynamic>.from(action.payload);
    for (final field in ['image_url', 'after_image_url']) {
      final image = payload[field];
      if (image is String && image.startsWith('data:image/jpeg;base64,')) {
        final bytes = base64Decode(image.substring(23));
        if (bytes.length > ImageOptimizer.maxBytes) {
          throw StateError('Foto melebihi batas 300 KB.');
        }
        _checkUser(action);
        payload[field] = await StorageService(
          client: client,
          userId: action.userId,
        ).uploadBytes(bytes, objectId: '${action.id}-$field');
      }
    }
    _checkUser(action);
    // status and ledger rewards are always server-controlled.
    final row = {
      for (final field in [
        'location',
        'latitude',
        'longitude',
        'waste_type',
        'amount',
        'image_url',
        'after_image_url',
        'verification_result',
      ])
        if (payload.containsKey(field)) field: payload[field],
      'user_id': action.userId,
      'client_request_id': action.id,
    };
    try {
      return await client!.from('reports').insert(row).select('id').single();
    } on PostgrestException catch (error) {
      if (error.code != '23505') {
        rethrow;
      }
      // An acknowledged unique user/request pair is the only safe duplicate.
      final inserted = await _existingReport(action);
      if (inserted == null) {
        rethrow;
      }
      return inserted;
    }
  }

  Future<Map<String, dynamic>?> _existingReport(OfflineAction action) async {
    _checkUser(action);
    return client!
        .from('reports')
        .select('id')
        .eq('user_id', action.userId)
        .eq('client_request_id', action.id)
        .maybeSingle();
  }
}

final offlineQueueStoreProvider = Provider<OfflineQueueStore>(
  (ref) => PreferencesOfflineQueueStore(),
);
final offlineActionSenderProvider = Provider<OfflineActionSender>(
  (ref) => SupabaseOfflineActionSender(
    client: ref.watch(supabaseClientProvider),
    currentUserId: () => ref.read(userProfileProvider).id,
  ),
);
final offlineQueueProvider =
    NotifierProvider<OfflineQueueService, OfflineQueueState>(
      OfflineQueueService.new,
    );

class OfflineQueueService extends Notifier<OfflineQueueState> {
  int _generation = 0;
  String _userId = '';
  Future<void> _ready = Future.value();
  Future<void> _serial = Future.value();
  bool _loadFailed = false;

  @override
  OfflineQueueState build() {
    final userId = ref.watch(userProfileProvider.select((p) => p.id));
    final generation = ++_generation;
    _userId = userId;
    _loadFailed = false;
    if (userId.isEmpty || EnvConfig.isDemoMode) {
      _ready = Future.value();
      return const OfflineQueueState();
    }
    final store = ref.watch(offlineQueueStoreProvider);
    _ready = Future.microtask(() => _load(store, userId, generation));
    return const OfflineQueueState(isLoading: true);
  }

  Future<void> get ready => _ready;

  bool _current(String userId, int generation) =>
      ref.mounted && generation == _generation && userId == _userId;

  Future<void> _load(
    OfflineQueueStore store,
    String userId,
    int generation,
  ) async {
    try {
      final raw = await store.read(userId);
      final actions = raw == null
          ? <OfflineAction>[]
          : (jsonDecode(raw) as List)
                .map(
                  (a) => OfflineAction.fromJson(Map<String, dynamic>.from(a)),
                )
                .toList();
      if (actions.any((a) => a.userId != userId)) {
        throw const FormatException('Pemilik antrean tidak sesuai.');
      }
      if (_current(userId, generation)) {
        state = OfflineQueueState(actions: List.unmodifiable(actions));
      }
    } catch (_) {
      if (_current(userId, generation)) {
        _loadFailed = true;
        state = const OfflineQueueState(
          error: 'Antrean lokal belum dapat dibaca. Data lama tetap disimpan.',
        );
      }
    }
  }

  Future<T> _exclusive<T>(Future<T> Function() body) {
    final task = _serial.then((_) => body());
    _serial = task.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return task;
  }

  Future<void> enqueue(OfflineAction action) async {
    await _ready;
    final generation = _generation;
    await _exclusive(() async {
      if (EnvConfig.isDemoMode ||
          !_current(action.userId, generation) ||
          action.userId.isEmpty ||
          _loadFailed) {
        throw StateError('Antrean belum dapat disimpan untuk sesi ini.');
      }
      final existing = state.actions.where((a) => a.id == action.id);
      if (existing.isNotEmpty) {
        if (existing.first.kind != action.kind ||
            jsonEncode(existing.first.payload) != jsonEncode(action.payload)) {
          throw StateError('Kunci antrean sudah dipakai untuk isi berbeda.');
        }
        return;
      }
      final next = [...state.actions, action];
      final json = jsonEncode(next.map((a) => a.toJson()).toList());
      if (next.length > 20 || utf8.encode(json).length > 8 * 1024 * 1024) {
        throw StateError('Antrean penuh. Sinkronkan sebelum menambah laporan.');
      }
      await ref.read(offlineQueueStoreProvider).write(action.userId, json);
      if (_current(action.userId, generation)) {
        state = state.copyWith(actions: List.unmodifiable(next));
      }
    });
  }

  /// Throws [OfflineQueuedException] only after durable local storage succeeds.
  Future<Object?> sendOrQueue(OfflineAction action) async {
    if (action.userId != ref.read(userProfileProvider).id) {
      throw StateError('Sesi berubah. Masuk dengan akun pemilik antrean.');
    }
    try {
      return await ref
          .read(offlineActionSenderProvider)
          .send(action)
          .timeout(const Duration(seconds: 20));
    } catch (error) {
      if (!isOfflineNetworkError(error)) {
        rethrow;
      }
      await enqueue(action);
      throw OfflineQueuedException(action.id);
    }
  }

  Future<void> retrySyncAll({bool includeBlocked = true}) async {
    await _ready;
    final userId = _userId;
    final generation = _generation;
    if (EnvConfig.isDemoMode ||
        userId.isEmpty ||
        _loadFailed ||
        !_current(userId, generation) ||
        state.isSyncing) {
      return;
    }
    await _exclusive(() async {
      if (!_current(userId, generation) || state.actions.isEmpty) {
        return;
      }
      state = state.copyWith(isSyncing: true);
      final sender = ref.read(offlineActionSenderProvider);
      final store = ref.read(offlineQueueStoreProvider);
      var remaining = [...state.actions];
      for (final action in [...remaining]) {
        if (!_current(userId, generation)) {
          break;
        }
        if (action.needsReview && !includeBlocked) {
          continue;
        }
        try {
          await sender.send(action).timeout(const Duration(seconds: 20));
          final next = remaining.where((a) => a.id != action.id).toList();
          await store.write(
            userId,
            jsonEncode(next.map((a) => a.toJson()).toList()),
          );
          remaining = next;
          if (_current(userId, generation)) {
            state = state.copyWith(
              actions: List.unmodifiable(remaining),
              syncRevision: state.syncRevision + 1,
            );
          }
        } catch (error) {
          if (!_current(userId, generation)) {
            break;
          }
          final network = isOfflineNetworkError(error);
          if (!network) {
            // Keep rejected actions visible, but avoid repeated background sends.
            remaining = [
              for (final a in remaining)
                if (a.id == action.id) a.requiringReview() else a,
            ];
            try {
              await store.write(
                userId,
                jsonEncode(remaining.map((a) => a.toJson()).toList()),
              );
            } catch (_) {
              // The previously persisted copy remains available after restart.
            }
          }
          if (_current(userId, generation)) {
            state = state.copyWith(
              actions: List.unmodifiable(remaining),
              error: network
                  ? 'Koneksi belum tersedia. Antrean tetap tersimpan.'
                  : 'Ada aksi yang ditolak atau belum tersimpan ulang. Periksa sesi dan izin, lalu sinkronkan kembali.',
            );
          }
          break;
        }
      }
      if (_current(userId, generation)) {
        state = state.copyWith(isSyncing: false, error: state.error);
      }
    });
  }
}
