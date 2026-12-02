import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/community/news_item.dart';
import 'package:medito/models/community/prayer_text.dart';
import 'package:medito/models/community/sangha.dart';
import 'package:medito/models/community/teaching_event.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/utils/logger.dart';
import 'package:url_launcher/url_launcher.dart';

Duration? _noRetry(int _, Object _) => null;

/// Sanghas activas, para los filtros. Si fallan, los filtros muestran solo
/// «Todas».
final sanghasProvider = FutureProvider.autoDispose<List<Sangha>>((ref) async {
  try {
    return await ref.watch(communityRepositoryProvider).fetchSanghas();
  } catch (e) {
    AppLogger.d('COMMUNITY', 'Sanghas unavailable: $e');
    return const [];
  }
}, retry: _noRetry);

/// Filtro elegido en una pantalla. `null` = «Todas» (decisión: por defecto).
class SanghaFilterNotifier extends Notifier<SanghaFilter> {
  @override
  SanghaFilter build() => null;

  void select(SanghaFilter sangha) => state = sangha;
}

final calendarSanghaFilterProvider =
    NotifierProvider.autoDispose<SanghaFilterNotifier, SanghaFilter>(
      SanghaFilterNotifier.new,
    );

final newsSanghaFilterProvider =
    NotifierProvider.autoDispose<SanghaFilterNotifier, SanghaFilter>(
      SanghaFilterNotifier.new,
    );

/// Ventana de consulta del calendario.
typedef EventsWindow = ({DateTime from, DateTime to, SanghaFilter sangha});

/// La ventana que cubre el mes de [focusedDay] y el siguiente (≤ 120 días).
EventsWindow eventsWindowFor(DateTime focusedDay, SanghaFilter sangha) {
  final from = DateTime(focusedDay.year, focusedDay.month);
  final to = DateTime(focusedDay.year, focusedDay.month + 2);
  return (from: from, to: to, sangha: sangha);
}

final eventsProvider = FutureProvider.autoDispose
    .family<List<TeachingEvent>, EventsWindow>(
      (ref, window) => ref
          .watch(communityRepositoryProvider)
          .fetchEvents(from: window.from, to: window.to, sangha: window.sangha),
      retry: _noRetry,
    );

/// Hora actual para las secciones de comunidad; las pruebas la reemplazan.
final communityClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Días hacia adelante que cubre «Próximos eventos» (el servidor acepta
/// ventanas de hasta 120).
const kUpcomingWindowDays = 90;

/// Máximo de eventos en «Próximos eventos».
const kUpcomingLimit = 20;

/// «Próximos eventos»: desde ahora y con el filtro activo, sin depender del
/// mes visible en el calendario.
final upcomingEventsProvider = FutureProvider.autoDispose
    .family<List<TeachingEvent>, SanghaFilter>((ref, sangha) async {
      final now = ref.read(communityClockProvider)();
      final events = await ref
          .watch(communityRepositoryProvider)
          .fetchEvents(
            from: now,
            to: now.add(const Duration(days: kUpcomingWindowDays)),
            sangha: sangha,
          );
      return events
          .where((e) => e.endsAt.isAfter(now))
          .take(kUpcomingLimit)
          .toList();
    }, retry: _noRetry);

/// Comunicados cargados hasta ahora para un filtro.
class NewsFeed {
  const NewsFeed({
    required this.items,
    this.nextCursor,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<NewsItem> items;
  final String? nextCursor;
  final bool isLoadingMore;
  final bool loadMoreFailed;

  bool get hasMore => nextCursor != null;

  NewsFeed copyWith({
    List<NewsItem>? items,
    String? Function()? nextCursor,
    bool? isLoadingMore,
    bool? loadMoreFailed,
  }) => NewsFeed(
    items: items ?? this.items,
    nextCursor: nextCursor != null ? nextCursor() : this.nextCursor,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
  );
}

const kNewsPageSize = 20;

/// Comunicados, una página a la vez. La llave es el filtro de sangha.
final newsFeedProvider = AsyncNotifierProvider.autoDispose
    .family<NewsFeedNotifier, NewsFeed, SanghaFilter>(
      NewsFeedNotifier.new,
      retry: _noRetry,
    );

class NewsFeedNotifier extends AsyncNotifier<NewsFeed> {
  NewsFeedNotifier(this.sangha);

  final SanghaFilter sangha;

  @override
  Future<NewsFeed> build() async {
    final page = await ref
        .watch(communityRepositoryProvider)
        .fetchNews(sangha: sangha, limit: kNewsPageSize);
    return NewsFeed(items: page.results, nextCursor: page.nextCursor);
  }

  /// Pide la página siguiente mandando el cursor tal cual llegó.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;
    state = AsyncData(
      current.copyWith(isLoadingMore: true, loadMoreFailed: false),
    );
    try {
      final page = await ref
          .read(communityRepositoryProvider)
          .fetchNews(
            sangha: sangha,
            cursor: current.nextCursor,
            limit: kNewsPageSize,
          );
      if (!ref.mounted || state.value?.isLoadingMore != true) return;
      final seen = current.items.map((n) => n.id).toSet();
      state = AsyncData(
        current.copyWith(
          items: [
            ...current.items,
            ...page.results.where((n) => !seen.contains(n.id)),
          ],
          nextCursor: () => page.nextCursor,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      AppLogger.w('COMMUNITY', 'Loading more news failed: $e');
      if (!ref.mounted || state.value?.isLoadingMore != true) return;
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreFailed: true),
      );
    }
  }
}

final textsProvider = FutureProvider.autoDispose<List<TextSummary>>(
  (ref) => ref.watch(communityRepositoryProvider).fetchTexts(),
  retry: _noRetry,
);

final textDetailProvider = FutureProvider.autoDispose
    .family<TextDetail, String>(
      (ref, id) => ref.watch(communityRepositoryProvider).fetchText(id),
      retry: _noRetry,
    );

/// Abre una dirección fuera de la app (navegador del sistema). Las pruebas
/// lo reemplazan para revisar qué se abrió.
typedef ExternalUrlLauncher = Future<bool> Function(Uri uri);

final externalUrlLauncherProvider = Provider<ExternalUrlLauncher>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
