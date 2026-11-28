import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/constants/waste_taxonomy.dart';
import '../../core/offline/offline_queue_service.dart';
import '../../core/widgets/ui_kit.dart';
import '../maps/drop_point_service.dart';
import '../home/user_stats_service.dart';
import '../tour/widgets/help_action_button.dart';
import 'deposit_models.dart';
import 'deposit_service.dart';
import 'widgets/deposit_verified_celebration_dialog.dart';
import 'widgets/deposit_draft_form.dart';
import 'widgets/deposit_passbook.dart';
import 'widgets/deposit_ticket_pass.dart';

export 'widgets/deposit_ticket_pass.dart' show depositStatusLabel;

DepositStatus _ticketStatus(WidgetRef ref, DepositTicket ticket) =>
    ticket.status == DepositStatus.pending &&
        ref.watch(depositDeadlinePassedProvider(ticket.expiresAt))
    ? DepositStatus.expired
    : ticket.status;

class DepositHubScreen extends ConsumerStatefulWidget {
  const DepositHubScreen({
    super.key,
    this.initialItems = const [],
    this.initialDropPointId,
  });
  final List<DepositTicketItem> initialItems;
  final String? initialDropPointId;
  @override
  ConsumerState<DepositHubScreen> createState() => _DepositHubScreenState();
}

