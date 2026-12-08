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
}
