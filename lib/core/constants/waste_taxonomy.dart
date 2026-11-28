import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

const kWarmPackagingSourceUrl =
    'https://www.epa.gov/system/files/documents/2023-12/'
    'warm_containers_packaging_and_non-durable_goods_materials_v16_dec.pdf';
const kWarmOrganicsSourceUrl =
    'https://www.epa.gov/system/files/documents/2023-12/'
    'warm_organic_materials_v16_dec.pdf';
const kIpccWasteSourceUrl =
    'https://www.ipcc-nggip.iges.or.jp/public/2006gl/vol5.html';

/// One US short ton in metric tonnes. WARM publishes MTCO2e/short ton.
const _metricTonnesPerShortTon = 0.90718474;

/// Show this explanation alongside impact estimates, including in demo mode.
const kEmissionMethodologyNote =
    'CO₂e adalah estimasi skenario, bukan pengukuran emisi atau kredit karbon. '
    'Faktor contoh memakai selisih landfill dan daur ulang/kompos dari US EPA '
    'WARM v16 (Desember 2023), dibagi 0,90718474 untuk menjadi kg CO₂e/kg. '
    'Skenario Amerika Serikat ini belum dikalibrasi untuk TPA, transportasi, '
    'dan pengolahan di Banyumas. Plastik keras memakai proksi HDPE; logam '
    'memakai proksi kaleng baja; kertas memakai campuran rumah tangga. '
    'Sisa makanan memakai skenario kompos, bukan faktor khusus maggot BSF. '
    'Organik kebun, jelantah, B3, dan residu belum diberi kredit CO₂e positif; '
    'angka 0 tidak berarti pengolahannya tanpa emisi atau tanpa manfaat. '
    'IPCC 2006 Volume 5 menjadi rujukan inventarisasi limbah, bukan sumber '
    'langsung faktor penghematan per kategori ini. Dampak aktual memerlukan '
    'berat terverifikasi dan jalur pengolahan yang diketahui. Harga dan poin '
    'bawaan adalah simulasi; transaksi live mengikuti tabel server.\n\n'
    'EPA WARM — material: $kWarmPackagingSourceUrl\n'
    'EPA WARM — organik: $kWarmOrganicsSourceUrl\n'
    'IPCC Volume 5: $kIpccWasteSourceUrl';

