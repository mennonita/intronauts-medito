import 'package:medito/models/community/community_json.dart';

int _jsonInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

List<String> _jsonStringList(Object? value) {
  if (value is! List) return const <String>[];
  return value
      .whereType<String>()
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList();
}

/// Summary card model for a guided journey from `GET /medito/v1/journeys`.
class JourneySummary {
  const JourneySummary({
    required this.id,
    required this.slug,
    required this.title,
    this.summary,
    this.description,
    this.access = 'free',
    this.stepCount = 0,
    this.enrolled = false,
    this.completedStepsCount = 0,
    this.status = 'not_started',
    this.coverUrl,
  });

  final String id;
  final String slug;
  final String title;
  final String? summary;
  final String? description;
  final String access;
  final int stepCount;
  final bool enrolled;
  final int completedStepsCount;
  final String status;
  final String? coverUrl;

  bool get isCompleted =>
      status == 'completed' || (stepCount > 0 && completedStepsCount >= stepCount);

  double get progress {
    if (stepCount <= 0) return 0.0;
    return (completedStepsCount / stepCount).clamp(0.0, 1.0);
  }

  JourneySummary copyWith({
    String? id,
    String? slug,
    String? title,
    String? summary,
    String? description,
    String? access,
    int? stepCount,
    bool? enrolled,
    int? completedStepsCount,
    String? status,
    String? coverUrl,
  }) {
    return JourneySummary(
      id: id ?? this.id,
      slug: slug ?? this.slug,
      title: title ?? this.title,
      summary: summary ?? this.summary,
      description: description ?? this.description,
      access: access ?? this.access,
      stepCount: stepCount ?? this.stepCount,
      enrolled: enrolled ?? this.enrolled,
      completedStepsCount: completedStepsCount ?? this.completedStepsCount,
      status: status ?? this.status,
      coverUrl: coverUrl ?? this.coverUrl,
    );
  }

  static JourneySummary? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final title = jsonNonEmptyString(json['title']);
    if (id == null || title == null) return null;

    final slug = jsonNonEmptyString(json['slug']) ?? id;
    final stepCount = _jsonInt(json['stepCount']).clamp(0, 100000);
    final completedStepsCount = _jsonInt(
      json['completedStepsCount'],
    ).clamp(0, 100000);
    final status = jsonNonEmptyString(json['status']) ?? 'not_started';
    final enrolled =
        jsonBool(json['enrolled']) ||
        status == 'active' ||
        status == 'in_progress' ||
        status == 'completed';

    return JourneySummary(
      id: id,
      slug: slug,
      title: title,
      summary: jsonNonEmptyString(json['summary']),
      description: jsonNonEmptyString(json['description']),
      access: jsonNonEmptyString(json['access']) ?? 'free',
      stepCount: stepCount,
      enrolled: enrolled,
      completedStepsCount: completedStepsCount,
      status: status,
      coverUrl: jsonNonEmptyString(json['coverUrl']),
    );
  }

  static List<JourneySummary> listFromJson(Object? raw) {
    return jsonObjectList(
      raw,
    ).map(tryParse).whereType<JourneySummary>().toList();
  }

  @override
  bool operator ==(Object other) =>
      other is JourneySummary &&
      other.id == id &&
      other.slug == slug &&
      other.title == title &&
      other.summary == summary &&
      other.description == description &&
      other.access == access &&
      other.stepCount == stepCount &&
      other.enrolled == enrolled &&
      other.completedStepsCount == completedStepsCount &&
      other.status == status &&
      other.coverUrl == coverUrl;

  @override
  int get hashCode => Object.hash(
    id,
    slug,
    title,
    summary,
    description,
    access,
    stepCount,
    enrolled,
    completedStepsCount,
    status,
    coverUrl,
  );
}

/// Ordered step within a guided journey.
class JourneyStep {
  const JourneyStep({
    required this.id,
    required this.order,
    required this.title,
    this.kind = 'content',
    this.summary,
    this.instructions,
    this.prompt,
    this.contentType,
    this.contentId,
    this.required = true,
    this.completed = false,
  });

  final String id;
  final int order;
  final String kind;
  final String title;
  final String? summary;
  final String? instructions;
  final String? prompt;
  final String? contentType;
  final String? contentId;
  final bool required;
  final bool completed;

