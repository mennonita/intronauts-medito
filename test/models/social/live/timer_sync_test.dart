import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/social/live/timer_sync.dart';

void main() {
  const prep = kTimerSyncPrepMs;
  const start = 1000000000;
  const planned = 20 * 60000;
  const end = start + planned;

  group('timerSyncPlan', () {
    test('con tiempo de sobra el ancla es el inicio de la sesión', () {
      final plan = timerSyncPlan(
        startMs: start,
        endMs: end,
        nowMs: start - 10000,
      );
      expect(plan, (anchorMs: start, plannedMs: planned));
    });

    test('a menos de 5 s el ancla se recorre y la duración queda en '
        'segundos enteros', () {
      final plan = timerSyncPlan(
        startMs: start,
        endMs: end,
        nowMs: start - 2300,
      )!;
      // now + 5 s = start + 2700 → ancla en start + 3000.
      expect(plan.anchorMs, start + 3000);
      expect(plan.plannedMs, planned - 3000);
      expect(plan.plannedMs % 1000, 0);
    });

    test('quien llega tarde termina junto con el grupo', () {
      final now = start + 7 * 60000 + 123;
      final plan = timerSyncPlan(startMs: start, endMs: end, nowMs: now)!;
      expect(plan.anchorMs, greaterThanOrEqualTo(now + kTimerSyncLeadMs));
      expect(plan.anchorMs, lessThan(now + kTimerSyncLeadMs + 1000));
      expect(plan.anchorMs + plan.plannedMs, end);
    });

    test('con menos de 60 s por delante no hay plan', () {
      // Quedan 65 s: tras el margen de 5 s son 60 s exactos y sí alcanza.
      expect(
        timerSyncPlan(startMs: start, endMs: end, nowMs: end - 65000),
        isNotNull,
      );
      expect(
        timerSyncPlan(startMs: start, endMs: end, nowMs: end - 64999),
        isNull,
      );
      expect(timerSyncPlan(startMs: start, endMs: end, nowMs: end), isNull);
    });
  });

  group('posición de inicio', () {
    test('con 0, 2 y 8 s de retraso la campana cae en el ancla', () {
      const anchor = 500000;
      for (final delay in [0, 2000, 8000]) {
        final startAt = anchor - 10000 + delay;
        final position = timerSyncPosition(
          prepMs: prep,
          leadMs: anchor - startAt,
        );
        expect(startAt + (prep - position), anchor, reason: 'retraso $delay');
      }
    });

    test('quien entra tarde arranca con el audio ya avanzado', () {
      final position = timerSyncPosition(prepMs: prep, leadMs: -7 * 60000);
      expect(position, prep + 7 * 60000);
      expect(
        timerSyncExpired(
          positionMs: position,
          prepMs: prep,
          plannedMs: planned,
        ),
        isFalse,
      );
    });

    test('nunca es negativa', () {
      expect(timerSyncPosition(prepMs: prep, leadMs: prep + 5000), 0);
    });

    test('vence solo con menos de 60 s de práctica por delante', () {
      bool expired(int left) => timerSyncExpired(
        positionMs: prep + planned - left,
        prepMs: prep,
        plannedMs: planned,
      );
      expect(expired(61000), isFalse);
      expect(expired(60000), isFalse);
      expect(expired(59000), isTrue);
    });
  });

  group('corrección de desfase', () {
    int? correction(int position, int target, {int corrections = 0}) =>
        timerSyncCorrection(
          positionMs: position,
          targetMs: target,
          prepMs: prep,
          corrections: corrections,
        );

    test('solo con más de 250 ms de error', () {
      expect(correction(20000, 20250), isNull);
      expect(correction(20000, 20251), 20251);
      expect(correction(20000, 19000), 19000);
    });

    test('a lo mucho tres veces', () {
      expect(correction(20000, 21000, corrections: 2), 21000);
      expect(correction(20000, 21000, corrections: 3), isNull);
    });

    test('desde prep − 1500 no se toca nada', () {
      expect(correction(prep - 1500, prep - 500), isNull);
      expect(correction(prep - 2000, prep - 1500), isNull);
      expect(correction(prep + 5000, prep + 9000), isNull);
    });
  });
}