/// Shared category IDs for AI classification, deposits, prices, and impact.
/// Defaults support demonstrations; backend prices/factors govern live awards.
enum WasteStreamCategory {
  organikSisaMakanan(
    id: 'organik_sisa_makanan',
    label: 'Organik / Sisa Makanan',
    sdgTarget: 'SDG 12.3',
    defaultPricePerKg: 500,
    defaultPointsPerKg: 10,
    co2eSavedPerKg: 0.65 / _metricTonnesPerShortTon,
    handlingInstruction:
        'Pisahkan sisa nasi, sayur, dan makanan dari plastik. Simpan dalam '
        'wadah tertutup; tanyakan bahan yang diterima pengolah maggot/kompos.',
    color: AppColors.green700,
    tintColor: AppColors.green100,
    icon: Icons.restaurant_outlined,
    emissionSourceUrl: kWarmOrganicsSourceUrl,
    emissionBasis:
        'WARM v16, Tabel 1-10: food waste, landfill 0,50 '
        'dikurangi kompos −0,15 MTCO₂e/short ton; proksi kompos untuk demo.',
  ),
  organikKebun(
    id: 'organik_kebun',
    label: 'Organik Kebun',
    sdgTarget: 'SDG 12.5',
    defaultPricePerKg: 200,
    defaultPointsPerKg: 5,
    co2eSavedPerKg: 0,
    handlingInstruction:
        'Pisahkan daun dan ranting dari plastik, batu, serta tanah. '
        'Potong ranting kecil sesuai ketentuan pengompos.',
    color: Color(0xFF3F6212),
    tintColor: Color(0xFFECFCCB),
    icon: Icons.yard_outlined,
    emissionSourceUrl: kWarmOrganicsSourceUrl,
    emissionBasis:
        'Belum diberi kredit positif: skenario yard trimmings '
        'WARM v16 Tabel 2-4 tidak memberi penghematan positif untuk '
        'landfill rata-rata AS versus kompos. Perlu data pengolahan lokal.',
  ),
  plastikPet(
    id: 'plastik_pet',
    label: 'Botol Plastik PET',
    sdgTarget: 'SDG 12.5',
    defaultPricePerKg: 3000,
    defaultPointsPerKg: 20,
    co2eSavedPerKg: 1.06 / _metricTonnesPerShortTon,
    handlingInstruction:
        'Kosongkan botol, bersihkan seperlunya, lalu keringkan. '
        'Pisahkan tutup dan label sesuai ketentuan bank sampah.',
    color: Color(0xFF0284C7),
    tintColor: Color(0xFFE0F2FE),
    icon: Icons.local_drink_outlined,
    emissionSourceUrl: kWarmPackagingSourceUrl,
    emissionBasis:
        'WARM v16, Tabel 5-3: PET, landfill 0,02 '
        'dikurangi daur ulang −1,04 MTCO₂e/short ton.',
  ),
  plastikKeras(
    id: 'plastik_keras',
    label: 'Plastik Keras HDPE / PP',
    sdgTarget: 'SDG 12.5',
    defaultPricePerKg: 2000,
    defaultPointsPerKg: 15,
    co2eSavedPerKg: 0.78 / _metricTonnesPerShortTon,
    handlingInstruction:
        'Pisahkan plastik berkode 2 (HDPE) dan 5 (PP). '
        'Bersihkan serta keringkan; kemasan bekas bahan berbahaya masuk B3.',
    color: AppColors.teal700,
    tintColor: Color(0xFFCCFBF1),
    icon: Icons.recycling_outlined,
    emissionSourceUrl: kWarmPackagingSourceUrl,
    emissionBasis:
        'Proksi HDPE, WARM v16 Tabel 5-3: landfill 0,02 '
        'dikurangi daur ulang −0,76 MTCO₂e/short ton; bukan komposisi aktual.',
  ),
  kertasKarton(
    id: 'kertas_karton',
    label: 'Kertas dan Karton',
    sdgTarget: 'SDG 12.5',
    defaultPricePerKg: 1500,
    defaultPointsPerKg: 10,
    co2eSavedPerKg: 3.57 / _metricTonnesPerShortTon,
    handlingInstruction:
        'Jaga kertas dan kardus tetap kering. Lipat kardus, pisahkan '
        'dari kertas berminyak, tisu bekas, dan lapisan plastik.',
    color: Color(0xFFB45309),
    tintColor: AppColors.amber100,
    icon: Icons.description_outlined,
    emissionSourceUrl: kWarmPackagingSourceUrl,
    emissionBasis:
        'Proksi mixed paper residential, WARM v16 Tabel 3-7: '
        'landfill 0,02 dikurangi daur ulang −3,55 MTCO₂e/short ton.',
  ),
  logamKaleng(
    id: 'logam_kaleng',
    label: 'Logam dan Kaleng',
    sdgTarget: 'SDG 12.5',
    defaultPricePerKg: 5000,
    defaultPointsPerKg: 25,
    co2eSavedPerKg: 1.85 / _metricTonnesPerShortTon,
    handlingInstruction:
        'Kosongkan dan bersihkan kaleng. Pisahkan aluminium dan besi '
        'jika diminta; jangan melubangi kaleng aerosol bertekanan.',
    color: Color(0xFF475569),
    tintColor: Color(0xFFF1F5F9),
    icon: Icons.inventory_2_outlined,
    emissionSourceUrl: kWarmPackagingSourceUrl,
    emissionBasis:
        'Proksi steel cans, WARM v16 Tabel 2-7: landfill 0,02 '
        'dikurangi daur ulang −1,83 MTCO₂e/short ton; bukan faktor aluminium.',
  ),
  kacaBotol(
    id: 'kaca_botol',
    label: 'Botol Kaca',
    sdgTarget: 'SDG 12.5',
    defaultPricePerKg: 500,
    defaultPointsPerKg: 5,
    co2eSavedPerKg: 0.30 / _metricTonnesPerShortTon,
    handlingInstruction:
        'Kosongkan botol dan pisahkan tutupnya. Bungkus pecahan dengan '
        'aman serta beri tanda; tanyakan dahulu apakah pecahan diterima.',
    color: AppColors.emerald700,
    tintColor: Color(0xFFD1FAE5),
    icon: Icons.wine_bar_outlined,
    emissionSourceUrl: kWarmPackagingSourceUrl,
    emissionBasis:
        'WARM v16, Tabel 1-4: container glass, landfill 0,02 '
        'dikurangi daur ulang −0,28 MTCO₂e/short ton.',
  ),
  minyakJelantah(
    id: 'minyak_jelantah',
    label: 'Minyak Jelantah',
    sdgTarget: 'SDG 12.5',
    defaultPricePerKg: 4000,
    defaultPointsPerKg: 20,
    co2eSavedPerKg: 0,
    handlingInstruction:
        'Dinginkan, saring sisa makanan, lalu simpan dalam botol tertutup '
        'dan berlabel. Jangan campur air, oli, atau buang ke saluran.',
    color: Color(0xFFA16207),
    tintColor: Color(0xFFFEF9C3),
    icon: Icons.oil_barrel_outlined,
    emissionSourceUrl: null,
    emissionBasis:
        'Belum diberi kredit CO₂e: perlu faktor jalur pengolahan '
        'jelantah yang terverifikasi; tidak diasumsikan menjadi biodiesel.',
  ),
  b3Elektronik(
    id: 'b3_elektronik',
    label: 'B3 dan Elektronik',
    sdgTarget: 'SDG 12.5',
    defaultPricePerKg: 0,
    defaultPointsPerKg: 0,
    co2eSavedPerKg: 0,
    handlingInstruction:
        'Simpan baterai, lampu, dan elektronik terpisah dalam wadah aman. '
        'Jangan dibongkar atau dibakar; serahkan ke pengumpul khusus B3.',
    color: Color(0xFFB91C1C),
    tintColor: Color(0xFFFEE2E2),
    icon: Icons.battery_alert_outlined,
    emissionSourceUrl: null,
    emissionBasis:
        'Belum diberi kredit CO₂e: kategori mencampur material '
        'dan jalur pengolahan yang berbeda sehingga perlu penilaian khusus.',
  ),
  residuSachet(
    id: 'residu_sachet',
    label: 'Residu / Sachet',
    sdgTarget: 'SDG 12.5',
    defaultPricePerKg: 0,
    defaultPointsPerKg: 0,
    co2eSavedPerKg: 0,
    handlingInstruction:
        'Pisahkan sachet multilapis dan styrofoam. Kurangi pemakaian '
        'melalui isi ulang; jangan dibakar. Ikuti jalur residu setempat.',
    color: Color(0xFF52525B),
    tintColor: Color(0xFFF4F4F5),
    icon: Icons.delete_outline,
    emissionSourceUrl: null,
    emissionBasis:
        'Tidak ada kredit CO₂e otomatis untuk residu. '
        'Setoran tidak membuktikan daur ulang atau pengolahan RDF.',
  );