  JourneyStep copyWith({
    String? id,
    int? order,
    String? kind,
    String? title,
    String? summary,
    String? instructions,
    String? prompt,
    String? contentType,
    String? contentId,
    bool? required,
    bool? completed,
  }) {
    return JourneyStep(
      id: id ?? this.id,
      order: order ?? this.order,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      summary: summary ?? this.summary,
      instructions: instructions ?? this.instructions,
      prompt: prompt ?? this.prompt,
      contentType: contentType ?? this.contentType,
      contentId: contentId ?? this.contentId,
      required: required ?? this.required,
      completed: completed ?? this.completed,
    );
  }

  static JourneyStep? tryParse(
    Map<String, dynamic> json, {
    Set<String> completedIds = const <String>{},
  }) {
    final id = jsonNonEmptyString(json['id']);
    final title = jsonNonEmptyString(json['title']);
    if (id == null || title == null) return null;

    return JourneyStep(
      id: id,
      order: _jsonInt(json['order'], fallback: 0),
      kind: jsonNonEmptyString(json['kind']) ?? 'content',
      title: title,
      summary: jsonNonEmptyString(json['summary']),
      instructions: jsonNonEmptyString(json['instructions']),
      prompt: jsonNonEmptyString(json['prompt']),
      contentType: jsonNonEmptyString(json['contentType']),
      contentId: jsonNonEmptyString(json['contentId']),
      required: json.containsKey('required') ? jsonBool(json['required']) : true,
      completed: jsonBool(json['completed']) || completedIds.contains(id),
    );
  }

  static List<JourneyStep> listFromJson(
    Object? raw, {
    Set<String> completedIds = const <String>{},
  }) {
    final steps = jsonObjectList(raw)
        .map((item) => tryParse(item, completedIds: completedIds))
        .whereType<JourneyStep>()
        .toList();
    steps.sort((a, b) => a.order.compareTo(b.order));
    return steps;
  }

  @override
  bool operator ==(Object other) =>
      other is JourneyStep &&
      other.id == id &&
      other.order == order &&
      other.title == title &&
      other.summary == summary &&
      other.contentId == contentId &&
      other.required == required &&
      other.completed == completed;

  @override
  int get hashCode =>
      Object.hash(id, order, title, summary, contentId, required, completed);
}

/// Full detail model from `GET /medito/v1/journeys/:id`.
class JourneyDetail {
  const JourneyDetail({
    required this.id,
    required this.slug,
    required this.title,
    this.summary,
    this.description,
    this.access = 'free',
    this.coverUrl,
    this.enrolled = false,
    this.status = 'not_started',
    this.completedStepIds = const <String>[],
    this.steps = const <JourneyStep>[],
  });

  final String id;
  final String slug;
  final String title;
  final String? summary;
  final String? description;
  final String access;
  final String? coverUrl;
  final bool enrolled;
  final String status;
  final List<String> completedStepIds;
  final List<JourneyStep> steps;

  bool isStepCompleted(JourneyStep step) =>
      step.completed || completedStepIds.contains(step.id);

  int get totalSteps => steps.length;

  int get completedStepsCount => steps.where(isStepCompleted).length;

  bool get isCompleted =>
      status == 'completed' ||
      (steps.isNotEmpty && completedStepsCount >= steps.length);

  double get progress {
    if (steps.isEmpty) return 0.0;
    return (completedStepsCount / steps.length).clamp(0.0, 1.0);
  }

  JourneyDetail copyWith({
    String? id,
    String? slug,
    String? title,
    String? summary,
    String? description,
    String? access,
    String? coverUrl,
    bool? enrolled,
    String? status,
    List<String>? completedStepIds,
    List<JourneyStep>? steps,
  }) {
    return JourneyDetail(
      id: id ?? this.id,
      slug: slug ?? this.slug,
      title: title ?? this.title,
      summary: summary ?? this.summary,
      description: description ?? this.description,
      access: access ?? this.access,
      coverUrl: coverUrl ?? this.coverUrl,
      enrolled: enrolled ?? this.enrolled,
      status: status ?? this.status,
      completedStepIds: completedStepIds ?? this.completedStepIds,
      steps: steps ?? this.steps,
    );
  }

