import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/teaching_event.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/widgets/community_formatting.dart';
import 'package:medito/views/community/widgets/deadline_builder.dart';
import 'package:medito/views/community/widgets/event_tile.dart';
import 'package:medito/views/community/widgets/sangha_filter_chips.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:medito/widgets/widgets.dart';
import 'package:table_calendar/table_calendar.dart';

/// Calendario de enseñanzas: mes, eventos del día elegido y próximos, con
/// filtro por sangha («Todas» por defecto). «Próximos eventos» siempre parte
/// de ahora, sin importar el mes que se esté viendo.
class TeachingsCalendarView extends ConsumerStatefulWidget {
  const TeachingsCalendarView({super.key});

  @override
  ConsumerState<TeachingsCalendarView> createState() =>
      _TeachingsCalendarViewState();
}

class _TeachingsCalendarViewState extends ConsumerState<TeachingsCalendarView> {
  late DateTime _focusedDay;
  late DateTime _selectedDay;

  DateTime get _now => ref.read(communityClockProvider)();

  @override
  void initState() {
    super.initState();
    final now = _now;
    _focusedDay = DateTime(now.year, now.month, now.day);
    _selectedDay = _focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final filter = ref.watch(calendarSanghaFilterProvider);
    final window = eventsWindowFor(_focusedDay, filter);
    final eventsAsync = ref.watch(eventsProvider(window));
    final events = eventsAsync.value ?? const <TeachingEvent>[];
    final upcomingAsync = ref.watch(upcomingEventsProvider(filter));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.communityCalendarTitle)),
      body: AdaptivePageBody(
        maxWidth: 900,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(sanghasProvider);
            ref.invalidate(eventsProvider(window));
            ref.invalidate(upcomingEventsProvider(filter));
            await ref
                .read(eventsProvider(window).future)
                .catchError((_) => const <TeachingEvent>[]);
          },
          child: ListView(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom + padding24,
            ),
            children: [
              SanghaFilterChips(
                selected: filter,
                onSelected: (value) => ref
                    .read(calendarSanghaFilterProvider.notifier)
                    .select(value),
              ),
              _calendar(context, events),
              ..._section(
                eventsAsync,
                retry: () => ref.invalidate(eventsProvider(window)),
                data: (_) => _dayList(context, events),
              ),
              _heading(context, l10n.communityUpcoming),
              ..._section(
                upcomingAsync,
                retry: () => ref.invalidate(upcomingEventsProvider(filter)),
                data: (upcoming) => [
                  // Se vuelve a pedir al terminar el próximo evento visible y
                  // al regresar a la app; mientras tanto, lo terminado se
                  // oculta.
                  DeadlineBuilder(
                    deadlines: upcoming.map((e) => e.endsAt),
                    onDeadline: () =>
                        ref.invalidate(upcomingEventsProvider(filter)),
                    onResume: () =>
                        ref.invalidate(upcomingEventsProvider(filter)),
                    builder: (context, now) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _upcomingList(
                        context,
                        upcoming.where((e) => e.endsAt.isAfter(now)).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _calendar(BuildContext context, List<TeachingEvent> events) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.6);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: padding16),
      child: TableCalendar<TeachingEvent>(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(_now.year + 3, 12, 31),
        focusedDay: _focusedDay,
        currentDay: _now,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        calendarFormat: CalendarFormat.month,
        availableCalendarFormats: const {CalendarFormat.month: ''},
        locale: Localizations.localeOf(context).toLanguageTag(),
        startingDayOfWeek: StartingDayOfWeek.monday,
        eventLoader: (day) => events.where((e) => e.occursOn(day)).toList(),
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle:
              theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ) ??
              const TextStyle(fontSize: 16),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: TextStyle(color: muted, fontSize: 12),
          weekendStyle: TextStyle(color: muted, fontSize: 12),
        ),
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          markersMaxCount: 3,
          markerDecoration: BoxDecoration(
            color: context.brandAccent,
            shape: BoxShape.circle,
          ),
          selectedDecoration: BoxDecoration(
            color: context.brandAccent,
            shape: BoxShape.circle,
          ),
          selectedTextStyle: TextStyle(color: context.onBrandAccent),
          todayDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: context.brandAccent, width: 2),
          ),
          todayTextStyle: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
          defaultTextStyle: TextStyle(color: theme.colorScheme.onSurface),
          weekendTextStyle: TextStyle(color: theme.colorScheme.onSurface),
        ),
        onDaySelected: (selected, focused) => setState(() {
          _selectedDay = selected;
          _focusedDay = focused;
        }),
        onPageChanged: (focused) => setState(() {
          _focusedDay = focused;
          final now = _now;
          final isCurrentMonth =
              focused.year == now.year && focused.month == now.month;
          _selectedDay = isCurrentMonth
              ? DateTime(now.year, now.month, now.day)
              : DateTime(focused.year, focused.month);
        }),
      ),
    );
  }

  List<Widget> _section<T>(
    AsyncValue<T> value, {
    required VoidCallback retry,
    required List<Widget> Function(T data) data,
  }) {
    return value.when(
      data: data,
      loading: () => const [
        Padding(
          padding: EdgeInsets.all(padding24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ],
      error: (err, _) => [
        MeditoErrorWidget(
          error: err is AppError ? err : const UnknownError(),
          isScaffold: false,
          onTap: retry,
        ),
      ],
    );
  }

  List<Widget> _dayList(BuildContext context, List<TeachingEvent> events) {
    final l10n = AppLocalizations.of(context)!;
    final ofDay = events.where((e) => e.occursOn(_selectedDay)).toList();
    return [
      _heading(context, formatLongDate(context, _selectedDay)),
      if (ofDay.isEmpty)
        _empty(context, l10n.communityNoEventsDay)
      else
        for (final event in ofDay) EventTile(event: event),
    ];
  }

  List<Widget> _upcomingList(
    BuildContext context,
    List<TeachingEvent> upcoming,
  ) {
    final l10n = AppLocalizations.of(context)!;
    if (upcoming.isEmpty) return [_empty(context, l10n.communityNoUpcoming)];
    return [
      for (final event in upcoming)
        EventTile(
          key: ValueKey('upcoming_${event.id}'),
          event: event,
          showDate: true,
        ),
    ];
  }

  Widget _heading(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(
      padding16,
      padding24,
      padding16,
      padding8,
    ),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
  );

  Widget _empty(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: padding16),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurface.withOpacityValue(0.7),
      ),
    ),
  );
}
