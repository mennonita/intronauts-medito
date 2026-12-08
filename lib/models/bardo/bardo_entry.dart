import 'package:medito/models/community/community_json.dart';
import 'package:medito/utils/bardo_cycle.dart';

/// Tipo de ser querido incluido en una plegaria del Bardo.
enum BardoSubjectKind {
  person('person'),
  pet('pet');

  const BardoSubjectKind(this.wire);

  final String wire;

  static BardoSubjectKind parse(Object? raw) {
    return raw == 'pet' ? BardoSubjectKind.pet : BardoSubjectKind.person;
  }
}

/// Estado operativo de la plegaria del Bardo.
enum BardoStatus {
  active('active'),
  archived('archived');

  const BardoStatus(this.wire);

  final String wire;

  static BardoStatus parse(Object? raw) {
    return raw == 'archived' ? BardoStatus.archived : BardoStatus.active;
  }
}

/// Visibilidad de la plegaria dentro de la instalación.
enum BardoVisibility {
  community('community'),
  sangha('sangha'),
  private('private');

  const BardoVisibility(this.wire);

  final String wire;

  static BardoVisibility parse(Object? raw) {
    switch (raw) {
      case 'sangha':
        return BardoVisibility.sangha;
      case 'private':
        return BardoVisibility.private;
      default:
        return BardoVisibility.community;
    }
  }
}

/// Registro de una plegaria del Bardo con conteo tranquilo de mérito y etapa.
class BardoEntry {
  const BardoEntry({
    required this.id,
    required this.subjectKind,
    required this.subjectName,
    this.relationNote,
    this.photoUrl,
    required this.deathDate,
    this.deathTime,
    this.timezone = 'America/Mexico_City',
    this.visibility = BardoVisibility.community,
    this.sanghaId,
    this.status = BardoStatus.active,
    this.meritCount = 0,
    this.userDedicated = false,
    this.stageInfo,
  });

  final String id;
  final BardoSubjectKind subjectKind;
  final String subjectName;
  final String? relationNote;
  final String? photoUrl;
  final String deathDate;
  final String? deathTime;
  final String timezone;
  final BardoVisibility visibility;
  final String? sanghaId;
  final BardoStatus status;
  final int meritCount;
  final bool userDedicated;
  final BardoStageComputed? stageInfo;

  /// Calcula la etapa determinista en el instante [now] (en UTC).
  BardoStageComputed? stageAt(DateTime now) {
    final result = computeBardoStage(
      deathDate: deathDate,
      deathTime: deathTime,
      timezone: timezone,
      now: now,
    );
    if (result is BardoStageComputed) return result;
    return stageInfo;
  }

  /// `true` cuando la plegaria está activa y no ha concluido el día 52.
  bool isActiveAt(DateTime now) {
    if (status != BardoStatus.active) return false;
    final computed = stageAt(now);
    if (computed == null) return true;
    return computed.stage != BardoStageKind.archived;
  }

  BardoEntry copyWith({
    String? id,
    BardoSubjectKind? subjectKind,
    String? subjectName,
    String? relationNote,
    String? photoUrl,
    String? deathDate,
    String? deathTime,
    String? timezone,
    BardoVisibility? visibility,
    String? sanghaId,
    BardoStatus? status,
    int? meritCount,
    bool? userDedicated,
    BardoStageComputed? stageInfo,
  }) {
    return BardoEntry(
      id: id ?? this.id,
      subjectKind: subjectKind ?? this.subjectKind,
      subjectName: subjectName ?? this.subjectName,
      relationNote: relationNote ?? this.relationNote,
      photoUrl: photoUrl ?? this.photoUrl,
      deathDate: deathDate ?? this.deathDate,
      deathTime: deathTime ?? this.deathTime,
      timezone: timezone ?? this.timezone,
      visibility: visibility ?? this.visibility,
      sanghaId: sanghaId ?? this.sanghaId,
      status: status ?? this.status,
      meritCount: meritCount ?? this.meritCount,
      userDedicated: userDedicated ?? this.userDedicated,
      stageInfo: stageInfo ?? this.stageInfo,
    );
  }