  const WasteStreamCategory({
    required this.id,
    required this.label,
    required this.sdgTarget,
    required this.defaultPricePerKg,
    required this.defaultPointsPerKg,
    required this.co2eSavedPerKg,
    required this.handlingInstruction,
    required this.color,
    required this.tintColor,
    required this.icon,
    required this.emissionSourceUrl,
    required this.emissionBasis,
  });

  final String id;
  final String label;
  final String sdgTarget;
  final int defaultPricePerKg;
  final int defaultPointsPerKg;
  final double co2eSavedPerKg;
  final String handlingInstruction;
  final Color color;
  final Color tintColor;
  final IconData icon;
  final String? emissionSourceUrl;
  final String emissionBasis;

  bool get isOrganic => this == organikSisaMakanan || this == organikKebun;

  bool get isSellable => defaultPricePerKg > 0;

  WasteImpact calculateImpact(double weightKg) =>
      _calculateImpact(this, weightKg);

  static WasteStreamCategory? tryFromId(String id) {
    final normalized = id.trim().toLowerCase();
    for (final category in values) {
      if (category.id == normalized) return category;
    }
    return null;
  }

  /// Unknown input must be corrected, not silently assigned a valuable stream.
  static WasteStreamCategory fromId(String id) =>
      tryFromId(id) ??
      (throw FormatException('Kategori sampah tidak dikenal', id));
}

/// A local estimate only; writing this object never grants points or money.
@immutable
class WasteImpact {
  const WasteImpact({
    required this.weightKg,
    required this.rupiah,
    required this.points,
    required this.co2eKg,
  });

  final double weightKg;
  final int rupiah;
  final int points;
  final double co2eKg;
}

/// Calculates demo estimates. Money and points round once per category item.
/// Live services must calculate awards from the operator's verified weight and
/// server price list rather than trusting this client-side estimate.
WasteImpact calculateImpact(WasteStreamCategory category, double weightKg) =>
    _calculateImpact(category, weightKg);

WasteImpact _calculateImpact(WasteStreamCategory category, double weightKg) {
  if (!weightKg.isFinite || weightKg < 0) {
    throw ArgumentError.value(
      weightKg,
      'weightKg',
      'Berat harus valid dan >= 0',
    );
  }
  final rupiah = category.defaultPricePerKg * weightKg;
  final points = category.defaultPointsPerKg * weightKg;
  final co2e = category.co2eSavedPerKg * weightKg;
  // Cross-platform exact integers (including JavaScript) require this bound.
  const maxExactInteger = 9007199254740991;
  if (!rupiah.isFinite ||
      !points.isFinite ||
      !co2e.isFinite ||
      rupiah > maxExactInteger ||
      points > maxExactInteger) {
    throw ArgumentError.value(weightKg, 'weightKg', 'Berat terlalu besar');
  }
  return WasteImpact(
    weightKg: weightKg,
    rupiah: rupiah.round(),
    points: points.round(),
    co2eKg: co2e,
  );
}
