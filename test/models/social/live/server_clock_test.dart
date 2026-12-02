import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/social/live/server_clock.dart';

void main() {
  late int monotonic;
  late ServerClock clock;

  setUp(() {
    monotonic = 5000;
    clock = ServerClock(monotonicMs: () => monotonic);
  });

  test('sin muestras no hay hora', () {
    expect(clock.hasSample, isFalse);
    expect(clock.nowMs(), isNull);
    expect(clock.monotonicAt(123), isNull);
  });

  test('la hora sale del punto medio del viaje y avanza con el reloj que '
      'solo avanza', () {
    clock.addSample(sentMs: 5000, receivedMs: 5200, serverNowMs: 900100);
    expect(clock.nowMs(), 900100 - 5100 + 5000);
    monotonic = 65000;
    expect(clock.nowMs(), 900000 + 60000);
    expect(clock.monotonicAt(900000 + 60000), 65000);
  });

  test('usa la muestra de viaje más corto', () {
    clock
      ..addSample(sentMs: 0, receivedMs: 800, serverNowMs: 1000400)
      ..addSample(sentMs: 1000, receivedMs: 1040, serverNowMs: 1001010)
      ..addSample(sentMs: 2000, receivedMs: 2600, serverNowMs: 1002900);
    // Gana la de 40 ms: offset = 1001010 − 1020.
    expect(clock.nowMs(), monotonic + 1001010 - 1020);
  });

  test('solo cuentan las últimas cinco', () {
    clock.addSample(sentMs: 0, receivedMs: 10, serverNowMs: 777);
    for (var i = 1; i <= 5; i++) {
      clock.addSample(
        sentMs: i * 1000,
        receivedMs: i * 1000 + 300,
        serverNowMs: 2000000 + i * 1000 + 150,
      );
    }
    // La muestra rápida del principio ya salió de la ventana.
    expect(clock.nowMs(), monotonic + 2000000);
  });

  test('al volver la app se descartan las muestras viejas', () {
    clock.addSample(sentMs: 0, receivedMs: 10, serverNowMs: 1000);
    clock.discardSamples();
    expect(clock.nowMs(), isNull);
    clock.addSample(sentMs: 5000, receivedMs: 5000, serverNowMs: 42000);
    expect(clock.nowMs(), 42000);
  });

  test('una muestra con tiempos al revés se ignora', () {
    clock.addSample(sentMs: 10, receivedMs: 5, serverNowMs: 1000);
    expect(clock.hasSample, isFalse);
  });

  test('una respuesta que salió antes de volver a la app no se usa '
      '(CM-2C-08)', () {
    final epoch = clock.epoch;
    clock.discardSamples();
    clock.addSample(
      sentMs: 5000,
      receivedMs: 5100,
      serverNowMs: 1000000,
      epoch: epoch,
    );
    expect(clock.hasSample, isFalse);
    clock.addSample(
      sentMs: 5000,
      receivedMs: 5100,
      serverNowMs: 1000000,
      epoch: clock.epoch,
    );
    expect(clock.hasSample, isTrue);
  });
}
