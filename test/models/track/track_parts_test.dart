import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/track/track.dart';
import 'package:medito/models/track/track_preset.dart';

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
    expect(parsed.hasModularOptions, isFalse);
    expect(parsed.modularEntitled, isTrue);
    expect(parsed.partsRevision, '1234567890abcdef');
    expect(parsed.parts!.map((part) => part.id), ['first', 'last']);
    expect(parsed.parts!.first.title, 'Respira');
    expect(parsed.parts!.first.defaultPauseAfterMs, 30000);
    expect(parsed.parts!.first.minPauseAfterMs, 0);
    expect(parsed.parts!.first.allowExtraSilence, isTrue);
    expect(parsed.parts!.first.silenceWeight, 1.0);
    expect(parsed.parts!.first.optional, isFalse);
    expect(parsed.parts!.first.defaultEnabled, isTrue);
    expect(parsed.parts!.first.variants, isEmpty);
    expect(parsed.parts!.last.durationMs, 65000);
    expect(parsed.parts!.last.defaultPauseAfterMs, 0);
    expect(Track.fromJson(jsonDecode(jsonEncode(parsed))), parsed);
  });

  test('lee una pista guardada antes de que existieran las partes', () {
    final parsed = Track.fromJson(track);
    expect(parsed.hasParts, isFalse);
    expect(parsed.hasModularOptions, isFalse);
    expect(parsed.modularEntitled, isTrue);
    expect(parsed.parts, isNull);
    expect(parsed.partsRevision, isNull);
    expect(parsed.toJson().keys, isNot(contains('parts')));
    expect(parsed.toJson().keys, isNot(contains('partsRevision')));
  });

  test(
    'lee partes armables completas con variantes, pesos, mínimos y modularEntitled',
    () {
      final json = {
        ...track,
        'modularEntitled': false,
        'partsRevision': 'rev-modular-1',
        'parts': [
          {
            'id': 'refugio',
            'title': 'Refugio y bodichita',
            'durationMs': 90000,
            'defaultPauseAfterMs': 15000,
            'sectionGroup': 'preliminares',
            'optional': true,
            'defaultEnabled': true,
            'minPauseAfterSeconds': 10,
            'allowExtraSilence': false,
            'silenceWeight': 0,
            'variants': [
              {
                'id': 'full',
                'label': 'Completa',
                'kind': 'full',
                'durationMs': 90000,
              },
              {
                'kind': 'short',
                'label': 'Corta',
                'durationSeconds': 30,
                'pauseAfterSeconds': 10,
              },
              {'kind': 'silence', 'durationSeconds': 20},
            ],
          },
          {
            'id': 'shamatha',
            'title': 'Atención a la respiración',
            'durationMs': 180000,
            'defaultPauseAfterMs': 120000,
            'sectionGroup': 'practica',
            'optional': false,
            'defaultEnabled': true,
            'minPauseAfterSeconds': 45,
            'allowExtraSilence': true,
            'silenceWeight': 250.5,
          },
          {
            'id': 'dedicatoria',
            'title': 'Dedicatoria de mérito',
            'durationMs': 45000,
            'defaultPauseAfterMs': 0,
            'sectionGroup': 'dedicatoria',
            'optional': true,
            'defaultEnabled': false,
          },
        ],
      };

      final parsed = Track.fromJson(json);
      expect(parsed.hasParts, isTrue);
      expect(parsed.hasModularOptions, isTrue);
      expect(parsed.modularEntitled, isFalse);

      final first = parsed.parts![0];
      expect(first.sectionGroup, 'preliminares');
      expect(first.optional, isTrue);
      expect(first.defaultEnabled, isTrue);
      expect(first.minPauseAfterMs, 10000);
      expect(first.allowExtraSilence, isFalse);
      expect(first.silenceWeight, 0.0);
      expect(first.variants, hasLength(3));
      expect(first.variants[1].id, 'short');
      expect(first.variants[1].durationMs, 30000);
      expect(first.variants[1].pauseAfterMs, 10000);
      expect(first.variants[2].id, 'silence');
      expect(first.variants[2].kind, 'silence');
      expect(first.variants[2].durationMs, 20000);
      expect(first.effectiveDurationMs('short'), 30000);
      expect(first.effectiveDurationMs('silence'), 20000);
      expect(first.effectiveDefaultPauseAfterMs('short'), 10000);

      final second = parsed.parts![1];
      expect(second.minPauseAfterMs, 45000);
      expect(second.silenceWeight, 250.5);
      expect(second.allowExtraSilence, isTrue);

      final third = parsed.parts![2];
      expect(third.optional, isTrue);
      expect(third.defaultEnabled, isFalse);

      expect(Track.fromJson(jsonDecode(jsonEncode(parsed))), parsed);
    },
  );

  test('serializa y lee TrackPreset en formato local y de servidor', () {
    const preset = TrackPreset(
      id: 'preset-1',
      name: 'Mañana breve',
      isLastUsed: true,
      selectedParts: [
        SelectedPartChoice(partId: 'refugio', variantId: 'short'),
        SelectedPartChoice(partId: 'shamatha'),
        SelectedPartChoice(partId: 'dedicatoria', enabled: false),
      ],
      pausesMs: [30000],
    );

    expect(TrackPreset.fromJson(jsonDecode(jsonEncode(preset))), preset);

    final fromServer = TrackPreset.fromJson({
      'id': 'preset-srv',
      'name': 'Solo práctica',
      'isLastUsed': false,
      'config': {
        'selectedParts': [
          {
            'id': 'refugio',
            'enabled': true,
            'variant': 'silence',
            'pauseAfterSeconds': 20,
          },
          {
            'id': 'shamatha',
            'enabled': true,
            'variant': 'full',
            'pauseAfterSeconds': 0,
          },
        ],
      },
    });

    expect(fromServer.id, 'preset-srv');
    expect(fromServer.name, 'Solo práctica');
    expect(fromServer.selectedParts, hasLength(2));
    expect(fromServer.selectedParts.first.partId, 'refugio');
    expect(fromServer.selectedParts.first.variantId, 'silence');
    expect(fromServer.pausesMs, [20000]);
  });

  test(
    'conserva pausa final positiva al serializar y deserializar TrackPreset (AUDIO-01)',
    () {
      const withTrailing = TrackPreset(
        id: 'preset-trailing',
        name: 'Con silencio final',
        isLastUsed: false,
        selectedParts: [
          SelectedPartChoice(partId: 'refugio', variantId: 'full'),
          SelectedPartChoice(partId: 'shamatha'),
          SelectedPartChoice(partId: 'dedicatoria'),
        ],
        pausesMs: [10000, 30000, 15000],
      );

      final serverConfig = withTrailing.toServerConfigJson();
      expect(serverConfig, {
        'selectedParts': [
          {
            'id': 'refugio',
            'enabled': true,
            'variant': 'full',
            'pauseAfterSeconds': 10,
          },
          {
            'id': 'shamatha',
            'enabled': true,
            'variant': 'full',
            'pauseAfterSeconds': 30,
          },
          {
            'id': 'dedicatoria',
            'enabled': true,
            'variant': 'full',
            'pauseAfterSeconds': 15,
          },
        ],
      });

      final roundTripped = TrackPreset.fromJson({
        'id': 'preset-trailing',
        'name': 'Con silencio final',
        'isLastUsed': false,
        'config': serverConfig,
      });
      expect(roundTripped.pausesMs, [10000, 30000, 15000]);
    },
  );
}
