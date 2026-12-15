import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/models/social/social_name.dart';
import 'package:medito/models/social/social_pending_item.dart';

void main() {
  group('CommunityFeatures', () {
    test('las cinco banderas sociales encienden hasSocial y hasAny', () {
      for (final key in [
        'feed',
        'groups',
        'sessions',
        'questions',
        'intentions',
      ]) {
        final features = CommunityFeatures.fromJson({key: true});
        expect(features.hasSocial, isTrue, reason: key);
        expect(features.hasAny, isTrue, reason: key);
        expect(CommunityFeatures.fromJson(features.toJson()), features);
      }
    });

    test('sin banderas (Intronauts) no hay comunidad social', () {
      final features = CommunityFeatures.fromJson({'feed': 'yes'});
      expect(features.hasSocial, isFalse);
      expect(features.hasAny, isFalse);
      expect(features.dreamYoga, isFalse);
    });

    test('dreamYoga se lee, serializa y participa en igualdad', () {
      final enabled = CommunityFeatures.fromJson({'dreamYoga': true});
      final disabled = CommunityFeatures.fromJson({'dreamYoga': false});
      expect(enabled.dreamYoga, isTrue);
      expect(disabled.dreamYoga, isFalse);
      expect(enabled, isNot(disabled));
      expect(CommunityFeatures.fromJson(enabled.toJson()), enabled);
      expect(CommunityFeatures.none.dreamYoga, isFalse);
    });
  });

  group('SocialProfile', () {
    test('lee GET /me completo', () {
      final me = SocialProfile.fromJson({
        'registered': true,
        'name': 'Ana López',
        'verified': true,
        'memberCode': 'ABCD2345',
        'nameLocked': false,
        'canChangeNameAt': '2026-12-20T10:00:00.000Z',
        'entryCodeRequired': true,
        'rulesText': 'Normas',
        'sanction': {
          'kind': 'muted',
          'until': '2026-12-03T10:00:00.000Z',
          'reason': 'spam',
        },
        'unreadGroups': 2,
        'answeredUnseen': 0,
        'liveSession': null,
        'serverNow': '2026-12-02T10:00:00.000Z',
      });
      expect(me.registered, isTrue);
      expect(me.memberCode, 'ABCD2345');
      expect(me.isMuted, isTrue);
      expect(me.sanction!.until, isNotNull);
      expect(me.hasNews, isTrue);
    });

    test('punto de novedades: sala abierta o en curso, no próxima', () {
      SocialProfile withPhase(String phase) => SocialProfile.fromJson({
        'liveSession': {
          'id': 's1',
          'title': 'Meditación',
          'startsAt': '2026-12-02T10:00:00.000Z',
          'endsAt': '2026-12-02T10:20:00.000Z',
          'phase': phase,
        },
      });
      expect(withPhase('lobby').hasNews, isTrue);
      expect(withPhase('live').hasNews, isTrue);
      expect(withPhase('upcoming').hasNews, isFalse);
      expect(SocialProfile.fromJson({'answeredUnseen': 1}).hasNews, isTrue);
      expect(SocialProfile.fromJson({}).hasNews, isFalse);
    });

    test('CM-74: un silencio vencido ya no cuenta', () {
      final me = SocialProfile.fromJson({
        'sanction': {'kind': 'muted', 'until': '2026-12-02T12:00:00.000Z'},
      });
      expect(me.isMutedAt(DateTime.utc(2026, 12, 2, 11, 59)), isTrue);
      expect(me.isMutedAt(DateTime.utc(2026, 12, 2, 12)), isFalse);
      final open = SocialProfile.fromJson({
        'sanction': {'kind': 'muted'},
      });
      expect(open.isMutedAt(DateTime.utc(2030)), isTrue);
    });

    test('expulsado', () {
      final me = SocialProfile.fromJson({
        'sanction': {'kind': 'banned'},
      });
      expect(me.isBanned, isTrue);
      expect(me.isMuted, isFalse);
    });
  });

  group('lectura de listas', () {
    test('descarta elementos incompletos y guarda el cursor', () {
      final page = SocialPage.parse(<String, dynamic>{
        'results': [
          {
            'id': 'p1',
            'author': {'id': 'u1', 'name': 'Ana López', 'staff': true},
            'body': 'Hola',
            'createdAt': '2026-12-02T10:00:00.000000Z',
            'commentCount': 3,
            'reactionCount': 5,
            'reactedByMe': true,
            'mine': false,
          },
          {'id': 'p2', 'body': 'sin autor'},
          'no es objeto',
        ],
        'nextCursor': '2026-12-02T10:00:00.000000Z|p1',
      }, SocialPost.tryParse);
      expect(page.results.map((p) => p.id), ['p1']);
      expect(page.results.single.author.staff, isTrue);
      expect(page.results.single.reactionCount, 5);
      expect(page.nextCursor, '2026-12-02T10:00:00.000000Z|p1');
    });

    test('una intención anónima nunca trae autor', () {
      final intention = SocialIntention.tryParse({
        'id': 'i1',
        'kind': 'dedication',
        'body': 'Por mi abuela',
        'anonymous': true,
        'author': {'id': 'u1', 'name': 'Ana López'},
        'createdAt': '2026-12-02T10:00:00.000Z',
        'accompanyCount': 4,
      })!;
      expect(intention.kind, IntentionKind.dedication);
      expect(intention.author, isNull);
      expect(intention.accompanyCount, 4);
    });

    test('pregunta propia con nota de rechazo', () {
      final question = SocialQuestion.tryParse({
        'id': 'q1',
        'body': '¿Cómo empiezo a meditar?',
        'askedAt': '2026-12-02T10:00:00.000Z',
        'status': 'declined',
        'mine': true,
        'shareMode': 'private',
        'declineNote': 'Escríbenos por correo.',
      })!;
      expect(question.status, QuestionStatus.declined);
      expect(question.shareMode, QuestionShareMode.private);
      expect(question.declineNote, 'Escríbenos por correo.');
      expect(question.author, isNull);
    });
  });

  group('acciones por elemento (CM-16)', () {
    final named = member('u1', 'Ana López');
    final staff = member('u2', 'Equipo Casa', staff: true);

    test('publicación, comentario o mensaje de un miembro', () {
      expect(socialItemActions(mine: false, author: named), {
        SocialItemAction.report,
        SocialItemAction.block,
      });
    });

    test('anónimo (intención o pregunta sin nombre): sin bloquear', () {
      expect(socialItemActions(mine: false, author: null), {
        SocialItemAction.report,
      });
    });

    test('contenido del equipo: se reporta, no se bloquea', () {
      expect(socialItemActions(mine: false, author: staff), {
        SocialItemAction.report,
      });
    });

    test('lo propio solo se elimina', () {
      expect(socialItemActions(mine: true, author: named), {
        SocialItemAction.delete,
      });
    });
  });

  group('nombre visible (D1)', () {
    test('acepta nombres reales con acentos, apóstrofos y guiones', () {
      for (final name in [
        'Ana López',
        '  José   María  Pérez ',
        "Seán O'Brien",
        'María-José Núñez',
        'Dr. Juan Pérez',
      ]) {
        expect(checkSocialName(name), isNull, reason: name);
      }
      expect(normalizeSocialName('  José   María  '), 'José María');
    });

    test('CM-76: acentos compuestos o separados cuentan igual', () {
      const composed = 'Jos\u00e9 Mar\u00eda';
      const decomposed = 'Jose\u0301 Mari\u0301a';
      expect(socialNameLength(composed), 10);
      expect(socialNameLength(decomposed), 10);
      expect(checkSocialName(decomposed), isNull);
      // 60 letras con acento separado: 120 puntos de código, pero cabe.
      final long = '${'e\u0301' * 30} ${'a\u0301' * 29}';
      expect(socialNameLength(long), 60);
      expect(checkSocialName(long), isNull);
      expect(
        checkSocialName('${'e\u0301' * 31} ${'a\u0301' * 29}'),
        SocialNameProblem.length,
      );
    });

    test('CM-84: el apóstrofo tipográfico se cambia por el recto', () {
      expect(checkSocialName('Seán O\u2019Brien'), isNull);
      expect(normalizeSocialName(' Seán  O\u2019Brien '), "Seán O'Brien");
    });

    test('rechaza lo que no es un nombre', () {
      expect(checkSocialName('A'), SocialNameProblem.length);
      expect(checkSocialName('x' * 61), SocialNameProblem.length);
      expect(checkSocialName('Ana'), SocialNameProblem.words);
      expect(checkSocialName('Ana L'), SocialNameProblem.words);
      expect(checkSocialName('Ana López 2'), SocialNameProblem.characters);
      expect(checkSocialName('Ana @López'), SocialNameProblem.characters);
    });
  });

  group('envíos pendientes (CM-45)', () {
    final first = DateTime.utc(2026, 12, 1, 12);
    final item = SocialPendingItem(
      clientKey: 'k1',
      kind: SocialPendingKind.comment,
      body: 'Gracias',
      parentId: 'p1',
      firstAttemptAt: first,
    );

    test('se puede reintentar hasta antes de 24 horas', () {
      expect(item.canRetryAt(first.add(const Duration(hours: 23))), isTrue);
      expect(item.canRetryAt(first.add(const Duration(hours: 24))), isFalse);
    });

    test('CM-80: con el reloj antes del primer intento ya venció', () {
      expect(
        item.canRetryAt(first.subtract(const Duration(minutes: 1))),
        isFalse,
      );
      expect(item.canRetryAt(first), isTrue);
    });

    test('se guarda y se lee igual', () {
      final copy = SocialPendingItem.tryParse(item.toJson())!;
      expect(copy.clientKey, 'k1');
      expect(copy.kind, SocialPendingKind.comment);
      expect(copy.parentId, 'p1');
      expect(copy.firstAttemptAt, first);
    });
  });
}

SocialAuthor member(String id, String name, {bool staff = false}) =>
    SocialAuthor(id: id, name: name, staff: staff);
