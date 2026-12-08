import 'package:flutter/foundation.dart';

/// Elección de una parte individual dentro de una meditación armable.
@immutable
class SelectedPartChoice {
  const SelectedPartChoice({
    required this.partId,
    this.variantId,
    this.enabled = true,
    this.pauseAfterMs,
  });

  final String partId;
  final String? variantId;
  final bool enabled;
  final int? pauseAfterMs;

  factory SelectedPartChoice.fromJson(Map<String, Object?> json) {
    final rawPartId = json['partId'] ?? json['id'];
    final rawVariant = json['variantId'] ?? json['variant'];
    final rawPauseMs = json['pauseAfterMs'];
    final rawPauseSec = json['pauseAfterSeconds'];
    final parsedPauseMs = rawPauseMs is num
        ? rawPauseMs.round()
        : rawPauseSec is num
        ? (rawPauseSec * 1000).round()
        : null;

    return SelectedPartChoice(
      partId: rawPartId is String ? rawPartId : '',
      variantId: rawVariant is String && rawVariant.isNotEmpty
          ? rawVariant
          : null,
      enabled: json['enabled'] as bool? ?? true,
      pauseAfterMs: parsedPauseMs,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'partId': partId,
    if (variantId != null) 'variantId': variantId,
    'enabled': enabled,
    if (pauseAfterMs != null) 'pauseAfterMs': pauseAfterMs,
  };

  /// Formato compacto para `POST /tracks/:id/render`.
  Map<String, String?> toRenderMap() => <String, String?>{
    'partId': partId,
    if (variantId != null) 'variantId': variantId,
  };

  /// Formato compatible con `SelectedModularPartSchema` del contrato compartido.
  Map<String, Object?> toServerConfigEntry({int? pauseAfterSeconds}) {
    final normalizedVariant = switch (variantId) {
      'short' => 'short',
      'silence' => 'silence',
      _ => 'full',
    };
    return <String, Object?>{
      'id': partId,
      'enabled': enabled,
      'variant': normalizedVariant,
      if (pauseAfterSeconds != null)
        'pauseAfterSeconds': pauseAfterSeconds.clamp(0, 600),
    };
  }

  SelectedPartChoice copyWith({
    String? partId,
    Object? variantId = _unset,
    bool? enabled,
    Object? pauseAfterMs = _unset,
  }) => SelectedPartChoice(
    partId: partId ?? this.partId,
    variantId: identical(variantId, _unset)
        ? this.variantId
        : variantId as String?,
    enabled: enabled ?? this.enabled,
    pauseAfterMs: identical(pauseAfterMs, _unset)
        ? this.pauseAfterMs
        : pauseAfterMs as int?,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SelectedPartChoice &&
          other.partId == partId &&
          other.variantId == variantId &&
          other.enabled == enabled &&
          other.pauseAfterMs == pauseAfterMs;

  @override
  int get hashCode => Object.hash(partId, variantId, enabled, pauseAfterMs);

  @override
  String toString() =>
      'SelectedPartChoice(partId: $partId, variantId: $variantId, '
      'enabled: $enabled, pauseAfterMs: $pauseAfterMs)';
}

const Object _unset = Object();

/// Configuración guardada (o última elección) para una meditación armable.
@immutable
class TrackPreset {
  const TrackPreset({
    required this.id,
    required this.name,
    this.isLastUsed = false,
    required this.selectedParts,
    required this.pausesMs,
  });

  final String id;
  final String name;
  final bool isLastUsed;
  final List<SelectedPartChoice> selectedParts;
  final List<int> pausesMs;

  factory TrackPreset.fromJson(Map<String, Object?> json) {
    final rawConfig = json['config'];
    final configMap = rawConfig is Map<String, Object?>
        ? rawConfig
        : rawConfig is Map
        ? rawConfig.cast<String, Object?>()
        : null;

    final rawParts = json['selectedParts'] ?? configMap?['selectedParts'];
    final selectedParts = <SelectedPartChoice>[
      if (rawParts is List)
        for (final item in rawParts)
          if (item is Map)
            SelectedPartChoice.fromJson(item.cast<String, Object?>()),
    ];

    final rawPauses = json['pausesMs'];
    final List<int> pausesMs;
    if (rawPauses is List) {
      pausesMs = [
        for (final item in rawPauses)
          if (item is num) item.round(),
      ];
    } else {
      // Deriva las pausas desde `config.selectedParts` cuando el servidor
      // guarda cada pausa en la parte activa correspondiente.
      final active = [
        for (final part in selectedParts)
          if (part.enabled) part,
      ];
      pausesMs = active.length <= 1
          ? const <int>[]
          : [
              for (var index = 0; index < active.length - 1; index++)
                active[index].pauseAfterMs ?? 0,
            ];
    }

    return TrackPreset(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      isLastUsed: json['isLastUsed'] as bool? ?? false,
      selectedParts: List<SelectedPartChoice>.unmodifiable(selectedParts),
      pausesMs: List<int>.unmodifiable(pausesMs),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'isLastUsed': isLastUsed,
    'selectedParts': [for (final part in selectedParts) part.toJson()],
    'pausesMs': pausesMs,
  };

  /// Construye `config` compatible con `ModularMeditationConfigSchema`.
  Map<String, Object?> toServerConfigJson() {
    var activeIndex = 0;
    final activeCount = selectedParts.where((part) => part.enabled).length;
    final encodedParts = <Map<String, Object?>>[];
    for (final part in selectedParts) {
      int? pauseAfterSeconds;
      if (part.enabled) {
        if (activeIndex < activeCount - 1) {
          final pauseMs = activeIndex < pausesMs.length
              ? pausesMs[activeIndex]
              : (part.pauseAfterMs ?? 0);
          pauseAfterSeconds = (pauseMs / 1000).round().clamp(0, 600);
        } else {
          pauseAfterSeconds = 0;
        }
        activeIndex++;
      }
      encodedParts.add(
        part.toServerConfigEntry(pauseAfterSeconds: pauseAfterSeconds),
      );
    }
    return <String, Object?>{'selectedParts': encodedParts};
  }

  TrackPreset copyWith({
    String? id,
    String? name,
    bool? isLastUsed,
    List<SelectedPartChoice>? selectedParts,
    List<int>? pausesMs,
  }) => TrackPreset(
    id: id ?? this.id,
    name: name ?? this.name,
    isLastUsed: isLastUsed ?? this.isLastUsed,
    selectedParts: selectedParts ?? this.selectedParts,
    pausesMs: pausesMs ?? this.pausesMs,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TrackPreset &&
          other.id == id &&
          other.name == name &&
          other.isLastUsed == isLastUsed &&
          listEquals(other.selectedParts, selectedParts) &&
          listEquals(other.pausesMs, pausesMs);

  @override
  int get hashCode => Object.hash(
    id,
    name,
    isLastUsed,
    Object.hashAll(selectedParts),
    Object.hashAll(pausesMs),
  );

  @override
  String toString() =>
      'TrackPreset(id: $id, name: $name, isLastUsed: $isLastUsed, '
      'selectedParts: $selectedParts, pausesMs: $pausesMs)';
}
