import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/social/social_blocks_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/utils/logger.dart';

/// Elementos de una lista social cargados hasta ahora.
class SocialFeed<T> {
  const SocialFeed({
    required this.items,
    this.nextCursor,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<T> items;
  final String? nextCursor;
  final bool isLoadingMore;
  final bool loadMoreFailed;

  bool get hasMore => nextCursor != null;

  SocialFeed<T> copyWith({
    List<T>? items,
    String? Function()? nextCursor,
    bool? isLoadingMore,
    bool? loadMoreFailed,
  }) => SocialFeed(
    items: items ?? this.items,
    nextCursor: nextCursor != null ? nextCursor() : this.nextCursor,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
  );
}

/// Lista paginada con cursor opaco. Se reconstruye vacía cuando sube la
/// generación social o cuando bloqueo o desbloqueo a alguien.
abstract class SocialFeedNotifier<T> extends AsyncNotifier<SocialFeed<T>> {
  Future<SocialPage<T>> fetchPage(String? cursor);

  String idOf(T item);

  /// Sube en cada recarga (cambio de generación, bloqueo, «jalar para
  /// actualizar»). Una página que se pidió antes de la recarga se descarta
  /// aunque Riverpod siga mostrando la lista anterior mientras carga (CM-66).
  int _version = 0;

  /// Agregados aquí al final (comentarios nuevos) mientras faltan páginas
  /// por cargar. Se quedan al final hasta que el servidor los entrega en su
  /// lugar; entonces se usa esa copia (CM-79).
  final _localTail = <String>{};

  @override
  Future<SocialFeed<T>> build() async {
    _version++;
    _localTail.clear();
    ref.watch(socialGenerationProvider);
    ref.watch(socialBlockEpochProvider);
    final page = await fetchPage(null);
    return SocialFeed(items: page.results, nextCursor: page.nextCursor);
  }

  /// Pide la página siguiente con el cursor tal cual llegó.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.isLoadingMore) return;
    if (state.isLoading) return;
    final generation = ref.socialGeneration;
    final version = _version;
    final blocks = ref.read(socialBlockEpochProvider);
    bool stale() =>
        !ref.isSocialCurrent(generation) ||
        version != _version ||
        ref.read(socialBlockEpochProvider) != blocks;
    state = AsyncData(
      current.copyWith(isLoadingMore: true, loadMoreFailed: false),
    );
    try {
      final page = await fetchPage(current.nextCursor);
      if (stale()) return;
      final latest = state.value;
      if (latest == null || !latest.isLoadingMore) return;
      final base = [
        for (final item in latest.items)
          if (!_localTail.contains(idOf(item))) item,
      ];
      final seen = base.map(idOf).toSet();
      final merged = [...base];
      for (final item in page.results) {
        if (seen.add(idOf(item))) merged.add(item);
      }
      _localTail.removeWhere(seen.contains);
      final tail = [
        for (final item in latest.items)
          if (_localTail.contains(idOf(item))) item,
      ];
      if (page.nextCursor == null) _localTail.clear();
      state = AsyncData(
        latest.copyWith(
          items: [...merged, ...tail],
          nextCursor: () => page.nextCursor,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      AppLogger.w('SOCIAL', 'Loading more failed: $e');
      if (stale()) return;
      final latest = state.value;
      if (latest == null || !latest.isLoadingMore) return;
      state = AsyncData(
        latest.copyWith(isLoadingMore: false, loadMoreFailed: true),
      );
    }
  }

  /// Agrega un elemento recién creado al principio (o lo reemplaza si ya
  /// estaba, p. ej. por un reintento con la misma llave).
  void prepend(T item) => _put(item, atEnd: false);

  /// Agrega un elemento recién creado al final (comentarios). Si faltan
  /// páginas, queda marcado para no quedar antes de las que siguen.
  void append(T item) {
    if (state.value?.hasMore ?? false) _localTail.add(idOf(item));
    _put(item, atEnd: true);
  }

  void _put(T item, {required bool atEnd}) {
    final current = state.value;
    if (current == null) return;
    final id = idOf(item);
    final index = current.items.indexWhere((other) => idOf(other) == id);
    final items = [...current.items];
    if (index >= 0) {
      items[index] = item;
    } else if (atEnd) {
      items.add(item);
    } else {
      items.insert(0, item);
    }
    state = AsyncData(current.copyWith(items: items));
  }

  /// Cambia un elemento en su lugar; no hace nada si no está cargado.
  void patch(String id, T Function(T item) change) {
    final current = state.value;
    if (current == null) return;
    final index = current.items.indexWhere((item) => idOf(item) == id);
    if (index < 0) return;
    final items = [...current.items];
    items[index] = change(items[index]);
    state = AsyncData(current.copyWith(items: items));
  }

  void remove(String id) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        items: current.items.where((item) => idOf(item) != id).toList(),
      ),
    );
  }

  T? find(String id) {
    for (final item in state.value?.items ?? <T>[]) {
      if (idOf(item) == id) return item;
    }
    return null;
  }
}
