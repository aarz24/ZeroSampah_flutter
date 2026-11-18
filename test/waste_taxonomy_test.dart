import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/constants/waste_taxonomy.dart';

void main() {
  test(
    'all ten categories have unique persistent IDs and complete metadata',
    () {
      expect(WasteStreamCategory.values, hasLength(10));
      expect(
        WasteStreamCategory.values.map((value) => value.id).toSet(),
        hasLength(10),
      );
      for (final category in WasteStreamCategory.values) {
        expect(
          category.id,
          matches(RegExp(r'^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$')),
        );
        expect(WasteStreamCategory.fromId(category.id), category);
        expect(category.label, isNotEmpty);
        expect(category.sdgTarget, startsWith('SDG 12.'));
        expect(category.handlingInstruction, isNotEmpty);
        expect(category.emissionBasis, isNotEmpty);
        expect(category.defaultPricePerKg, greaterThanOrEqualTo(0));
        expect(category.defaultPointsPerKg, greaterThanOrEqualTo(0));
        expect(category.co2eSavedPerKg.isFinite, isTrue);
        expect(category.co2eSavedPerKg, greaterThanOrEqualTo(0));
      }
    },
  );

  test('unknown IDs are not silently treated as recyclable material', () {
    expect(WasteStreamCategory.tryFromId('unknown'), isNull);
    expect(() => WasteStreamCategory.fromId('unknown'), throwsFormatException);
    expect(
      WasteStreamCategory.fromId(' PLASTIK_PET '),
      WasteStreamCategory.plastikPet,
    );
  });

  test(
    '2.4 kg PET demo estimate uses table price and WARM unit conversion',
    () {
      final result = calculateImpact(WasteStreamCategory.plastikPet, 2.4);
      expect(result.weightKg, 2.4);
      expect(result.rupiah, 7200);
      expect(result.points, 48);
      expect(
        result.co2eKg,
        closeTo(2.4 * (0.02 - -1.04) * 1000 / 907.18474, 1e-10),
      );
    },
  );

  test('fractional rewards round once per item and zero weight stays zero', () {
    final fraction = calculateImpact(WasteStreamCategory.plastikPet, 0.025);
    expect(fraction.rupiah, 75);
    expect(fraction.points, 1);
    for (final category in WasteStreamCategory.values) {
      final zero = calculateImpact(category, 0);
      expect(zero.rupiah, 0);
      expect(zero.points, 0);
      expect(zero.co2eKg, 0);
    }
  });

  test(
    'unsupported streams do not acquire an invented positive CO2 credit',
    () {
      for (final category in [
        WasteStreamCategory.organikKebun,
        WasteStreamCategory.minyakJelantah,
        WasteStreamCategory.b3Elektronik,
        WasteStreamCategory.residuSachet,
      ]) {
        expect(calculateImpact(category, 10).co2eKg, 0);
      }
      for (final category in [
        WasteStreamCategory.b3Elektronik,
        WasteStreamCategory.residuSachet,
      ]) {
        expect(category.isSellable, isFalse);
        expect(calculateImpact(category, 10).rupiah, 0);
        expect(calculateImpact(category, 10).points, 0);
      }
    },
  );

  test('non-finite, negative, and unrepresentable weights are rejected', () {
    for (final weight in [
      -0.1,
      double.nan,
      double.infinity,
      double.negativeInfinity,
      double.maxFinite,
    ]) {
      expect(
        () => calculateImpact(WasteStreamCategory.plastikPet, weight),
        throwsArgumentError,
      );
    }
  });

  test(
    'methodology differentiates US model estimates from local measurements',
    () {
      expect(kEmissionMethodologyNote, contains('belum dikalibrasi'));
      expect(
        kEmissionMethodologyNote,
        contains('bukan faktor khusus maggot BSF'),
      );
      expect(kEmissionMethodologyNote, contains(kWarmPackagingSourceUrl));
      expect(kEmissionMethodologyNote, contains(kWarmOrganicsSourceUrl));
      expect(kEmissionMethodologyNote, contains(kIpccWasteSourceUrl));
    },
  );
}
