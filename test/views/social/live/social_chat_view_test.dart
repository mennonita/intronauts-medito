import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/models/social/social_error_code.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/social/social_actions.dart';
import 'package:medito/views/social/live/social_chat_view.dart';

import '../fake_social_repository.dart';
import 'fake_social_groups_repository.dart';

void main() {
  late FakeSocialGroupsRepository server;
  late FakeSocialRepository social;
  late TestClock clock;

  setUp(() {
    server = FakeSocialGroupsRepository();
    social = FakeSocialRepository();
    clock = TestClock();
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      await liveTestApp(
        groups: server,
        social: social,
        clock: clock,
        child: SocialChatView(group: chatGroup('g1', name: 'Sangha Centro')),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder message(String id) => find.byKey(ValueKey('social_chat_message_$id'));

  Future<void> longPress(WidgetTester tester, String id) async {
    await tester.longPress(message(id));
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(
      find.byKey(const ValueKey('social_chat_input')),
      text,
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('social_chat_send')));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('muestra el aviso de moderación, texto plano y la insignia '
      '«Equipo»', (tester) async {
    server
      ..add(
        author: member('s1', 'Equipo Casa Tíbet', staff: true),
        body: 'Bienvenidos',
      )
      ..add(body: 'Visita https://ejemplo.org **hoy**');
    await pump(tester);
    expect(find.byKey(const ValueKey('social_chat_notice')), findsOneWidget);
    expect(
      find.text('El equipo de moderación puede leer los chats de grupo.'),
      findsOneWidget,
    );
    expect(find.text('Sangha Centro'), findsOneWidget);
    expect(find.text('Bienvenidos'), findsOneWidget);
    // Sin Markdown ni enlaces: el texto se ve tal cual.
    expect(find.text('Visita https://ejemplo.org **hoy**'), findsOneWidget);
    expect(find.text('Ana López'), findsOneWidget);
    expect(
      find.descendant(
        of: message('m1'),
        matching: find.byKey(const ValueKey('social_staff_badge')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: message('m2'),
        matching: find.byKey(const ValueKey('social_staff_badge')),
      ),
      findsNothing,
    );
  });

  testWidgets('sin mensajes invita a escribir el primero', (tester) async {
    await pump(tester);
    expect(find.byKey(const ValueKey('social_chat_empty')), findsOneWidget);
  });

  testWidgets('lo retirado, lo borrado y lo bloqueado se ven sin texto ni '
      'acciones', (tester) async {
    server
      ..add(id: 'r', body: 'Texto retirado')
      ..add(id: 'd', body: 'Texto borrado')
      ..add(
        id: 'b',
        author: member('u9', 'Persona Bloqueada'),
        body: 'Texto bloqueado',
      )
      ..change('r', SocialMessageStatus.removed)
      ..change('d', SocialMessageStatus.deleted)
      ..blocked.add('u9');
    await pump(tester);
    expect(find.text('Mensaje retirado por moderación.'), findsOneWidget);
    expect(find.text('Mensaje eliminado.'), findsOneWidget);
    expect(find.text('Mensaje de una persona que bloqueaste.'), findsOneWidget);
    expect(find.textContaining('Texto'), findsNothing);
    expect(find.text('Persona Bloqueada'), findsNothing);

    await longPress(tester, 'r');
    expect(find.byKey(const ValueKey('social_action_report')), findsNothing);
    await longPress(tester, 'b');
    expect(find.byKey(const ValueKey('social_action_report')), findsNothing);
  });

  testWidgets('mantener presionado ofrece las acciones que tocan', (
    tester,
  ) async {
    server
      ..add(id: 'otro', body: 'De otra persona')
      ..add(
        id: 'equipo',
        author: member('s1', 'Equipo Casa', staff: true),
        body: 'Del equipo',
      )
      ..add(id: 'mio', body: 'Mío', mine: true);
    await pump(tester);

    await longPress(tester, 'otro');
    expect(find.byKey(const ValueKey('social_action_report')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_action_block')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_action_delete')), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await longPress(tester, 'equipo');
    expect(find.byKey(const ValueKey('social_action_report')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_action_block')), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await longPress(tester, 'mio');
    expect(find.byKey(const ValueKey('social_action_report')), findsNothing);
    expect(find.byKey(const ValueKey('social_action_block')), findsNothing);
    expect(find.byKey(const ValueKey('social_action_delete')), findsOneWidget);
  });

  testWidgets('reportar un mensaje manda su id como «message»', (tester) async {
    server.add(id: 'otro', body: 'De otra persona');
    await pump(tester);
    await longPress(tester, 'otro');
    await tester.tap(find.byKey(const ValueKey('social_action_report')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('social_report_reason_spam')));
    await tester.pump();
    await tester.ensureVisible(
      find.byKey(const ValueKey('social_report_send')),
    );
    await tester.tap(find.byKey(const ValueKey('social_report_send')));
    await tester.pumpAndSettle();
    final report = social.sent.firstWhere((c) => c.method == 'report');
    expect(report.args['target'], 'message');
    expect(report.args['id'], 'otro');
  });

  testWidgets('bloquear recarga el chat y oculta los mensajes de esa persona', (
    tester,
  ) async {
    server.add(id: 'otro', body: 'De otra persona');
    await pump(tester);
    await longPress(tester, 'otro');
    await tester.tap(find.byKey(const ValueKey('social_action_block')));
    await tester.pumpAndSettle();
    // El servidor ya la tiene bloqueada cuando llega la recarga.
    server.blocked.add('u1');
    await tester.tap(find.byKey(const ValueKey('social_confirm')));
    await tester.pumpAndSettle();
    expect(social.count('setBlock'), 1);
    expect(server.count('latest'), 2);
    expect(find.text('De otra persona'), findsNothing);
    expect(find.text('Mensaje de una persona que bloqueaste.'), findsOneWidget);
  });

  testWidgets('desbloquear sin salir del chat vuelve a mostrar el texto', (
    tester,
  ) async {
    server
      ..add(body: 'Texto de Ana')
      ..blocked.add('u1');
    await pump(tester);
    expect(find.text('Texto de Ana'), findsNothing);
    expect(find.text('Mensaje de una persona que bloqueaste.'), findsOneWidget);

    // Se desbloquea (desde «Mi perfil de comunidad») con el chat abierto.
    server.blocked.clear();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SocialChatView)),
    );
    await container.read(socialActionsProvider).setBlock('u1', on: false);
    await tester.pumpAndSettle();
    expect(find.text('Texto de Ana'), findsOneWidget);
    expect(find.text('Mensaje de una persona que bloqueaste.'), findsNothing);
    expect(find.text('Ana López'), findsOneWidget);
  });

  testWidgets('eliminar un mensaje mío pide confirmación', (tester) async {
    server.add(id: 'mio', body: 'Mío', mine: true);
    await pump(tester);
    await longPress(tester, 'mio');
    await tester.tap(find.byKey(const ValueKey('social_action_delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('social_confirm')));
    await tester.pumpAndSettle();
    expect(server.argsOf('deleteMessage').single['messageId'], 'mio');
    expect(find.text('Mío'), findsNothing);
    expect(find.text('Mensaje eliminado.'), findsOneWidget);
  });

  testWidgets('un mensaje mío retirado se puede eliminar sin ver su texto '
      '(CM-2C-22)', (tester) async {
    server
      ..add(id: 'mio', body: 'Texto mío', mine: true)
      ..change('mio', SocialMessageStatus.removed);
    await pump(tester);
    expect(find.textContaining('Texto mío'), findsNothing);
    await longPress(tester, 'mio');
    expect(find.byKey(const ValueKey('social_action_report')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('social_action_delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('social_confirm')));
    await tester.pumpAndSettle();
    expect(server.argsOf('deleteMessage').single['messageId'], 'mio');
    expect(find.text('Mensaje eliminado.'), findsOneWidget);
  });

  testWidgets('enviar agrega el mensaje y limpia el campo', (tester) async {
    await pump(tester);
    // Sin texto no se puede enviar.
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('social_chat_send')))
          .onPressed,
      isNull,
    );
    await send(tester, 'Hola a todos');
    expect(server.argsOf('sendMessage').single['body'], 'Hola a todos');
    expect(find.text('Hola a todos'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('social_chat_input')))
          .controller!
          .text,
      isEmpty,
    );
    expect(find.byKey(const ValueKey('social_pending_retry')), findsNothing);
  });

  testWidgets('un envío fallido ofrece «Reintentar» con la misma llave', (
    tester,
  ) async {
    await pump(tester);
    server.errors['sendMessage'] = Exception('sin red');
    await send(tester, 'Hola');
    expect(find.text('Hola'), findsOneWidget);
    expect(find.text('No se pudo enviar.'), findsOneWidget);
    expect(find.byKey(const ValueKey('social_pending_retry')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_pending_copy')), findsNothing);

    server.errors.clear();
    await tester.tap(find.byKey(const ValueKey('social_pending_retry')));
    await tester.pump();
    await tester.pump();
    expect(
      server.argsOf('sendMessage').map((a) => a['clientKey']).toSet(),
      hasLength(1),
    );
    expect(server.count('sendMessage'), 2);
    expect(find.byKey(const ValueKey('social_pending_retry')), findsNothing);
    expect(find.text('Hola'), findsOneWidget);
  });

  testWidgets('pasadas 24 horas solo quedan «Copiar texto» y «Descartar»', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    await pump(tester);
    server.errors['sendMessage'] = Exception('sin red');
    await send(tester, 'Texto que no salió');
    server.errors.clear();

    clock.now = clock.now.add(const Duration(hours: 24));
    // El botón viejo sigue a la vista; tocarlo no manda nada.
    await tester.tap(find.byKey(const ValueKey('social_pending_retry')));
    await tester.pump();
    await tester.pump();
    expect(server.count('sendMessage'), 1);
    expect(find.byKey(const ValueKey('social_pending_retry')), findsNothing);
    expect(find.byKey(const ValueKey('social_pending_copy')), findsOneWidget);
    expect(
      find.text(
        'Ya no se puede reintentar. Copia tu texto si quieres volver a '
        'escribirlo.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('social_pending_copy')));
    await tester.pump();
    expect(copied, ['Texto que no salió']);
    await tester.tap(find.byKey(const ValueKey('social_pending_discard')));
    await tester.pump();
    expect(find.text('Texto que no salió'), findsNothing);
  });

  testWidgets('si ya no soy parte del grupo, un aviso reemplaza al campo', (
    tester,
  ) async {
    server.errors['latest'] = const ApiRejectedError(
      statusCode: 403,
      code: SocialErrorCode.notGroupMember,
    );
    await pump(tester);
    expect(find.byKey(const ValueKey('social_chat_stopped')), findsOneWidget);
    expect(find.text('No eres parte de este grupo.'), findsOneWidget);
    expect(find.byKey(const ValueKey('social_chat_input')), findsNothing);
  });

  testWidgets('una cuenta sin acceso (403 `unauthorized`) detiene el chat', (
    tester,
  ) async {
    server.errors['latest'] = const ApiRejectedError(
      statusCode: 403,
      code: 'unauthorized',
    );
    await pump(tester);
    expect(find.byKey(const ValueKey('social_chat_stopped')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_chat_input')), findsNothing);
  });

  testWidgets('el límite cuenta puntos de código como el servidor', (
    tester,
  ) async {
    await pump(tester);
    final field = find.byKey(const ValueKey('social_chat_input'));
    // Cada emoji de familia son 7 puntos de código y un solo carácter.
    const family = '👨‍👩‍👧‍👦';
    await tester.enterText(field, family * 400);
    await tester.pump();
    final text = tester.widget<TextField>(field).controller!.text;
    expect(text.runes.length, lessThanOrEqualTo(2000));
    expect(text.runes.length, greaterThan(1990));
  });

  testWidgets('en silencio por moderación se puede leer pero no escribir', (
    tester,
  ) async {
    social.profile = const SocialProfile(
      registered: true,
      name: 'Persona de Prueba',
      sanction: SocialSanction(kind: SocialSanctionKind.muted),
    );
    server.add(body: 'Se puede leer');
    await pump(tester);
    expect(find.text('Se puede leer'), findsOneWidget);
    expect(find.byKey(const ValueKey('social_muted_banner')), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('social_chat_input')))
          .enabled,
      false,
    );
  });

  testWidgets('con otra pantalla encima no sondea ni marca leído; al '
      'volver se pone al día', (tester) async {
    await pump(tester);
    Navigator.of(tester.element(find.byType(SocialChatView))).push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('encima')),
      ),
    );
    await tester.pumpAndSettle();
    final polls = server.count('after');
    final reads = server.count('markRead');
    server.add(body: 'Mientras tanto');
    await tester.pump(const Duration(seconds: 30));
    expect(server.count('after'), polls);
    expect(server.count('markRead'), reads);
    Navigator.of(tester.element(find.text('encima'))).pop();
    await tester.pumpAndSettle();
    expect(server.count('after'), greaterThan(polls));
    expect(find.text('Mientras tanto'), findsOneWidget);
  });

  testWidgets('con el chat abierto llegan los mensajes nuevos; al cerrarlo '
      'deja de sondear', (tester) async {
    await pump(tester);
    server.add(body: 'Recién llegado');
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump();
    expect(find.text('Recién llegado'), findsOneWidget);

    // La app pasa a segundo plano: en pausa.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    final polls = server.count('after');
    await tester.pump(const Duration(seconds: 30));
    expect(server.count('after'), polls);
    // Al volver sondea de inmediato.
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(server.count('after'), polls + 1);
  });

  testWidgets('al subir hasta el principio carga los mensajes anteriores', (
    tester,
  ) async {
    for (var i = 1; i <= 60; i++) {
      server.add(body: 'Mensaje $i');
    }
    await pump(tester);
    expect(find.text('Mensaje 60'), findsOneWidget);
    expect(server.count('before'), 0);
    await tester.drag(
      find.byKey(const ValueKey('social_chat_list')),
      const Offset(0, 6000),
    );
    await tester.pumpAndSettle();
    expect(server.count('before'), 1);
    expect(server.argsOf('before').single['before'], 11);
  });
}
