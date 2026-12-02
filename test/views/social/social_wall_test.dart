import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/views/social/wall/social_wall_view.dart';

import 'fake_social_repository.dart';

void main() {
  late FakeSocialRepository repository;
  late TestClock clock;

  setUp(() {
    repository = FakeSocialRepository();
    clock = TestClock();
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      await socialTestApp(
        repository: repository,
        clock: clock,
        child: const SocialWallView(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> submitCompose(WidgetTester tester) async {
    final submit = find.byKey(const ValueKey('social_compose_submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
  }

  Future<void> openMenu(WidgetTester tester, String postId) async {
    await tester.tap(
      find.descendant(
        of: find.byKey(ValueKey('social_post_$postId')),
        matching: find.byKey(const ValueKey('social_item_menu')),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('muestra publicaciones con texto plano e insignia «Equipo»', (
    tester,
  ) async {
    repository.posts = [
      post('p1', body: 'Visita https://ejemplo.org **hoy**'),
      post(
        'p2',
        author: member('staff1', 'Equipo Casa Tíbet', staff: true),
        body: 'Aviso del equipo',
      ),
    ];
    await pump(tester);
    // El texto se muestra tal cual, sin Markdown.
    expect(find.text('Visita https://ejemplo.org **hoy**'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('social_post_p2')),
        matching: find.byKey(const ValueKey('social_staff_badge')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('social_post_p1')),
        matching: find.byKey(const ValueKey('social_staff_badge')),
      ),
      findsNothing,
    );
  });

  testWidgets('el menú de cada publicación sigue la tabla de acciones', (
    tester,
  ) async {
    repository.posts = [
      post('p1'),
      post('p2', author: member('s', 'Equipo Casa', staff: true)),
      post('p3', author: member('me', 'Persona de Prueba'), mine: true),
    ];
    await pump(tester);

    await openMenu(tester, 'p1');
    expect(find.byKey(const ValueKey('social_action_report')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_action_block')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_action_delete')), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await openMenu(tester, 'p2');
    expect(find.byKey(const ValueKey('social_action_report')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_action_block')), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await openMenu(tester, 'p3');
    expect(find.byKey(const ValueKey('social_action_report')), findsNothing);
    expect(find.byKey(const ValueKey('social_action_delete')), findsOneWidget);
  });

  testWidgets('reportar manda motivo y nota', (tester) async {
    repository.posts = [post('p1')];
    await pump(tester);
    await openMenu(tester, 'p1');
    await tester.tap(find.byKey(const ValueKey('social_action_report')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('social_report_reason_abuse')));
    await tester.enterText(
      find.byKey(const ValueKey('social_report_note')),
      'Insulta a otra persona',
    );
    await tester.tap(find.byKey(const ValueKey('social_report_send')));
    await tester.pumpAndSettle();

    final args = repository.sent.firstWhere((s) => s.method == 'report').args;
    expect(args, {
      'target': 'post',
      'id': 'p1',
      'reason': 'abuse',
      'note': 'Insulta a otra persona',
    });
    expect(
      find.text('Gracias. El equipo de moderación lo revisará.'),
      findsOneWidget,
    );
  });

  testWidgets('bloquear pide confirmación y recarga el muro', (tester) async {
    repository.posts = [post('p1', author: member('u9', 'Juan Pérez'))];
    await pump(tester);
    await openMenu(tester, 'p1');
    await tester.tap(find.byKey(const ValueKey('social_action_block')));
    await tester.pumpAndSettle();
    expect(find.text('¿Bloquear a Juan Pérez?'), findsOneWidget);

    repository.posts = [];
    await tester.tap(find.byKey(const ValueKey('social_confirm')));
    await tester.pumpAndSettle();

    expect(repository.sent.firstWhere((s) => s.method == 'setBlock').args, {
      'userId': 'u9',
      'on': true,
    });
    expect(find.byKey(const ValueKey('social_post_p1')), findsNothing);
    expect(repository.count('fetchPosts'), 2);
  });

  testWidgets('eliminar lo propio lo quita del muro', (tester) async {
    repository.posts = [post('p3', mine: true)];
    await pump(tester);
    await openMenu(tester, 'p3');
    await tester.tap(find.byKey(const ValueKey('social_action_delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('social_confirm')));
    await tester.pumpAndSettle();

    expect(repository.count('deletePost'), 1);
    expect(find.byKey(const ValueKey('social_post_p3')), findsNothing);
  });

  testWidgets('«Gracias» cambia el conteo al instante', (tester) async {
    repository.posts = [post('p1', reactions: 2)];
    repository.reactionResult = (count: 3, mine: true);
    await pump(tester);
    expect(find.text('Gracias · 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('social_thanks_p1')));
    await tester.pumpAndSettle();
    expect(find.text('Gracias · 3'), findsOneWidget);
  });

  testWidgets('publicar sin red deja «Reintentar»; a las 24 h «Copiar texto»', (
    tester,
  ) async {
    await pump(tester);
    repository.errors['createPost'] = const NetworkConnectionError();

    await tester.tap(find.byKey(const ValueKey('social_wall_compose')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('social_compose_text')),
      'Hoy medité en el parque',
    );
    await submitCompose(tester);

    expect(
      find.text('No se pudo enviar. Quedó guardado para reintentar.'),
      findsOneWidget,
    );
    expect(find.text('Hoy medité en el parque'), findsOneWidget);
    expect(find.byKey(const ValueKey('social_pending_retry')), findsOneWidget);
    final key = repository.sent
        .firstWhere((s) => s.method == 'createPost')
        .args['clientKey'];

    // Reintentar con red usa la misma llave y publica.
    repository.errors.remove('createPost');
    await tester.tap(find.byKey(const ValueKey('social_pending_retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('social_pending_retry')), findsNothing);
    expect(find.byKey(ValueKey('social_post_new-$key')), findsOneWidget);
    expect(
      repository.sent
          .where((s) => s.method == 'createPost')
          .map((s) => s.args['clientKey']),
      [key, key],
    );
  });

  testWidgets('un pendiente de hace 24 horas ya no se reintenta', (
    tester,
  ) async {
    await pump(tester);
    repository.errors['createPost'] = const TimeoutError();
    await tester.tap(find.byKey(const ValueKey('social_wall_compose')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('social_compose_text')),
      'Gracias a todas',
    );
    await submitCompose(tester);

    clock.now = clock.now.add(const Duration(hours: 24, minutes: 1));
    // El reintento vencido no manda la llave y cambia los botones.
    await tester.tap(find.byKey(const ValueKey('social_pending_retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('social_pending_retry')), findsNothing);
    expect(find.byKey(const ValueKey('social_pending_copy')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('social_pending_discard')),
      findsOneWidget,
    );

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    await tester.tap(find.byKey(const ValueKey('social_pending_copy')));
    await tester.pumpAndSettle();
    expect(copied, 'Gracias a todas');

    await tester.tap(find.byKey(const ValueKey('social_pending_discard')));
    await tester.pumpAndSettle();
    expect(find.text('Gracias a todas'), findsNothing);
    expect(repository.count('createPost'), 1);
  });

  testWidgets('un rechazo deja la redacción abierta con su motivo', (
    tester,
  ) async {
    await pump(tester);
    repository.errors['createPost'] = const ApiRejectedError(
      statusCode: 422,
      code: 'blocked_word',
    );
    await tester.tap(find.byKey(const ValueKey('social_wall_compose')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('social_compose_text')),
      'texto con palabra bloqueada',
    );
    await submitCompose(tester);

    expect(
      find.text('Tu texto tiene palabras que esta comunidad no permite.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('social_compose_text')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_pending_retry')), findsNothing);
  });

  testWidgets('en silencio puede leer pero no publicar', (tester) async {
    repository.profile = SocialProfile(
      registered: true,
      name: 'Ana López',
      sanction: SocialSanction(
        kind: SocialSanctionKind.muted,
        until: DateTime(2026, 12, 9),
      ),
    );
    repository.posts = [post('p1')];
    await pump(tester);
    expect(find.byKey(const ValueKey('social_post_p1')), findsOneWidget);
    expect(find.byKey(const ValueKey('social_muted_banner')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('social_wall_compose')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('social_compose_text')),
      'Hola',
    );
    await tester.pump();
    final submit = tester.widget<FilledButton>(
      find.byKey(const ValueKey('social_compose_submit')),
    );
    expect(submit.onPressed, isNull);
  });

  testWidgets('CM-69: mientras se envía, el texto no se puede cambiar', (
    tester,
  ) async {
    await pump(tester);
    repository.gates['createPost'] = Completer<void>();
    await tester.tap(find.byKey(const ValueKey('social_wall_compose')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('social_compose_text')),
      'Primera versión',
    );
    final submit = find.byKey(const ValueKey('social_compose_submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();

    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('social_compose_text')),
    );
    expect(field.readOnly, isTrue);
    repository.gates['createPost']!.complete();
    await tester.pumpAndSettle();
    expect(
      repository.sent.firstWhere((s) => s.method == 'createPost').args['body'],
      'Primera versión',
    );
  });

  testWidgets('CM-74: al vencer el silencio se puede volver a publicar', (
    tester,
  ) async {
    repository.profile = SocialProfile(
      registered: true,
      name: 'Ana López',
      sanction: SocialSanction(
        kind: SocialSanctionKind.muted,
        until: clock.now.add(const Duration(minutes: 1)),
      ),
    );
    await pump(tester);
    expect(find.byKey(const ValueKey('social_muted_banner')), findsOneWidget);

    // El servidor ya levantó el silencio; la app lo vuelve a pedir sola.
    repository.profile = const SocialProfile(
      registered: true,
      name: 'Ana López',
    );
    clock.now = clock.now.add(const Duration(minutes: 2));
    await tester.pump(const Duration(seconds: 62));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('social_muted_banner')), findsNothing);
    expect(repository.count('fetchMe'), 2);
  });

  testWidgets('CM-78: una expulsión cierra el detalle abierto', (tester) async {
    repository.posts = [post('p1')];
    await pump(tester);
    await tester.tap(find.text('Texto de prueba'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('social_comment_field')), findsOneWidget);

    repository.profile = const SocialProfile(
      registered: true,
      name: 'Persona de Prueba',
      sanction: SocialSanction(kind: SocialSanctionKind.banned),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const ValueKey('social_comment_field'))),
    );
    container.invalidate(socialProfileProvider);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('social_comment_field')), findsNothing);
    expect(find.byKey(const ValueKey('social_banned')), findsWidgets);
  });

  testWidgets('CM-81: tras un rechazo, el envío corregido lleva otra llave', (
    tester,
  ) async {
    await pump(tester);
    repository.errors['createPost'] = const ApiRejectedError(
      statusCode: 422,
      code: 'blocked_word',
    );
    await tester.tap(find.byKey(const ValueKey('social_wall_compose')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('social_compose_text')),
      'texto con palabra bloqueada',
    );
    await submitCompose(tester);
    expect(find.text('texto con palabra bloqueada'), findsOneWidget);

    repository.errors.remove('createPost');
    await tester.enterText(
      find.byKey(const ValueKey('social_compose_text')),
      'texto corregido',
    );
    await submitCompose(tester);

    final keys = repository.sent
        .where((s) => s.method == 'createPost')
        .map((s) => s.args['clientKey'])
        .toSet();
    expect(keys, hasLength(2));
    expect(find.byKey(const ValueKey('social_compose_text')), findsNothing);
  });
}
