import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/data/banyumas_seed_data.dart';
import '../../core/offline/offline_queue_service.dart';
import '../../core/supabase/supabase_client_provider.dart';
import '../maps/drop_point_models.dart';
import '../maps/drop_point_service.dart';
import 'deposit_models.dart';

final depositClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

// The home shortcut, deposit hub and open ticket share the same expiry instant.
final depositDeadlinePassedProvider = Provider.autoDispose
    .family<bool, DateTime>((ref, deadline) {
      final remaining = deadline.difference(ref.watch(depositClockProvider)());
      if (remaining <= Duration.zero) return true;
      final timer = Timer(remaining, ref.invalidateSelf);
      ref.onDispose(timer.cancel);
      return false;
    });

final depositsProvider = NotifierProvider<DepositNotifier, List<DepositTicket>>(
  DepositNotifier.new,
);

class DepositNotifier extends Notifier<List<DepositTicket>> {
  int _generation = 0;
  int _stateRevision = 0;
  Future<void>? _refreshing;
  final Set<String> _verifying = {};
  String? lastError;

  DateTime get _now => ref.read(depositClockProvider)().toUtc();

  @override
  List<DepositTicket> build() {
    final identity = ref.watch(
      userProfileProvider.select(
        (profile) => (
          profile.id,
          EnvConfig.isDemoMode ? AppUserRole.warga : profile.role,
          EnvConfig.isDemoMode ? null : profile.managedDropPointId,
        ),
      ),
    );
    final client = ref.watch(supabaseClientProvider);
    final generation = ++_generation;
    _stateRevision++;
    _refreshing = null;
    _verifying.clear();
    lastError = null;
    if (EnvConfig.isDemoMode) {
      return _demoHistory(ref.read(userProfileProvider));
    }
    if (client != null && identity.$1.isNotEmpty) {
      final channel = client.channel('deposits-${identity.$1}-$generation');
      channel
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'deposits',
            filter: identity.$2 == AppUserRole.warga
                ? PostgresChangeFilter(
                    type: PostgresChangeFilterType.eq,
                    column: 'user_id',
                    value: identity.$1,
                  )
                : null,
            callback: (_) {
              if (ref.mounted && generation == _generation) {
                unawaited(refresh());
              }
            },
          )
          .subscribe();
      ref.onDispose(() => unawaited(client.removeChannel(channel)));
      scheduleMicrotask(() {
        if (ref.mounted && generation == _generation) unawaited(refresh());
      });
    }
    return [];
  }

  Future<void> refresh() {
    if (EnvConfig.isDemoMode) return Future.value();
    return _refreshing ??= _fetch().whenComplete(() => _refreshing = null);
  }

  Future<void> _fetch() async {
    final client = ref.read(supabaseClientProvider);
    final profile = ref.read(userProfileProvider);
    if (client == null || profile.id.isEmpty) return;
    final generation = _generation;
    final revision = _stateRevision;
    try {
      var query = client
          .from('deposits')
          .select(
            '*,deposit_items(*),profiles!deposits_user_id_fkey(full_name),drop_points(name)',
          );
      if (profile.role == AppUserRole.warga) {
        query = query.eq('user_id', profile.id);
      }
      final rows = await query.order('created_at', ascending: false).limit(100);
      if (!ref.mounted ||
          generation != _generation ||
          revision != _stateRevision) {
        return;
      }
      state = rows.map(DepositTicket.fromJson).toList();
      lastError = null;
    } catch (_) {
      if (ref.mounted && generation == _generation) {
        lastError = 'Riwayat belum diperbarui. Periksa koneksi lalu coba lagi.';
      }
    }
  }

  Future<DepositTicket> createTicket({
    required String dropPointId,
    required List<DepositTicketItem> items,
    String? clientRequestId,
  }) async {
    final normalized = _validatedEstimates(items);
    final profile = ref.read(userProfileProvider);
    final generation = _generation;
    if (profile.id.isEmpty) {
      throw const DepositException('Masuk sebelum membuat tiket.');
    }
    if (!EnvConfig.isDemoMode) {
      _requireClient();
      final row = await ref
          .read(offlineQueueProvider.notifier)
          .sendOrQueue(
            OfflineAction.deposit(
              id: clientRequestId ?? const Uuid().v4(),
              userId: profile.id,
              dropPointId: dropPointId,
              estimatedItems: normalized
                  .map((item) => item.toEstimatedJson())
                  .toList(),
            ),
          );
      return _store(
        DepositTicket.fromJson(Map<String, dynamic>.from(row as Map)),
        generation,
      );
    }
    final point = await _findPoint(dropPointId);
    _validateAccepted(point, normalized.map((item) => item.category));
    _ensureGeneration(generation);
    if (clientRequestId != null) {
      for (final existing in state) {
        if (existing.userId == profile.id &&
            existing.clientRequestId == clientRequestId) {
          if (existing.dropPointId != dropPointId ||
              jsonEncode(
                    existing.items.map((i) => i.toEstimatedJson()).toList(),
                  ) !=
                  jsonEncode(
                    normalized.map((i) => i.toEstimatedJson()).toList(),
                  )) {
            throw const DepositException(
              'Kunci permintaan sudah digunakan untuk tiket berbeda.',
            );
          }
          return existing;
        }
      }
    }
    final ticket = _newDemoTicket(
      profile,
      point,
      normalized,
      clientRequestId: clientRequestId,
    );
    return _store(ticket, generation);
  }

  Future<DepositTicket> lookupTicketByQr(String qrToken) async {
    final generation = _generation;
    if (!EnvConfig.isDemoMode) {
      final token = _liveToken(qrToken);
      final row = await _requireClient().rpc(
        'lookup_deposit_qr',
        params: {'p_qr_token': token},
      );
      return _store(
        DepositTicket.fromJson(Map<String, dynamic>.from(row as Map)),
        generation,
      );
    }
    final decoded = _decodeDemoQr(qrToken);
    final point = await _findPoint(decoded.dropPointId);
    _validateAccepted(point, decoded.items.map((item) => item.category));
    _ensureGeneration(generation);
    for (final existing in state) {
      if (existing.id == decoded.id) {
        if (existing.qrToken != qrToken) {
          throw const DepositException(
            'Isi QR berbeda dari tiket yang tersimpan.',
          );
        }
        return existing;
      }
    }
    return _store(decoded, generation);
  }

  Future<DepositTicket> verifyTicketByQr({
    required String qrToken,
    required Map<WasteStreamCategory, double> actualWeights,
    String? scalePhotoUrl,
    bool simulateAsOperator = false,
  }) async {
    final profile = ref.read(userProfileProvider);
    if (profile.role != AppUserRole.operatorDropPoint &&
        !(EnvConfig.isDemoMode && simulateAsOperator)) {
      throw const DepositException(
        'Hanya operator yang boleh memverifikasi setoran.',
      );
    }
    final weights = _validatedWeights(actualWeights);
    if (!_verifying.add(qrToken)) {
      throw const DepositException('Setoran sedang diproses.');
    }
    final generation = _generation;
    try {
      if (!EnvConfig.isDemoMode) {
        final row = await _requireClient().rpc(
          'verify_deposit_qr',
          params: {
            'p_qr_token': _liveToken(qrToken),
            'p_items': [
              for (final entry in weights.entries)
                {'category_id': entry.key.id, 'weight_kg': entry.value},
            ],
            'p_scale_photo_url': scalePhotoUrl,
          },
        );
        return _store(
          DepositTicket.fromJson(Map<String, dynamic>.from(row as Map)),
          generation,
        );
      }
      final ticket = await lookupTicketByQr(qrToken);
      if (!simulateAsOperator &&
          profile.managedDropPointId != ticket.dropPointId) {
        throw const DepositException('Tiket ini ditujukan ke drop-point lain.');
      }
      final point = await _findPoint(ticket.dropPointId);
      _ensureGeneration(generation);
      _validateAccepted(point, weights.keys);
      // Re-read after all asynchronous work to prevent local double verification.
      final current = state.firstWhere((item) => item.id == ticket.id);
      if (current.effectiveStatus(_now) == DepositStatus.expired) {
        _store(current.copyWith(status: DepositStatus.expired), generation);
        throw const DepositException('QR sudah kedaluwarsa. Buat tiket baru.');
      }
      if (current.status != DepositStatus.pending) {
        throw const DepositException('QR sudah digunakan atau dibatalkan.');
      }
      final verified = current.copyWith(
        status: DepositStatus.verified,
        verifiedAt: _now,
        verifiedByOperator: simulateAsOperator ? 'demo-operator' : profile.id,
        scalePhotoUrl: scalePhotoUrl,
        items: [
          for (final entry in weights.entries)
            _awardedItem(
              point,
              entry.key,
              entry.value,
              current.items
                      .where((item) => item.category == entry.key)
                      .firstOrNull
                      ?.estimatedWeightKg ??
                  entry.value,
            ),
        ],
      );
      return _store(verified, generation);
    } finally {
      _verifying.remove(qrToken);
    }
  }

  void resetDemo() {
    if (!EnvConfig.isDemoMode) {
      throw const DepositException('Reset hanya tersedia pada mode demo.');
    }
    _generation++;
    _verifying.clear();
    state = _demoHistory(ref.read(userProfileProvider));
    _stateRevision++;
  }

  SupabaseClient _requireClient() =>
      ref.read(supabaseClientProvider) ??
      (throw const DepositException(
        'Backend belum tersedia. Setoran belum tersimpan.',
      ));

  Future<DropPoint> _findPoint(String id) async {
    final points = await ref.read(dropPointsProvider.future);
    return points.firstWhere(
      (point) => point.id == id,
      orElse: () => throw const DepositException('Drop-point tidak ditemukan.'),
    );
  }

  void _ensureGeneration(int generation) {
    if (!ref.mounted || generation != _generation) {
      throw const DepositException('Sesi berubah. Buka kembali tiket setoran.');
    }
  }

  DepositTicket _store(DepositTicket ticket, int generation) {
    _ensureGeneration(generation);
    state = [ticket, ...state.where((item) => item.id != ticket.id)]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _stateRevision++;
    return ticket;
  }

  DepositTicket _newDemoTicket(
    UserProfile user,
    DropPoint point,
    List<DepositTicketItem> items, {
    String? clientRequestId,
    DateTime? at,
    String? id,
  }) {
    final created = at ?? _now;
    final ticketId = id ?? const Uuid().v4();
    final expiry = created.add(const Duration(hours: 24));
    final payload = {
      'id': ticketId,
      'user_id': user.id,
      'user_name': user.name,
      'drop_point_id': point.id,
      'drop_point_name': point.name,
      'created_at': created.toIso8601String(),
      'expires_at': expiry.toIso8601String(),
      'items': items.map((item) => item.toEstimatedJson()).toList(),
    };
    final qr =
        'ZSDEP|DEMO|1|${base64Url.encode(utf8.encode(jsonEncode(payload)))}';
    return DepositTicket(
      id: ticketId,
      qrToken: qr,
      userId: user.id,
      userName: user.name,
      dropPointId: point.id,
      dropPointName: point.name,
      status: DepositStatus.pending,
      items: items,
      createdAt: created,
      expiresAt: expiry,
      isDemo: true,
      clientRequestId: clientRequestId,
    );
  }

  List<DepositTicket> _demoHistory(UserProfile user) {
    final point = banyumasDropPoints[4];
    final history = <DepositTicket>[];
    for (var i = 0; i < 3; i++) {
      final weight = [2.0, 1.5, 1.0][i];
      final created = _now.subtract(Duration(days: 3 + i * 7));
      history.add(
        _newDemoTicket(
          user,
          point,
          [
            DepositTicketItem(
              category: WasteStreamCategory.plastikPet,
              estimatedWeightKg: weight,
            ),
          ],
          at: created,
          id: 'demo-history-${user.id}-$i',
        ).copyWith(
          status: DepositStatus.verified,
          verifiedAt: created.add(const Duration(minutes: 15)),
          verifiedByOperator: 'demo-operator',
          items: [
            _awardedItem(point, WasteStreamCategory.plastikPet, weight, weight),
          ],
        ),
      );
    }
    history.insert(
      0,
      _newDemoTicket(user, point, const [
        DepositTicketItem(
          category: WasteStreamCategory.plastikPet,
          estimatedWeightKg: 2.4,
        ),
      ]),
    );
    return history;
  }

  DepositTicket _decodeDemoQr(String qr) {
    if (!qr.startsWith('ZSDEP|DEMO|1|') || qr.length > 12000) {
      throw const DepositException('QR ini bukan tiket demo ZeroSampah.');
    }
    try {
      final json = Map<String, dynamic>.from(
        jsonDecode(
              utf8.decode(
                base64Url.decode(base64Url.normalize(qr.substring(13))),
              ),
            )
            as Map,
      );
      String text(String key) {
        final value = json[key];
        if (value is! String || value.trim().isEmpty || value.length > 200) {
          throw const FormatException('Metadata tiket tidak lengkap.');
        }
        return value;
      }

      final created = DateTime.parse(text('created_at'));
      final expiry = DateTime.parse(text('expires_at'));
      if (expiry.difference(created) != const Duration(hours: 24) ||
          created.isAfter(_now.add(const Duration(minutes: 5)))) {
        throw const FormatException('Masa berlaku tiket tidak valid.');
      }
      final items = _validatedEstimates(
        (json['items'] as List).map((raw) {
          final item = Map<String, dynamic>.from(raw as Map);
          return DepositTicketItem(
            category: WasteStreamCategory.fromId(item['category_id'] as String),
            estimatedWeightKg: (item['estimated_weight_kg'] as num).toDouble(),
          );
        }).toList(),
      );
      return DepositTicket(
        id: text('id'),
        qrToken: qr,
        userId: text('user_id'),
        userName: text('user_name'),
        dropPointId: text('drop_point_id'),
        dropPointName: text('drop_point_name'),
        status: DepositStatus.pending,
        items: items,
        createdAt: created,
        expiresAt: expiry,
        isDemo: true,
      );
    } on DepositException {
      rethrow;
    } catch (_) {
      throw const DepositException('QR tidak valid atau isinya rusak.');
    }
  }
}

