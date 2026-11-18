import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/constants/waste_taxonomy.dart';
import 'package:zerosampah_flutter/core/data/banyumas_seed_data.dart';
import 'package:zerosampah_flutter/features/maps/drop_point_models.dart';

void main() {
  test(
    'live estimates distinguish server zero rates, missing rates and local fixtures',
    () {
      const pet = WasteStreamCategory.plastikPet;
      const residu = WasteStreamCategory.residuSachet;
      final point = DropPoint.fromJson({
        'id': 'test',
        'name': 'Tujuan uji',
        'type': 'tpst',
        'address': '',
        'latitude': -7.4,
        'longitude': 109.2,
        'opening_hours': '',
        'is_demo': true,
        'accepted_categories': [pet.id, residu.id],
        'price_list': [
          {'category_id': pet.id, 'rp_per_kg': 0, 'points_per_kg': 10},
        ],
      });
      final zero = point.estimate({pet: 0.25}, allowLocalRates: false)!;
      expect(zero.rupiah, 0);
      expect(zero.points, 3);
      expect(
        point.withPrice(pet, 7000).estimate({
          pet: 0.25,
        }, allowLocalRates: false)!.rupiah,
        1750,
      );
      expect(point.estimate({residu: 1}, allowLocalRates: false), isNull);
      expect(
        banyumasDropPoints.first.estimate({pet: 1}, allowLocalRates: false),
        isNull,
      );
    },
  );
  test(
    'Purwokerto fixtures have unique IDs, valid coordinates, and consistent prices',
    () {
      expect(banyumasDropPoints.length, 10);
      expect(banyumasDropPoints.map((d) => d.id).toSet().length, 10);
      expect(banyumasCommunities.length, 8);
      expect(banyumasEvents.length, 5);
      for (final d in banyumasDropPoints) {
        expect(d.latitude, inInclusiveRange(-7.47, -7.39));
        expect(d.longitude, inInclusiveRange(109.22, 109.27));
        expect(d.isDemo, isTrue);
        for (final c in d.acceptedCategories) {
          expect(d.pricePerKg[c], c.defaultPricePerKg);
          expect(d.pointsPerKg[c], c.defaultPointsPerKg);
        }
      }
    },
  );
}
