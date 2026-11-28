import '../constants/waste_taxonomy.dart';
import '../../features/maps/drop_point_models.dart';
import '../../features/events/event_model.dart';

const kBanyumasSeedNote =
    'Data simulasi. Lokasi, jam buka, kategori, dan harga '
    'perlu dikonfirmasi dengan pengelola sebelum kunjungan.';

String demoCommunityId(int number) =>
    '10000000-0000-4000-8000-${number.toString().padLeft(12, '0')}';
String demoDropPointId(int number) =>
    '20000000-0000-4000-8000-${number.toString().padLeft(12, '0')}';

const _locations = [
  (
    'TPST Kedungrandu Banyumas',
    'tpst',
    'Kedungrandu, Patikraja',
    -7.4695,
    109.2264,
  ),
  (
    'PDU / TPST Sumampir',
    'pdu',
    'Sumampir, Purwokerto Utara',
    -7.4022,
    109.2435,
  ),
  (
    'Bank Sampah Induk Banyumas / Karangpucung',
    'bank_sampah',
    'Karangpucung, Purwokerto Selatan',
    -7.4458,
    109.2472,
  ),
  ('KSM Berkoh Lestari', 'ksm', 'Berkoh, dekat RS Margono', -7.4391, 109.2668),
  (
    'Drop-Point Eco Kampus Tel-U Purwokerto',
    'bank_sampah',
    'D.I. Panjaitan, Purwokerto',
    -7.4353,
    109.2491,
  ),
  (
    'KSM Pabuwaran Bersih',
    'ksm',
    'Pabuwaran, Purwokerto Utara',
    -7.3965,
    109.2512,
  ),
  ('TPST Tanjung', 'tpst', 'Tanjung, Purwokerto Selatan', -7.4340, 109.2225),
  (
    'Bank Sampah Sokanegara',
    'bank_sampah',
    'Sokanegara, Purwokerto Timur',
    -7.4215,
    109.2410,
  ),
  (
    'KSM Arcawinangun Mandiri',
    'ksm',
    'Arcawinangun, Purwokerto Timur',
    -7.4178,
    109.2630,
  ),
  (
    'Bank Sampah Bancarkembar',
    'bank_sampah',
    'Bancarkembar, Purwokerto Utara',
    -7.4085,
    109.2520,
  ),
];

final List<DropPoint> banyumasDropPoints = List.unmodifiable([
  for (var i = 0; i < _locations.length; i++) _dropPoint(i),
]);

DropPoint _dropPoint(int i) {
  final location = _locations[i];
  final categories = WasteStreamCategory.values
      .where(
        (c) =>
            c != WasteStreamCategory.b3Elektronik &&
            (location.$2 != 'bank_sampah' ||
                (!c.isOrganic && c != WasteStreamCategory.residuSachet)),
      )
      .toList();
  return DropPoint(
    id: demoDropPointId(i + 1),
    name: location.$1,
    type: location.$2,
    address: location.$3,
    latitude: location.$4,
    longitude: location.$5,
    openingHours: '08:00 - 16:00 (simulasi)',
    acceptedCategories: categories,
    pricePerKg: {for (final c in categories) c: c.defaultPricePerKg},
    pointsPerKg: {for (final c in categories) c: c.defaultPointsPerKg},
    isDemo: true,
    sourceNote: kBanyumasSeedNote,
  );
}

class CommunitySeed {
  const CommunitySeed({
    required this.id,
    required this.name,
    required this.memberCount,
    required this.totalKg,
    this.organikKg = 0,
    this.activeDepositors = 1,
  });
  final String id, name;
  final int memberCount, activeDepositors;
  final double totalKg, organikKg;
  double get co2eSavedKg =>
      totalKg * WasteStreamCategory.plastikPet.co2eSavedPerKg;
  double get kgPer100 => totalKg * 100 / memberCount;
}

const _communities = [
  ('Sivitas Telkom University Purwokerto', 1000),
  ('RT 05 RW 02 Karangpucung', 100),
  ('RT 03 RW 04 Sumampir', 100),
  ('RT 01 RW 06 Berkoh', 150),
  ('Komunitas Mahasiswa Unsoed Grendeng', 600),
  ('Desa Kedungrandu, Patikraja', 200),
  ('Kelurahan Sokanegara', 300),
  ('RT 04 RW 01 Bancarkembar', 120),
];
final List<CommunitySeed> banyumasCommunities = List.unmodifiable([
  for (var i = 0; i < _communities.length; i++)
    CommunitySeed(
      id: demoCommunityId(i + 1),
      name: _communities[i].$1,
      memberCount: _communities[i].$2,
      totalKg: 45.0 + i * 5 + (i == 2 ? 1 : 0),
    ),
]);

List<CleanUpEvent> get banyumasEvents {
  final today = DateTime.now();
  DateTime scheduledAt(int index, int hour) =>
      DateTime(today.year, today.month, today.day + 3 + index * 2, hour);
  return [
    for (var i = 0; i < 5; i++)
      CleanUpEvent(
        isDemo: true,
        id: '40000000-0000-4000-8000-${(i + 1).toString().padLeft(12, '0')}',
        title: const [
          'Gerebek Pilah Sampah Kos D.I. Panjaitan',
          'Bersih Bantaran Sungai Kranji',
          'Workshop Maggot BSF Kedungrandu',
          'Pilah Bersama Warga Sumampir',
          'Edukasi Isi Ulang Bancarkembar',
        ][i],
        description:
            'Kegiatan simulasi edukasi dan aksi komunitas Purwokerto. '
            'Jadwal belum merupakan undangan kegiatan nyata.',
        date: scheduledAt(i, 8),
        endsAt: scheduledAt(i, 11),
        time: '08:00 - 11:00',
        location: const [
          'D.I. Panjaitan, Purwokerto',
          'Sungai Kranji, Purwokerto',
          'Kedungrandu, Patikraja',
          'Sumampir, Purwokerto Utara',
          'Bancarkembar, Purwokerto Utara',
        ][i],
        organizerName: 'Komunitas ZeroSampah (Simulasi)',
        maxParticipants: 50,
      ),
  ];
}
