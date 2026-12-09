import 'package:medito/models/community/community_json.dart';

int _jsonClarityLevel(Object? value) {
  int parsed = 2;
  if (value is int) {
    parsed = value;
  } else if (value is num) {
    parsed = value.round();
  } else if (value is String) {
    parsed = int.tryParse(value.trim()) ?? 2;
  }
  return parsed.clamp(1, 3);
}

/// Recorded contemplative attention check-in (`1` low, `2` medium, `3` high).
///
/// Privacy: [toString] intentionally omits [note] so sensitive personal notes
/// are never leaked into logs.
class AttentionCheckin {
  const AttentionCheckin({
    required this.id,
    required this.clarityLevel,
    this.label,
    this.note,
    this.recordedAt,
  });

  final String id;
  final int clarityLevel;
  final String? label;
  final String? note;
  final DateTime? recordedAt;

  AttentionCheckin copyWith({
    String? id,
    int? clarityLevel,
    String? label,
    String? note,
    DateTime? recordedAt,
  }) {
    return AttentionCheckin(
      id: id ?? this.id,
      clarityLevel: clarityLevel ?? this.clarityLevel,
      label: label ?? this.label,
      note: note ?? this.note,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }

  static AttentionCheckin? tryParse(Map<String, dynamic> json) {
    final id = jsonNonEmptyString(json['id']);
    if (id == null) return null;

    return AttentionCheckin(
      id: id,
      clarityLevel: _jsonClarityLevel(json['clarityLevel']),
      label: jsonNonEmptyString(json['label']),
      note: jsonNonEmptyString(json['note']),
      recordedAt: jsonDate(json['recordedAt']) ?? jsonDate(json['createdAt']),
    );
  }

  static List<AttentionCheckin> listFromJson(Object? raw) {
    final items = jsonObjectList(
      raw,
    ).map(tryParse).whereType<AttentionCheckin>().toList();
    items.sort((a, b) {
      final aTime = a.recordedAt;
      final bTime = b.recordedAt;
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return bTime.compareTo(aTime);
    });
    return items;
  }

  @override
  String toString() =>
      'AttentionCheckin(id: $id, clarityLevel: $clarityLevel)';

  @override
  bool operator ==(Object other) =>
      other is AttentionCheckin &&
      other.id == id &&
      other.clarityLevel == clarityLevel &&
      other.label == label &&
      other.note == note &&
      other.recordedAt == recordedAt;

  @override
  int get hashCode => Object.hash(id, clarityLevel, label, note, recordedAt);
}

/// Payload for `POST /medito/v1/attention/checkins`.
class CreateAttentionCheckinInput {
  const CreateAttentionCheckinInput({required this.clarityLevel, this.note});

  final int clarityLevel;
  final String? note;

  Map<String, dynamic> toJson() {
    final trimmedNote = note?.trim();
    return {
      'clarityLevel': clarityLevel.clamp(1, 3),
      if (trimmedNote != null && trimmedNote.isNotEmpty) 'note': trimmedNote,
    };
  }

  @override
  String toString() =>
      'CreateAttentionCheckinInput(clarityLevel: ${clarityLevel.clamp(1, 3)})';
}
