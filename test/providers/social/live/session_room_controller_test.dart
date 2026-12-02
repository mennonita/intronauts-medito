import 'dart:async';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/models/social/live/social_session_models.dart';
import 'package:medito/providers/social/live/session_room_controller.dart';

import '../../../views/social/live/fake_social_sessions_repository.dart';

void main() {
  final startMs = kSessionStart.millisecondsSinceEpoch;
  const minute = 60000;

  /// Arma la sala con el servidor [beforeStart] antes del inicio (negativo =
  /// la sesión ya empezó) y corre [body] con el tiempo de mentira.
  void room(
    Duration beforeStart,
    void Function(
      FakeAsync async,
      SessionRoomController room,
      FakeSocialSessionsRepository server,
      List<SessionSyncWindow> timers,
    )
    body, {
    bool Function()? isCurrent,
  }) {
    fakeAsync((async) {
      final clock = ServerClock(
        monotonicMs: () => async.elapsed.inMilliseconds,
      );
      final server = FakeSocialSessionsRepository(
        clock: clock,
        serverStartMs: startMs - beforeStart.inMilliseconds,
      );
      var entries = 0;
      final timers = <SessionSyncWindow>[];
      final controller = SessionRoomController(
        sessionId: 's1',
        repository: server,
        clock: clock,
        newEntryId: () => 'entry-${++entries}',
        isCurrent: isCurrent ?? () => true,
      )..onStartTimer = timers.add;
      controller.open();
      async.flushMicrotasks();
      body(async, controller, server, timers);
      controller.dispose();
      async.flushMicrotasks();
    });
  }

  List<String> posts(FakeSocialSessionsRepository server) => [
    for (final call in server.calls)
      if (call.startsWith('POST')) call,
  ];

  group('sala de espera', () {
    test('el primer latido abre la entrada y los demás van cada 15 s', () {
      room(const Duration(minutes: 10), (async, room, server, timers) {
        // La primera consulta trae la sesión y la hora del servidor.
        expect(server.calls, ['GET']);
        async.elapse(const Duration(seconds: 1));
        expect(room.stage, SessionRoomStage.lobby);
        expect(posts(server), ['POST foreground open']);
        expect(room.count, 3);
        async.elapse(const Duration(seconds: 31));
        expect(posts(server), [
          'POST foreground open',
          'POST foreground',
          'POST foreground',
        ]);
        expect(server.heartbeats.map((beat) => beat.entryId).toSet(), {
          'entry-1',
        });
        expect(room.secondsToStart, 10 * 60 - 32);
      });
    });

    test('en los últimos 30 s el latido va cada 5 s', () {
      room(const Duration(seconds: 29), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        final before = posts(server).length;
        async.elapse(const Duration(seconds: 15));
        expect(posts(server).length - before, 3);
        expect(timers, isEmpty);
      });
    });

    test('con la app en segundo plano no hay latidos; al volver sale uno '
        'de inmediato', () {
      room(const Duration(minutes: 10), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        room.onAppPaused();
        final before = server.calls.length;
        async.elapse(const Duration(minutes: 2));
        expect(server.calls.length, before);
        room.onAppResumed();
        async.flushMicrotasks();
        expect(server.calls.length, before + 1);
        expect(server.calls.last, 'POST foreground');
      });
    });

    test('la cancelación llega por el latido en menos de 20 s', () {
      room(const Duration(minutes: 10), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        server.cancelled = true;
        async.elapse(const Duration(seconds: 16));
        expect(room.stage, SessionRoomStage.cancelled);
        final before = server.calls.length;
        async.elapse(const Duration(minutes: 1));
        expect(server.calls.length, before);
        expect(timers, isEmpty);
      });
    });

    test('si el servidor cerró la entrada se estrena UNA nueva con open', () {
      room(const Duration(minutes: 10), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        server.closedEntries.add('entry-1');
        async.elapse(const Duration(seconds: 17));
        final last = server.heartbeats.last;
        expect(last.entryId, 'entry-2');
        expect(last.open, isTrue);
        expect(room.stage, SessionRoomStage.lobby);
      });
    });

    test('antes de los 15 minutos no se guarda lugar', () {
      room(const Duration(minutes: 40), (async, room, server, timers) {
        async.elapse(const Duration(minutes: 2));
        expect(room.stage, SessionRoomStage.upcoming);
        expect(posts(server), isEmpty);
      });
    });

    test('salir de la sala suelta el lugar', () {
      room(const Duration(minutes: 10), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        expect(server.leaves, isEmpty);
      });
      // `room` desecha el controlador al terminar.
    });

    test('un expulsado ve el aviso y la sala deja de preguntar', () {
      room(const Duration(minutes: 10), (async, room, server, timers) {
        server.failures.add(
          const ApiRejectedError(statusCode: 403, code: 'banned'),
        );
        async.elapse(const Duration(seconds: 1));
        expect(room.stage, SessionRoomStage.banned);
        final before = server.calls.length;
        async.elapse(const Duration(minutes: 1));
        expect(server.calls.length, before);
      });
    });
  });

  test('una cuenta sin acceso a la comunidad (403 `unauthorized`) ve la '
      'sala no disponible y deja de preguntar', () {
    room(const Duration(minutes: 10), (async, room, server, timers) {
      server.failures.add(
        const ApiRejectedError(statusCode: 403, code: 'unauthorized'),
      );
      async.elapse(const Duration(seconds: 1));
      expect(room.stage, SessionRoomStage.unavailable);
      final before = server.calls.length;
      async.elapse(const Duration(minutes: 1));
      expect(server.calls.length, before);
    });
  });

  group('relevo al temporizador', () {
    test('a 10 s del inicio manda el latido de relevo y abre el '
        'temporizador con la ventana del servidor', () {
      room(const Duration(seconds: 40), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 29));
        expect(timers, isEmpty);
        async.elapse(const Duration(seconds: 2));
        expect(timers, [(startMs: startMs, endMs: startMs + 20 * minute)]);
        expect(server.heartbeats.last.handoff, isTrue);
        expect(server.heartbeats.last.sitting, isFalse);
        expect(room.stage, SessionRoomStage.sitting);
        // Con el temporizador abierto la sala ya no manda latidos.
        final before = server.calls.length;
        async.elapse(const Duration(seconds: 40));
        expect(server.calls.length, before);
        expect(timers.length, 1);
      });
    });

    test('un latido normal colgado no frena el relevo; su respuesta tardía se '
        'ignora (CM-2C-18)', () {
      room(const Duration(seconds: 40), (async, room, server, timers) {
        // El latido de las 15 s se queda colgado.
        final stuck = server.gate = Completer<void>();
        async.elapse(const Duration(seconds: 16));
        server.gate = null;
        async.elapse(const Duration(seconds: 15));
        expect(server.heartbeats.last.handoff, isTrue);
        expect(timers, [(startMs: startMs, endMs: startMs + 20 * minute)]);
        expect(room.stage, SessionRoomStage.sitting);
        // La respuesta vieja llega después del inicio: nada cambia.
        async.elapse(const Duration(seconds: 15));
        stuck.complete();
        async.flushMicrotasks();
        expect(room.stage, SessionRoomStage.sitting);
        expect(timers, hasLength(1));
      });
    });

    test('si la app se fue al fondo durante el relevo no abre el temporizador; '
        'al volver lo repite si aún toca (CM-2C-19)', () {
      room(const Duration(seconds: 25), (async, room, server, timers) {
        final gate = server.gate = Completer<void>();
        async.elapse(const Duration(seconds: 15));
        expect(server.heartbeats.last.handoff, isTrue);
        room.onAppPaused();
        server.gate = null;
        gate.complete();
        async.flushMicrotasks();
        expect(timers, isEmpty);
        expect(room.stage, SessionRoomStage.lobby);
        async.elapse(const Duration(seconds: 2));
        room.onAppResumed();
        async.flushMicrotasks();
        expect(timers, hasLength(1));
        expect(server.heartbeats.where((beat) => beat.handoff), hasLength(2));
      });
    });

    test('sin hora del servidor, «Unirme ahora» primero la pide y luego entra '
        '(CM-2C-21)', () {
      room(const Duration(minutes: -4), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        server.clock.discardSamples();
        final before = server.calls.length;
        unawaited(room.join());
        async.flushMicrotasks();
        expect(server.calls.sublist(before), [
          'GET',
          'POST foreground open handoff',
        ]);
        expect(timers, hasLength(1));
      });
    });

    test('`sitting` sale solo cuando el reproductor confirma que el audio '
        'de esa corrida avanzó', () {
      room(const Duration(seconds: 12), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 3));
        expect(timers.length, 1);
        room.onPlaybackConfirmed('run-1');
        async.flushMicrotasks();
        expect(
          posts(server).where((call) => call.contains('sitting')),
          isEmpty,
        );
        room.onTimerRun('run-1');
        room.onPlaybackConfirmed('otra-corrida');
        async.flushMicrotasks();
        expect(
          posts(server).where((call) => call.contains('sitting')),
          isEmpty,
        );
        room.onPlaybackConfirmed('run-1');
        room.onPlaybackConfirmed('run-1');
        async.flushMicrotasks();
        expect(posts(server).last, 'POST sitting');
        expect(
          posts(server).where((call) => call.contains('sitting')).length,
          1,
        );
        expect(server.heartbeats.last.entryId, 'entry-1');
      });
    });

    test('`sitting` se reintenta hasta 3 veces en menos de 20 s', () {
      room(const Duration(seconds: 12), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 3));
        room.onTimerRun('run-1');
        server.failures.addAll([
          const SocketException('sin red'),
          const SocketException('sin red'),
          const SocketException('sin red'),
        ]);
        room.onPlaybackConfirmed('run-1');
        async.elapse(const Duration(seconds: 19));
        expect(
          posts(server).where((call) => call.contains('sitting')).length,
          3,
        );
        async.elapse(const Duration(minutes: 1));
        expect(
          posts(server).where((call) => call.contains('sitting')).length,
          3,
        );
      });
    });

    test('si el inicio se movió, vuelve a la sala de espera', () {
      room(const Duration(seconds: 12), (async, room, server, timers) {
        server.session = server.session.copyWith(
          startsAt: kSessionStart.add(const Duration(minutes: 5)),
          endsAt: kSessionStart.add(const Duration(minutes: 25)),
        );
        async.elapse(const Duration(seconds: 3));
        expect(timers, isEmpty);
        expect(room.stage, SessionRoomStage.lobby);
        expect(room.session!.startMs, startMs + 5 * minute);
      });
    });

    test('una sesión cancelada en el relevo no abre el temporizador', () {
      room(const Duration(seconds: 12), (async, room, server, timers) {
        server.cancelled = true;
        async.elapse(const Duration(seconds: 3));
        expect(timers, isEmpty);
        expect(room.stage, SessionRoomStage.cancelled);
      });
    });
  });

  group('sesión en curso', () {
    test('quien llega tarde ve hace cuánto empezó y no guarda lugar', () {
      room(const Duration(minutes: -4), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 31));
        expect(room.stage, SessionRoomStage.live);
        expect(room.minutesSinceStart, 4);
        expect(room.canJoin, isTrue);
        expect(posts(server), isEmpty);
        expect(timers, isEmpty);
        // Sigue consultando para ver el conteo y una cancelación.
        expect(server.calls.where((call) => call == 'GET').length, 3);
      });
    });

    test('«Unirme ahora» manda el relevo con una entrada nueva abierta', () {
      room(const Duration(minutes: -4), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        unawaited(room.join());
        async.flushMicrotasks();
        expect(posts(server), ['POST foreground open handoff']);
        expect(timers, [(startMs: startMs, endMs: startMs + 20 * minute)]);
      });
    });

    test('salir antes del final suelta el lugar y volver a entrar estrena '
        'otra entrada', () {
      room(const Duration(minutes: -4), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        unawaited(room.join());
        async.flushMicrotasks();
        room.onTimerRun('run-1');
        room.onPlaybackConfirmed('run-1');
        async.elapse(const Duration(minutes: 3));
        unawaited(room.onTimerClosed(null));
        async.flushMicrotasks();
        expect(server.leaves, ['entry-1']);
        expect(room.stage, SessionRoomStage.live);
        unawaited(room.join());
        async.flushMicrotasks();
        final again = server.heartbeats.last;
        expect(again.entryId, 'entry-2');
        expect(again.open, isTrue);
        expect(again.handoff, isTrue);
      });
    });

    test('salir antes del final sin red: el lugar se suelta en cuanto vuelve '
        'la red (CM-2C-06)', () {
      room(const Duration(minutes: -4), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        unawaited(room.join());
        async.flushMicrotasks();
        room.onTimerRun('run-1');
        room.onPlaybackConfirmed('run-1');
        async.elapse(const Duration(minutes: 3));
        server.failures.add(const NetworkConnectionError());
        unawaited(room.onTimerClosed(null));
        async.flushMicrotasks();
        expect(server.leaves, ['entry-1']);
        // La red vuelve: el siguiente intento confirma la salida.
        async.elapse(const Duration(seconds: 5));
        expect(server.leaves, ['entry-1', 'entry-1']);
        async.elapse(const Duration(minutes: 1));
        expect(server.leaves, ['entry-1', 'entry-1']);
      });
    });

    test('meditar hasta el final no suelta el lugar y muestra el total', () {
      room(const Duration(seconds: 12), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 3));
        room.onTimerRun('run-1');
        room.onPlaybackConfirmed('run-1');
        server.participantsCount = 7;
        async.elapse(const Duration(minutes: 20, seconds: 15));
        unawaited(room.onTimerClosed(null));
        async.elapse(const Duration(seconds: 2));
        expect(room.stage, SessionRoomStage.ended);
        expect(room.participantsCount, 7);
        expect(server.leaves, isEmpty);
      });
    });

    test('si al cerrar el temporizador ya no hay hora del servidor, se '
        'vuelve a pedir antes de decidir', () {
      late ServerClock clock;
      room(const Duration(seconds: 12), (async, room, server, timers) {
        clock = server.clock;
        async.elapse(const Duration(seconds: 3));
        room.onTimerRun('run-1');
        room.onPlaybackConfirmed('run-1');
        async.elapse(const Duration(minutes: 21));
        // La app pasó por segundo plano: las muestras se descartaron.
        clock.discardSamples();
        unawaited(room.onTimerClosed(null));
        async.flushMicrotasks();
        expect(room.stage, SessionRoomStage.ended);
        expect(server.leaves, isEmpty);
      });
    });
  });

  group('inicios que no suenan', () {
    test('con 59 s por delante no manda latido: no queda lugar guardado', () {
      room(const Duration(minutes: -20) + const Duration(seconds: 59), (
        async,
        room,
        server,
        timers,
      ) {
        async.elapse(const Duration(seconds: 1));
        unawaited(room.join());
        async.flushMicrotasks();
        expect(posts(server), isEmpty);
        expect(server.leaves, isEmpty);
        expect(timers, isEmpty);
        expect(room.notice, SessionRoomNotice.ending);
        expect(room.canJoin, isFalse);
      });
    });

    test('el temporizador contestó «muy tarde»: se suelta el lugar', () {
      room(const Duration(minutes: -4), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        unawaited(room.join());
        async.flushMicrotasks();
        unawaited(room.onTimerClosed(SessionTimerOutcome.tooLate));
        async.flushMicrotasks();
        expect(server.leaves, ['entry-1']);
        expect(room.notice, SessionRoomNotice.ending);
        expect(room.canJoin, isFalse);
      });
    });

    test('el reproductor avisó que venció: un solo DELETE y el aviso', () {
      room(const Duration(minutes: -4), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        unawaited(room.join());
        async.flushMicrotasks();
        room.onTimerRun('run-1');
        // El aviso de otra corrida no cuenta.
        room.onSyncExpired('run-0');
        expect(server.leaves, isEmpty);
        room.onSyncExpired('run-1');
        async.flushMicrotasks();
        expect(server.leaves, ['entry-1']);
        expect(room.notice, SessionRoomNotice.alreadyEnded);
        expect(room.canJoin, isFalse);
        // Después se cierra la pantalla del temporizador: nada más.
        unawaited(room.onTimerClosed(null));
        room.onSyncExpired('run-1');
        async.flushMicrotasks();
        expect(server.leaves, ['entry-1']);
        expect(
          posts(server).where((call) => call.contains('sitting')),
          isEmpty,
        );
      });
    });

    test('el inicio falló: se suelta el lugar y se puede reintentar', () {
      room(const Duration(minutes: -4), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        unawaited(room.join());
        async.flushMicrotasks();
        room.onTimerRun('run-1');
        room.onStartFailed('run-1');
        async.flushMicrotasks();
        expect(server.leaves, ['entry-1']);
        expect(room.stage, SessionRoomStage.live);
        expect(room.canJoin, isTrue);
        unawaited(room.onTimerClosed(null));
        async.flushMicrotasks();
        expect(server.leaves, ['entry-1']);
      });
    });

    test('un `sitting` viejo que llega tarde no revive el lugar', () {
      room(const Duration(minutes: -4), (async, room, server, timers) {
        async.elapse(const Duration(seconds: 1));
        unawaited(room.join());
        async.flushMicrotasks();
        room.onTimerRun('run-1');
        server.gate = Completer<void>();
        room.onPlaybackConfirmed('run-1');
        async.flushMicrotasks();
        // Sale del temporizador con el `sitting` todavía en camino.
        unawaited(room.onTimerClosed(null));
        async.flushMicrotasks();
        expect(server.leaves, ['entry-1']);
        server.gate!.complete();
        server.gate = null;
        async.elapse(const Duration(seconds: 30));
        // El servidor rechazó la entrada cerrada y no hubo más intentos.
        expect(
          posts(server).where((call) => call.contains('sitting')).length,
          1,
        );
      });
    });
  });

  test('una respuesta que llega después de cambiar de cuenta se descarta', () {
    var current = true;
    room(const Duration(minutes: 10), (async, room, server, timers) {
      async.elapse(const Duration(seconds: 1));
      final count = room.count;
      server
        ..gate = Completer<void>()
        ..count = 99;
      async.elapse(const Duration(seconds: 15));
      current = false;
      server.gate!.complete();
      server.gate = null;
      async.flushMicrotasks();
      expect(room.count, count);
      final before = server.calls.length;
      async.elapse(const Duration(minutes: 1));
      expect(server.calls.length, before);
    }, isCurrent: () => current);
  });

  test('al desechar la sala en espera se manda DELETE; tras meditar hasta '
      'el final, no', () {
    late FakeSocialSessionsRepository waiting;
    room(const Duration(minutes: 10), (async, room, server, timers) {
      async.elapse(const Duration(seconds: 1));
      waiting = server;
    });
    expect(waiting.leaves, ['entry-1']);

    late FakeSocialSessionsRepository finished;
    room(const Duration(seconds: 12), (async, room, server, timers) {
      async.elapse(const Duration(seconds: 3));
      room.onTimerRun('run-1');
      room.onPlaybackConfirmed('run-1');
      async.elapse(const Duration(minutes: 21));
      unawaited(room.onTimerClosed(null));
      async.flushMicrotasks();
      finished = server;
    });
    expect(finished.leaves, isEmpty);
  });

  test('la fase se calcula con la hora del servidor', () {
    final session = SocialSession(
      id: 's1',
      title: 't',
      startsAt: kSessionStart,
      endsAt: kSessionStart.add(const Duration(minutes: 20)),
      phase: SocialSessionPhase.upcoming,
    );
    expect(session.phaseAt(null), SocialSessionPhase.upcoming);
    expect(
      session.phaseAt(startMs - 15 * minute - 1),
      SocialSessionPhase.upcoming,
    );
    expect(session.phaseAt(startMs - 15 * minute), SocialSessionPhase.lobby);
    expect(session.phaseAt(startMs), SocialSessionPhase.live);
    expect(session.phaseAt(startMs + 20 * minute), SocialSessionPhase.ended);
  });

  group('avance real del audio (CM-2C-04)', () {
    test('el salto de inicio y un `playing` sin avance no confirman', () {
      final probe = PlaybackProgressProbe();
      bool see(int position, {bool playing = true, String runId = 'r1'}) =>
          probe.observe(runId: runId, playing: playing, positionMs: position);
      expect(see(0), isFalse);
      expect(see(21000), isFalse); // el salto
      expect(see(21000), isFalse); // aún sin sonar
      expect(see(21500), isFalse);
      expect(see(22000), isTrue);
    });

    test('tras una pausa el primer dato no cuenta como avance; una corrida '
        'nueva empieza de cero', () {
      final probe = PlaybackProgressProbe();
      bool see(int position, {bool playing = true, String runId = 'r1'}) =>
          probe.observe(runId: runId, playing: playing, positionMs: position);
      see(1000);
      expect(see(1600), isFalse);
      expect(see(1800, playing: false), isFalse);
      expect(see(5000), isFalse);
      expect(see(5300), isFalse);
      expect(see(5500), isTrue);
      expect(see(3000, runId: 'r2'), isFalse);
      expect(see(3900, runId: 'r2'), isFalse);
      expect(see(4000, runId: 'r2'), isTrue);
    });
  });
}
