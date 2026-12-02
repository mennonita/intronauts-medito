import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/views/social/live/social_chat_view.dart';
import 'package:medito/views/social/live/social_groups_view.dart';

import 'fake_social_groups_repository.dart';

void main() {
  late FakeSocialGroupsRepository server;

  setUp(() => server = FakeSocialGroupsRepository());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      await liveTestApp(groups: server, child: const SocialGroupsView()),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mis grupos van primero, con sus mensajes sin leer', (
    tester,
  ) async {
    server.groups = [
      chatGroup('g2', name: 'Grupo abierto', joined: false, members: 1),
      chatGroup(
        'g1',
        name: 'Sangha Centro',
        unread: 3,
        kind: SocialGroupKind.sangha,
      ),
      chatGroup('g3', name: 'Con llave', joined: false, needsCode: true),
    ];
    await pump(tester);
    expect(find.text('Mis grupos'), findsOneWidget);
    expect(find.text('Otros grupos'), findsOneWidget);
    final mine = tester.getTopLeft(
      find.byKey(const ValueKey('social_group_g1')),
    );
    final other = tester.getTopLeft(
      find.byKey(const ValueKey('social_group_g2')),
    );
    expect(mine.dy, lessThan(other.dy));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('social_group_unread_g1')),
        matching: find.text('3'),
      ),
      findsOneWidget,
    );
    expect(find.text('Sangha · 3 personas'), findsOneWidget);
    expect(find.text('1 persona'), findsOneWidget);
    expect(find.text('3 personas · Con código'), findsOneWidget);
    expect(find.byKey(const ValueKey('social_group_join_g1')), findsNothing);
    expect(find.byKey(const ValueKey('social_group_join_g2')), findsOneWidget);
  });

  testWidgets('sin grupos muestra el aviso', (tester) async {
    await pump(tester);
    expect(find.byKey(const ValueKey('social_groups_empty')), findsOneWidget);
    expect(find.text('Todavía no hay grupos.'), findsOneWidget);
  });

  testWidgets('si la lista falla se puede reintentar', (tester) async {
    server.errors['fetchGroups'] = Exception('sin red');
    await pump(tester);
    expect(find.byKey(const ValueKey('social_groups_retry')), findsOneWidget);
    server.errors.clear();
    server.groups = [chatGroup('g1')];
    await tester.tap(find.byKey(const ValueKey('social_groups_retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('social_group_g1')), findsOneWidget);
  });

  testWidgets('abrir un grupo mío muestra su chat y al volver se refresca', (
    tester,
  ) async {
    server.groups = [chatGroup('g1', name: 'Sangha Centro', unread: 2)];
    server.add(body: 'Hola sangha');
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('social_group_g1')));
    await tester.pumpAndSettle();
    expect(find.byType(SocialChatView), findsOneWidget);
    expect(find.text('Hola sangha'), findsOneWidget);

    server.groups = [chatGroup('g1', name: 'Sangha Centro')];
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(server.count('fetchGroups'), 2);
    expect(find.byKey(const ValueKey('social_group_unread_g1')), findsNothing);
  });

  testWidgets('«Unirme» a un grupo abierto entra directo al chat', (
    tester,
  ) async {
    server.groups = [chatGroup('g2', name: 'Grupo abierto', joined: false)];
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('social_group_join_g2')));
    await tester.pumpAndSettle();
    expect(server.argsOf('joinGroup').single, {'groupId': 'g2', 'code': null});
    expect(find.byType(SocialChatView), findsOneWidget);
    expect(find.text('Te uniste al grupo.'), findsOneWidget);
  });

  testWidgets('un grupo con código lo pide y avisa si es incorrecto', (
    tester,
  ) async {
    server.groups = [
      chatGroup('g3', name: 'Con llave', joined: false, needsCode: true),
    ];
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('social_group_join_g3')));
    await tester.pumpAndSettle();
    expect(find.text('Código del grupo'), findsOneWidget);
    // Sin código no se puede enviar.
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('social_group_code_submit')),
          )
          .onPressed,
      isNull,
    );

    await tester.enterText(
      find.byKey(const ValueKey('social_group_code')),
      'MAL',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('social_group_code_submit')));
    await tester.pumpAndSettle();
    expect(find.text('El código no es correcto.'), findsOneWidget);
    expect(find.byType(SocialChatView), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('social_group_code')),
      'LOTO',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('social_group_code_submit')));
    await tester.pumpAndSettle();
    expect(server.argsOf('joinGroup').last['code'], 'LOTO');
    expect(find.byType(SocialChatView), findsOneWidget);
  });

  testWidgets('si cambia la cuenta, el chat abierto se cierra y deja de '
      'sondear', (tester) async {
    server.groups = [chatGroup('g1', name: 'Sangha Centro')];
    server.add(body: 'Hola sangha');
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('social_group_g1')));
    await tester.pumpAndSettle();
    expect(find.byType(SocialChatView), findsOneWidget);

    server.groups = [];
    ProviderScope.containerOf(
      tester.element(find.byType(SocialChatView)),
    ).read(socialGenerationProvider.notifier).bump();
    await tester.pumpAndSettle();
    expect(find.byType(SocialChatView), findsNothing);
    expect(find.text('Hola sangha'), findsNothing);
    final polls = server.count('after');
    final loads = server.count('latest');
    await tester.pump(const Duration(seconds: 30));
    expect(server.count('after'), polls);
    expect(server.count('latest'), loads);
  });

  testWidgets('«Salir del grupo» pide confirmación y regresa a la lista', (
    tester,
  ) async {
    server.groups = [chatGroup('g1', name: 'Sangha Centro')];
    server.add(body: 'Hola sangha');
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('social_group_g1')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('social_chat_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('social_chat_leave')));
    await tester.pumpAndSettle();
    expect(find.text('¿Salir del grupo?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('social_group_leave_confirm')));
    await tester.pumpAndSettle();

    expect(server.argsOf('leaveGroup').single['groupId'], 'g1');
    expect(find.byType(SocialChatView), findsNothing);
    expect(find.text('Saliste del grupo.'), findsOneWidget);
    expect(find.byKey(const ValueKey('social_group_join_g1')), findsOneWidget);

    // Al volver a entrar no queda nada del historial anterior en memoria.
    final polls = server.count('after');
    await tester.pump(const Duration(seconds: 10));
    expect(server.count('after'), polls);
  });
}
