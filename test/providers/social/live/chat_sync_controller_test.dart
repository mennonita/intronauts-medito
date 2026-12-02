import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/live/chat_log.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/models/social/social_error_code.dart';
import 'package:medito/providers/social/live/chat_sync_controller.dart';
import 'package:medito/providers/social/live/social_groups_provider.dart';
import 'package:medito/providers/social/social_blocks_provider.dart';
import 'package:medito/providers/social/social_generation_provider.dart';

import '../../../views/social/fake_social_repository.dart';
import '../../../views/social/live/fake_social_groups_repository.dart';

const _groupId = 'g1';
const _tick = Duration(milliseconds: 2500);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSocialGroupsRepository server;
  late TestClock clock;
  late ProviderContainer container;

  setUp(() async {
    server = FakeSocialGroupsRepository();
    clock = TestClock();
    container = ProviderContainer(
      overrides: await liveOverrides(groups: server, clock: clock),
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
  });

  ChatSyncController controller() =>
      container.read(chatSyncControllerProvider(_groupId).notifier);
  ChatState state() => container.read(chatSyncControllerProvider(_groupId));

  /// Abre el chat (pantalla a la vista) y espera la última página.
  void open(FakeAsync async) {
    container.listen(chatSyncControllerProvider(_groupId), (_, _) {});
    controller().setActive(true);
    async.flushMicrotasks();
  }

  List<Object?> afterArgs() => [
    for (final args in server.argsOf('after')) args['after'],
  ];

  group('sondeo', () {
    test('al abrir carga la última página y sondea desde su cursor', () {
      fakeAsync((async) {
        server
          ..add(body: 'uno')
          ..add(body: 'dos')
          ..add(body: 'tres');
        expect(state().loading, true);
        open(async);
        expect(server.calls, ['latest']);
        expect(server.argsOf('latest').single['limit'], isNull);
        expect(state().loading, false);
        expect(state().messages.map((m) => m.body), ['uno', 'dos', 'tres']);

        async.elapse(_tick);
        expect(afterArgs(), [3]);
        expect(server.argsOf('after').single['limit'], 200);
      });
    });

    test('2.5 s con movimiento y 5 s cuando el chat lleva rato quieto', () {
      fakeAsync((async) {
        open(async);
        // Doce sondeos sin novedades: 30 segundos.
        async.elapse(_tick * 12);
        expect(server.count('after'), 12);
        // Ahora espera 5 s.
        async.elapse(_tick);
        expect(server.count('after'), 12);
        async.elapse(_tick);
        expect(server.count('after'), 13);
        // Llega algo: vuelve a 2.5 s.
        server.add(body: 'hola');
        async.elapse(const Duration(seconds: 5));
        expect(server.count('after'), 14);
        expect(state().messages, hasLength(1));
        async.elapse(_tick);
        expect(server.count('after'), 15);
      });
    });

    test('un solo sondeo a la vez', () {
      fakeAsync((async) {
        open(async);
        final gate = server.gates['after'] = Completer<void>();
        async.elapse(const Duration(seconds: 20));
        expect(server.count('after'), 1);
        server.gates.remove('after');
        gate.complete();
        async.elapse(_tick * 4);
        expect(server.count('after'), 5);
        expect(server.maxActivePolls, 1);
      });
    });

    test('en pausa no sondea; al volver sondea de inmediato', () {
      fakeAsync((async) {
        open(async);
        controller().setActive(false);
        async.elapse(const Duration(minutes: 2));
        expect(server.count('after'), 0);

        server.add(body: 'llegó en pausa');
        controller().setActive(true);
        async.flushMicrotasks();
        expect(server.count('after'), 1);
        expect(state().messages.single.body, 'llegó en pausa');
        // Y sigue con su ritmo.
        async.elapse(_tick);
        expect(server.count('after'), 2);
      });
    });

    test('una página llena dispara el siguiente sondeo sin esperar', () {
      fakeAsync((async) {
        open(async);
        server.afterLimit = 2;
        for (var i = 0; i < 5; i++) {
          server.add(body: 'm$i');
        }
        async.elapse(_tick);
        expect(afterArgs(), [0, 2, 4]);
        expect(state().messages, hasLength(5));
        expect(server.maxActivePolls, 1);
        // Ya al día: el siguiente espera su turno.
        async.elapse(const Duration(seconds: 1));
        expect(server.count('after'), 3);
      });
    });

    test('una página «llena» que no avanza el cursor no hace un ciclo', () {
      fakeAsync((async) {
        open(async);
        server.afterPages.add(const SocialChatPage(cursor: 0, hasMore: true));
        async.elapse(_tick);
        expect(server.count('after'), 1);
        async.elapse(_tick);
        expect(server.count('after'), 2);
      });
    });

    test('el cursor nunca baja', () {
      fakeAsync((async) {
        server
          ..add()
          ..add()
          ..add();
        open(async);
        server.afterPages.add(const SocialChatPage(cursor: 1));
        async.elapse(_tick * 2);
        expect(afterArgs(), [3, 3]);
      });
    });

    test('los fallos esperan 5, 10, 20 y 30 s, y luego se recupera', () {
      fakeAsync((async) {
        open(async);
        server.errors['after'] = Exception('sin red');
        async.elapse(_tick);
        expect(server.count('after'), 1);
        expect(state().reconnecting, false);

        async.elapse(const Duration(milliseconds: 4900));
        expect(server.count('after'), 1);
        async.elapse(const Duration(milliseconds: 100));
        expect(server.count('after'), 2);
        expect(state().reconnecting, true);

        async.elapse(const Duration(milliseconds: 9900));
        expect(server.count('after'), 2);
        async.elapse(const Duration(milliseconds: 100));
        expect(server.count('after'), 3);

        async.elapse(const Duration(seconds: 20));
        expect(server.count('after'), 4);
        async.elapse(const Duration(seconds: 30));
        expect(server.count('after'), 5);
        // El tope es 30 s.
        async.elapse(const Duration(milliseconds: 29900));
        expect(server.count('after'), 5);
        async.elapse(const Duration(milliseconds: 100));
        expect(server.count('after'), 6);

        server.errors.clear();
        server.add(body: 'de vuelta');
        async.elapse(const Duration(seconds: 30));
        expect(server.count('after'), 7);
        expect(state().reconnecting, false);
        expect(state().messages.single.body, 'de vuelta');
        async.elapse(_tick);
        expect(server.count('after'), 8);
      });
    });

    test('la espera lleva hasta 20 % de más al azar', () async {
      final jittered = ProviderContainer(
        overrides: await liveOverrides(groups: server, clock: clock, jitter: 1),
        retry: (_, _) => null,
      );
      addTearDown(jittered.dispose);
      fakeAsync((async) {
        jittered.listen(chatSyncControllerProvider(_groupId), (_, _) {});
        jittered
            .read(chatSyncControllerProvider(_groupId).notifier)
            .setActive(true);
        async.flushMicrotasks();
        server.errors['after'] = Exception('sin red');
        async.elapse(_tick);
        expect(server.count('after'), 1);
        async.elapse(const Duration(milliseconds: 5900));
        expect(server.count('after'), 1);
        async.elapse(const Duration(milliseconds: 100));
        expect(server.count('after'), 2);
      });
    });

    test('la última página que falla se reintenta sola', () {
      fakeAsync((async) {
        server.add(body: 'hola');
        server.errors['latest'] = Exception('sin red');
        open(async);
        expect(state().loading, true);
        expect(state().loadFailed, true);
        server.errors.clear();
        async.elapse(const Duration(seconds: 5));
        expect(server.count('latest'), 2);
        expect(state().loading, false);
        expect(state().messages.single.body, 'hola');
      });
    });

    for (final (code, status) in [
      (SocialErrorCode.notGroupMember, 403),
      (SocialErrorCode.closed, 409),
      (SocialErrorCode.banned, 403),
    ]) {
      test('$code detiene la sincronización con un aviso', () {
        fakeAsync((async) {
          server.add(body: 'antes');
          open(async);
          server.errors['after'] = ApiRejectedError(
            statusCode: status,
            code: code,
          );
          async.elapse(_tick);
          expect(state().stopCode, code);
          expect(state().stopped, true);
          // Sin acceso no queda nada en memoria; un grupo cerrado se sigue
          // leyendo (CM-2C-02).
          expect(
            state().messages,
            hasLength(code == SocialErrorCode.closed ? 1 : 0),
          );
          async.elapse(const Duration(minutes: 5));
          expect(server.count('after'), 1);
          // Enviar no lo reanuda.
          controller().send('hola');
          async.elapse(const Duration(minutes: 1));
          expect(server.count('after'), 1);
          expect(server.count('sendMessage'), 0);
          // Volver a abrir el chat pregunta de nuevo con una recarga.
          final latest = server.count('latest');
          controller()
            ..setActive(false)
            ..setActive(true);
          async.flushMicrotasks();
          expect(server.count('latest'), latest + 1);
        });
      });
    }

    test('un grupo cerrado se sigue leyendo, pero la página anterior en camino '
        'ya no se agrega y deja de sondear (CM-2C-17)', () {
      fakeAsync((async) {
        for (var i = 1; i <= 60; i++) {
          server.add(body: 'm$i');
        }
        open(async);
        final gate = server.gates['before'] = Completer<void>();
        unawaited(controller().loadOlder());
        async.flushMicrotasks();
        server.errors['after'] = const ApiRejectedError(
          statusCode: 409,
          code: SocialErrorCode.closed,
        );
        async.elapse(_tick);
        expect(state().stopCode, SocialErrorCode.closed);
        expect(state().messages, hasLength(50));
        gate.complete();
        async.flushMicrotasks();
        expect(state().messages, hasLength(50));
        expect(state().loadingOlder, isFalse);
        final polls = server.count('after');
        async.elapse(const Duration(minutes: 2));
        expect(server.count('after'), polls);
      });
    });

    test('un grupo cerrado recarga una vez: un mensaje retirado después del '
        'cierre ya no se ve (CM-2C-R3-05)', () {
      fakeAsync((async) {
        server
          ..add(body: 'm1')
          ..add(body: 'm2');
        open(async);
        expect(state().messages, hasLength(2));
        server.change('m1', SocialMessageStatus.removed);
        server.errors['after'] = const ApiRejectedError(
          statusCode: 409,
          code: SocialErrorCode.closed,
        );
        final latest = server.count('latest');
        async.elapse(_tick);
        expect(state().stopCode, SocialErrorCode.closed);
        expect(server.count('latest'), latest + 1);
        expect(
          state().messages.where((m) => m.body == 'm1' && m.hasText),
          isEmpty,
        );
        async.elapse(const Duration(minutes: 2));
        expect(server.count('latest'), latest + 1);
      });
    });

    test('si el servidor ya no deja leer el grupo cerrado, el chat queda '
        'vacío y no insiste (CM-2C-R3-05)', () {
      fakeAsync((async) {
        server.add(body: 'm1');
        open(async);
        const closed = ApiRejectedError(
          statusCode: 409,
          code: SocialErrorCode.closed,
        );
        server.errors['after'] = closed;
        server.errors['latest'] = closed;
        final latest = server.count('latest');
        async.elapse(_tick);
        expect(state().stopCode, SocialErrorCode.closed);
        expect(state().messages, isEmpty);
        async.elapse(const Duration(minutes: 2));
        expect(server.count('latest'), latest + 1);
      });
    });

    for (final code in [
      SocialErrorCode.nameRequired,
      SocialErrorCode.rulesRequired,
    ]) {
      test('$code borra el historial', () {
        fakeAsync((async) {
          server.add(body: 'antes');
          open(async);
          server.errors['after'] = ApiRejectedError(
            statusCode: 409,
            code: code,
          );
          async.elapse(_tick);
          expect(state().stopCode, code);
          expect(state().messages, isEmpty);
        });
      });
    }

    test('si el acceso volvió, reabrir el chat lo reanuda', () {
      fakeAsync((async) {
        server.add(body: 'antes');
        open(async);
        server.errors['after'] = const ApiRejectedError(
          statusCode: 403,
          code: SocialErrorCode.notGroupMember,
        );
        async.elapse(_tick);
        expect(state().stopped, true);
        server.errors.clear();
        controller()
          ..setActive(false)
          ..setActive(true);
        async.flushMicrotasks();
        expect(state().stopped, false);
        expect(state().messages.single.body, 'antes');
      });
    });

    test('una página de historial en camino no vuelve a llenar la lista '
        'después de perder el acceso', () {
      fakeAsync((async) {
        for (var i = 1; i <= 60; i++) {
          server.add(body: 'm$i');
        }
        open(async);
        final gate = server.gates['before'] = Completer<void>();
        unawaited(controller().loadOlder());
        async.flushMicrotasks();
        server.errors['after'] = const ApiRejectedError(
          statusCode: 403,
          code: SocialErrorCode.banned,
        );
        async.elapse(_tick);
        expect(state().messages, isEmpty);
        gate.complete();
        async.flushMicrotasks();
        expect(state().messages, isEmpty);
        expect(state().stopCode, SocialErrorCode.banned);
      });
    });

    test('un grupo que ya no me deja entrar se detiene desde la apertura', () {
      fakeAsync((async) {
        server.errors['latest'] = const ApiRejectedError(
          statusCode: 403,
          code: SocialErrorCode.notGroupMember,
        );
        open(async);
        expect(state().stopCode, SocialErrorCode.notGroupMember);
        expect(state().loading, false);
        async.elapse(const Duration(minutes: 1));
        expect(server.calls, ['latest']);
      });
    });
  });

  group('envíos', () {
    test('aparece al instante y la respuesta del servidor lo reemplaza', () {
      fakeAsync((async) {
        open(async);
        controller().send('  Hola a todos  ');
        expect(state().pending.single.body, 'Hola a todos');
        expect(state().pending.single.status, ChatPendingStatus.sending);
        expect(state().messages, isEmpty);

        async.flushMicrotasks();
        expect(server.argsOf('sendMessage').single, {
          'groupId': _groupId,
          'body': 'Hola a todos',
          'clientKey': 'key-1',
        });
        expect(state().pending, isEmpty);
        expect(state().messages.single.clientKey, 'key-1');
        // Sondeo inmediato después de enviar, sin esperar los 2.5 s.
        expect(server.count('after'), 1);
      });
    });

    test('si llega antes por sondeo, no se duplica', () {
      fakeAsync((async) {
        open(async);
        final gate = server.gates['sendMessage'] = Completer<void>();
        controller().send('Hola');
        async.elapse(_tick);
        // El sondeo ya lo trajo con su llave.
        expect(state().pending, isEmpty);
        expect(state().messages, hasLength(1));
        gate.complete();
        async.flushMicrotasks();
        expect(state().messages, hasLength(1));
        expect(state().pending, isEmpty);
      });
    });

    test('un retiro que llega por sondeo antes de la respuesta del envío se '
        'conserva', () {
      fakeAsync((async) {
        open(async);
        final gate = server.gates['sendMessage'] = Completer<void>();
        controller().send('Texto que moderación retira');
        async.flushMicrotasks();
        // El servidor ya lo guardó (syncSeq 1) y moderación lo retira (2).
        server.change('m1', SocialMessageStatus.removed);
        async.elapse(_tick);
        expect(state().pending, isEmpty);
        expect(state().messages.single.status, SocialMessageStatus.removed);

        // Ahora llega la respuesta del POST, con la copia vieja y visible.
        gate.complete();
        async.flushMicrotasks();
        final message = state().messages.single;
        expect(message.status, SocialMessageStatus.removed);
        expect(message.body, isEmpty);
        expect(message.syncSeq, 2);
        expect(state().pending, isEmpty);
      });
    });

    test('«Reintentar» reutiliza la misma llave y no duplica', () {
      fakeAsync((async) {
        open(async);
        server.errors['sendMessage'] = Exception('sin red');
        controller().send('Hola');
        async.flushMicrotasks();
        expect(state().pending.single.status, ChatPendingStatus.failed);
        expect(state().pending.single.error, isNull);

        server.errors.clear();
        controller().retry('key-1');
        expect(state().pending.single.status, ChatPendingStatus.sending);
        async.flushMicrotasks();
        expect(server.argsOf('sendMessage').map((a) => a['clientKey']), [
          'key-1',
          'key-1',
        ]);
        expect(state().pending, isEmpty);
        expect(state().messages, hasLength(1));
      });
    });

    test('si la respuesta se perdió, el sondeo confirma el mensaje', () {
      fakeAsync((async) {
        open(async);
        server
          ..errors['sendMessage'] = Exception('se cortó')
          ..sendReachesServer = true;
        controller().send('Hola');
        async.flushMicrotasks();
        expect(state().pending.single.status, ChatPendingStatus.failed);
        async.elapse(_tick);
        expect(state().pending, isEmpty);
        expect(state().messages.single.clientKey, 'key-1');
        // Reintentar ya no tiene qué enviar.
        controller().retry('key-1');
        async.flushMicrotasks();
        expect(server.count('sendMessage'), 1);
      });
    });

    test('a las 24 horas el cliente se niega a reintentar', () {
      fakeAsync((async) {
        open(async);
        server.errors['sendMessage'] = Exception('sin red');
        controller().send('Hola');
        async.flushMicrotasks();
        server.errors.clear();
        expect(server.count('sendMessage'), 1);

        clock.now = clock.now.add(const Duration(hours: 24));
        controller().retry('key-1');
        async.flushMicrotasks();
        // La llave vencida nunca se vuelve a mandar.
        expect(server.count('sendMessage'), 1);
        final item = state().pending.single;
        expect(item.status, ChatPendingStatus.failed);
        expect(item.canRetryAt(clock.now), false);
        // Solo queda copiar el texto o descartarlo.
        expect(item.body, 'Hola');
        controller().discard('key-1');
        expect(state().pending, isEmpty);
      });
    });

    test('un minuto antes de las 24 horas todavía reintenta', () {
      fakeAsync((async) {
        open(async);
        server.errors['sendMessage'] = Exception('sin red');
        controller().send('Hola');
        async.flushMicrotasks();
        server.errors.clear();
        clock.now = clock.now.add(const Duration(hours: 23, minutes: 59));
        controller().retry('key-1');
        async.flushMicrotasks();
        expect(server.count('sendMessage'), 2);
        expect(state().pending, isEmpty);
      });
    });

    test('un rechazo con motivo deja el texto y no detiene el chat', () {
      fakeAsync((async) {
        open(async);
        server.errors['sendMessage'] = const ApiRejectedError(
          statusCode: 403,
          code: SocialErrorCode.muted,
        );
        controller().send('Hola');
        async.flushMicrotasks();
        final item = state().pending.single;
        expect(item.status, ChatPendingStatus.failed);
        expect(item.error!.code, SocialErrorCode.muted);
        expect(state().stopped, false);
        async.elapse(_tick);
        expect(server.count('after'), 1);
      });
    });

    test('enviar a un grupo del que ya no soy parte detiene el chat', () {
      fakeAsync((async) {
        open(async);
        server.errors['sendMessage'] = const ApiRejectedError(
          statusCode: 403,
          code: SocialErrorCode.notGroupMember,
        );
        controller().send('Hola');
        async.flushMicrotasks();
        expect(state().stopCode, SocialErrorCode.notGroupMember);
        // El texto no se pierde.
        expect(state().pending.single.body, 'Hola');
        async.elapse(const Duration(minutes: 1));
        expect(server.count('after'), 0);
      });
    });

    test('los envíos salen de uno en uno y en orden', () {
      fakeAsync((async) {
        open(async);
        final gate = server.gates['sendMessage'] = Completer<void>();
        controller()
          ..send('uno')
          ..send('dos');
        async.flushMicrotasks();
        expect(server.count('sendMessage'), 1);
        expect(state().pending.map((p) => p.body), ['uno', 'dos']);
        server.gates.remove('sendMessage');
        gate.complete();
        async.flushMicrotasks();
        expect(server.argsOf('sendMessage').map((a) => a['body']), [
          'uno',
          'dos',
        ]);
        expect(state().messages.map((m) => m.body), ['uno', 'dos']);
        expect(state().pending, isEmpty);
      });
    });

    test('el reintento de algo que ya borré no lo recrea', () {
      fakeAsync((async) {
        open(async);
        server
          ..errors['sendMessage'] = Exception('se cortó')
          ..sendReachesServer = true;
        controller().setActive(false);
        controller().send('Hola');
        async.flushMicrotasks();
        // Llegó al servidor y ahí se borró (por ejemplo, desde otro equipo).
        server.change('m1', SocialMessageStatus.deleted);
        server.errors.clear();
        controller().retry('key-1');
        async.flushMicrotasks();
        expect(state().pending, isEmpty);
        expect(state().messages.single.status, SocialMessageStatus.deleted);
        expect(server.lastSeq, 1);
      });
    });

    test('borrar un mensaje mío lo marca de inmediato y sondea', () {
      fakeAsync((async) {
        server.add(body: 'mío', mine: true);
        open(async);
        unawaited(controller().deleteMessage('m1'));
        async.flushMicrotasks();
        expect(server.argsOf('deleteMessage').single['messageId'], 'm1');
        final message = state().messages.single;
        expect(message.status, SocialMessageStatus.deleted);
        expect(message.body, isEmpty);
        // La lápida del servidor llegó con el sondeo inmediato.
        expect(server.count('after'), 1);
        expect(message.syncSeq, 2);
      });
    });
  });

  group('recargas', () {
    test('un cursor por debajo de lo purgado recarga la última página', () {
      fakeAsync((async) {
        server
          ..add(body: 'uno')
          ..add(body: 'dos')
          ..add(body: 'tres');
        open(async);
        expect(state().messages, hasLength(3));
        // Mientras tanto hubo cambios y una purga que dejó atrás mi cursor.
        controller().setActive(false);
        server
          ..add(body: 'cuatro')
          ..add(body: 'cinco')
          ..purge(4);
        controller().setActive(true);
        async.flushMicrotasks();
        expect(server.calls, ['latest', 'after', 'latest']);
        expect(afterArgs(), [3]);
        // El historial local se tiró: solo queda lo que el servidor tiene.
        expect(state().messages.map((m) => m.body), ['cinco']);
        expect(state().loading, false);
        async.elapse(_tick);
        expect(afterArgs(), [3, 5]);
      });
    });

    test('bloquear o desbloquear tira el historial y recarga', () {
      fakeAsync((async) {
        server.add(body: 'Texto de Ana');
        open(async);
        expect(state().messages.single.body, 'Texto de Ana');

        server.blocked.add('u1');
        container.read(socialBlockEpochProvider.notifier).bump();
        async.flushMicrotasks();
        expect(server.count('latest'), 2);
        expect(state().messages.single.blockedByMe, true);
        expect(state().messages.single.body, isEmpty);

        server.blocked.clear();
        container.read(socialBlockEpochProvider.notifier).bump();
        async.flushMicrotasks();
        expect(server.count('latest'), 3);
        expect(state().messages.single.blockedByMe, false);
        expect(state().messages.single.body, 'Texto de Ana');
      });
    });

    test('en pausa, la recarga por bloqueo espera a que el chat vuelva', () {
      fakeAsync((async) {
        server.add(body: 'Texto de Ana');
        open(async);
        controller().setActive(false);
        server.blocked.add('u1');
        container.read(socialBlockEpochProvider.notifier).bump();
        async.elapse(const Duration(minutes: 1));
        expect(server.count('latest'), 1);
        // Lo viejo, con texto, ya no está en memoria.
        expect(state().messages, isEmpty);
        controller().setActive(true);
        async.flushMicrotasks();
        expect(server.count('latest'), 2);
        expect(state().messages.single.blockedByMe, true);
      });
    });

    test('el sondeo que estaba en camino al bloquear se descarta', () {
      fakeAsync((async) {
        server.add(body: 'Texto de Ana');
        open(async);
        final gate = server.gates['after'] = Completer<void>();
        server.add(body: 'Otro de Ana');
        async.elapse(_tick);
        expect(server.count('after'), 1);
        server.blocked.add('u1');
        container.read(socialBlockEpochProvider.notifier).bump();
        async.flushMicrotasks();
        server.gates.remove('after');
        gate.complete();
        async.flushMicrotasks();
        // Nada con texto de la respuesta vieja.
        expect(state().messages, hasLength(2));
        expect(state().messages.every((m) => m.body.isEmpty), true);
      });
    });

    test('una respuesta que llega después de cambiar la generación se '
        'descarta', () {
      fakeAsync((async) {
        server.add(body: 'de la cuenta anterior');
        open(async);
        final poll = server.gates['after'] = Completer<void>();
        final send = server.gates['sendMessage'] = Completer<void>();
        server.add(body: 'nuevo para la cuenta anterior');
        controller().send('mío, de la cuenta anterior');
        async.elapse(_tick);
        expect(server.count('after'), 1);
        expect(server.count('sendMessage'), 1);

        // Cierre de sesión forzado: todo queda vacío y en pausa.
        container.read(socialGenerationProvider.notifier).bump();
        async.flushMicrotasks();
        expect(state().messages, isEmpty);
        expect(state().pending, isEmpty);

        poll.complete();
        send.complete();
        async.flushMicrotasks();
        async.elapse(const Duration(minutes: 1));
        expect(state().messages, isEmpty);
        expect(state().pending, isEmpty);
        // Nada se pide para la cuenta nueva hasta que abra el chat.
        expect(server.count('latest'), 1);
        expect(server.count('after'), 1);
        expect(server.count('sendMessage'), 1);

        // La siguiente cuenta abre el chat y solo ve lo suyo.
        controller().setActive(true);
        async.flushMicrotasks();
        expect(server.count('latest'), 2);
        expect(state().pending, isEmpty);
      });
    });
  });

  group('historial', () {
    test('«before» trae lo anterior sin mover el cursor', () {
      fakeAsync((async) {
        for (var i = 1; i <= 120; i++) {
          server.add(body: 'm$i');
        }
        open(async);
        expect(state().messages, hasLength(50));
        expect(state().messages.first.seq, 71);
        expect(state().hasMoreBefore, true);

        unawaited(controller().loadOlder());
        expect(state().loadingOlder, true);
        async.flushMicrotasks();
        expect(server.argsOf('before').single['before'], 71);
        expect(server.argsOf('before').single['limit'], 50);
        expect(state().messages, hasLength(100));
        expect(state().messages.first.seq, 21);
        expect(state().loadingOlder, false);

        async.elapse(_tick);
        expect(afterArgs(), [120]);

        unawaited(controller().loadOlder());
        async.flushMicrotasks();
        expect(state().messages, hasLength(120));
        expect(state().hasMoreBefore, false);
        unawaited(controller().loadOlder());
        async.flushMicrotasks();
        expect(server.count('before'), 2);
      });
    });

    test('un retiro de un mensaje más antiguo que lo cargado no deja hueco; '
        'la página anterior lo trae con su estado', () {
      fakeAsync((async) {
        for (var i = 1; i <= 60; i++) {
          server.add(body: 'm$i');
        }
        open(async);
        expect(state().messages.first.seq, 11);
        server.change('m3', SocialMessageStatus.removed);
        server.change('m20', SocialMessageStatus.removed);
        async.elapse(_tick);
        // El 20 ya estaba cargado y cambia; el 3 no aparece suelto arriba.
        expect(state().messages, hasLength(50));
        expect(state().messages.first.seq, 11);
        expect(
          state().messages.firstWhere((m) => m.seq == 20).status,
          SocialMessageStatus.removed,
        );
        unawaited(controller().loadOlder());
        async.flushMicrotasks();
        expect(state().messages, hasLength(60));
        expect(
          state().messages.firstWhere((m) => m.seq == 3).status,
          SocialMessageStatus.removed,
        );
      });
    });

    test('una página anterior que llega tarde no revive un mensaje que la '
        'moderación retiró mientras venía (CM-2C-01)', () {
      fakeAsync((async) {
        for (var i = 1; i <= 60; i++) {
          server.add(body: 'm$i');
        }
        open(async);
        // La página sale con el 3 visible y se queda en camino.
        final gate = server.gates['before'] = Completer<void>();
        unawaited(controller().loadOlder());
        async.flushMicrotasks();
        server.change('m3', SocialMessageStatus.removed);
        async.elapse(_tick);
        gate.complete();
        async.flushMicrotasks();
        expect(state().messages, hasLength(60));
        expect(
          state().messages.firstWhere((m) => m.seq == 3).status,
          SocialMessageStatus.removed,
        );
        // Ningún sondeo posterior lo vuelve a mostrar.
        async.elapse(const Duration(seconds: 30));
        expect(
          state().messages.firstWhere((m) => m.seq == 3).status,
          SocialMessageStatus.removed,
        );
      });
    });

    test('si falla, queda el aviso para reintentar', () {
      fakeAsync((async) {
        for (var i = 1; i <= 60; i++) {
          server.add(body: 'm$i');
        }
        open(async);
        server.errors['before'] = Exception('sin red');
        unawaited(controller().loadOlder());
        async.flushMicrotasks();
        expect(state().olderFailed, true);
        expect(state().messages, hasLength(50));
        server.errors.clear();
        unawaited(controller().loadOlder());
        async.flushMicrotasks();
        expect(state().olderFailed, false);
        expect(state().messages, hasLength(60));
      });
    });
  });

  group('leídos', () {
    test('con la lista al final avisa a los 2 s, una vez por novedad', () {
      fakeAsync((async) {
        server
          ..groups = [chatGroup(_groupId, unread: 2)]
          ..add()
          ..add()
          ..unreadCount = 2;
        container.listen(socialGroupsProvider, (_, _) {});
        async.flushMicrotasks();
        open(async);
        async.elapse(const Duration(milliseconds: 1900));
        expect(server.count('markRead'), 0);
        async.elapse(const Duration(milliseconds: 100));
        expect(server.argsOf('markRead').single['seq'], 2);
        // La lista de grupos ya no muestra pendientes.
        expect(
          container.read(socialGroupsProvider).value!.single.unreadCount,
          0,
        );
        async.elapse(const Duration(seconds: 30));
        expect(server.count('markRead'), 1);

        // Lejos del final no se marca nada.
        controller().setAtBottom(false);
        server.add();
        async.elapse(const Duration(seconds: 10));
        expect(server.count('markRead'), 1);
        controller().setAtBottom(true);
        async.elapse(const Duration(seconds: 2));
        expect(server.argsOf('markRead').last['seq'], 3);
        expect(server.count('markRead'), 2);
      });
    });

    test('sin mensajes por leer no avisa al abrir', () {
      fakeAsync((async) {
        server
          ..add()
          ..unreadCount = 0;
        open(async);
        async.elapse(const Duration(seconds: 10));
        expect(server.count('markRead'), 0);
      });
    });

    test('en pausa no avisa', () {
      fakeAsync((async) {
        server
          ..add()
          ..unreadCount = 1;
        open(async);
        controller().setActive(false);
        async.elapse(const Duration(seconds: 10));
        expect(server.count('markRead'), 0);
      });
    });
  });
}