String _liveToken(String qr) {
  if (qr.startsWith('ZSDEP|DEMO|')) {
    throw const DepositException(
      'QR demo tidak dapat dipakai untuk setoran live.',
    );
  }
  final token = qr.startsWith('ZSDEP|LIVE|1|') ? qr.substring(13) : qr;
  if (token.isEmpty || token.length > 200 || token.contains('|')) {
    throw const DepositException('Kode tiket tidak valid.');
  }
  return token;
}

List<DepositTicketItem> _validatedEstimates(List<DepositTicketItem> items) {
  final categories = items.map((item) => item.category).toSet();
  if (items.isEmpty || items.length > 10 || categories.length != items.length) {
    throw const DepositException('Pilih 1–10 kategori tanpa duplikat.');
  }
  return [
    for (final item in items)
      DepositTicketItem(
        category: item.category,
        estimatedWeightKg: _weight(item.estimatedWeightKg),
      ),
  ];
}

Map<WasteStreamCategory, double> _validatedWeights(
  Map<WasteStreamCategory, double> weights,
) {
  if (weights.isEmpty || weights.length > 10) {
    throw const DepositException('Isi 1–10 kategori timbangan.');
  }
  return {for (final entry in weights.entries) entry.key: _weight(entry.value)};
}

double _weight(double value) {
  final hundredths = depositWeightHundredths(value);
  if (hundredths == null) {
    throw const DepositException('Berat harus 0,01–1000 kg.');
  }
  return hundredths / 100;
}

void _validateAccepted(
  DropPoint point,
  Iterable<WasteStreamCategory> categories,
) {
  for (final category in categories) {
    if (!point.acceptedCategories.contains(category) ||
        !point.pricePerKg.containsKey(category)) {
      throw DepositException(
        '${category.label} tidak diterima di ${point.name}.',
      );
    }
  }
}

DepositTicketItem _awardedItem(
  DropPoint point,
  WasteStreamCategory category,
  double actual,
  double estimate,
) {
  final impact = point.estimate({category: actual}, allowLocalRates: true);
  if (impact == null) {
    throw const DepositException('Tarif kategori belum tersedia.');
  }
  return DepositTicketItem(
    category: category,
    estimatedWeightKg: estimate,
    actualWeightKg: impact.weightKg,
    rpEarned: impact.rupiah,
    pointsEarned: impact.points,
    co2eSavedKg: impact.co2eKg,
  );
}