  static JourneyDetail? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final title = jsonNonEmptyString(json['title']);
    if (id == null || title == null) return null;

    final slug = jsonNonEmptyString(json['slug']) ?? id;
    final completedIds = _jsonStringList(json['completedStepIds']);
    final steps = JourneyStep.listFromJson(
      json['steps'],
      completedIds: completedIds.toSet(),
    );
    final mergedCompletedIds = <String>{
      ...completedIds,
      for (final step in steps)
        if (step.completed) step.id,
    }.toList();
    final status = jsonNonEmptyString(json['status']) ?? 'not_started';
    final enrolled =
        jsonBool(json['enrolled']) ||
        status == 'active' ||
        status == 'in_progress' ||
        status == 'completed';

    return JourneyDetail(
      id: id,
      slug: slug,
      title: title,
      summary: jsonNonEmptyString(json['summary']),
      description: jsonNonEmptyString(json['description']),
      access: jsonNonEmptyString(json['access']) ?? 'free',
      coverUrl: jsonNonEmptyString(json['coverUrl']),
      enrolled: enrolled,
      status: status,
      completedStepIds: mergedCompletedIds,
      steps: steps,
    );
  }
}

/// Response model for `POST /medito/v1/journeys/:id/enroll`.
class JourneyEnrollmentResult {
  const JourneyEnrollmentResult({
    this.enrolled = true,
    this.status = 'active',
  });

  final bool enrolled;
  final String status;

  static JourneyEnrollmentResult fromJson(Map<String, dynamic> json) {
    final raw = json['enrollment'] is Map
        ? Map<String, dynamic>.from(json['enrollment'] as Map)
        : json;
    final status = jsonNonEmptyString(raw['status']) ?? 'active';
    final enrolled = raw.containsKey('enrolled')
        ? jsonBool(raw['enrolled'])
        : true;
    return JourneyEnrollmentResult(enrolled: enrolled, status: status);
  }
}

/// Response model for `POST /medito/v1/journeys/:id/steps/:stepId/complete`.
class JourneyStepCompletionResult {
  const JourneyStepCompletionResult({
    required this.stepId,
    this.completed = true,
    this.journeyStatus,
    this.completedStepIds,
    this.completedStepsCount,
    this.totalSteps,
    this.journeyCompleted,
  });

  final String stepId;
  final bool completed;
  final String? journeyStatus;
  final List<String>? completedStepIds;
  final int? completedStepsCount;
  final int? totalSteps;
  final bool? journeyCompleted;

  static JourneyStepCompletionResult fromJson(
    Map<String, dynamic> json, {
    required String fallbackStepId,
  }) {
    final raw = json['completion'] is Map
        ? Map<String, dynamic>.from(json['completion'] as Map)
        : json;
    final stepId = jsonNonEmptyString(raw['stepId']) ?? fallbackStepId;
    final completed = raw.containsKey('completed')
        ? jsonBool(raw['completed'])
        : true;
    final journeyCompleted = raw.containsKey('journeyCompleted')
        ? jsonBool(raw['journeyCompleted'])
        : null;
    final journeyStatus =
        jsonNonEmptyString(raw['journeyStatus']) ??
        jsonNonEmptyString(raw['status']) ??
        jsonNonEmptyString(json['status']) ??
        (journeyCompleted == true ? 'completed' : null);
    final completedStepIds = raw['completedStepIds'] is List
        ? _jsonStringList(raw['completedStepIds'])
        : json['completedStepIds'] is List
        ? _jsonStringList(json['completedStepIds'])
        : null;
    final completedStepsCount = raw.containsKey('completedStepsCount')
        ? _jsonInt(raw['completedStepsCount'])
        : null;
    final totalSteps = raw.containsKey('totalSteps')
        ? _jsonInt(raw['totalSteps'])
        : null;

    return JourneyStepCompletionResult(
      stepId: stepId,
      completed: completed,
      journeyStatus: journeyStatus,
      completedStepIds: completedStepIds,
      completedStepsCount: completedStepsCount,
      totalSteps: totalSteps,
      journeyCompleted: journeyCompleted,
    );
  }
}
