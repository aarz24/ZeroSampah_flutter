import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/widgets/ui_kit.dart';
import '../deposit_models.dart';
import '../deposit_service.dart';
import 'deposit_material_picker.dart';
import 'deposit_ticket_history_row.dart';
import 'ticket_countdown_badge.dart';

export 'deposit_ticket_history_row.dart'
    show DepositTicketHistoryRow, depositStatusLabel;

class DepositTicketPass extends StatelessWidget {
  const DepositTicketPass({
    super.key,
    required this.ticket,
    required this.status,
    required this.onCreateAnother,
  });

  final DepositTicket ticket;
  final DepositStatus status;
  final VoidCallback onCreateAnother;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    final verified = status == DepositStatus.verified;
    final pending = status == DepositStatus.pending;
    final ink = colors.surfaceCard;
    final largePrintOnPhone =
        MediaQuery.sizeOf(context).width < 600 &&
        MediaQuery.textScalerOf(context).scale(16) >= 24;
    final showCodeFirst = pending && largePrintOnPhone;
    final destination = Semantics(
      container: true,
      header: true,
      headingLevel: 3,
      child: Text(
        ticket.dropPointName,
        style: (largePrintOnPhone ? text.titleLarge! : text.headlineMedium!)
            .copyWith(
              fontFamily: 'DM Serif Text',
              fontWeight: FontWeight.w400,
              color: showCodeFirst ? colors.textPrimary : ink,
            ),
      ),
    );
    return Material(
      color: colors.surfaceWarm,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.circular(AppRadius.sm),
        side: BorderSide(color: colors.borderSubtle, width: colors.borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: pending || verified
                ? colors.onSuccessContainer
                : colors.textMuted,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              depositStatusIcon(status),
                              color: ink,
                              size: 20,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                depositStatusLabel(status),
                                style: text.labelLarge!.copyWith(color: ink),
                              ),
                            ),
                          ],
                        ),
                        if (ticket.isDemo)
                          Text(
                            'Simulasi',
                            style: text.bodySmall!.copyWith(color: ink),
                          ),
                      ],
                    ),
                  ),
                  if (!showCodeFirst) ...[
                    const SizedBox(height: AppSpacing.sm),
                    destination,
                  ],
                ],
              ),
            ),
          ),
          if (pending)
            _PendingQr(
              ticket: ticket,
              destination: showCodeFirst ? destination : null,
            )
          else
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: verified
                    ? [
                        Semantics(
                          container: true,
                          header: true,
                          headingLevel: 4,
                          child: Text('Nilai setoran', style: text.labelLarge),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          formatRupiah(ticket.totalRp),
                          style: tabularNumbers(text.headlineLarge!).copyWith(
                            fontFamily: 'DM Serif Text',
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '+${formatPoints(ticket.totalPoints)}',
                          style: text.titleMedium!.copyWith(
                            color: colors.onSuccessContainer,
                          ),
                        ),
                      ]
                    : [
                        Text(
                          status == DepositStatus.expired
                              ? 'Masa berlaku QR berakhir pada ${formatTanggalWaktu(ticket.expiresAt.toLocal())}.'
                              : 'Tiket dibatalkan. Buat tiket baru saat siap menyetor.',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        FilledButton.icon(
                          onPressed: onCreateAnother,
                          icon: const Icon(Icons.add),
                          label: const Text('Buat tiket baru'),
                        ),
                      ],
              ),
            ),
          const TicketDivider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  container: true,
                  header: true,
                  headingLevel: 4,
                  child: Text(
                    verified ? 'Hasil timbang' : 'Perkiraan setoran',
                    style: text.titleMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                for (final item in ticket.items) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: AppRadius.circular(AppRadius.xs),
                          child: DepositMaterialImage(item.category, size: 42),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _EntryLine(
                            item.category.label,
                            formatKg(
                              item.actualWeightKg ?? item.estimatedWeightKg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: colors.borderSubtle),
                ],
                const SizedBox(height: AppSpacing.sm),
                _EntryLine(
                  'Total berat',
                  formatKg(ticket.totalWeightKg),
                  emphasized: true,
                ),
                if (verified) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _EntryLine(
                    'Estimasi emisi dihindari',
                    formatCo2e(ticket.totalCo2eKg),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text(
                  verified && ticket.verifiedAt != null
                      ? 'Ditimbang ${formatTanggalWaktu(ticket.verifiedAt!.toLocal())}'
                      : 'Dibuat ${formatTanggalWaktu(ticket.createdAt.toLocal())}',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryLine extends StatelessWidget {
  const _EntryLine(this.label, this.value, {this.emphasized = false});

  final String label, value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xxs,
        children: [
          Text(label, style: emphasized ? text.titleSmall : text.bodyMedium),
          Text(
            value,
            style: tabularNumbers(
              emphasized ? text.titleMedium! : text.titleSmall!,
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingQr extends ConsumerWidget {
  const _PendingQr({required this.ticket, this.destination});

  final DepositTicket ticket;
  final Widget? destination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    final qr = _ScannableCode(token: ticket.qrToken);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (destination != null) ...[
          destination!,
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(
          'Tunjukkan QR ke petugas saat menimbang.',
          style: text.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Berlaku hingga ${formatTanggalWaktu(ticket.expiresAt.toLocal())}',
          style: text.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.xxs),
        TicketCountdownBadge(
          expires: ticket.expiresAt,
          now: ref.watch(depositClockProvider),
        ),
        const SizedBox(height: AppSpacing.sm),
        Divider(height: 1, color: colors.borderSubtle),
        Semantics(
          container: true,
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: AppSpacing.xs),
            shape: const Border(),
            collapsedShape: const Border(),
            leading: const Icon(Icons.keyboard_outlined),
            title: const Text('Kode manual'),
            children: [
              CodeCopyBox(ticket.qrToken, label: 'Salin kode QR', maxLines: 3),
            ],
          ),
        ),
      ],
    );
    const textInset = EdgeInsets.symmetric(horizontal: AppSpacing.lg);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 600 &&
              MediaQuery.textScalerOf(context).scale(16) <= 24) {
            return Padding(
              padding: textInset,
              child: Row(
                children: [
                  Expanded(child: qr),
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(child: details),
                ],
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: qr,
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(padding: textInset, child: details),
            ],
          );
        },
      ),
    );
  }
}

