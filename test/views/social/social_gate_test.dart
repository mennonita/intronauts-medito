import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/views/social/social_gate.dart';

import 'fake_social_repository.dart';

void main() {
  late FakeSocialRepository repository;

  setUp(() {
    repository = FakeSocialRepository()
      ..profile = const SocialProfile(
        registered: false,
        rulesText: 'Trata a todas las personas con respeto.',
      );
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      await socialTestApp(
        repository: repository,
        child: SocialGate(
          title: 'Muro',
          builder: (_) => const Scaffold(body: Text('CONTENIDO DEL MURO')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillAndSubmit(
    WidgetTester tester, {
    String name = 'Ana López',
    bool accept = true,
  }) async {
    await tester.enterText(
      find.byKey(const ValueKey('social_name_field')),
      name,
    );
    if (accept) {
      await tester.tap(find.byKey(const ValueKey('social_accept_rules')));
    }
    await tester.ensureVisible(
      find.byKey(const ValueKey('social_name_submit')),
    );
    await tester.tap(find.byKey(const ValueKey('social_name_submit')));
    await tester.pumpAndSettle();
  }

  testWidgets('sin registro pide nombre y normas antes de mostrar nada', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('CONTENIDO DEL MURO'), findsNothing);
    expect(find.byKey(const ValueKey('social_name_setup')), findsOneWidget);
    expect(
      find.text(
        'Tu nombre se mostrará a los demás miembros. Usa tu nombre real.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Trata a todas las personas con respeto.'),
      findsOneWidget,
    );
    expect(find.text('Acepto las normas'), findsOneWidget);
    // Sin código de entrada configurado no aparece el campo.
    expect(find.byKey(const ValueKey('social_entry_code_field')), findsNothing);
  });

  testWidgets('revisa el nombre y las normas en el teléfono', (tester) async {
    await pump(tester);
    await fillAndSubmit(tester, name: 'Ana', accept: false);
    expect(
      find.text('Escribe tu nombre y al menos un apellido.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('social_name_field')),
      'Ana López',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('social_name_submit')),
    );
    await tester.tap(find.byKey(const ValueKey('social_name_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Para continuar, acepta las normas.'), findsOneWidget);
    expect(repository.count('register'), 0);
  });

  testWidgets('registrarse muestra la sección', (tester) async {
    await pump(tester);
    await fillAndSubmit(tester, name: '  Ana   López ');
    expect(find.text('CONTENIDO DEL MURO'), findsOneWidget);
    final args = repository.sent.firstWhere((s) => s.method == 'register').args;
    expect(args['name'], 'Ana López');
    expect(args['acceptRules'], isTrue);
    expect(args['entryCode'], isNull);
  });

  testWidgets('CM-84: acepta «Seán O’Brien» y lo manda con apóstrofo recto', (
    tester,
  ) async {
    await pump(tester);
    await fillAndSubmit(tester, name: 'Seán O\u2019Brien');
    expect(find.text('CONTENIDO DEL MURO'), findsOneWidget);
    final args = repository.sent.firstWhere((s) => s.method == 'register').args;
    expect(args['name'], "Seán O'Brien");
  });

  testWidgets('cada código de rechazo tiene su mensaje', (tester) async {
    await pump(tester);
    const cases = {
      'name_not_allowed': 'Ese nombre no está permitido. Usa tu nombre real.',
      'name_invalid':
          'Ese nombre no es válido. Escribe tu nombre y apellido con letras.',
      'name_locked': 'Tu nombre fue fijado por moderación. Escribe al equipo.',
      'banned': 'Ya no puedes participar en esta comunidad.',
    };
    var first = true;
    for (final entry in cases.entries) {
      repository.errors['register'] = ApiRejectedError(
        statusCode: 422,
        code: entry.key,
      );
      await fillAndSubmit(tester, accept: first);
      first = false;
      expect(find.text(entry.value), findsOneWidget, reason: entry.key);
    }
    repository.errors['register'] = const ApiRejectedError(
      statusCode: 429,
      code: 'rate_limited',
      retryAfterSeconds: 3000,
    );
    await fillAndSubmit(tester, accept: false);
    expect(
      find.text(
        'Lo intentaste muchas veces seguidas. Inténtalo en 50 minutos.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('con código de entrada lo pide y lo manda en mayúsculas', (
    tester,
  ) async {
    repository.profile = const SocialProfile(
      registered: false,
      entryCodeRequired: true,
    );
    await pump(tester);
    expect(
      find.byKey(const ValueKey('social_entry_code_field')),
      findsOneWidget,
    );

    repository.errors['register'] = const ApiRejectedError(
      statusCode: 422,
      code: 'invalid_code',
    );
    await tester.enterText(
      find.byKey(const ValueKey('social_entry_code_field')),
      'casa22',
    );
    await fillAndSubmit(tester);
    expect(find.text('El código no es correcto.'), findsOneWidget);
    final args = repository.sent.lastWhere((s) => s.method == 'register').args;
    expect(args['entryCode'], 'CASA22');
  });

  testWidgets('una persona expulsada no ve la sección', (tester) async {
    repository.profile = const SocialProfile(
      registered: true,
      name: 'Ana López',
      sanction: SocialSanction(kind: SocialSanctionKind.banned),
    );
    await pump(tester);
    expect(find.byKey(const ValueKey('social_banned')), findsOneWidget);
    expect(find.text('CONTENIDO DEL MURO'), findsNothing);
  });

  testWidgets('si /me falla ofrece reintentar', (tester) async {
    repository.errors['fetchMe'] = const NetworkConnectionError();
    await pump(tester);
    expect(find.text('Algo salió mal. Inténtalo de nuevo.'), findsOneWidget);

    repository.errors.remove('fetchMe');
    repository.profile = const SocialProfile(
      registered: true,
      name: 'Ana López',
    );
    await tester.tap(find.byKey(const ValueKey('social_gate_retry')));
    await tester.pumpAndSettle();
    expect(find.text('CONTENIDO DEL MURO'), findsOneWidget);
  });
}
