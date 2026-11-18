class PersonalImpactStats {
  const PersonalImpactStats({
    this.pointsBalance = 0,
    this.rupiahBalance = 0,
    this.totalDivertedKg = 0,
    this.organicDivertedKg = 0,
    this.recyclableDivertedKg = 0,
    this.totalCo2eSavedKg = 0,
    this.depositsCount = 0,
    this.verifiedCleanupsCount = 0,
    this.reportsCount = 0,
    this.weeklyStreak = 0,
    this.isFallback = false,
    this.weeklyOrganicKg = const [0, 0, 0, 0, 0, 0, 0],
    this.weeklyRecyclableKg = const [0, 0, 0, 0, 0, 0, 0],
  });
  final int pointsBalance,
      rupiahBalance,
      depositsCount,
      verifiedCleanupsCount,
      reportsCount,
      weeklyStreak;
  final double totalDivertedKg,
      organicDivertedKg,
      recyclableDivertedKg,
      totalCo2eSavedKg;
  final bool isFallback;
  final List<double> weeklyOrganicKg, weeklyRecyclableKg;
  String get rankTitle => pointsBalance >= 200
      ? 'Juara ZeroWaste'
      : pointsBalance >= 150
      ? 'Pahlawan Sirkular'
      : pointsBalance >= 50
      ? 'Pemilah Aktif'
      : 'Pemula Hijau';
}

class CommunityImpactStats {
  const CommunityImpactStats({
    required this.id,
    required this.communityName,
    required this.totalCommunityKg,
    required this.totalCommunityCo2eKg,
    required this.organicKg,
    required this.memberCount,
    required this.activeHouseholds,
    this.currentRank = 0,
    this.weeklyKgTrend = const [0, 0, 0, 0, 0, 0, 0],
    this.isDemo = false,
  });
  final String id, communityName;
  final double totalCommunityKg, totalCommunityCo2eKg, organicKg;
  final int memberCount, activeHouseholds, currentRank;
  final List<double> weeklyKgTrend;
  final bool isDemo;
  double get kgPer100 =>
      memberCount > 0 ? totalCommunityKg * 100 / memberCount : 0;
}

class CityImpactStats {
  const CityImpactStats({
    required this.totalKg,
    required this.co2eKg,
    required this.organicKg,
    required this.activeHouseholds,
    required this.isDemo,
  });
  final double totalKg, co2eKg, organicKg;
  final int activeHouseholds;
  final bool isDemo;
}
