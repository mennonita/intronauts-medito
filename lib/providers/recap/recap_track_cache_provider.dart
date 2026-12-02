import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/types/type_constants.dart';
import 'package:medito/models/pack/pack_model.dart';
import 'package:medito/models/track/track.dart';
import 'package:medito/providers/meditation/track_provider.dart';
import 'package:medito/providers/pack/pack_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/utils/track_variant_selector.dart';

const _titleKey = 'track_title_cache_v1';
const _durationKey = 'track_duration_cache_v1';

typedef RecapTrackCache = ({
  Map<String, String> titles,
  Map<String, int> durations,
});

final recapTrackCacheProvider =
    NotifierProvider<RecapTrackCacheNotifier, RecapTrackCache>(
      RecapTrackCacheNotifier.new,
    );

class RecapTrackCacheNotifier extends Notifier<RecapTrackCache> {
  @override
  RecapTrackCache build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final titles = _decode<String>(prefs.getString(_titleKey));
    final durations = _decode<int>(prefs.getString(_durationKey));
    final observer = _TrackObserver(_capture);
    final observers = ref.container.observers;
    // Escucha las consultas del catálogo que ya hace la app.
    observers.add(observer);
    ref.onDispose(() => observers.remove(observer));
    if (ref.exists(packCatalogProvider)) {
      final packs = ref.read(packCatalogProvider).asData?.value;
      if (packs != null) _capture(null, packs);
    }
    return (
      titles: Map.unmodifiable(titles),
      durations: Map.unmodifiable(durations),
    );
  }

  void _capture(Track? track, List<PackModel> packs) {
    // Riverpod termina de notificar el resultado antes de publicar el caché.
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      final titles = Map.of(state.titles);
      final durations = Map.of(state.durations);
      for (final pack in packs) {
        for (final item in pack.items) {
          if (item.type == TypeConstants.track &&
              item.title.trim().isNotEmpty) {
            titles.putIfAbsent(item.id, () => item.title.trim());
          }
        }
      }
      if (track != null) {
        final title = track.title.trim();
        if (title.isNotEmpty) titles[track.id] = title;
        final files = TrackVariantSelector.playableVoices(
          track,
        ).firstOrNull?.audioFiles;
        final shortestMs = files
            ?.map((file) => file.duration)
            .where((duration) => duration > 0)
            .fold<int?>(null, (shortest, duration) {
              return shortest == null || duration < shortest
                  ? duration
                  : shortest;
            });
        if (shortestMs != null) {
          durations[track.id] = (shortestMs / 1000).round();
        }
      }

      final prefs = ref.read(sharedPreferencesProvider);
      var changed = false;
      if (!_sameEntries(titles, state.titles)) {
        changed = true;
        prefs.setString(_titleKey, jsonEncode(titles)).ignore();
      }
      if (!_sameEntries(durations, state.durations)) {
        changed = true;
        prefs.setString(_durationKey, jsonEncode(durations)).ignore();
      }
      if (changed) {
        state = (
          titles: Map.unmodifiable(titles),
          durations: Map.unmodifiable(durations),
        );
      }
    });
  }
}

bool _sameEntries<T>(Map<String, T> a, Map<String, T> b) =>
    a.length == b.length &&
    a.entries.every((entry) => b[entry.key] == entry.value);

Map<String, T> _decode<T>(String? stored) {
  if (stored == null) return {};
  try {
    final decoded = jsonDecode(stored);
    if (decoded is Map<String, dynamic>) {
      return {
        for (final entry in decoded.entries)
          if (entry.value is T) entry.key: entry.value as T,
      };
    }
  } on FormatException {
    // El catálogo puede volver a llenar un caché dañado.
  }
  return {};
}

final class _TrackObserver extends ProviderObserver {
  const _TrackObserver(this.capture);

  final void Function(Track?, List<PackModel>) capture;

  void _record(ProviderObserverContext context, Object? value) {
    final provider = context.provider;
    if (provider is TracksProvider && value is AsyncData<Track>) {
      capture(value.value, const []);
    } else if (provider == packCatalogProvider &&
        value is AsyncData<List<PackModel>>) {
      capture(null, value.value);
    } else if (provider.from == packDataProvider &&
        value is AsyncData<PackModel>) {
      capture(null, [value.value]);
    }
  }

  @override
  void didAddProvider(ProviderObserverContext context, Object? value) =>
      _record(context, value);

  @override
  void didUpdateProvider(
    ProviderObserverContext context,
    Object? previousValue,
    Object? newValue,
  ) => _record(context, newValue);
}