class _DepositHubScreenState extends ConsumerState<DepositHubScreen> {
  final _weights = <WasteStreamCategory, TextEditingController>{};
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _celebrated = <String>{};
  String? _target;
  bool _busy = false;
  bool _history = false;
  bool _refreshing = false;
  String _requestId = const Uuid().v4();
  @override
  void initState() {
    super.initState();
    _target = widget.initialDropPointId;
    for (final item in widget.initialItems) {
      final hundredths = depositWeightHundredths(item.estimatedWeightKg);
      final weight = hundredths == null
          ? item.estimatedWeightKg.toString()
          : (hundredths / 100).toStringAsFixed(2);
      _weights[item.category] = TextEditingController(
        text: weight.replaceAll('.', ','),
      );
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final c in _weights.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed() {
    _requestId = const Uuid().v4();
    setState(() {});
  }

  Future<void> _create(String pointId) async {
    if (_busy ||
        _weights.isEmpty ||
        !(_form.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final ticket = await ref
          .read(depositsProvider.notifier)
          .createTicket(
            dropPointId: pointId,
            items: [
              for (final e in _weights.entries)
                DepositTicketItem(
                  category: e.key,
                  estimatedWeightKg: parseWeightKg(e.value.text)!,
                ),
            ],
            clientRequestId: _requestId,
          );
      if (mounted) {
        final submitted = _weights.values.toList();
        setState(() {
          _weights.clear();
          _target = pointId;
          _requestId = const Uuid().v4();
          _history = true;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          for (final controller in submitted) {
            controller.dispose();
          }
        });
        _scrollToStart();
        await _openTicket(ticket);
      }
    } on OfflineQueuedException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Draf setoran tersimpan di perangkat. Sinkronkan dari Beranda untuk menerbitkan QR.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tiket belum tersimpan. Periksa kategori, berat, dan koneksi lalu coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openTicket(DepositTicket ticket) async {
    final createAnother = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => DepositTicketScreen(ticket: ticket)),
    );
    if (createAnother == true && mounted) _selectHistory(false);
  }

  void _scrollToStart() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _selectHistory(bool history) {
    FocusScope.of(context).unfocus();
    setState(() => _history = history);
    _scrollToStart();
  }

  void _selectCategory(WasteStreamCategory category, bool selected) {
    if (_busy || selected == _weights.containsKey(category)) return;
    if (selected) {
      _weights[category] = TextEditingController();
    } else {
      final removed = _weights.remove(category)!;
      WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
    }
    _changed();
  }

  Future<void> _refreshHistory() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final deposits = ref.read(depositsProvider.notifier);
      await deposits.refresh();
      if (!mounted) return;
      if (deposits.lastError case final String message) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(depositsProvider, (previous, next) {
      if (previous == null) return;
      for (final ticket in next) {
        final old = previous.where((t) => t.id == ticket.id).firstOrNull;
        if (old?.status == DepositStatus.pending &&
            ticket.status == DepositStatus.verified &&
            ticket.userId == ref.read(userProfileProvider).id &&
            _celebrated.add(ticket.id)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              showDialog<void>(
                context: context,
                builder: (_) => DepositVerifiedCelebrationDialog(
                  ticket: ticket,
                  communityName:
                      ref.read(userProfileProvider).communityName ??
                      'Komunitasmu',
                ),
              );
            }
          });
        }
      }
    });
    final userId = ref.watch(userProfileProvider.select((p) => p.id));
    final tickets = ref
        .watch(depositsProvider)
        .where((t) => t.userId == userId)
        .toList();
    final active = <DepositTicket>[];
    final past = <DepositTicket>[];
    final statuses = <String, DepositStatus>{};
    for (final ticket in tickets) {
      final status = _ticketStatus(ref, ticket);
      statuses[ticket.id] = status;
      (status == DepositStatus.pending ? active : past).add(ticket);
    }
    final verified = past.where((t) => t.status == DepositStatus.verified);
    final impact = ref.watch(personalImpactProvider).asData?.value;
    final points = ref.watch(nearestDropPointsProvider);
    final prefilled =
        widget.initialDropPointId != null || widget.initialItems.isNotEmpty;
    final sections = <Widget>[
      _DepositViews(
        history: _history,
        onChanged: _selectHistory,
        enabled: !_busy,
      ),
      if (_history) ...[
        if (active.isNotEmpty) const SectionHeader('Menunggu penimbangan'),
        for (final ticket in active)
          DepositTicketHistoryRow(
            key: ValueKey(ticket.id),
            ticket: ticket,
            status: statuses[ticket.id],
            onTap: () => _openTicket(ticket),
          ),
        if (past.isNotEmpty) const SectionHeader('Riwayat setoran'),
        for (final ticket in past)
          DepositTicketHistoryRow(
            key: ValueKey(ticket.id),
            ticket: ticket,
            status: statuses[ticket.id],
            onTap: () => _openTicket(ticket),
          ),
        if (tickets.isEmpty)
          AppEmptyView(
            'Belum ada setoran',
            'Tiket QR dan hasil penimbangan akan tersimpan di sini.',
            icon: Icons.receipt_long_outlined,
            action: OutlinedButton(
              onPressed: () => _selectHistory(false),
              child: const Text('Buat setoran'),
            ),
          ),
      ] else
        points.when(
          loading: () => const SkeletonCardList(),
          error: (_, _) => AppErrorView(
            'Daftar tujuan belum tersedia.',
            onRetry: () => ref.invalidate(nearestDropPointsProvider),
          ),
          data: (list) {
            if (list.isEmpty) {
              return const AppEmptyView(
                'Belum ada drop-point aktif',
                'Tujuan setoran akan tampil di sini.',
                icon: Icons.location_on_outlined,
              );
            }
            final point =
                list.where((d) => d.id == _target).firstOrNull ?? list.first;
            return DepositDraftForm(
              formKey: _form,
              points: list,
              point: point,
              weights: _weights,
              busy: _busy,
              onPointChanged: (id) {
                _target = id;
                _changed();
              },
              onCategoryChanged: _selectCategory,
              onWeightChanged: _changed,
              onCreate: () => _create(point.id),
            );
          },
        ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Setor QR'),
        actions: [
          const HelpActionButton(),
          IconButton(
            tooltip: 'Perbarui riwayat',
            onPressed: _refreshing ? null : _refreshHistory,
            icon: _refreshing
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, size) {
          final wide =
              size.maxWidth >= 920 &&
              MediaQuery.textScalerOf(context).scale(16) <= 24;
          final current = active.firstOrNull;
          final book = DepositPassbook(
            tall: wide,
            showCover: !_history || wide,
            simulated: EnvConfig.isDemoMode,
            rupiah:
                impact?.rupiahBalance ??
                verified.fold<int>(0, (sum, t) => sum + t.totalRp),
            verifiedCount: impact?.depositsCount ?? verified.length,
            verifiedKg:
                impact?.totalDivertedKg ??
                verified.fold<double>(0, (sum, t) => sum + t.totalWeightKg),
            activeTicket: current,
            onOpenTicket: current == null || _busy
                ? null
                : () => _openTicket(current),
          );
          if (!wide) {
            return PageLayout(
              controller: _scroll,
              onRefresh: _refreshHistory,
              children: [if (!prefilled || _history) book, ...sections],
            );
          }
          return SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 4,
                        child: SingleChildScrollView(
                          primary: false,
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          child: book,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      Expanded(
                        flex: 7,
                        child: PageLayout(
                          controller: _scroll,
                          onRefresh: _refreshHistory,
                          padding: const EdgeInsets.only(
                            top: AppSpacing.sm,
                            bottom: AppSpacing.xl,
                          ),
                          children: sections,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DepositViews extends StatelessWidget {
  const _DepositViews({
    required this.history,
    required this.onChanged,
    required this.enabled,
  });
  final bool history, enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Row(
      children: [
        for (final (value, label) in [
          (false, 'Setoran baru'),
          (true, 'Riwayat'),
        ])
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: history == value
                        ? colors.onSuccessContainer
                        : colors.borderSubtle,
                    width: history == value ? 3 : 1,
                  ),
                ),
              ),
              child: Semantics(
                selected: history == value,
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: history == value
                        ? colors.onSuccessContainer
                        : colors.textMuted,
                  ),
                  onPressed: enabled ? () => onChanged(value) : null,
                  child: Text(label, textAlign: TextAlign.center),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class DepositTicketScreen extends ConsumerStatefulWidget {
  const DepositTicketScreen({super.key, required this.ticket});
  final DepositTicket ticket;
  @override
  ConsumerState<DepositTicketScreen> createState() =>
      _DepositTicketScreenState();
}

class _DepositTicketScreenState extends ConsumerState<DepositTicketScreen> {
  bool _busy = false;
  Future<void> _simulate(DepositTicket ticket) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(depositsProvider.notifier)
          .verifyTicketByQr(
            qrToken: ticket.qrToken,
            actualWeights: {
              for (final i in ticket.items) i.category: i.estimatedWeightKg,
            },
            simulateAsOperator: true,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is DepositException ? e.message : 'Verifikasi belum berhasil.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t =
        ref
            .watch(depositsProvider)
            .where((e) => e.id == widget.ticket.id)
            .firstOrNull ??
        widget.ticket;
    final status = _ticketStatus(ref, t);
    return Scaffold(
      appBar: AppBar(title: const Text('Tiket setoran')),
      body: PageLayout(
        maxWidth: 760,
        children: [
          DepositTicketPass(
            ticket: t,
            status: status,
            onCreateAnother: () => Navigator.of(context).pop(true),
          ),
          if (t.isDemo &&
              status == DepositStatus.pending &&
              EnvConfig.isDemoMode)
            DepositDemoVerification(
              busy: _busy,
              onSimulate: () => _simulate(t),
            ),
        ],
      ),
    );
  }
}