class _ScannableCode extends StatelessWidget {
  const _ScannableCode({required this.token});

  final String token;

  @override
  Widget build(BuildContext context) {
    final qr = QrValidator.validate(data: token).qrCode;
    if (qr == null) {
      return const InfoBanner(
        'Gambar QR belum tersedia. Gunakan kode manual.',
        tone: StatusTone.warning,
      );
    }
    return LayoutBuilder(
      builder: (context, bounds) {
        // Keep a four-module quiet zone and use whole device pixels for each
        // module where possible. Offline demo payloads are denser than live IDs.
        final modules = qr.moduleCount + 8;
        final pixelRatio = MediaQuery.devicePixelRatioOf(context);
        final width = math.min(bounds.maxWidth, 360.0);
        final pitch = width * pixelRatio / modules;
        final moduleSize =
            (pitch >= 1 ? pitch.floorToDouble() : pitch) / pixelRatio;
        return Center(
          child: Semantics(
            image: true,
            container: true,
            excludeSemantics: true,
            label: 'QR tiket setoran',
            child: RepaintBoundary(
              child: QrImageView.withQr(
                qr: qr,
                size: moduleSize * modules,
                padding: EdgeInsets.all(moduleSize * 4),
                backgroundColor: Colors.white,
              ),
            ),
          ),
        );
      },
    );
  }
}

class DepositDemoVerification extends StatelessWidget {
  const DepositDemoVerification({
    super.key,
    required this.busy,
    required this.onSimulate,
  });

  final bool busy;
  final VoidCallback onSimulate;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Simulasi penimbangan', style: text.titleMedium),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Coba verifikasi sebagai petugas di perangkat ini.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          BusyFilledButton(
            'Simulasikan scan operator',
            busy: busy,
            icon: Icons.qr_code_scanner,
            onPressed: onSimulate,
          ),
        ],
      ),
    );
  }
}
