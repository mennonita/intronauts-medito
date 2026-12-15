import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:medito/models/community/community_json.dart';

enum DreamRecallLevel {
  none('none'),
  fragment('fragment'),
  partial('partial'),
  vivid('vivid');

  const DreamRecallLevel(this.wire);
  final String wire;

  static DreamRecallLevel fromWire(Object? raw) {
    final value = raw?.toString().trim();
    for (final item in values) {
      if (item.wire == value) return item;
    }
    return DreamRecallLevel.none;
  }
}

enum DreamLucidityLevel {
  nonLucid('non_lucid'),
  preLucid('pre_lucid'),
  lucid('lucid'),
  clearLight('clear_light');

  const DreamLucidityLevel(this.wire);
  final String wire;

  static DreamLucidityLevel fromWire(Object? raw) {
    final value = raw?.toString().trim();
    for (final item in values) {
      if (item.wire == value) return item;
    }
    return DreamLucidityLevel.nonLucid;
  }
}

enum DreamSignCategory {
  innerAwareness('inner_awareness'),
  action('action'),
  form('form'),
  context('context');

  const DreamSignCategory(this.wire);
  final String wire;

  static DreamSignCategory fromWire(Object? raw) {
    final value = raw?.toString().trim();
    for (final item in values) {
      if (item.wire == value) return item;
    }
    return DreamSignCategory.context;
  }
}

enum DreamPracticeStage {
  recall('recall'),
  recognition('recognition'),
  stabilization('stabilization'),
  transformation('transformation'),
  illusoryEmptiness('illusory_emptiness'),
  clearLightSleep('clear_light_sleep');

  const DreamPracticeStage(this.wire);
  final String wire;

  static DreamPracticeStage fromWire(Object? raw) {
    final value = raw?.toString().trim();
    for (final item in values) {
      if (item.wire == value) return item;
    }
    return DreamPracticeStage.recall;
  }
}

enum DreamCaptureMode {
  text('text'),
  voiceDictation('voice_dictation'),
  audioLocal('audio_local');

  const DreamCaptureMode(this.wire);
  final String wire;

  static DreamCaptureMode fromWire(Object? raw) {
    final value = raw?.toString().trim();
    for (final item in values) {
      if (item.wire == value) return item;
    }
    return DreamCaptureMode.text;
  }
}

enum DreamDaytimePromptCategory {
  illusoryNature('illusory_nature'),
  realityCheck('reality_check'),
  shamatha('shamatha');

  const DreamDaytimePromptCategory(this.wire);
  final String wire;

  static DreamDaytimePromptCategory fromWire(Object? raw) {
    final value = raw?.toString().trim();
    for (final item in values) {
      if (item.wire == value) return item;
    }
    return DreamDaytimePromptCategory.illusoryNature;
  }
}

enum DreamNightRitualStepKind {
  posture('posture'),
  visualization('visualization'),
  mildIntention('mild_intention'),
  dedication('dedication'),
  custom('custom');

  const DreamNightRitualStepKind(this.wire);
  final String wire;

  static DreamNightRitualStepKind fromWire(Object? raw) {
    final value = raw?.toString().trim();
    for (final item in values) {
      if (item.wire == value) return item;
    }
    return DreamNightRitualStepKind.custom;
  }
}

enum DreamProspectiveTargetStatus {
  pending('pending'),
  hit('hit'),
  missed('missed');

  const DreamProspectiveTargetStatus(this.wire);
  final String wire;

  static DreamProspectiveTargetStatus fromWire(Object? raw) {
    final value = raw?.toString().trim();
    for (final item in values) {
      if (item.wire == value) return item;
    }
    return DreamProspectiveTargetStatus.pending;
  }
}

/// Normaliza una etiqueta de señal onírica a un slug ASCII `[a-z0-9-]{1,80}`.
String slugifyDreamSign(String label) {
  const replacements = <String, String>{
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
    'ç': 'c',
  };
  final lower = label.toLowerCase();
  final buffer = StringBuffer();
  for (final codeUnit in lower.runes) {
    final ch = String.fromCharCode(codeUnit);
    buffer.write(replacements[ch] ?? ch);
  }
  var slug = buffer
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (slug.length > 80) {
    slug = slug.substring(0, 80).replaceAll(RegExp(r'-+$'), '');
  }
  return slug.isNotEmpty ? slug : 'senal';
}

int _jsonInt(Object? raw, {int fallback = 0}) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  if (raw is String) return int.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

