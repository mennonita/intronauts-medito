import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/providers/social/live/session_leave_queue.dart';

import '../../../views/social/live/fake_social_sessions_repository.dart';

void main() {
  const offline = NetworkConnectionError();

  void run(
    void Function(
      FakeAsync async,
      SessionLeaveQueue queue,
      FakeSocialSessionsRepository server,
      void Function() switchAccount,
    )
    body, {
    Duration beforeStart = const Duration(minutes: 5),
  }) {
    fakeAsync((async) {
      final clock = ServerClock(
        monotonicMs: () => async.elapsed.inMilliseconds,
      );
      final server = FakeSocialSessionsRepository(
        clock: clock,
        serverStartMs:
            kSessionStart.millisecondsSinceEpoch - beforeStart.inMilliseconds,
      );
      clock.addSample(
        sentMs: 0,
        receivedMs: 0,
        serverNowMs: server.serverNowMs,
      );
      var account = 1;
      final queue = SessionLeaveQueue(
        repository: server,
        clock: clock,
        account: () => account,
      );
      body(async, queue, server, () => account++);
      queue.dispose();
    });
  }

  int endMs() =>
      kSessionStart.add(const Duration(minutes: 20)).millisecondsSinceEpoch;

  test('sin red se reintenta con esperas crecientes hasta que el servidor '
      'lo confirma (CM-2C-06)', () {
    run((async, queue, server, _) {
      server.failures.addAll([offline, offline]);
      queue.add('s1', 'e1', endMs: endMs(), account: 1);
      expect(server.leaves, ['e1']);
      async.elapse(const Duration(seconds: 4));
      expect(server.leaves, hasLength(1));
      async.elapse(const Duration(seconds: 1));
      expect(server.leaves, hasLength(2));
      async.elapse(const Duration(seconds: 10));
      expect(server.leaves, ['e1', 'e1', 'e1']);
      expect(queue.pendingEntries, isEmpty);
      async.elapse(const Duration(minutes: 5));
      expect(server.leaves, hasLength(3));
    });
  });

  test('un latido que llega avisa que volvió la red y reintenta ya', () {
    run((async, queue, server, _) {
      server.failures.add(offline);
      queue.add('s1', 'e1', endMs: endMs(), account: 1);
      async.elapse(const Duration(seconds: 1));
      queue.retryNow();
      async.flushMicrotasks();
      expect(server.leaves, ['e1', 'e1']);
      expect(queue.pendingEntries, isEmpty);
    });
  });

  test('pasado el final de la sesión deja de intentar', () {
    run((async, queue, server, _) {
      server.failures.addAll(List.filled(200, offline));
      queue.add('s1', 'e1', endMs: endMs(), account: 1);
      async.elapse(const Duration(minutes: 30));
      final attempts = server.leaves.length;
      expect(queue.pendingEntries, isEmpty);
      async.elapse(const Duration(minutes: 5));
      expect(server.leaves.length, attempts);
    });
  });

  test('si cambió la cuenta no se manda con la cuenta nueva', () {
    run((async, queue, server, switchAccount) {
      server.failures.add(offline);
      queue.add('s1', 'e1', endMs: endMs(), account: 1);
      switchAccount();
      async.elapse(const Duration(minutes: 1));
      expect(server.leaves, ['e1']);
      expect(queue.pendingEntries, isEmpty);
    });
  });

  test('la salida lleva la cuenta con la que se abrió la sala: con otra '
      'cuenta activa no se manda (CM-2C-20)', () {
    run((async, queue, server, switchAccount) {
      switchAccount();
      queue.add('s1', 'e1', endMs: endMs(), account: 1);
      async.elapse(const Duration(minutes: 1));
      expect(server.leaves, isEmpty);
      expect(queue.pendingEntries, isEmpty);
    });
  });

  test('sin hora del servidor no se crea ninguna entrada (CM-2C-21)', () {
    expect(
      () => newSessionEntryId(ServerClock(monotonicMs: () => 0)),
      throwsStateError,
    );
  });

  test('una respuesta clara del servidor no se reintenta', () {
    run((async, queue, server, _) {
      server.failures.add(
        const ApiRejectedError(statusCode: 409, code: 'closed'),
      );
      queue.add('s1', 'e1', endMs: endMs(), account: 1);
      async.elapse(const Duration(minutes: 1));
      expect(server.leaves, ['e1']);
      expect(queue.pendingEntries, isEmpty);
    });
  });

  test('las entradas llevan la hora del servidor y siempre crecen '
      '(CM-2C-07)', () {
    int stamp(String id) =>
        int.parse(id.replaceAll('-', '').substring(0, 12), radix: 16);
    var monotonic = 0;
    final clock = ServerClock(monotonicMs: () => monotonic)
      ..addSample(sentMs: 0, receivedMs: 0, serverNowMs: 4102444800000);
    final first = newSessionEntryId(clock);
    expect(first[14], '7');
    expect(stamp(first), 4102444800000);
    // La hora del servidor «retrocede» con una muestra nueva: el id no.
    clock
      ..discardSamples()
      ..addSample(sentMs: 0, receivedMs: 0, serverNowMs: 4102444700000);
    final second = newSessionEntryId(clock);
    expect(stamp(second), greaterThan(stamp(first)));
  });
}
