import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/repositories/social/social_repository.dart';
import 'package:medito/services/network/http_api_service.dart';

class _Client extends Fake implements HttpApiService {
  final responses = <String, Map<String, dynamic>>{};
  final requests = <({String method, String path, Object? data})>[];

  Map<String, dynamic> _reply(String path) => responses[path] ?? {};

  @override
  Future<Map<String, dynamic>> getRequest(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async {
    requests.add((method: 'GET', path: path, data: queryParams));
    return _reply(path);
  }

  @override
  Future<Map<String, dynamic>> postRequest(String path, {dynamic body}) async {
    requests.add((method: 'POST', path: path, data: body));
    // Sin respuesta preparada, una creación contesta como un reintento de
    // algo ya borrado: estas pruebas solo revisan la forma de la petición.
    return responses[path] ?? {'deleted': true};
  }

  @override
  Future<Map<String, dynamic>> deleteRequest(
    String path, {
    dynamic body,
  }) async {
    requests.add((method: 'DELETE', path: path, data: body));
    return _reply(path);
  }
}

Map<String, dynamic> _postJson(String id) => {
  'id': id,
  'author': {
    'id': 'u1',
    'name': 'Ana López',
    'verified': false,
    'staff': false,
  },
  'body': 'Hola',
  'createdAt': '2026-12-02T10:00:00.000000Z',
  'commentCount': 0,
  'reactionCount': 0,
  'reactedByMe': false,
  'mine': true,
};

void main() {
  late _Client client;
  late SocialRepositoryImpl repository;

  setUp(() {
    client = _Client();
    repository = SocialRepositoryImpl(client: client);
  });

  test('perfil: GET, POST y DELETE en community/me', () async {
    client.responses['community/me'] = {
      'registered': true,
      'name': 'Ana López',
    };
    final me = await repository.fetchMe();
    expect(me.name, 'Ana López');

    await repository.register(
      name: 'Ana López',
      acceptRules: true,
      entryCode: 'CASA22',
    );
    await repository.register(name: 'Ana López', acceptRules: true);
    await repository.leave();

    expect(client.requests.map((r) => '${r.method} ${r.path}'), [
      'GET community/me',
      'POST community/me',
      'POST community/me',
      'DELETE community/me',
    ]);
    expect(client.requests[1].data, {
      'name': 'Ana López',
      'acceptRules': true,
      'entryCode': 'CASA22',
    });
    expect(client.requests[2].data, {'name': 'Ana López', 'acceptRules': true});
  });

  test('muro: cursor tal cual, límite y llave del envío', () async {
    client.responses['community/posts'] = {
      'results': [_postJson('p1')],
      'nextCursor': 'c2',
    };
    final page = await repository.fetchPosts(
      cursor: '2026-12-02T10:00:00.000000Z|x',
    );
    expect(page.results.single.id, 'p1');
    expect(page.nextCursor, 'c2');
    expect(client.requests.last.data, {
      'limit': '$kSocialPageSize',
      'cursor': '2026-12-02T10:00:00.000000Z|x',
    });

    client.responses['community/posts'] = {'post': _postJson('p9')};
    final created = await repository.createPost(body: 'Hola', clientKey: 'k1');
    expect(created, isA<SocialCreated<SocialPost>>());
    expect((created as SocialCreated<SocialPost>).item.id, 'p9');
    expect(client.requests.last.data, {'body': 'Hola', 'clientKey': 'k1'});
  });

  test('un reintento de algo ya borrado regresa SocialReplayDeleted', () async {
    client.responses['community/posts'] = {'deleted': true};
    final result = await repository.createPost(body: 'Hola', clientKey: 'k1');
    expect(result, isA<SocialReplayDeleted<SocialPost>>());
  });

  test('una respuesta de creación sin elemento es un error', () async {
    client.responses['community/posts'] = {
      'post': {'id': 'p1'},
    };
    await expectLater(
      repository.createPost(body: 'Hola', clientKey: 'k1'),
      throwsA(isA<UnknownError>()),
    );
  });

  test('comentarios, reacción y borrado usan las rutas de K3', () async {
    client.responses['community/posts/p%2F1/reaction'] = {
      'reactionCount': 3,
      'reactedByMe': true,
    };
    await repository.fetchComments('p/1');
    await repository.createComment(postId: 'p/1', body: 'Bien', clientKey: 'k');
    final reaction = await repository.setReaction('p/1', on: true);
    await repository.deleteComment('c1');
    await repository.deletePost('p/1');

    expect(reaction, (count: 3, mine: true));
    expect(client.requests.map((r) => '${r.method} ${r.path}'), [
      'GET community/posts/p%2F1/comments',
      'POST community/posts/p%2F1/comments',
      'POST community/posts/p%2F1/reaction',
      'DELETE community/comments/c1',
      'DELETE community/posts/p%2F1',
    ]);
    expect(client.requests[2].data, {'on': true});
  });

  test('intenciones: tipo, mías y acompañar', () async {
    await repository.fetchIntentions(kind: IntentionKind.dedication);
    expect(client.requests.last.data, {
      'limit': '$kSocialPageSize',
      'kind': 'dedication',
    });
    await repository.fetchIntentions(mine: true, cursor: 'c');
    expect(client.requests.last.data, {
      'limit': '$kSocialPageSize',
      'mine': 'true',
      'cursor': 'c',
    });
    await repository.createIntention(
      kind: IntentionKind.intention,
      body: 'Por la paz',
      anonymous: true,
      clientKey: 'k',
    );
    expect(client.requests.last.data, {
      'kind': 'intention',
      'body': 'Por la paz',
      'anonymous': true,
      'clientKey': 'k',
    });
    await repository.setAccompany('i1', on: false);
    expect(client.requests.last.path, 'community/intentions/i1/accompany');
    expect(client.requests.last.data, {'on': false});
  });

  test('preguntas: alcance y modo de publicación', () async {
    await repository.fetchQuestions(scope: QuestionScope.mine);
    expect(client.requests.last.data, {
      'scope': 'mine',
      'limit': '$kSocialPageSize',
    });
    await repository.askQuestion(
      body: '¿Cómo empiezo a meditar?',
      shareMode: QuestionShareMode.publicNamed,
      clientKey: 'k',
    );
    expect(client.requests.last.data, {
      'body': '¿Cómo empiezo a meditar?',
      'shareMode': 'public_named',
      'clientKey': 'k',
    });
    await repository.deleteQuestion('q1');
    expect(client.requests.last.path, 'community/questions/q1');
  });

  test('reportes y bloqueos', () async {
    await repository.report(
      target: SocialReportTarget.intention,
      id: 'i1',
      reason: SocialReportReason.impersonation,
      note: '  ',
    );
    expect(client.requests.last.path, 'community/reports');
    expect(client.requests.last.data, {
      'targetType': 'intention',
      'targetId': 'i1',
      'reason': 'impersonation',
    });

    client.responses['community/blocks'] = {
      'blocked': true,
      'results': [
        {'userId': 'u1', 'name': 'Ana López'},
        {'name': 'sin id'},
      ],
    };
    expect(await repository.setBlock('u1', on: true), isTrue);
    expect(client.requests.last.data, {'userId': 'u1', 'on': true});
    final blocks = await repository.fetchBlocks();
    expect(blocks.map((b) => b.userId), ['u1']);
  });
}