  static BardoEntry? tryParse(Map<String, dynamic> json, {DateTime? now}) {
    final id = jsonNonEmptyString(json['id']);
    final subjectName = jsonNonEmptyString(json['subjectName']);
    final deathDate = jsonNonEmptyString(json['deathDate']);
    if (id == null || subjectName == null || deathDate == null) return null;

    final deathTime = jsonNonEmptyString(json['deathTime']);
    final timezone =
        jsonNonEmptyString(json['timezone']) ?? 'America/Mexico_City';
    final meritRaw = json['meritCount'];
    final meritCount = meritRaw is num && meritRaw >= 0 ? meritRaw.toInt() : 0;
    final userDedicated =
        jsonBool(json['userDedicated']) || jsonBool(json['dedicatedByMe']);

    final computed = computeBardoStage(
      deathDate: deathDate,
      deathTime: deathTime,
      timezone: timezone,
      now: now,
    );

    return BardoEntry(
      id: id,
      subjectKind: BardoSubjectKind.parse(json['subjectKind']),
      subjectName: subjectName,
      relationNote:
          jsonNonEmptyString(json['relationNote']) ??
          jsonNonEmptyString(json['dedicationNote']),
      photoUrl: jsonNonEmptyString(json['photoUrl']),
      deathDate: deathDate,
      deathTime: deathTime,
      timezone: timezone,
      visibility: BardoVisibility.parse(json['visibility']),
      sanghaId: jsonNonEmptyString(json['sanghaId']),
      status: BardoStatus.parse(json['status']),
      meritCount: meritCount,
      userDedicated: userDedicated,
      stageInfo: computed is BardoStageComputed ? computed : null,
    );
  }

  static List<BardoEntry> listFromJson(Object? raw, {DateTime? now}) {
    return jsonObjectList(
      raw,
    ).map((item) => tryParse(item, now: now)).whereType<BardoEntry>().toList();
  }

  @override
  bool operator ==(Object other) =>
      other is BardoEntry &&
      other.id == id &&
      other.subjectKind == subjectKind &&
      other.subjectName == subjectName &&
      other.relationNote == relationNote &&
      other.photoUrl == photoUrl &&
      other.deathDate == deathDate &&
      other.deathTime == deathTime &&
      other.timezone == timezone &&
      other.visibility == visibility &&
      other.sanghaId == sanghaId &&
      other.status == status &&
      other.meritCount == meritCount &&
      other.userDedicated == userDedicated &&
      other.stageInfo == stageInfo;

  @override
  int get hashCode => Object.hash(
    id,
    subjectKind,
    subjectName,
    relationNote,
    photoUrl,
    deathDate,
    deathTime,
    timezone,
    visibility,
    sanghaId,
    status,
    meritCount,
    userDedicated,
    stageInfo,
  );
}

/// Datos de alta para `POST /medito/v1/bardo`.
class CreateBardoEntryInput {
  const CreateBardoEntryInput({
    required this.subjectName,
    this.subjectKind = BardoSubjectKind.person,
    required this.deathDate,
    this.deathTime,
    this.timezone = 'America/Mexico_City',
    this.relationNote,
    this.sanghaId,
    this.visibility = BardoVisibility.community,
  });

  final String subjectName;
  final BardoSubjectKind subjectKind;
  final String deathDate;
  final String? deathTime;
  final String timezone;
  final String? relationNote;
  final String? sanghaId;
  final BardoVisibility visibility;

  Map<String, dynamic> toJson() {
    final trimmedTime = deathTime?.trim();
    final trimmedNote = relationNote?.trim();
    final trimmedSangha = sanghaId?.trim();
    return {
      'subjectName': subjectName.trim(),
      'subjectKind': subjectKind.wire,
      'deathDate': deathDate.trim(),
      if (trimmedTime != null && trimmedTime.isNotEmpty)
        'deathTime': trimmedTime,
      'timezone': timezone.trim(),
      if (trimmedNote != null && trimmedNote.isNotEmpty)
        'dedicationNote': trimmedNote,
      if (trimmedSangha != null && trimmedSangha.isNotEmpty)
        'sanghaId': trimmedSangha,
      'visibility': visibility.wire,
    };
  }
}

/// Datos parciales para `PATCH /medito/v1/bardo/:id`.
class UpdateBardoEntryInput {
  const UpdateBardoEntryInput({
    this.subjectName,
    this.subjectKind,
    this.deathDate,
    this.deathTime,
    this.timezone,
    this.relationNote,
    this.status,
    this.visibility,
  });

  final String? subjectName;
  final BardoSubjectKind? subjectKind;
  final String? deathDate;
  final String? deathTime;
  final String? timezone;
  final String? relationNote;
  final BardoStatus? status;
  final BardoVisibility? visibility;

  Map<String, dynamic> toJson() {
    return {
      if (subjectName != null) 'subjectName': subjectName!.trim(),
      if (subjectKind != null) 'subjectKind': subjectKind!.wire,
      if (deathDate != null) 'deathDate': deathDate!.trim(),
      if (deathTime != null) 'deathTime': deathTime!.trim(),
      if (timezone != null) 'timezone': timezone!.trim(),
      if (relationNote != null) 'dedicationNote': relationNote!.trim(),
      if (status != null) 'status': status!.wire,
      if (visibility != null) 'visibility': visibility!.wire,
    };
  }
}

/// Respuesta de `POST /medito/v1/bardo/:id/dedicate`.
class BardoDedicationResult {
  const BardoDedicationResult({
    this.meritCount,
    this.userDedicated = true,
    this.alreadyDedicated = false,
    this.entry,
  });

  final int? meritCount;
  final bool userDedicated;
  final bool alreadyDedicated;
  final BardoEntry? entry;
}
