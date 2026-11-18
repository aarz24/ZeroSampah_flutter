import 'package:latlong2/latlong.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../deposit/deposit_models.dart';

class DropPoint {
  const DropPoint({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.openingHours,
    required this.acceptedCategories,
    required this.pricePerKg,
    required this.pointsPerKg,
    this.phone,
    this.isDemo = false,
    this.ratesFromServer = false,
    this.sourceNote,
  });
  final String id, name, type, address, openingHours;
  final double latitude, longitude;
  final List<WasteStreamCategory> acceptedCategories;
  final Map<WasteStreamCategory, int> pricePerKg, pointsPerKg;
  final String? phone, sourceNote;
  final bool isDemo;
  final bool ratesFromServer;

  /// Round once per category, as on the deposit form and the server.
  WasteImpact? estimate(
    Map<WasteStreamCategory, double> weights, {
    required bool allowLocalRates,
  }) {
    if (!ratesFromServer && !allowLocalRates) return null;
    var totalHundredths = 0, rupiah = 0, points = 0, co2eGrams = 0;
    for (final entry in weights.entries) {
      final category = entry.key;
      final weight = entry.value;
      final hundredths = weight == 0 ? 0 : depositWeightHundredths(weight);
      final price = pricePerKg[category];
      final reward = pointsPerKg[category];
      if (hundredths == null ||
          !acceptedCategories.contains(category) ||
          price == null ||
          reward == null) {
        return null;
      }
      totalHundredths += hundredths;
      rupiah += (hundredths * price + 50) ~/ 100;
      points += (hundredths * reward + 50) ~/ 100;
      co2eGrams += (hundredths * 10 * category.co2eSavedPerKg).round();
    }
    return WasteImpact(
      weightKg: totalHundredths / 100,
      rupiah: rupiah,
      points: points,
      co2eKg: co2eGrams / 1000,
    );
  }

  String get typeLabel => switch (type) {
    'bank_sampah' => 'Bank Sampah',
    'ksm' => 'KSM',
    'tpst' => 'TPST',
    'pdu' => 'PDU',
    _ => type,
  };
  double distanceKmFrom(double lat, double lng) => const Distance().as(
    LengthUnit.Kilometer,
    LatLng(lat, lng),
    LatLng(latitude, longitude),
  );

  DropPoint withPrice(WasteStreamCategory category, int rupiah) => DropPoint(
    id: id,
    name: name,
    type: type,
    address: address,
    latitude: latitude,
    longitude: longitude,
    openingHours: openingHours,
    acceptedCategories: acceptedCategories,
    pricePerKg: {...pricePerKg, category: rupiah},
    pointsPerKg: pointsPerKg,
    phone: phone,
    isDemo: isDemo,
    ratesFromServer: ratesFromServer,
    sourceNote: sourceNote,
  );

  factory DropPoint.fromJson(Map<String, dynamic> json) {
    final prices = <WasteStreamCategory, int>{};
    final points = <WasteStreamCategory, int>{};
    for (final row in (json['price_list'] as List? ?? const [])) {
      final category = WasteStreamCategory.tryFromId(
        row['category_id'] as String? ?? '',
      );
      if (category != null) {
        prices[category] = (row['rp_per_kg'] as num).toInt();
        points[category] = (row['points_per_kg'] as num).toInt();
      }
    }
    return DropPoint(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      address: json['address'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      openingHours: json['opening_hours'] as String,
      acceptedCategories: (json['accepted_categories'] as List)
          .map((v) => WasteStreamCategory.tryFromId(v.toString()))
          .nonNulls
          .toList(),
      pricePerKg: prices,
      pointsPerKg: points,
      phone: json['phone'] as String?,
      isDemo: json['is_demo'] == true,
      ratesFromServer: true,
      sourceNote: json['source_note'] as String?,
    );
  }
}
