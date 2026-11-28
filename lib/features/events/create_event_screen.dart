import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env_config.dart';
import '../../core/widgets/ui_kit.dart';
import 'event_model.dart';
import 'event_service.dart';

class CreateEventScreen extends ConsumerStatefulWidget {
  const CreateEventScreen({super.key});

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scheduleKey = GlobalKey();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _maxParticipantsController = TextEditingController(text: '30');

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 7));
  TimeOfDay _startTime = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 11, minute: 0);
  bool _submitting = false;
  bool _submitted = false;

  bool get _invalidTime => _endTime.compareTo(_startTime) <= 0;

  String? get _durationSummary {
    final minutes =
        (_endTime.hour * 60 + _endTime.minute) -
        (_startTime.hour * 60 + _startTime.minute);
    if (minutes <= 0) return null;
    final hours = minutes ~/ 60;
    final rem = minutes % 60;
    if (hours > 0 && rem > 0) return '$hours jam $rem mnt';
    if (hours > 0) return '$hours jam';
    return '$rem menit';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _maxParticipantsController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (date != null && mounted) setState(() => _selectedDate = date);
  }

  Future<void> _pickTime({required bool start}) async {
    final time = await showTimePicker(
      context: context,
      initialTime: start ? _startTime : _endTime,
      helpText: start ? 'Pilih jam mulai' : 'Pilih jam selesai',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;
    setState(() {
      if (start) {
        _startTime = time;
      } else {
        _endTime = time;
      }
    });
  }

  String _clock(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}.${value.minute.toString().padLeft(2, '0')}';

  void _reveal(BuildContext target) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!target.mounted) return;
      Scrollable.ensureVisible(
        target,
        alignment: .15,
        duration: AppMotion.effectiveDuration(target, AppMotion.normal),
        curve: AppMotion.curve,
      );
    });
  }

  Future<void> _submitEvent() async {
    if (_submitting) return;
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      setState(() => _submitted = true);
      _reveal(invalid.first.context);
      return;
    }
    if (_invalidTime) {
      _reveal(_scheduleKey.currentContext!);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    final newEvent = CleanUpEvent(
      isDemo: true,
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      date: DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _startTime.hour,
        _startTime.minute,
      ),
      endsAt: DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _endTime.hour,
        _endTime.minute,
      ),
      time: '${_clock(_startTime)} – ${_clock(_endTime)}',
      location: _locationController.text.trim(),
      organizerName: 'Kamu',
      maxParticipants: int.parse(_maxParticipantsController.text.trim()),
    );
    try {
      await ref.read(eventsProvider.notifier).addEvent(newEvent);
    } catch (_) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kegiatan belum tersimpan. Coba lagi.')),
        );
      }
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Kegiatan berhasil dibuat.')));
    Navigator.of(context).pop(newEvent.id);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    final text = Theme.of(context).textTheme;
    const paper = Color(0xFFFFF8E8);
    const gold = Color(0xFFF3D18D);
    final headingStyle = text.headlineSmall!.copyWith(
      fontFamily: 'DM Serif Text',
      fontWeight: FontWeight.w400,
      fontSize: 24,
      height: 1.12,
    );

    final details = AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Rincian kegiatan', style: headingStyle),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Kegiatan ini akan tampil di agenda simulasi.',
            style: text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nama kegiatan',
              hintText: 'Aksi Bersih Sungai Pelus',
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Isi nama kegiatan.' : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _descriptionController,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Deskripsi',
              hintText: 'Apa yang akan dilakukan bersama?',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              alignLabelWithHint: true,
              hintMaxLines: 3,
            ),
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Isi deskripsi kegiatan.'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _locationController,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Lokasi',
              hintText: 'Taman Andhang Pangrenan, Purwokerto',
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Isi lokasi kegiatan.' : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _maxParticipantsController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Kapasitas peserta',
              helperText: 'Minimal 2 peserta',
              helperMaxLines: 2,
            ),
            validator: (v) => (int.tryParse(v?.trim() ?? '') ?? 0) < 2
                ? 'Masukkan jumlah peserta, minimal 2.'
                : null,
          ),
        ],
      ),
    );

    final duration = _durationSummary;
    final forest = colors.isHighContrast ? Colors.black : const Color(0xFF163D32);
    final onForest = colors.isHighContrast ? Colors.white : paper;
    final accentOnForest = colors.isHighContrast ? Colors.white : gold;

    final schedule = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          key: _scheduleKey,
          color: colors.surfaceWarm,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.circular(AppRadius.md),
            side: BorderSide(
              color: _invalidTime ? colors.danger : colors.borderSubtle,
              width: _invalidTime ? 1.5 : colors.borderWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: forest,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.xs,
                    runSpacing: 2,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Jadwal',
                          style: headingStyle.copyWith(color: onForest),
                        ),
                      ),
                      Text(
                        duration == null ? 'WIB' : '$duration · WIB',
                        style: tabularNumbers(
                          text.labelMedium!,
                        ).copyWith(color: accentOnForest),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ScheduleField(
                      label: 'Tanggal',
                      value: formatTanggal(_selectedDate, shortMonth: false),
                      icon: Icons.calendar_today_outlined,
                      onPressed: _pickDate,
                    ),
                    const Divider(height: 1),
                    _ScheduleField(
                      label: 'Mulai',
                      value: _clock(_startTime),
                      icon: Icons.schedule_outlined,
                      onPressed: () => _pickTime(start: true),
                    ),
                    const Divider(height: 1),
                    _ScheduleField(
                      label: 'Selesai',
                      value: _clock(_endTime),
                      icon: Icons.schedule_outlined,
                      onPressed: () => _pickTime(start: false),
                    ),
                    if (_invalidTime) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Semantics(
                        liveRegion: true,
                        child: const InfoBanner(
                          'Jam selesai harus setelah jam mulai.',
                          tone: StatusTone.danger,
                          icon: Icons.error_outline,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        BusyFilledButton(
          'Buat kegiatan',
          busy: _submitting,
          busyLabel: 'Menyimpan…',
          onPressed: _submitEvent,
          icon: Icons.add_outlined,
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Buat kegiatan')),
      body: !EnvConfig.isDemoMode
          ? const PageLayout(
              children: [
                AppEmptyView(
                  'Kegiatan dijadwalkan oleh pengelola',
                  'Lihat kegiatan yang tersedia di agenda komunitas.',
                  icon: Icons.calendar_today_outlined,
                ),
              ],
            )
          : SafeArea(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.xxl,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: _submitted
                          ? AutovalidateMode.onUserInteraction
                          : AutovalidateMode.disabled,
                      child: LayoutBuilder(
                        builder: (context, bounds) {
                          final scale =
                              MediaQuery.textScalerOf(context).scale(16) / 16;
                          if (bounds.maxWidth / scale >= 760) {
                            return FocusTraversalGroup(
                              policy: WidgetOrderTraversalPolicy(),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: AppSpacing.xl,
                                children: [
                                  Expanded(flex: 3, child: details),
                                  Expanded(flex: 2, child: schedule),
                                ],
                              ),
                            );
                          }
                          return ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 620),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: AppSpacing.lg,
                              children: [details, schedule],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _ScheduleField extends StatelessWidget {
  const _ScheduleField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onPressed,
  });

  final String label, value;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.semanticColors;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: AppRadius.circular(AppRadius.xs),
        onTap: onPressed,
        child: Semantics(
          button: true,
          label: '$label, $value',
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xxs,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  IconStamp(
                    icon,
                    size: 34,
                    color: colors.onSuccessContainer,
                    background: colors.surfaceTinted,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: text.labelMedium!.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                        Text(value, style: tabularNumbers(text.titleMedium!)),
                      ],
                    ),
                  ),
                  Icon(Icons.expand_more, color: colors.textMuted, size: 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
