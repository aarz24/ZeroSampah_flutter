import '../../core/constants/waste_taxonomy.dart';

enum DepositStatus { pending, verified, expired, cancelled }

/// The deposit RPC rounds decimal kilograms to the nearest 0.01 kg.
int? depositWeightHundredths(double kg) {
  if (!kg.isFinite || kg < 0.01 || kg > 1000) return null;
  // Read the decimal sent in JSON. Binary multiplication can turn 1.005 kg
  // into 100.49999999999999 hundredths before rounding.
  final parts = kg.toString().split('.');
  final fraction = parts.length > 1 ? parts[1] : '';
  final grams = int.parse(
    '${parts.first}${fraction.padRight(3, '0').substring(0, 3)}',
  );
  return (grams + 5) ~/ 10;
}

class DepositTicketItem {
  const DepositTicketItem({
    required this.category,
    required this.estimatedWeightKg,
    this.actualWeightKg,
    this.rpEarned = 0,
    this.pointsEarned = 0,
    this.co2eSavedKg = 0,
  });

  final WasteStreamCategory category;
  final double estimatedWeightKg;
  final double? actualWeightKg;
  final int rpEarned;
  final int pointsEarned;
  final double co2eSavedKg;

  Map<String, Object> toEstimatedJson() => {
    'category_id': category.id,
    'estimated_weight_kg': estimatedWeightKg,
  };
}

class DepositTicket {
  DepositTicket({
    required this.id,
    required this.qrToken,
    required this.userId,
    required this.userName,
    required this.dropPointId,
    required this.dropPointName,
    required this.status,
    required List<DepositTicketItem> items,
    required this.createdAt,
    required this.expiresAt,
    this.verifiedAt,
    this.verifiedByOperator,
    this.scalePhotoUrl,
    this.isDemo = false,
    this.clientRequestId,
  }) : items = List.unmodifiable(items);

  final String id, qrToken, userId, userName, dropPointId, dropPointName;
  final DepositStatus status;
  final List<DepositTicketItem> items;
  final DateTime createdAt, expiresAt;
  final DateTime? verifiedAt;
  final String? verifiedByOperator, scalePhotoUrl, clientRequestId;
  final bool isDemo;

  double get totalWeightKg => items.fold(
    0,
    (total, item) => total + (item.actualWeightKg ?? item.estimatedWeightKg),
  );
  double get totalEstimatedWeightKg =>
      items.fold(0, (total, item) => total + item.estimatedWeightKg);
  int get totalRp => items.fold(0, (total, item) => total + item.rpEarned);
  int get totalPoints =>
      items.fold(0, (total, item) => total + item.pointsEarned);
  double get totalCo2eKg =>
      items.fold(0, (total, item) => total + item.co2eSavedKg);

  DepositStatus effectiveStatus([DateTime? at]) =>
      status == DepositStatus.pending &&
          !(at ?? DateTime.now()).isBefore(expiresAt)
      ? DepositStatus.expired
      : status;

  DepositTicket copyWith({
    DepositStatus? status,
    List<DepositTicketItem>? items,
    DateTime? verifiedAt,
    String? verifiedByOperator,
    String? scalePhotoUrl,
  }) => DepositTicket(
    id: id,
    qrToken: qrToken,
    userId: userId,
    userName: userName,
    dropPointId: dropPointId,
    dropPointName: dropPointName,
    status: status ?? this.status,
    items: items ?? this.items,
    createdAt: createdAt,
    expiresAt: expiresAt,
    verifiedAt: verifiedAt ?? this.verifiedAt,
    verifiedByOperator: verifiedByOperator ?? this.verifiedByOperator,
    scalePhotoUrl: scalePhotoUrl ?? this.scalePhotoUrl,
    isDemo: isDemo,
    clientRequestId: clientRequestId,
  );

  /// Handles both the RPC JSON envelope and PostgREST joined rows.
  factory DepositTicket.fromJson(Map<String, dynamic> json) {
    final estimates = <WasteStreamCategory, double>{};
    for (final raw in json['estimated_items'] as List? ?? const []) {
      final row = Map<String, dynamic>.from(raw as Map);
      final category = WasteStreamCategory.fromId(row['category_id'] as String);
      estimates[category] = _number(row['estimated_weight_kg']);
    }
    final actualRows = json['items'] ?? json['deposit_items'] ?? const [];
    final items = <DepositTicketItem>[];
    for (final raw in actualRows as List) {
      final row = Map<String, dynamic>.from(raw as Map);
      final category = WasteStreamCategory.fromId(row['category_id'] as String);
      final weight = _number(row['weight_kg']);
      items.add(
        DepositTicketItem(
          category: category,
          estimatedWeightKg: estimates[category] ?? weight,
          actualWeightKg: weight,
          rpEarned: _number(row['rp_earned']).toInt(),
          pointsEarned: _number(row['points_earned']).toInt(),
          co2eSavedKg: _number(row['co2e_saved_kg']),
        ),
      );
    }
    if (items.isEmpty) {
      items.addAll(
        estimates.entries.map(
          (e) => DepositTicketItem(category: e.key, estimatedWeightKg: e.value),
        ),
      );
    }
    final profile = json['profiles'] as Map?;
    final point = json['drop_points'] as Map?;
    final status = DepositStatus.values.byName(json['status'] as String);
    final rawToken = json['qr_token'] as String;
    return DepositTicket(
      id: json['id'] as String,
      qrToken: rawToken.startsWith('ZSDEP|LIVE|1|')
          ? rawToken
          : 'ZSDEP|LIVE|1|$rawToken',
      userId: json['user_id'] as String,
      userName: (json['user_name'] ?? profile?['full_name'] ?? 'Warga')
          .toString(),
      dropPointId: json['drop_point_id'] as String,
      dropPointName: (json['drop_point_name'] ?? point?['name'] ?? 'Drop-point')
          .toString(),
      status: status,
      items: items,
      createdAt: DateTime.parse(json['created_at'] as String),
      expiresAt: DateTime.parse(json['expires_at'] as String),
      verifiedAt: DateTime.tryParse(json['verified_at'] as String? ?? ''),
      verifiedByOperator: json['verified_by'] as String?,
      scalePhotoUrl: json['scale_photo_url'] as String?,
      clientRequestId: json['client_request_id'] as String?,
    );
  }
}

double _number(Object? value) {
  final number = value is num ? value.toDouble() : double.tryParse('$value');
  if (number == null || !number.isFinite || number < 0) {
    throw const FormatException('Angka setoran tidak valid.');
  }
  return number;
}

class DepositException implements Exception {
  const DepositException(this.message);
  final String message;
  @override
  String toString() => message;
}
