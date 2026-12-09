import 'package:flutter_test/flutter_test.dart';
import 'package:medito/views/track/configurator/pause_math.dart';

void main() {
  test('calcula un solo límite con la voz y la capacidad de las pausas', () {
    expect(pauseBudget(2, 125000), 1200);
    expect(pauseBudget(4, 5400000), 1800);
    expect(pauseBudget(4, 5398000), 1802);
    expect(pauseBudget(4, 5398500), 1801);
    expect(pauseBudget(0, 125000), 0);
    expect(pauseBudget(4, 7200001), 0);
  });

  test('reduce los valores iniciales según su proporción', () {
    expect(clampPauses([600, 600, 600, 600], 1800), [450, 450, 450, 450]);
    expect(clampPauses([400, 200, 100], 350), [200, 100, 50]);
    expect(pauseTotal(clampPauses([600, 600, 600, 600], 1802)), 1800);
  });

  test(
    'reparte por igual con pesos cero y limita cada pausa a diez minutos',
    () {
      expect(distributePauses([0, 0, 0], 40), [15, 15, 10]);
      expect(distributePauses([600, 100], 1000), [600, 400]);
      expect(distributePauses([600, 0], 1200), [600, 600]);
      expect(distributePauses([0, 600, 300], 15), [0, 10, 5]);
      expect(distributePauses([0, 600, 300], 10), [0, 10, 0]);
      expect(distributePauses([0, 600], 605), [5, 600]);
    },
  );

  test(
    'reparte sobrantes en orden y conserva segundos al final del control',
    () {
      expect(distributePauses([1, 2, 3], 30), [5, 10, 15]);
      expect(distributePauses([2, 3, 5], 35), [10, 10, 15]);
      expect(distributePauses([600, 0], 603), [600, 0]);
      expect(distributePauses([600, 0], 603, includeRemainder: true), [600, 3]);
      expect(distributePauses([0, 600], 598, includeRemainder: true), [0, 598]);
      final pauses = distributePauses(
        [0, 0, 0, 0],
        1802,
        includeRemainder: true,
      );
      expect(pauses, [452, 450, 450, 450]);
      expect(pauseTotal(pauses), 1802);
    },
  );

  test('limita extremos y mantiene ajustes válidos al restaurarlos', () {
    expect(distributePauses([0], -1), [0]);
    expect(distributePauses([0], 601), [600]);
    expect(clampPauses([-5, 700, 4], 800), [0, 600, 4]);
    expect(clampPauses([400, 200], 0), [0, 0]);
  });

  group('pausas ponderadas para meditaciones armables', () {
    test('respeta el piso minPauseSeconds y nunca recorta por debajo', () {
      const specs = [
        PauseGapSpec(
          minPauseSeconds: 15,
          allowExtraSilence: true,
          silenceWeight: 100,
        ),
        PauseGapSpec(
          minPauseSeconds: 30,
          allowExtraSilence: true,
          silenceWeight: 200,
        ),
      ];
      expect(minPauseTotal(specs), 45);
      expect(distributeWeightedPauses(specs, 20), [15, 30]);
      expect(distributeWeightedPauses(specs, 45), [15, 30]);
      expect(clampWeightedPauses([5, 10], specs, 20), [15, 30]);
    });

    test('fija las partes con allowExtraSilence en falso en su mínimo', () {
      const specs = [
        PauseGapSpec(
          minPauseSeconds: 10,
          allowExtraSilence: false,
          silenceWeight: 0,
        ),
        PauseGapSpec(
          minPauseSeconds: 30,
          allowExtraSilence: true,
          silenceWeight: 100,
        ),
        PauseGapSpec(
          minPauseSeconds: 30,
          allowExtraSilence: true,
          silenceWeight: 200,
        ),
      ];
      expect(distributeWeightedPauses(specs, 160), [10, 60, 90]);
      expect(distributeWeightedPauses(specs, 1000), [10, 390, 600]);
      expect(maxPauseBudgetForSpecs(specs, 120000), 1210);
    });

    test('reparte silencio extra proporcionalmente según silenceWeight', () {
      const specs = [
        PauseGapSpec(minPauseSeconds: 20, silenceWeight: 1.0),
        PauseGapSpec(minPauseSeconds: 20, silenceWeight: 3.0),
      ];
      // 120s extra repartidos 1:3 -> +30s y +90s sobre los 20s mínimos.
      expect(distributeWeightedPauses(specs, 160), [50, 110]);
    });

    test('respeta el tope máximo por pausa y por sesión con restos exactos', () {
      const specs = [
        PauseGapSpec(
          minPauseSeconds: 10,
          allowExtraSilence: false,
          silenceWeight: 0,
        ),
        PauseGapSpec(
          minPauseSeconds: 20,
          allowExtraSilence: true,
          silenceWeight: 100,
        ),
        PauseGapSpec(
          minPauseSeconds: 20,
          allowExtraSilence: true,
          silenceWeight: 100,
        ),
      ];
      // Voz de 6600s -> quedan 600s de presupuesto total para las 3 pausas.
      final budget = maxPauseBudgetForSpecs(specs, 6600000);
      expect(budget, 600);
      final distributed = distributeWeightedPauses(
        specs,
        budget,
        includeRemainder: true,
      );
      expect(distributed[0], 10);
      expect(pauseTotal(distributed), 600);
      expect(distributed[1], 295);
      expect(distributed[2], 295);
    });

    test('maneja lista vacía cuando solo queda una parte activa', () {
      expect(distributeWeightedPauses(const [], 300), isEmpty);
      expect(clampWeightedPauses(const [30], const [], 300), isEmpty);
      expect(maxPauseBudgetForSpecs(const [], 60000), 0);
    });
  });
}
