import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';

/// Category of reward.
enum RewardCategory {
  voucher('Voucher Digital', Icons.card_giftcard),
  eco('Produk Eco', Icons.eco),
  donation('Donasi', Icons.volunteer_activism),
  badge('Badge Premium', Icons.workspace_premium);

  final String label;
  final IconData icon;
  const RewardCategory(this.label, this.icon);
}

/// A redeemable reward item.
class Reward {
  final String id;
  final String title;
  final String description;
  final int pointsCost;
  final RewardCategory category;
  final String emoji;
  final String? partner;

  const Reward({
    required this.id,
    required this.title,
    required this.description,
    required this.pointsCost,
    required this.category,
    required this.emoji,
    this.partner,
  });

  factory Reward.fromJson(Map<String, dynamic> json) {
    return Reward(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      pointsCost: (json['pointsCost'] as num?)?.toInt() ?? 0,
      category: RewardCategory.values.firstWhere(
        (c) => c.name == json['category']?.toString(),
        orElse: () => RewardCategory.eco,
      ),
      emoji: json['emoji']?.toString() ?? '🎁',
      partner: json['partner']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'pointsCost': pointsCost,
        'category': category.name,
        'emoji': emoji,
        'partner': partner,
      };
}

/// A record of a reward redemption.
class RedemptionRecord {
  final String id;
  final Reward reward;
  final DateTime redeemedAt;
  final String status; // 'pending', 'processed', 'completed'

  const RedemptionRecord({
    required this.id,
    required this.reward,
    required this.redeemedAt,
    this.status = 'pending',
  });

