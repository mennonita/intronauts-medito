import 'package:medito/models/community/community_json.dart';

int _jsonInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? fallback;
  return fallback;
}

/// Supported contemplative entry types for the private practice journal.
enum JournalEntryType {
  practice('practice'),
  dream('dream'),
  reflection('reflection');

  const JournalEntryType(this.wire);

  final String wire;

  static JournalEntryType parse(Object? raw) {
    switch (raw) {
      case 'dream':
        return JournalEntryType.dream;
      case 'reflection':
        return JournalEntryType.reflection;
      default:
        return JournalEntryType.practice;
    }
  }
}

/// Private practice or dream journal entry.
///
/// Privacy: [toString] intentionally omits [title] and [body] so sensitive
/// personal reflections are never leaked into crash or debug logs.
class PracticeJournalEntry {
  const PracticeJournalEntry({
    required this.id,
    required this.entryType,
    this.title,
    required this.body,
    this.moodTag,
    this.practiceDate,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final JournalEntryType entryType;
  final String? title;
  final String body;
  final String? moodTag;
  final String? practiceDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  DateTime? get sortTimestamp =>
      createdAt ??
      updatedAt ??
      (practiceDate != null ? DateTime.tryParse(practiceDate!) : null);

  PracticeJournalEntry copyWith({
    String? id,
    JournalEntryType? entryType,
    String? title,
    String? body,
    String? moodTag,
    String? practiceDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PracticeJournalEntry(
      id: id ?? this.id,
      entryType: entryType ?? this.entryType,
      title: title ?? this.title,
      body: body ?? this.body,
      moodTag: moodTag ?? this.moodTag,
      practiceDate: practiceDate ?? this.practiceDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static PracticeJournalEntry? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    final body = jsonNonEmptyString(json['body']);
    if (id == null || body == null) return null;

    return PracticeJournalEntry(
      id: id,
      entryType: JournalEntryType.parse(json['entryType']),
      title: jsonNonEmptyString(json['title']),
      body: body,
      moodTag: jsonNonEmptyString(json['moodTag']),
      practiceDate: jsonNonEmptyString(json['practiceDate']),
      createdAt: jsonDate(json['createdAt']),
      updatedAt: jsonDate(json['updatedAt']),
    );
  }

  static List<PracticeJournalEntry> listFromJson(Object? raw) {
    final entries = jsonObjectList(
      raw,
    ).map(tryParse).whereType<PracticeJournalEntry>().toList();
    entries.sort((a, b) {
      final aTime = a.sortTimestamp;
      final bTime = b.sortTimestamp;
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return bTime.compareTo(aTime);
    });
    return entries;
  }

  @override
  String toString() =>
      'PracticeJournalEntry(id: $id, entryType: ${entryType.wire})';

  @override
  bool operator ==(Object other) =>
      other is PracticeJournalEntry &&
      other.id == id &&
      other.entryType == entryType &&
      other.title == title &&
      other.body == body &&
      other.moodTag == moodTag &&
      other.practiceDate == practiceDate &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    entryType,
    title,
    body,
    moodTag,
    practiceDate,
    createdAt,
    updatedAt,
  );
}

/// Summary statistics from `GET /medito/v1/journal/summary`.
class PracticeJournalSummary {
  const PracticeJournalSummary({
    this.totalEntries = 0,
    this.entriesLast7Days = 0,
    this.lastEntryAt,
  });

  static const empty = PracticeJournalSummary();

  final int totalEntries;
  final int entriesLast7Days;
  final DateTime? lastEntryAt;

  PracticeJournalSummary copyWith({
    int? totalEntries,
    int? entriesLast7Days,
    DateTime? lastEntryAt,
  }) {
    return PracticeJournalSummary(
      totalEntries: totalEntries ?? this.totalEntries,
      entriesLast7Days: entriesLast7Days ?? this.entriesLast7Days,
      lastEntryAt: lastEntryAt ?? this.lastEntryAt,
    );
  }

  static PracticeJournalSummary fromJson(Map<String, dynamic> json) {
    final raw = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'] as Map)
        : json;
    return PracticeJournalSummary(
      totalEntries: _jsonInt(raw['totalEntries']).clamp(0, 1000000),
      entriesLast7Days: _jsonInt(raw['entriesLast7Days']).clamp(0, 1000000),
      lastEntryAt: jsonDate(raw['lastEntryAt']),
    );
  }

  static PracticeJournalSummary derivedFromEntries(
    List<PracticeJournalEntry> entries,
  ) {
    final cutoff = DateTime.now().toUtc().subtract(const Duration(days: 7));
    DateTime? latest;
    var recentCount = 0;
    for (final entry in entries) {
      final ts = entry.sortTimestamp?.toUtc();
      if (ts != null) {
        if (ts.isAfter(cutoff)) recentCount++;
        if (latest == null || ts.isAfter(latest)) latest = ts;
      }
    }
    return PracticeJournalSummary(
      totalEntries: entries.length,
      entriesLast7Days: recentCount,
      lastEntryAt: latest,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PracticeJournalSummary &&
      other.totalEntries == totalEntries &&
      other.entriesLast7Days == entriesLast7Days &&
      other.lastEntryAt == lastEntryAt;

  @override
  int get hashCode => Object.hash(totalEntries, entriesLast7Days, lastEntryAt);
}

/// Payload for `POST /medito/v1/journal`.
class CreateJournalEntryInput {
  const CreateJournalEntryInput({
    required this.entryType,
    this.title,
    required this.body,
    this.moodTag,
  });

  final JournalEntryType entryType;
  final String? title;
  final String body;
  final String? moodTag;

  Map<String, dynamic> toJson() {
    final trimmedTitle = title?.trim();
    final trimmedMood = moodTag?.trim();
    return {
      'entryType': entryType.wire,
      if (trimmedTitle != null && trimmedTitle.isNotEmpty)
        'title': trimmedTitle,
      'body': body.trim(),
      if (trimmedMood != null && trimmedMood.isNotEmpty)
        'moodTag': trimmedMood,
    };
  }

  @override
  String toString() => 'CreateJournalEntryInput(entryType: ${entryType.wire})';
}

/// Partial payload for `PATCH /medito/v1/journal/:entryId`.
class UpdateJournalEntryInput {
  const UpdateJournalEntryInput({
    this.entryType,
    this.title,
    this.body,
    this.moodTag,
  });

  final JournalEntryType? entryType;
  final String? title;
  final String? body;
  final String? moodTag;

  Map<String, dynamic> toJson() {
    return {
      if (entryType != null) 'entryType': entryType!.wire,
      if (title != null) 'title': title!.trim(),
      if (body != null) 'body': body!.trim(),
      if (moodTag != null) 'moodTag': moodTag!.trim(),
    };
  }

  @override
  String toString() =>
      'UpdateJournalEntryInput(entryType: ${entryType?.wire})';
}

/// Combined screen state for the practice journal.
class PracticeJournalState {
  const PracticeJournalState({
    required this.entries,
    required this.summary,
  });

  final List<PracticeJournalEntry> entries;
  final PracticeJournalSummary summary;

  List<PracticeJournalEntry> filteredBy(JournalEntryType? filter) {
    if (filter == null) return entries;
    return entries.where((entry) => entry.entryType == filter).toList();
  }

  PracticeJournalState copyWith({
    List<PracticeJournalEntry>? entries,
    PracticeJournalSummary? summary,
  }) {
    return PracticeJournalState(
      entries: entries ?? this.entries,
      summary: summary ?? this.summary,
    );
  }
}
