import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/track/track.dart';

void main() {
  final track = <String, Object?>{
    'id': 'practice',
    'title': 'Práctica',
    'description': '',
    'coverUrl': '',
    'isPublished': true,
    'hasBackgroundSound': false,
  };

  test('lee partes ordenadas y conserva su revisión al guardar', () {
    final json = {
      ...track,
      'partsRevision': '1234567890abcdef',
      'parts': [
        {
          'id': 'first',
          'title': 'Respira',
          'durationMs': 60000,
          'defaultPauseAfterMs': 30000,
        },
        {
          'id': 'last',
          'title': 'Vuelve',
          'durationMs': 65000,
          'defaultPauseAfterMs': 0,
        },
      ],
    };
    final parsed = Track.fromJson(json);
    expect(parsed.hasParts, isTrue);
    expect(parsed.partsRevision, '1234567890abcdef');
    expect(parsed.parts!.map((part) => part.id), ['first', 'last']);
    expect(parsed.parts!.first.title, 'Respira');
    expect(parsed.parts!.first.defaultPauseAfterMs, 30000);
    expect(parsed.parts!.last.durationMs, 65000);
    expect(parsed.parts!.last.defaultPauseAfterMs, 0);
    expect(Track.fromJson(jsonDecode(jsonEncode(parsed))), parsed);
  });

  test('lee una pista guardada antes de que existieran las partes', () {
    final parsed = Track.fromJson(track);
    expect(parsed.hasParts, isFalse);
    expect(parsed.parts, isNull);
    expect(parsed.partsRevision, isNull);
    expect(parsed.toJson().keys, isNot(contains('parts')));
    expect(parsed.toJson().keys, isNot(contains('partsRevision')));
  });
}