  factory RedemptionRecord.fromJson(Map<String, dynamic> json) {
    return RedemptionRecord(
      id: json['id']?.toString() ?? '',
      reward: Reward.fromJson(json['reward'] as Map<String, dynamic>),
      redeemedAt: DateTime.tryParse(json['redeemedAt']?.toString() ?? '') ??
          DateTime.now(),
      status: json['status']?.toString() ?? 'pending',
    );
  }
}

/// Static catalog of available rewards.
final List<Reward> _rewardCatalog = [
  // ── Voucher Digital ──
  Reward(
    id: 'v_gopay_10',
    title: 'Voucher GoPay 10K',
    description: 'Saldo GoPay Rp10.000 untuk transaksi apapun di Gojek.',
    pointsCost: 100,
    category: RewardCategory.voucher,
    emoji: '💰',
    partner: 'GoPay',
  ),
  Reward(
    id: 'v_ovo_15',
    title: 'Voucher OVO 15K',
    description: 'Saldo OVO Rp15.000 untuk pembayaran di merchant OVO.',
    pointsCost: 150,
    category: RewardCategory.voucher,
    emoji: '💳',
    partner: 'OVO',
  ),
  Reward(
    id: 'v_shopee_20',
    title: 'Voucher ShopeePay 20K',
    description: 'Saldo ShopeePay Rp20.000 untuk belanja di Shopee.',
    pointsCost: 200,
    category: RewardCategory.voucher,
    emoji: '🛒',
    partner: 'ShopeePay',
  ),
  Reward(
    id: 'v_grab_25',
    title: 'Voucher GrabFood 25K',
    description: 'Diskon Rp25.000 untuk pesanan GrabFood.',
    pointsCost: 250,
    category: RewardCategory.voucher,
    emoji: '🍔',
    partner: 'Grab',
  ),

  // ── Produk Eco ──
  Reward(
    id: 'p_tas_lipat',
    title: 'Tas Belanja Lipat',
    description: 'Tas belanja ramah lingkungan yang bisa dilipat kecil.',
    pointsCost: 50,
    category: RewardCategory.eco,
    emoji: '🛍️',
  ),
  Reward(
    id: 'p_sedotan',
    title: 'Sedotan Bambu',
    description: 'Set 6 sedotan bambu reusable + sikat pembersih.',
    pointsCost: 80,
    category: RewardCategory.eco,
    emoji: '🥤',
  ),
  Reward(
    id: 'p_botol',
    title: 'Botol Minum Stainless',
    description: 'Botol minum stainless steel 500ml tahan lama.',
    pointsCost: 120,
    category: RewardCategory.eco,
    emoji: '🍶',
  ),
  Reward(
    id: 'p_totebag',
    title: 'Tote Bag Kanvas',
    description: 'Tote bag kanvas dengan logo ZeroSampah.',
    pointsCost: 60,
    category: RewardCategory.eco,
    emoji: '👜',
  ),
  Reward(
    id: 'p_lunchbox',
    title: 'Lunch Box Bambu',
    description: 'Wadah makan dari bambu ramah lingkungan.',
    pointsCost: 100,
    category: RewardCategory.eco,
    emoji: '🍱',
  ),

  // ── Donasi ──
  Reward(
    id: 'd_tanam_pohon',
    title: 'Tanam 1 Pohon',
    description: 'Donasi untuk menanam 1 pohon di kawasan konservasi.',
    pointsCost: 30,
    category: RewardCategory.donation,
    emoji: '🌳',
    partner: 'Tree Planting ID',
  ),
  Reward(
    id: 'd_bersih_pantai',
    title: 'Donasi Bersih Pantai',
    description: 'Bantu dana kegiatan bersih pantai komunitas.',
    pointsCost: 50,
    category: RewardCategory.donation,
    emoji: '🏖️',
    partner: 'Beach Clean ID',
  ),
  Reward(
    id: 'd_adopsi_pohon',
    title: 'Adopsi Pohon',
    description: 'Adopsi pohon dan dapatkan update pertumbuhannya.',
    pointsCost: 100,
    category: RewardCategory.donation,
    emoji: '🌱',
    partner: 'Green Earth',
  ),
  Reward(
    id: 'd_bank_sampah',
    title: 'Donasi Bank Sampah',
    description: 'Dukung operasional bank sampah lokal.',
    pointsCost: 70,
    category: RewardCategory.donation,
    emoji: '♻️',
    partner: 'Bank Sampah ID',
  ),

  // ── Badge Premium ──
  Reward(
    id: 'b_eco_warrior',
    title: 'Badge "Eco Warrior"',
    description: 'Badge eksklusif untuk profil kamu. Menandakan komitmen lingkungan.',
    pointsCost: 200,
    category: RewardCategory.badge,
    emoji: '🏆',
  ),
  Reward(
    id: 'b_zero_waste',
    title: 'Badge "Zero Waste Hero"',
    description: 'Badge premium untuk pecinta lingkungan sejati.',
    pointsCost: 300,
    category: RewardCategory.badge,
    emoji: '⭐',
  ),
];

/// Provider for the full reward catalog.
final rewardsCatalogProvider = Provider<List<Reward>>((ref) {
  return _rewardCatalog;
});

/// Provider for rewards filtered by category.
final rewardsByCategoryProvider =
    Provider.family<List<Reward>, RewardCategory>((ref, category) {
  final catalog = ref.watch(rewardsCatalogProvider);
  return catalog.where((r) => r.category == category).toList();
});

/// Redemption history state — tracks redeemed rewards locally.
class RedemptionNotifier extends Notifier<List<RedemptionRecord>> {
  @override
  List<RedemptionRecord> build() => [];

  void addRedemption(Reward reward) {
    final record = RedemptionRecord(
      id: 'r_${DateTime.now().millisecondsSinceEpoch}',
      reward: reward,
      redeemedAt: DateTime.now(),
    );
    state = [record, ...state];
  }

  void removeRedemption(String id) {
    state = state.where((r) => r.id != id).toList();
  }

  void clear() => state = [];
}

final redemptionHistoryProvider =
    NotifierProvider<RedemptionNotifier, List<RedemptionRecord>>(
        RedemptionNotifier.new);

/// Gets a color for a reward category.
Color categoryColor(RewardCategory category) {
  switch (category) {
    case RewardCategory.voucher:
      return const Color(0xFF3B82F6);
    case RewardCategory.eco:
      return AppColors.green600;
    case RewardCategory.donation:
      return const Color(0xFFA855F7);
    case RewardCategory.badge:
      return const Color(0xFFF59E0B);
  }
}

/// Gets a gradient for a reward category.
LinearGradient categoryGradient(RewardCategory category) {
  switch (category) {
    case RewardCategory.voucher:
      return const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF06B6D4)]);
    case RewardCategory.eco:
      return const LinearGradient(colors: [AppColors.green600, AppColors.emerald500]);
    case RewardCategory.donation:
      return const LinearGradient(colors: [Color(0xFFA855F7), Color(0xFF9333EA)]);
    case RewardCategory.badge:
      return const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFD97706)]);
  }
}
