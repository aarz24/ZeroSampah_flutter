import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/user_role_provider.dart';
import '../../core/config/env_config.dart';
import '../../core/widgets/ui_kit.dart';
import 'create_event_screen.dart';
import 'event_detail_screen.dart';
import 'event_model.dart';
import 'event_service.dart';
import 'widgets/agenda_event.dart';
import 'widgets/agenda_toolbar.dart';

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen>
    with AutomaticKeepAliveClientMixin {
  bool _mine = false;

  @override
  bool get wantKeepAlive => true;

  void _showAll() {
    ref.read(eventFilterProvider.notifier).set(EventFilter.all);
    setState(() => _mine = false);
  }

  void _openEvent(String id) => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => EventDetailScreen(eventId: id)),
  );

  Future<void> _create() async {
    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const CreateEventScreen()),
    );
    if (!mounted || id == null) return;
    _showAll();
    _openEvent(id);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final all = ref.watch(eventsProvider);
    final filter = ref.watch(eventFilterProvider);
    final user = ref.watch(
      userProfileProvider.select((profile) => profile.id),
    );
    final joinedCount = all.where((event) => event.isJoined(user)).length;
    final events = ref
        .watch(filteredEventsProvider)
        .where((event) => !_mine || event.isJoined(user))
        .toList()
      ..sort(_scheduleOrder);
    final allDemo = all.isNotEmpty && all.every((event) => event.isDemo);
    final first = events.firstOrNull;
    final lead =
        !_mine &&
            filter == EventFilter.all &&
            first?.status != EventStatus.completed
        ? first
        : null;
    final groups = <(String, EventStatus), List<CleanUpEvent>>{};
    for (final event in events.skip(lead == null ? 0 : 1)) {
      final key = (formatBulanTahun(event.date.toLocal()), event.status);
      (groups[key] ??= []).add(event);
    }

    final body = SafeArea(
      child: Center(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            final wide =
                viewport.maxWidth / scale >= 840 &&
                groups.isNotEmpty &&
                lead != null;
            final maxWidth = wide ? 1120.0 : 760.0;
            return ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final inset = bounds.maxWidth / scale >= 650
                      ? AppSpacing.xxl
                      : AppSpacing.md;
                  Widget card(CleanUpEvent event, {bool featured = false}) =>
                      AgendaEvent(
                        key: ValueKey(event.id),
                        event: event,
                        joined: event.isJoined(user),
                        featured: featured,
                        poster: wide && featured,
                        showDemo: event.isDemo && !allDemo,
                        onOpen: () => _openEvent(event.id),
                      );
                  final schedule = SliverMainAxisGroup(
                    slivers: [
                      for (final (index, group) in groups.entries.indexed) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: index == 0 ? 0 : AppSpacing.md,
                            ),
                            child: _MonthHeading(
                              month: group.key.$1,
                              status: group.value.first.statusLabel,
                              count: group.value.length,
                            ),
                          ),
                        ),
                        SliverList.builder(
                          itemCount: group.value.length,
                          itemBuilder: (_, i) => card(group.value[i]),
                        ),
                      ],
                    ],
                  );
                  return RefreshIndicator(
                    onRefresh: () =>
                        ref.read(eventsProvider.notifier).refresh(),
                    child: CustomScrollView(
                      key: PageStorageKey(
                        _mine ? 'kegiatan-saya' : 'kegiatan-agenda',
                      ),
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            inset,
                            AppSpacing.lg,
                            inset,
                            AppSpacing.xxl,
                          ),
                          sliver: SliverMainAxisGroup(
                            slivers: [
                              SliverToBoxAdapter(
                                child: AgendaToolbar(
                                  mine: _mine,
                                  filter: filter,
                                  count: events.length,
                                  joinedCount: joinedCount,
                                  allDemo: allDemo,
                                  onSelectScope: (mine) =>
                                      setState(() => _mine = mine),
                                  onSelectFilter: ref
                                      .read(eventFilterProvider.notifier)
                                      .set,
                                  onCreate: EnvConfig.isDemoMode
                                      ? _create
                                      : null,
                                ),
                              ),
                              if (events.isEmpty)
                                SliverToBoxAdapter(
                                  child: AppEmptyView(
                                    _mine && filter == EventFilter.all
                                        ? 'Belum ada kegiatan yang kamu ikuti'
                                        : 'Belum ada kegiatan',
                                    _mine && filter == EventFilter.all
                                        ? 'Pilih kegiatan dari agenda warga untuk ikut berpartisipasi.'
                                        : filter != EventFilter.all
                                        ? 'Belum ada kegiatan dengan status ini di jadwal.'
                                        : 'Jadwal kegiatan komunitas baru akan tampil di sini.',
                                    icon: Icons.event_note_outlined,
                                    action: _mine || filter != EventFilter.all
                                        ? TextButton(
                                            onPressed: _showAll,
                                            child: const Text(
                                              'Lihat semua kegiatan',
                                            ),
                                          )
                                        : null,
                                  ),
                                )
                              else if (wide)
                                SliverCrossAxisGroup(
                                  slivers: [
                                    SliverConstrainedCrossAxis(
                                      maxExtent:
                                          (bounds.maxWidth - 2 * inset) * .42,
                                      sliver: SliverPadding(
                                        padding: const EdgeInsets.only(
                                          right: AppSpacing.xl,
                                        ),
                                        sliver: SliverToBoxAdapter(
                                          child: card(lead, featured: true),
                                        ),
                                      ),
                                    ),
                                    SliverCrossAxisExpanded(
                                      flex: 1,
                                      sliver: schedule,
                                    ),
                                  ],
                                )
                              else ...[
                                if (lead != null)
                                  SliverToBoxAdapter(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        bottom: groups.isEmpty
                                            ? 0
                                            : AppSpacing.xl,
                                      ),
                                      child: card(lead, featured: true),
                                    ),
                                  ),
                                if (groups.isNotEmpty) schedule,
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
    return widget.embedded
        ? body
        : Scaffold(
            appBar: AppBar(title: const Text('Kegiatan komunitas')),
            body: body,
          );
  }
}

int _scheduleOrder(CleanUpEvent a, CleanUpEvent b) {
  const order = [
    EventStatus.ongoing,
    EventStatus.upcoming,
    EventStatus.completed,
  ];
  final status = order.indexOf(a.status).compareTo(order.indexOf(b.status));
  if (status != 0) return status;
  final date = a.status == EventStatus.completed
      ? b.date.compareTo(a.date)
      : a.date.compareTo(b.date);
  return date == 0 ? a.title.compareTo(b.title) : date;
}

class _MonthHeading extends StatelessWidget {
  const _MonthHeading({
    required this.month,
    required this.status,
    required this.count,
  });
  final String month, status;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.semanticColors;
    return Semantics(
      header: true,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: colors.borderSubtle,
              width: colors.borderWidth,
            ),
          ),
        ),
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.xs,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              month,
              style: agendaHeading(
                context,
                22,
                color: colors.onSuccessContainer,
              ),
            ),
            Text(
              '$status · $count jadwal',
              style: Theme.of(
                context,
              ).textTheme.labelMedium!.copyWith(color: colors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
