import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/views/social/intentions/social_intentions_view.dart';
import 'package:medito/views/social/questions/social_questions_view.dart';
import 'package:medito/views/social/wall/social_post_detail_view.dart';

import 'fake_social_repository.dart';

void main() {
  late FakeSocialRepository repository;

  setUp(() => repository = FakeSocialRepository());

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      await socialTestApp(repository: repository, child: child),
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

  Future<void> openMenuOf(WidgetTester tester, String key) async {
    await tester.tap(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byKey(const ValueKey('social_item_menu')),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('intenciones y dedicaciones', () {
    SocialIntention intention(
      String id, {
      bool anonymous = false,
      bool mine = false,
      IntentionKind kind = IntentionKind.intention,
    }) => SocialIntention(
      id: id,
      kind: kind,
      body: 'Por la salud de mi familia',
      createdAt: kSocialNow,
      anonymous: anonymous,
      author: anonymous ? null : member('u-$id', 'Ana López'),
      mine: mine,
      accompanyCount: 2,
    );

    testWidgets('una anónima no muestra autor ni deja bloquear', (
      tester,
    ) async {
      repository.intentions = [
        intention('i1', anonymous: true),
        intention('i2'),
      ];
      await pump(tester, const SocialIntentionsView());
      expect(find.text('Sin nombre'), findsOneWidget);
      expect(find.text('2 personas acompañan'), findsNWidgets(2));

      await openMenuOf(tester, 'social_intention_i1');
      expect(
        find.byKey(const ValueKey('social_action_report')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('social_action_block')), findsNothing);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await openMenuOf(tester, 'social_intention_i2');
      expect(find.byKey(const ValueKey('social_action_block')), findsOneWidget);
    });

    testWidgets('«Acompañar» cambia al instante', (tester) async {
      repository.intentions = [intention('i1')];
      await pump(tester, const SocialIntentionsView());
      await tester.tap(find.byKey(const ValueKey('social_accompany_i1')));
      await tester.pumpAndSettle();
      expect(find.text('Acompañando'), findsOneWidget);
      expect(
        repository.sent.firstWhere((s) => s.method == 'setAccompany').args,
        {'id': 'i1', 'on': true},
      );
    });

    testWidgets('publicar sin mi nombre avisa que moderación sí lo ve', (
      tester,
    ) async {
      await pump(tester, const SocialIntentionsView());
      await tester.tap(find.byKey(const ValueKey('social_intention_compose')));
      await tester.pumpAndSettle();
      expect(
        find.text('El equipo de moderación sí puede ver quién la escribió.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey('social_compose_text')),
        'Por todas las personas que sufren',
      );
      await tester.tap(find.text('Dedicación').last);
      await tester.tap(
        find.byKey(const ValueKey('social_intention_anonymous')),
      );
      await tester.pumpAndSettle();
      await submitCompose(tester);

      final args = repository.sent
          .firstWhere((s) => s.method == 'createIntention')
          .args;
      expect(args['kind'], 'dedication');
      expect(args['anonymous'], isTrue);
      expect(args['body'], 'Por todas las personas que sufren');
    });
  });

  group('preguntas', () {
    testWidgets('respondidas con autor solo si es con nombre', (tester) async {
      repository.publishedQuestions = [
        SocialQuestion(
          id: 'q1',
          body: '¿Cómo empiezo a meditar?',
          askedAt: kSocialNow,
          status: QuestionStatus.answered,
          published: true,
          answer: SocialAnswer(
            body: 'Empieza con cinco minutos.',
            author: member('s1', 'Lama de Prueba', staff: true),
          ),
        ),
      ];
      await pump(tester, const SocialQuestionsView());
      expect(find.text('Empieza con cinco minutos.'), findsOneWidget);
      expect(find.text('Sin nombre'), findsOneWidget);

      await openMenuOf(tester, 'social_question_q1');
      expect(
        find.byKey(const ValueKey('social_action_report')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('social_action_block')), findsNothing);
    });

    testWidgets('mis preguntas muestran estado y la nota del equipo', (
      tester,
    ) async {
      repository.myQuestions = [
        SocialQuestion(
          id: 'q2',
          body: '¿Puedo meditar acostado?',
          askedAt: kSocialNow,
          status: QuestionStatus.declined,
          mine: true,
          shareMode: QuestionShareMode.private,
          declineNote: 'Escríbenos por correo.',
        ),
      ];
      await pump(tester, const SocialQuestionsView());
      await tester.tap(find.text('Mis preguntas'));
      await tester.pumpAndSettle();
      expect(find.text('No se respondió'), findsOneWidget);
      expect(
        find.text('Nota del equipo: Escríbenos por correo.'),
        findsOneWidget,
      );
    });

    testWidgets('CM-72: explica quién puede ver quién preguntó', (
      tester,
    ) async {
      await pump(tester, const SocialQuestionsView());
      await tester.tap(find.byKey(const ValueKey('social_question_compose')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Nadie sabrá'), findsNothing);
      expect(
        find.text(
          'El equipo puede decidir publicar tu pregunta y su respuesta, sin '
          'tu nombre. Solo el equipo que responde puede ver quién la '
          'escribió.',
        ),
        findsOneWidget,
      );
      // CM-82: publicar es decisión del equipo, no una promesa.
      expect(
        find.text(
          'El equipo puede decidir publicar tu pregunta y su respuesta, con '
          'tu nombre.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('moderación'), findsNothing);
      expect(
        find.text(
          'Solo tú y el equipo que responde la verán. Nunca se publica.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('CM-69: las opciones no cambian mientras se envía', (
      tester,
    ) async {
      await pump(tester, const SocialQuestionsView());
      await tester.tap(find.byKey(const ValueKey('social_question_compose')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('social_compose_text')),
        '¿Cómo trabajo con el enojo?',
      );
      repository.gates['askQuestion'] = Completer<void>();
      final submit = find.byKey(const ValueKey('social_compose_submit'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pump();
      final options = tester.widget<AbsorbPointer>(
        find.byKey(const ValueKey('social_compose_options')),
      );
      expect(options.absorbing, isTrue);
      repository.gates['askQuestion']!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('preguntar con los tres modos explicados', (tester) async {
      await pump(tester, const SocialQuestionsView());
      await tester.tap(find.text('Mis preguntas'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('social_question_compose')));
      await tester.pumpAndSettle();
      expect(find.text('Publicarla sin mi nombre'), findsOneWidget);
      expect(find.text('Publicarla con mi nombre'), findsOneWidget);
      expect(find.text('Solo para mí'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('social_compose_text')),
        'Corta',
      );
      await tester.pump();
      expect(find.text('Escribe al menos 10 caracteres.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('social_compose_text')),
        '¿Cómo trabajo con el enojo?',
      );
      await tester.tap(find.byKey(const ValueKey('social_share_private')));
      await tester.pumpAndSettle();
      await submitCompose(tester);

      final args = repository.sent
          .firstWhere((s) => s.method == 'askQuestion')
          .args;
      expect(args['shareMode'], 'private');
      // «Mis preguntas» se vuelve a pedir para mostrar la nueva.
      expect(
        repository.sent.where(
          (s) => s.method == 'fetchQuestions' && s.args['scope'] == 'mine',
        ),
        hasLength(2),
      );
    });
  });

  group('detalle de publicación', () {
    testWidgets('comentar agrega el comentario y suma al conteo', (
      tester,
    ) async {
      repository.posts = [post('p1', comments: 1)];
      repository.comments['p1'] = [
        SocialComment(
          id: 'c1',
          author: member('u2', 'Juan Pérez'),
          body: 'Qué bonito',
          createdAt: kSocialNow,
        ),
      ];
      await pump(tester, const SocialPostDetailView(postId: 'p1'));
      expect(find.text('Qué bonito'), findsOneWidget);
      expect(find.text('1 comentario'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('social_comment_field')),
        'Gracias por compartir',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('social_comment_send')));
      await tester.pumpAndSettle();

      expect(find.text('Gracias por compartir'), findsOneWidget);
      expect(find.text('2 comentarios'), findsOneWidget);
    });

    testWidgets('CM-70: comentar algo retirado avisa y no deja pendiente', (
      tester,
    ) async {
      repository.posts = [post('p1')];
      await pump(tester, const SocialPostDetailView(postId: 'p1'));
      repository.errors['createComment'] = const ApiRejectedError(
        statusCode: 404,
        code: 'not_found',
      );
      repository.errors['fetchPost'] = const ApiRejectedError(
        statusCode: 404,
        code: 'not_found',
      );
      await tester.enterText(
        find.byKey(const ValueKey('social_comment_field')),
        'Gracias',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('social_comment_send')));
      await tester.pumpAndSettle();

      expect(
        find.text('Esta publicación ya no está disponible.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('social_pending_retry')), findsNothing);
      expect(find.byKey(const ValueKey('social_post_error')), findsOneWidget);
    });

    testWidgets('CM-81: tras un rechazo el texto queda y va con otra llave', (
      tester,
    ) async {
      repository.posts = [post('p1')];
      await pump(tester, const SocialPostDetailView(postId: 'p1'));
      repository.errors['createComment'] = const ApiRejectedError(
        statusCode: 422,
        code: 'blocked_word',
      );
      await tester.enterText(
        find.byKey(const ValueKey('social_comment_field')),
        'Texto con palabra bloqueada',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('social_comment_send')));
      await tester.pumpAndSettle();
      expect(find.text('Texto con palabra bloqueada'), findsOneWidget);
      // Que el aviso de abajo se vaya y no tape el botón de enviar.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      repository.errors.remove('createComment');
      await tester.enterText(
        find.byKey(const ValueKey('social_comment_field')),
        'Texto corregido',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('social_comment_send')));
      await tester.pumpAndSettle();

      final keys = repository.sent
          .where((s) => s.method == 'createComment')
          .map((s) => s.args['clientKey'])
          .toList();
      expect(keys, hasLength(2));
      expect(keys.toSet(), hasLength(2));
      expect(find.text('Texto corregido'), findsOneWidget);
    });

    testWidgets('una publicación bloqueada u oculta dice que no está', (
      tester,
    ) async {
      repository.posts = [];
      await pump(tester, const SocialPostDetailView(postId: 'nada'));
      expect(find.byKey(const ValueKey('social_post_error')), findsOneWidget);
      expect(find.byKey(const ValueKey('social_comment_field')), findsNothing);
    });
  });
}