double _jsonDouble(Object? raw, {double fallback = 0}) {
  if (raw is double) return raw;
  if (raw is num) return raw.toDouble();
  if (raw is String) return double.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

@immutable
class DreamDaytimePrompt extends Equatable {
  const DreamDaytimePrompt({
    required this.id,
    required this.category,
    required this.text,
  });

  final String id;
  final DreamDaytimePromptCategory category;
  final String text;

  factory DreamDaytimePrompt.fromJson(Map<String, dynamic> json) {
    return DreamDaytimePrompt(
      id: jsonNonEmptyString(json['id']) ?? '',
      category: DreamDaytimePromptCategory.fromWire(json['category']),
      text: jsonNonEmptyString(json['text']) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category.wire,
    'text': text,
  };

  @override
  List<Object?> get props => [id, category, text];
}

@immutable
class DreamProspectivePoolItem extends Equatable {
  const DreamProspectivePoolItem({required this.id, required this.text});

  final String id;
  final String text;

  factory DreamProspectivePoolItem.fromJson(Map<String, dynamic> json) {
    return DreamProspectivePoolItem(
      id: jsonNonEmptyString(json['id']) ?? '',
      text: jsonNonEmptyString(json['text']) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'text': text};

  @override
  List<Object?> get props => [id, text];
}

@immutable
class DreamNightRitualStep extends Equatable {
  const DreamNightRitualStep({
    required this.id,
    required this.order,
    required this.kind,
    required this.title,
    required this.body,
    this.optionalDurationSeconds,
  });

  final String id;
  final int order;
  final DreamNightRitualStepKind kind;
  final String title;
  final String body;
  final int? optionalDurationSeconds;

  factory DreamNightRitualStep.fromJson(Map<String, dynamic> json) {
    final durationRaw = json['optionalDurationSeconds'];
    return DreamNightRitualStep(
      id: jsonNonEmptyString(json['id']) ?? '',
      order: _jsonInt(json['order'], fallback: 1),
      kind: DreamNightRitualStepKind.fromWire(json['kind']),
      title: jsonNonEmptyString(json['title']) ?? '',
      body: jsonNonEmptyString(json['body']) ?? '',
      optionalDurationSeconds: durationRaw is num ? durationRaw.toInt() : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'order': order,
    'kind': kind.wire,
    'title': title,
    'body': body,
    if (optionalDurationSeconds != null)
      'optionalDurationSeconds': optionalDurationSeconds,
  };

  @override
  List<Object?> get props => [
    id,
    order,
    kind,
    title,
    body,
    optionalDurationSeconds,
  ];
}

@immutable
class DreamYogaLinkedItem extends Equatable {
  const DreamYogaLinkedItem({
    required this.id,
    required this.title,
    this.subtitle,
  });

  final String id;
  final String title;
  final String? subtitle;

  factory DreamYogaLinkedItem.fromJson(Map<String, dynamic> json) {
    return DreamYogaLinkedItem(
      id: jsonNonEmptyString(json['id']) ?? '',
      title: jsonNonEmptyString(json['title']) ?? '',
      subtitle: jsonNonEmptyString(json['subtitle']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
  };

  @override
  List<Object?> get props => [id, title, subtitle];
}

@immutable
class DreamYogaLinkedContent extends Equatable {
  const DreamYogaLinkedContent({
    this.audios = const [],
    this.texts = const [],
    this.journeys = const [],
  });

  final List<DreamYogaLinkedItem> audios;
  final List<DreamYogaLinkedItem> texts;
  final List<DreamYogaLinkedItem> journeys;

  bool get isEmpty => audios.isEmpty && texts.isEmpty && journeys.isEmpty;

  factory DreamYogaLinkedContent.fromJson(Map<String, dynamic> json) {
    return DreamYogaLinkedContent(
      audios: jsonObjectList(
        json['audios'],
      ).map(DreamYogaLinkedItem.fromJson).toList(),
      texts: jsonObjectList(
        json['texts'],
      ).map(DreamYogaLinkedItem.fromJson).toList(),
      journeys: jsonObjectList(
        json['journeys'],
      ).map(DreamYogaLinkedItem.fromJson).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'audios': audios.map((e) => e.toJson()).toList(),
    'texts': texts.map((e) => e.toJson()).toList(),
    'journeys': journeys.map((e) => e.toJson()).toList(),
  };

  @override
  List<Object?> get props => [audios, texts, journeys];
}

@immutable
class DreamYogaConfig extends Equatable {
  const DreamYogaConfig({
    required this.daytimePrompts,
    required this.prospectiveMemoryPool,
    required this.poolVersion,
    required this.nightRitualSteps,
    required this.wbtbEnabled,
    required this.wbtbSafetyNotice,
    required this.linkedContent,
    this.updatedAt,
  });

  final List<DreamDaytimePrompt> daytimePrompts;
  final List<DreamProspectivePoolItem> prospectiveMemoryPool;
  final int poolVersion;
  final List<DreamNightRitualStep> nightRitualSteps;
  final bool wbtbEnabled;
  final String wbtbSafetyNotice;
  final DreamYogaLinkedContent linkedContent;
  final DateTime? updatedAt;

  factory DreamYogaConfig.fromJson(Map<String, dynamic> json) {
    final steps =
        jsonObjectList(
          json['nightRitualSteps'],
        ).map(DreamNightRitualStep.fromJson).toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    final linkedRaw = json['linkedContent'];
    return DreamYogaConfig(
      daytimePrompts: jsonObjectList(
        json['daytimePrompts'],
      ).map(DreamDaytimePrompt.fromJson).toList(),
      prospectiveMemoryPool: jsonObjectList(
        json['prospectiveMemoryPool'],
      ).map(DreamProspectivePoolItem.fromJson).toList(),
      poolVersion: _jsonInt(json['poolVersion'], fallback: 1),
      nightRitualSteps: steps,
      wbtbEnabled: jsonBool(json['wbtbEnabled']),
      wbtbSafetyNotice: jsonNonEmptyString(json['wbtbSafetyNotice']) ?? '',
      linkedContent: linkedRaw is Map
          ? DreamYogaLinkedContent.fromJson(
              Map<String, dynamic>.from(linkedRaw),
            )
          : const DreamYogaLinkedContent(),
      updatedAt: jsonDate(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'daytimePrompts': daytimePrompts.map((e) => e.toJson()).toList(),
    'prospectiveMemoryPool': prospectiveMemoryPool
        .map((e) => e.toJson())
        .toList(),
    'poolVersion': poolVersion,
    'nightRitualSteps': nightRitualSteps.map((e) => e.toJson()).toList(),
    'wbtbEnabled': wbtbEnabled,
    'wbtbSafetyNotice': wbtbSafetyNotice,
    'linkedContent': linkedContent.toJson(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [
    daytimePrompts,
    prospectiveMemoryPool,
    poolVersion,
    nightRitualSteps,
    wbtbEnabled,
    wbtbSafetyNotice,
    linkedContent,
    updatedAt,
  ];
}

@immutable
class DreamSign extends Equatable {
  const DreamSign({
    required this.category,
    required this.label,
    required this.slug,
  });

  factory DreamSign.create({
    required DreamSignCategory category,
    required String label,
  }) {
    final trimmed = label.trim();
    return DreamSign(
      category: category,
      label: trimmed,
      slug: slugifyDreamSign(trimmed),
    );
  }

  final DreamSignCategory category;
  final String label;
  final String slug;

  factory DreamSign.fromJson(Map<String, dynamic> json) {
    final label = jsonNonEmptyString(json['label']) ?? '';
    return DreamSign(
      category: DreamSignCategory.fromWire(json['category']),
      label: label,
      slug: jsonNonEmptyString(json['slug']) ?? slugifyDreamSign(label),
    );
  }

  Map<String, dynamic> toJson() => {
    'category': category.wire,
    'label': label,
    'slug': slug,
  };

  @override
  String toString() => 'DreamSign(category: ${category.wire})';

  @override
  List<Object?> get props => [category, label, slug];
}

@immutable
class DreamYogaEntry extends Equatable {
  const DreamYogaEntry({
    required this.id,
    required this.dreamDate,
    required this.recallLevel,
    required this.lucidityLevel,
    required this.practiceStage,
    required this.dreamSigns,
    this.title,
    this.narrative,
    this.emotionTone,
    required this.captureMode,
    required this.hasLocalAudio,
    required this.wbtbUsed,
    required this.nightRitualCompleted,
    required this.mildIntentionUsed,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String dreamDate;
  final DreamRecallLevel recallLevel;
  final DreamLucidityLevel lucidityLevel;
  final DreamPracticeStage practiceStage;
  final List<DreamSign> dreamSigns;
  final String? title;
  final String? narrative;
  final String? emotionTone;
  final DreamCaptureMode captureMode;
  final bool hasLocalAudio;
  final bool wbtbUsed;
  final bool nightRitualCompleted;
  final bool mildIntentionUsed;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory DreamYogaEntry.fromJson(Map<String, dynamic> json) {
    final createdAt = jsonDate(json['createdAt']) ?? DateTime.now().toUtc();
    final updatedAt = jsonDate(json['updatedAt']) ?? createdAt;
    return DreamYogaEntry(
      id: jsonNonEmptyString(json['id']) ?? '',
      dreamDate: jsonNonEmptyString(json['dreamDate']) ?? '',
      recallLevel: DreamRecallLevel.fromWire(json['recallLevel']),
      lucidityLevel: DreamLucidityLevel.fromWire(json['lucidityLevel']),
      practiceStage: DreamPracticeStage.fromWire(json['practiceStage']),
      dreamSigns: jsonObjectList(
        json['dreamSigns'],
      ).map(DreamSign.fromJson).toList(),
      title: jsonNonEmptyString(json['title']),
      narrative: jsonString(json['narrative']),
      emotionTone: jsonNonEmptyString(json['emotionTone']),
      captureMode: DreamCaptureMode.fromWire(json['captureMode']),
      hasLocalAudio: jsonBool(json['hasLocalAudio']),
      wbtbUsed: jsonBool(json['wbtbUsed']),
      nightRitualCompleted: jsonBool(json['nightRitualCompleted']),
      mildIntentionUsed: jsonBool(json['mildIntentionUsed']),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'dreamDate': dreamDate,
    'recallLevel': recallLevel.wire,
    'lucidityLevel': lucidityLevel.wire,
    'practiceStage': practiceStage.wire,
    'dreamSigns': dreamSigns.map((e) => e.toJson()).toList(),
    'title': title,
    'narrative': narrative,
    'emotionTone': emotionTone,
    'captureMode': captureMode.wire,
    'hasLocalAudio': hasLocalAudio,
    'wbtbUsed': wbtbUsed,
    'nightRitualCompleted': nightRitualCompleted,
    'mildIntentionUsed': mildIntentionUsed,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  DreamYogaEntry copyWith({
    String? dreamDate,
    DreamRecallLevel? recallLevel,
    DreamLucidityLevel? lucidityLevel,
    DreamPracticeStage? practiceStage,
    List<DreamSign>? dreamSigns,
    String? title,
    bool clearTitle = false,
    String? narrative,
    bool clearNarrative = false,
    String? emotionTone,
    bool clearEmotionTone = false,
    DreamCaptureMode? captureMode,
    bool? hasLocalAudio,
    bool? wbtbUsed,
    bool? nightRitualCompleted,
    bool? mildIntentionUsed,
    DateTime? updatedAt,
  }) {
    return DreamYogaEntry(
      id: id,
      dreamDate: dreamDate ?? this.dreamDate,
      recallLevel: recallLevel ?? this.recallLevel,
      lucidityLevel: lucidityLevel ?? this.lucidityLevel,
      practiceStage: practiceStage ?? this.practiceStage,
      dreamSigns: dreamSigns ?? this.dreamSigns,
      title: clearTitle ? null : (title ?? this.title),
      narrative: clearNarrative ? null : (narrative ?? this.narrative),
      emotionTone: clearEmotionTone ? null : (emotionTone ?? this.emotionTone),
      captureMode: captureMode ?? this.captureMode,
      hasLocalAudio: hasLocalAudio ?? this.hasLocalAudio,
      wbtbUsed: wbtbUsed ?? this.wbtbUsed,
      nightRitualCompleted: nightRitualCompleted ?? this.nightRitualCompleted,
      mildIntentionUsed: mildIntentionUsed ?? this.mildIntentionUsed,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // PRIVACY: Never include title, narrative, dream sign labels, or emotionTone in toString().
  @override
  String toString() =>
      'DreamYogaEntry(id: $id, dreamDate: $dreamDate, recall: ${recallLevel.wire}, lucidity: ${lucidityLevel.wire}, stage: ${practiceStage.wire}, signsCount: ${dreamSigns.length}, captureMode: ${captureMode.wire}, hasLocalAudio: $hasLocalAudio)';

  @override
  List<Object?> get props => [
    id,
    dreamDate,
    recallLevel,
    lucidityLevel,
    practiceStage,
    dreamSigns,
    title,
    narrative,
    emotionTone,
    captureMode,
    hasLocalAudio,
    wbtbUsed,
    nightRitualCompleted,
    mildIntentionUsed,
    createdAt,
    updatedAt,
  ];
}

@immutable
class CreateDreamYogaEntryInput {
  const CreateDreamYogaEntryInput({
    required this.dreamDate,
    required this.recallLevel,
    this.lucidityLevel = DreamLucidityLevel.nonLucid,
    this.practiceStage = DreamPracticeStage.recall,
    this.dreamSigns = const [],
    this.title,
    this.narrative,
    this.emotionTone,
    this.captureMode = DreamCaptureMode.text,
    this.hasLocalAudio = false,
    this.wbtbUsed = false,
    this.nightRitualCompleted = false,
    this.mildIntentionUsed = false,
  });

  final String dreamDate;
  final DreamRecallLevel recallLevel;
  final DreamLucidityLevel lucidityLevel;
  final DreamPracticeStage practiceStage;
  final List<DreamSign> dreamSigns;
  final String? title;
  final String? narrative;
  final String? emotionTone;
  final DreamCaptureMode captureMode;
  final bool hasLocalAudio;
  final bool wbtbUsed;
  final bool nightRitualCompleted;
  final bool mildIntentionUsed;

  Map<String, dynamic> toJson() => {
    'dreamDate': dreamDate,
    'recallLevel': recallLevel.wire,
    'lucidityLevel': lucidityLevel.wire,
    'practiceStage': practiceStage.wire,
    'dreamSigns': dreamSigns.map((e) => e.toJson()).toList(),
    if (title != null) 'title': title,
    if (narrative != null) 'narrative': narrative,
    if (emotionTone != null) 'emotionTone': emotionTone,
    'captureMode': captureMode.wire,
    'hasLocalAudio': hasLocalAudio,
    'wbtbUsed': wbtbUsed,
    'nightRitualCompleted': nightRitualCompleted,
    'mildIntentionUsed': mildIntentionUsed,
  };

  @override
  String toString() =>
      'CreateDreamYogaEntryInput(dreamDate: $dreamDate, recall: ${recallLevel.wire}, lucidity: ${lucidityLevel.wire}, signsCount: ${dreamSigns.length})';
}

@immutable
class UpdateDreamYogaEntryInput {
  const UpdateDreamYogaEntryInput({
    this.dreamDate,
    this.recallLevel,
    this.lucidityLevel,
    this.practiceStage,
    this.dreamSigns,
    this.title,
    this.clearTitle = false,
    this.narrative,
    this.clearNarrative = false,
    this.emotionTone,
    this.clearEmotionTone = false,
    this.captureMode,
    this.hasLocalAudio,
    this.wbtbUsed,
    this.nightRitualCompleted,
    this.mildIntentionUsed,
  });

  final String? dreamDate;
  final DreamRecallLevel? recallLevel;
  final DreamLucidityLevel? lucidityLevel;
  final DreamPracticeStage? practiceStage;
  final List<DreamSign>? dreamSigns;
  final String? title;
  final bool clearTitle;
  final String? narrative;
  final bool clearNarrative;
  final String? emotionTone;
  final bool clearEmotionTone;
  final DreamCaptureMode? captureMode;
  final bool? hasLocalAudio;
  final bool? wbtbUsed;
  final bool? nightRitualCompleted;
  final bool? mildIntentionUsed;

  Map<String, dynamic> toJson() => {
    if (dreamDate != null) 'dreamDate': dreamDate,
    if (recallLevel != null) 'recallLevel': recallLevel!.wire,
    if (lucidityLevel != null) 'lucidityLevel': lucidityLevel!.wire,
    if (practiceStage != null) 'practiceStage': practiceStage!.wire,
    if (dreamSigns != null)
      'dreamSigns': dreamSigns!.map((e) => e.toJson()).toList(),
    if (clearTitle) 'title': null else if (title != null) 'title': title,
    if (clearNarrative)
      'narrative': null
    else if (narrative != null)
      'narrative': narrative,
    if (clearEmotionTone)
      'emotionTone': null
    else if (emotionTone != null)
      'emotionTone': emotionTone,
    if (captureMode != null) 'captureMode': captureMode!.wire,
    if (hasLocalAudio != null) 'hasLocalAudio': hasLocalAudio,
    if (wbtbUsed != null) 'wbtbUsed': wbtbUsed,
    if (nightRitualCompleted != null)
      'nightRitualCompleted': nightRitualCompleted,
    if (mildIntentionUsed != null) 'mildIntentionUsed': mildIntentionUsed,
  };

  @override
  String toString() =>
      'UpdateDreamYogaEntryInput(dreamDate: $dreamDate, recall: ${recallLevel?.wire}, lucidity: ${lucidityLevel?.wire})';
}

@immutable
class DreamYogaEntriesPage extends Equatable {
  const DreamYogaEntriesPage({required this.items, this.nextCursor});

  final List<DreamYogaEntry> items;
  final String? nextCursor;

  factory DreamYogaEntriesPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] ?? json['entries'] ?? json['results'];
    return DreamYogaEntriesPage(
      items: jsonObjectList(rawItems).map(DreamYogaEntry.fromJson).toList(),
      nextCursor: jsonNonEmptyString(json['nextCursor']),
    );
  }

  @override
  List<Object?> get props => [items, nextCursor];
}

@immutable
class DreamYogaVerifyIdsResult extends Equatable {
  const DreamYogaVerifyIdsResult({
    required this.ownedIds,
    required this.missingIds,
  });

  final List<String> ownedIds;
  final List<String> missingIds;

  factory DreamYogaVerifyIdsResult.fromJson(Map<String, dynamic> json) {
    List<String> parseIds(Object? raw) {
      if (raw is! List) return const [];
      return raw
          .map((e) => e?.toString().trim().toLowerCase() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return DreamYogaVerifyIdsResult(
      ownedIds: parseIds(json['ownedIds']),
      missingIds: parseIds(json['missingIds']),
    );
  }

  @override
  List<Object?> get props => [ownedIds, missingIds];
}

@immutable
class DreamProspectiveTarget extends Equatable {
  const DreamProspectiveTarget({
    required this.id,
    required this.text,
    required this.status,
    this.hitAt,
  });

  final String id;
  final String text;
  final DreamProspectiveTargetStatus status;
  final DateTime? hitAt;

  factory DreamProspectiveTarget.fromJson(Map<String, dynamic> json) {
    return DreamProspectiveTarget(
      id: jsonNonEmptyString(json['id']) ?? '',
      text: jsonNonEmptyString(json['text']) ?? '',
      status: DreamProspectiveTargetStatus.fromWire(json['status']),
      hitAt: jsonDate(json['hitAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'status': status.wire,
    'hitAt': hitAt?.toUtc().toIso8601String(),
  };

  DreamProspectiveTarget copyWith({
    DreamProspectiveTargetStatus? status,
    DateTime? hitAt,
    bool clearHitAt = false,
  }) {
    return DreamProspectiveTarget(
      id: id,
      text: text,
      status: status ?? this.status,
      hitAt: clearHitAt ? null : (hitAt ?? this.hitAt),
    );
  }

  @override
  List<Object?> get props => [id, text, status, hitAt];
}

@immutable
class DreamMergedHistoryChunk extends Equatable {
  const DreamMergedHistoryChunk({
    required this.sourcePoolVersion,
    required this.targets,
  });

  final int sourcePoolVersion;
  final List<DreamProspectiveTarget> targets;

  factory DreamMergedHistoryChunk.fromJson(Map<String, dynamic> json) {
    return DreamMergedHistoryChunk(
      sourcePoolVersion: _jsonInt(json['sourcePoolVersion'], fallback: 1),
      targets: jsonObjectList(
        json['targets'],
      ).map(DreamProspectiveTarget.fromJson).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'sourcePoolVersion': sourcePoolVersion,
    'targets': targets.map((e) => e.toJson()).toList(),
  };

  @override
  List<Object?> get props => [sourcePoolVersion, targets];
}

@immutable
class DreamYogaProspectiveDay extends Equatable {
  const DreamYogaProspectiveDay({
    required this.id,
    required this.practiceDate,
    required this.poolVersion,
    required this.revision,
    required this.targets,
    required this.mergedHistory,
    required this.daytimeChecksCount,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String practiceDate;
  final int poolVersion;
  final int revision;
  final List<DreamProspectiveTarget> targets;
  final List<DreamMergedHistoryChunk> mergedHistory;
  final int daytimeChecksCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory DreamYogaProspectiveDay.fromJson(Map<String, dynamic> json) {
    final createdAt = jsonDate(json['createdAt']) ?? DateTime.now().toUtc();
    final updatedAt = jsonDate(json['updatedAt']) ?? createdAt;
    return DreamYogaProspectiveDay(
      id: jsonNonEmptyString(json['id']) ?? '',
      practiceDate: jsonNonEmptyString(json['practiceDate']) ?? '',
      poolVersion: _jsonInt(json['poolVersion'], fallback: 1),
      revision: _jsonInt(json['revision'], fallback: 1),
      targets: jsonObjectList(
        json['targets'],
      ).map(DreamProspectiveTarget.fromJson).toList(),
      mergedHistory: jsonObjectList(
        json['mergedHistory'],
      ).map(DreamMergedHistoryChunk.fromJson).toList(),
      daytimeChecksCount: _jsonInt(json['daytimeChecksCount'], fallback: 0),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'practiceDate': practiceDate,
    'poolVersion': poolVersion,
    'revision': revision,
    'targets': targets.map((e) => e.toJson()).toList(),
    'mergedHistory': mergedHistory.map((e) => e.toJson()).toList(),
    'daytimeChecksCount': daytimeChecksCount,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [
    id,
    practiceDate,
    poolVersion,
    revision,
    targets,
    mergedHistory,
    daytimeChecksCount,
    createdAt,
    updatedAt,
  ];
}

@immutable
class ReplaceDreamProspectiveTargetInput {
  const ReplaceDreamProspectiveTargetInput({
    required this.id,
    required this.status,
    this.hitAt,
  });

  final String id;
  final DreamProspectiveTargetStatus status;
  final DateTime? hitAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status.wire,
    if (hitAt != null) 'hitAt': hitAt!.toUtc().toIso8601String(),
  };
}

@immutable
class ReplaceDreamProspectiveDayInput {
  const ReplaceDreamProspectiveDayInput({
    required this.poolVersion,
    required this.expectedRevision,
    required this.targets,
  });

  final int poolVersion;
  final int expectedRevision;
  final List<ReplaceDreamProspectiveTargetInput> targets;

  Map<String, dynamic> toJson() => {
    'poolVersion': poolVersion,
    'expectedRevision': expectedRevision,
    'targets': targets.map((e) => e.toJson()).toList(),
  };
}

@immutable
class DreamYogaNightSession extends Equatable {
  const DreamYogaNightSession({
    required this.id,
    required this.practiceDate,
    required this.stepsCompleted,
    this.focusDreamSignLabel,
    required this.mildAffirmationSet,
    required this.dedicationCompleted,
    required this.wbtbPlanned,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String practiceDate;
  final List<String> stepsCompleted;
  final String? focusDreamSignLabel;
  final bool mildAffirmationSet;
  final bool dedicationCompleted;
  final bool wbtbPlanned;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory DreamYogaNightSession.fromJson(Map<String, dynamic> json) {
    final createdAt = jsonDate(json['createdAt']) ?? DateTime.now().toUtc();
    final updatedAt = jsonDate(json['updatedAt']) ?? createdAt;
    final stepsRaw = json['stepsCompleted'];
    final steps = stepsRaw is List
        ? stepsRaw
              .map((e) => e?.toString().trim() ?? '')
              .where((e) => e.isNotEmpty)
              .toList()
        : const <String>[];
    return DreamYogaNightSession(
      id: jsonNonEmptyString(json['id']) ?? '',
      practiceDate: jsonNonEmptyString(json['practiceDate']) ?? '',
      stepsCompleted: steps,
      focusDreamSignLabel: jsonNonEmptyString(json['focusDreamSignLabel']),
      mildAffirmationSet: jsonBool(json['mildAffirmationSet']),
      dedicationCompleted: jsonBool(json['dedicationCompleted']),
      wbtbPlanned: jsonBool(json['wbtbPlanned']),
      completedAt: jsonDate(json['completedAt']),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'practiceDate': practiceDate,
    'stepsCompleted': stepsCompleted,
    'focusDreamSignLabel': focusDreamSignLabel,
    'mildAffirmationSet': mildAffirmationSet,
    'dedicationCompleted': dedicationCompleted,
    'wbtbPlanned': wbtbPlanned,
    'completedAt': completedAt?.toUtc().toIso8601String(),
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  // PRIVACY: Omit focusDreamSignLabel from toString().
  @override
  String toString() =>
      'DreamYogaNightSession(id: $id, practiceDate: $practiceDate, stepsCount: ${stepsCompleted.length}, wbtbPlanned: $wbtbPlanned)';

  @override
  List<Object?> get props => [
    id,
    practiceDate,
    stepsCompleted,
    focusDreamSignLabel,
    mildAffirmationSet,
    dedicationCompleted,
    wbtbPlanned,
    completedAt,
    createdAt,
    updatedAt,
  ];
}

@immutable
class UpsertDreamYogaNightSessionInput {
  const UpsertDreamYogaNightSessionInput({
    this.stepsCompleted,
    this.focusDreamSignLabel,
    this.clearFocusDreamSignLabel = false,
    this.mildAffirmationSet,
    this.dedicationCompleted,
    this.wbtbPlanned,
    this.completedAt,
    this.clearCompletedAt = false,
  });

  final List<String>? stepsCompleted;
  final String? focusDreamSignLabel;
  final bool clearFocusDreamSignLabel;
  final bool? mildAffirmationSet;
  final bool? dedicationCompleted;
  final bool? wbtbPlanned;
  final DateTime? completedAt;
  final bool clearCompletedAt;

  Map<String, dynamic> toJson() => {
    if (stepsCompleted != null) 'stepsCompleted': stepsCompleted,
    if (clearFocusDreamSignLabel)
      'focusDreamSignLabel': null
    else if (focusDreamSignLabel != null)
      'focusDreamSignLabel': focusDreamSignLabel,
    if (mildAffirmationSet != null) 'mildAffirmationSet': mildAffirmationSet,
    if (dedicationCompleted != null) 'dedicationCompleted': dedicationCompleted,
    if (wbtbPlanned != null) 'wbtbPlanned': wbtbPlanned,
    if (clearCompletedAt)
      'completedAt': null
    else if (completedAt != null)
      'completedAt': completedAt!.toUtc().toIso8601String(),
  };

  @override
  String toString() =>
      'UpsertDreamYogaNightSessionInput(stepsCount: ${stepsCompleted?.length}, wbtbPlanned: $wbtbPlanned)';
}

@immutable
class DreamYogaUserSettings extends Equatable {
  const DreamYogaUserSettings({
    required this.daytimeCuesEnabled,
    required this.daytimeCuesPerDay,
    required this.daytimeWindowStartHour,
    required this.daytimeWindowEndHour,
    this.morningReminderTime,
    this.nightReminderTime,
    required this.wbtbOptIn,
    required this.wbtbDelayMinutes,
    this.wbtbSafetyAcknowledgedAt,
    required this.ultraDarkAmberMode,
    required this.preferredCaptureMode,
    required this.timezone,
    this.createdAt,
    this.updatedAt,
  });

  final bool daytimeCuesEnabled;
  final int daytimeCuesPerDay;
  final int daytimeWindowStartHour;
  final int daytimeWindowEndHour;
  final String? morningReminderTime;
  final String? nightReminderTime;
  final bool wbtbOptIn;
  final int wbtbDelayMinutes;
  final DateTime? wbtbSafetyAcknowledgedAt;
  final bool ultraDarkAmberMode;
  final DreamCaptureMode preferredCaptureMode;
  final String timezone;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory DreamYogaUserSettings.fromJson(Map<String, dynamic> json) {
    return DreamYogaUserSettings(
      daytimeCuesEnabled: jsonBool(json['daytimeCuesEnabled']),
      daytimeCuesPerDay: _jsonInt(json['daytimeCuesPerDay'], fallback: 4),
      daytimeWindowStartHour: _jsonInt(
        json['daytimeWindowStartHour'],
        fallback: 9,
      ),
      daytimeWindowEndHour: _jsonInt(
        json['daytimeWindowEndHour'],
        fallback: 21,
      ),
      morningReminderTime: jsonNonEmptyString(json['morningReminderTime']),
      nightReminderTime: jsonNonEmptyString(json['nightReminderTime']),
      wbtbOptIn: jsonBool(json['wbtbOptIn']),
      wbtbDelayMinutes: _jsonInt(json['wbtbDelayMinutes'], fallback: 300),
      wbtbSafetyAcknowledgedAt: jsonDate(json['wbtbSafetyAcknowledgedAt']),
      ultraDarkAmberMode: json.containsKey('ultraDarkAmberMode')
          ? jsonBool(json['ultraDarkAmberMode'])
          : true,
      preferredCaptureMode: DreamCaptureMode.fromWire(
        json['preferredCaptureMode'],
      ),
      timezone: jsonNonEmptyString(json['timezone']) ?? 'America/Mexico_City',
      createdAt: jsonDate(json['createdAt']),
      updatedAt: jsonDate(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'daytimeCuesEnabled': daytimeCuesEnabled,
    'daytimeCuesPerDay': daytimeCuesPerDay,
    'daytimeWindowStartHour': daytimeWindowStartHour,
    'daytimeWindowEndHour': daytimeWindowEndHour,
    'morningReminderTime': morningReminderTime,
    'nightReminderTime': nightReminderTime,
    'wbtbOptIn': wbtbOptIn,
    'wbtbDelayMinutes': wbtbDelayMinutes,
    'wbtbSafetyAcknowledgedAt': wbtbSafetyAcknowledgedAt
        ?.toUtc()
        .toIso8601String(),
    'ultraDarkAmberMode': ultraDarkAmberMode,
    'preferredCaptureMode': preferredCaptureMode.wire,
    'timezone': timezone,
    if (createdAt != null) 'createdAt': createdAt!.toUtc().toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [
    daytimeCuesEnabled,
    daytimeCuesPerDay,
    daytimeWindowStartHour,
    daytimeWindowEndHour,
    morningReminderTime,
    nightReminderTime,
    wbtbOptIn,
    wbtbDelayMinutes,
    wbtbSafetyAcknowledgedAt,
    ultraDarkAmberMode,
    preferredCaptureMode,
    timezone,
    createdAt,
    updatedAt,
  ];
}

@immutable
class UpdateDreamYogaUserSettingsInput {
  const UpdateDreamYogaUserSettingsInput({
    this.daytimeCuesEnabled,
    this.daytimeCuesPerDay,
    this.daytimeWindowStartHour,
    this.daytimeWindowEndHour,
    this.morningReminderTime,
    this.clearMorningReminderTime = false,
    this.nightReminderTime,
    this.clearNightReminderTime = false,
    this.wbtbOptIn,
    this.wbtbDelayMinutes,
    this.wbtbSafetyAcknowledgedAt,
    this.clearWbtbSafetyAcknowledgedAt = false,
    this.ultraDarkAmberMode,
    this.preferredCaptureMode,
    this.timezone,
  });

  final bool? daytimeCuesEnabled;
  final int? daytimeCuesPerDay;
  final int? daytimeWindowStartHour;
  final int? daytimeWindowEndHour;
  final String? morningReminderTime;
  final bool clearMorningReminderTime;
  final String? nightReminderTime;
  final bool clearNightReminderTime;
  final bool? wbtbOptIn;
  final int? wbtbDelayMinutes;
  final DateTime? wbtbSafetyAcknowledgedAt;
  final bool clearWbtbSafetyAcknowledgedAt;
  final bool? ultraDarkAmberMode;
  final DreamCaptureMode? preferredCaptureMode;
  final String? timezone;

  Map<String, dynamic> toJson() => {
    if (daytimeCuesEnabled != null) 'daytimeCuesEnabled': daytimeCuesEnabled,
    if (daytimeCuesPerDay != null) 'daytimeCuesPerDay': daytimeCuesPerDay,
    if (daytimeWindowStartHour != null)
      'daytimeWindowStartHour': daytimeWindowStartHour,
    if (daytimeWindowEndHour != null)
      'daytimeWindowEndHour': daytimeWindowEndHour,
    if (clearMorningReminderTime)
      'morningReminderTime': null
    else if (morningReminderTime != null)
      'morningReminderTime': morningReminderTime,
    if (clearNightReminderTime)
      'nightReminderTime': null
    else if (nightReminderTime != null)
      'nightReminderTime': nightReminderTime,
    if (wbtbOptIn != null) 'wbtbOptIn': wbtbOptIn,
    if (wbtbDelayMinutes != null) 'wbtbDelayMinutes': wbtbDelayMinutes,
    if (clearWbtbSafetyAcknowledgedAt)
      'wbtbSafetyAcknowledgedAt': null
    else if (wbtbSafetyAcknowledgedAt != null)
      'wbtbSafetyAcknowledgedAt': wbtbSafetyAcknowledgedAt!
          .toUtc()
          .toIso8601String(),
    if (ultraDarkAmberMode != null) 'ultraDarkAmberMode': ultraDarkAmberMode,
    if (preferredCaptureMode != null)
      'preferredCaptureMode': preferredCaptureMode!.wire,
    if (timezone != null) 'timezone': timezone,
  };
}

@immutable
class DreamTopSign extends Equatable {
  const DreamTopSign({
    required this.category,
    required this.label,
    required this.slug,
    required this.count,
  });

  final DreamSignCategory category;
  final String label;
  final String slug;
  final int count;

  factory DreamTopSign.fromJson(Map<String, dynamic> json) {
    final label = jsonNonEmptyString(json['label']) ?? '';
    return DreamTopSign(
      category: DreamSignCategory.fromWire(json['category']),
      label: label,
      slug: jsonNonEmptyString(json['slug']) ?? slugifyDreamSign(label),
      count: _jsonInt(json['count'], fallback: 1),
    );
  }

  Map<String, dynamic> toJson() => {
    'category': category.wire,
    'label': label,
    'slug': slug,
    'count': count,
  };

  @override
  String toString() =>
      'DreamTopSign(category: ${category.wire}, count: $count)';

  @override
  List<Object?> get props => [category, label, slug, count];
}

@immutable
class DreamYogaPatternsSummary extends Equatable {
  const DreamYogaPatternsSummary({
    required this.windowDays,
    required this.totalEntries,
    required this.recalledEntries,
    required this.recallRatePct,
    required this.lucidCount,
    required this.preLucidCount,
    required this.clearLightCount,
    required this.currentRecallStreakDays,
    required this.totalDaytimeChecks,
    required this.categoryCounts,
    required this.topDreamSigns,
    this.suggestedMildSign,
    required this.prospectiveTotalTargets,
    required this.prospectiveHitTargets,
    required this.prospectiveHitRatePct,
    required this.stageDistribution,
  });

  final int windowDays;
  final int totalEntries;
  final int recalledEntries;
  final double recallRatePct;
  final int lucidCount;
  final int preLucidCount;
  final int clearLightCount;

  /// Cantidad de sueños registrados como no lúcidos en la ventana.
  int get nonLucidCount {
    final remainder =
        totalEntries - lucidCount - preLucidCount - clearLightCount;
    return remainder < 0 ? 0 : remainder;
  }
  final int currentRecallStreakDays;
  final int totalDaytimeChecks;
  final Map<DreamSignCategory, int> categoryCounts;
  final List<DreamTopSign> topDreamSigns;
  final DreamTopSign? suggestedMildSign;
  final int prospectiveTotalTargets;
  final int prospectiveHitTargets;
  final double prospectiveHitRatePct;
  final Map<DreamPracticeStage, int> stageDistribution;

  factory DreamYogaPatternsSummary.fromJson(Map<String, dynamic> json) {
    final catRaw = json['categoryCounts'] is Map
        ? Map<String, dynamic>.from(json['categoryCounts'] as Map)
        : const <String, dynamic>{};
    final stageRaw = json['stageDistribution'] is Map
        ? Map<String, dynamic>.from(json['stageDistribution'] as Map)
        : const <String, dynamic>{};
    final suggestedRaw = json['suggestedMildSign'];

    return DreamYogaPatternsSummary(
      windowDays: _jsonInt(json['windowDays'], fallback: 30),
      totalEntries: _jsonInt(json['totalEntries']),
      recalledEntries: _jsonInt(json['recalledEntries']),
      recallRatePct: _jsonDouble(json['recallRatePct']),
      lucidCount: _jsonInt(json['lucidCount']),
      preLucidCount: _jsonInt(json['preLucidCount']),
      clearLightCount: _jsonInt(json['clearLightCount']),
      currentRecallStreakDays: _jsonInt(json['currentRecallStreakDays']),
      totalDaytimeChecks: _jsonInt(json['totalDaytimeChecks']),
      categoryCounts: {
        for (final category in DreamSignCategory.values)
          category: _jsonInt(catRaw[category.wire]),
      },
      topDreamSigns: jsonObjectList(
        json['topDreamSigns'],
      ).map(DreamTopSign.fromJson).toList(),
      suggestedMildSign: suggestedRaw is Map
          ? DreamTopSign.fromJson(Map<String, dynamic>.from(suggestedRaw))
          : null,
      prospectiveTotalTargets: _jsonInt(json['prospectiveTotalTargets']),
      prospectiveHitTargets: _jsonInt(json['prospectiveHitTargets']),
      prospectiveHitRatePct: _jsonDouble(json['prospectiveHitRatePct']),
      stageDistribution: {
        for (final stage in DreamPracticeStage.values)
          stage: _jsonInt(stageRaw[stage.wire]),
      },
    );
  }

  @override
  List<Object?> get props => [
    windowDays,
    totalEntries,
    recalledEntries,
    recallRatePct,
    lucidCount,
    preLucidCount,
    clearLightCount,
    currentRecallStreakDays,
    totalDaytimeChecks,
    categoryCounts,
    topDreamSigns,
    suggestedMildSign,
    prospectiveTotalTargets,
    prospectiveHitTargets,
    prospectiveHitRatePct,
    stageDistribution,
  ];
}
