import 'package:flutter/material.dart';
import '../../../core/widgets/page_layout.dart';
import '../deposit_models.dart';

class DepositVerifiedCelebrationDialog extends StatelessWidget {
  const DepositVerifiedCelebrationDialog({
    super.key,
    required this.ticket,
    required this.communityName,
  });
  final DepositTicket ticket;
  final String communityName;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Setoran berhasil!'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Icon(Icons.celebration, color: Colors.green, size: 64),
          ),
          Text(
            '+${ticket.totalPoints} poin masuk ke ledger',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Text('+${formatRupiah(ticket.totalRp)} saldo tabungan sampah'),
          Text(
            '${ticket.totalWeightKg.toStringAsFixed(2)} kg sampah terkumpul',
          ),
          Text(
            'Estimasi ${ticket.totalCo2eKg.toStringAsFixed(2)} kg CO2e dihindari',
          ),
          Text(
            '$communityName bertambah ${ticket.totalWeightKg.toStringAsFixed(2)} kg.',
          ),
          if (ticket.isDemo)
            const Text('Transaksi simulasi demo; tidak dapat dicairkan.'),
        ],
      ),
    ),
    actions: [
      FilledButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Lanjutkan aksi baik'),
      ),
    ],
  );
}
