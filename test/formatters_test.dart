import 'package:flutter_test/flutter_test.dart';
import 'package:zerosampah_flutter/core/utils/formatters.dart';

void main() {
  test('formats display values with Indonesian separators and units', () {
    expect(formatRupiah(3704.6), 'Rp3.705');
    expect(formatPoints(-12000), '-12.000 poin');
    expect(formatKg(1.5), '1,50 kg');
    expect(formatKg(0.65, idDecimal: false), '0.65 kg');
    expect(formatCo2e(2.4), '2,40 kg CO₂e');
    final date = DateTime(2026, 11, 19, 8, 30);
    expect(formatTanggal(date, shortMonth: false), '19 November 2026');
    expect(formatTanggalWaktu(date), '19 Nov 2026 • 08.30');
    expect(formatDistance(0.099), '< 100 m');
    expect(formatDistance(0.45), '450 m');
    expect(formatDistance(1.2), '1,2 km');
    expect(
      formatCoordinatesFriendly(-7.4238, 109.2351),
      'Sekitar -7,424°, 109,235°',
    );
  });

  test('quotes and validators accept exactly the same weight range', () {
    for (final raw in ['0,01', ' 1.50 ', '1000']) {
      expect(parseWeightKg(raw), isNotNull);
      expect(validateWeightKg(raw), isNull);
    }
    expect(parseWeightKg('0,65'), 0.65);
    for (final raw in [
      '',
      '0',
      '0,009',
      '1000.01',
      'NaN',
      'Infinity',
      '1,2,3',
    ]) {
      expect(parseWeightKg(raw), isNull);
      expect(validateWeightKg(raw), isNotNull);
    }
    expect(validateWeightKg(null), isNotNull);
  });
}
