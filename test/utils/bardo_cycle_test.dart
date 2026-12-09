import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medito/utils/bardo_cycle.dart';

void main() {
  final fixtureFile = File('test/fixtures/bardo_golden_cases.json');
  final fixture =
      jsonDecode(fixtureFile.readAsStringSync()) as Map<String, dynamic>;
  final cases = (fixture['cases'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  group('computeBardoStage — casos dorados compartidos', () {
    test('el archivo de casos dorados tiene al menos 18 casos', () {
      expect(cases.length, greaterThanOrEqualTo(18));
    });

    for (final testCase in cases) {
      final name = testCase['name'] as String;
      final input = testCase['input'] as Map<String, dynamic>;
      final nowIso = testCase['nowIso'] as String;
      final expected = testCase['expected'] as Map<String, dynamic>;

      test(name, () {
        final result = computeBardoStage(
          deathDate: input['deathDate'] as String,
          deathTime: input['deathTime'] as String?,
          timezone: input['timezone'] as String,
          now: DateTime.parse(nowIso),
        );

        final expectedOk = expected['ok'] as bool;
        expect(result.ok, expectedOk, reason: 'ok en $name');

        if (!expectedOk) {
          expect(result, isA<BardoStageError>());
          final error = result as BardoStageError;
          expect(
            error.reason.wire,
            expected['reason'],
            reason: 'reason en $name',
          );
          expect(error.message, isNotEmpty);
          return;
        }

        expect(result, isA<BardoStageComputed>());
        final computed = result as BardoStageComputed;

        if (expected.containsKey('stage')) {
          expect(computed.stage.wire, expected['stage'], reason: 'stage');
        }
        if (expected.containsKey('dayNumber')) {
          expect(computed.dayNumber, expected['dayNumber'], reason: 'dayNumber');
        }
        if (expected.containsKey('cycleNumber')) {
          expect(
            computed.cycleNumber,
            expected['cycleNumber'],
            reason: 'cycleNumber',
          );
        }
        if (expected.containsKey('dayInCycle')) {
          expect(
            computed.dayInCycle,
            expected['dayInCycle'],
            reason: 'dayInCycle',
          );
        }
        if (expected.containsKey('isTransitionDay')) {
          expect(
            computed.isTransitionDay,
            expected['isTransitionDay'],
            reason: 'isTransitionDay',
          );
        }
        if (expected.containsKey('nextTransitionDay')) {
          expect(
            computed.nextTransitionDay,
            expected['nextTransitionDay'],
            reason: 'nextTransitionDay',
          );
        }
        if (expected.containsKey('daysRemainingInBardo')) {
          expect(
            computed.daysRemainingInBardo,
            expected['daysRemainingInBardo'],
            reason: 'daysRemainingInBardo',
          );
        }
        if (expected.containsKey('elapsedMinutes')) {
          expect(
            computed.elapsedMinutes,
            expected['elapsedMinutes'],
            reason: 'elapsedMinutes',
          );
        }
        if (expected.containsKey('deathInstantIso')) {
          expect(
            computed.deathInstantIso,
            expected['deathInstantIso'],
            reason: 'deathInstantIso',
          );
        }
        if (expected.containsKey('ambiguousDeathTime')) {
          expect(
            computed.ambiguousDeathTime,
            expected['ambiguousDeathTime'],
            reason: 'ambiguousDeathTime',
          );
        }
      });
    }
  });

  group('computeBardoStageOrThrow y validaciones adicionales', () {
    test('lanza ArgumentError en salto de primavera DST', () {
      expect(
        () => computeBardoStageOrThrow(
          deathDate: '2026-03-08',
          deathTime: '02:30',
          timezone: 'America/New_York',
          now: DateTime.parse('2026-03-08T15:00:00.000Z'),
        ),
        throwsArgumentError,
      );
    });

    test('rechaza fechas inexistentes en calendario (30 de febrero)', () {
      final result = computeBardoStage(
        deathDate: '2026-02-30',
        deathTime: '10:00',
        timezone: 'America/Mexico_City',
        now: DateTime.parse('2026-03-05T15:00:00.000Z'),
      );
      expect(result, isA<BardoStageError>());
      expect(
        (result as BardoStageError).reason,
        BardoStageErrorReason.invalidLocalTime,
      );
    });
  });
}
