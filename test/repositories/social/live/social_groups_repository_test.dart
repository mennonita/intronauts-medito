import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/live/social_group_models.dart';
import 'package:medito/repositories/social/live/social_groups_repository.dart';
import 'package:medito/services/network/http_api_service.dart';

class _Client extends Fake implements HttpApiService {
  final responses = <String, Map<String, dynamic>>{};
  final requests = <({String method, String path, Object? data})>[];

  @override
  Future<Map<String, dynamic>> getRequest(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async {
    requests.add((method: 'GET', path: path, data: queryParams));
    return responses[path] ?? {};
  }

  @override
  Future<Map<String, dynamic>> postRequest(String path, {dynamic body}) async {
    requests.add((method: 'POST', path: path, data: body));
    return responses[path] ?? {};
  }

  @override
  Future<Map<String, dynamic>> deleteRequest(
    String path, {
    dynamic body,
  }) async {
    requests.add((method: 'DELETE', path: path, data: body));
    return responses[path] ?? {};
  }
}

Map<String, dynamic> _messageJson({String status = 'visible'}) => {
  'id': 'm1',
  'seq': 4,
  'syncSeq': 11,
  'author': status == 'deleted'
      ? null
      : {'id': 'u1', 'name': 'Ana López', 'verified': false, 'staff': false},
  'body': status == 'visible' ? 'Hola' : '',
  'createdAt': '2026-12-02T10:00:00.000000Z',
  'status': status,
  'mine': true,
  'clientKey': 'k1',
  'blockedByMe': false,
};

void main() {
  late _Client client;
  late SocialGroupsRepositoryImpl repository;

  setUp(() {
    client = _Client();
    repository = SocialGroupsRepositoryImpl(client: client);
  });

  test('lista de grupos: GET community/groups', () async {
    client.responses['community/groups'] = {
      'results': [
        {
          'id': 'g1',
          'name': 'Curso de prueba',
          'description': 'Dudas del curso',
          'kind': 'course',
          'sangha': null,
          'joinMode': 'open',
          'memberCount': 5,
          'joined': false,
          'unreadCount': 0,
          'lastMessageAt': null,
        },
        {'name': 'sin id'},
      ],
    };
    final groups = await repository.fetchGroups();
    expect(groups, hasLength(1));
    expect(groups.single.kind, SocialGroupKind.course);
    expect(client.requests.single.method, 'GET');
    expect(client.requests.single.path, 'community/groups');
  });

  test('unirse manda el código solo si lo hay; salir es un POST', () async {
    await repository.joinGroup('g 1');
    await repository.joinGroup('g1', code: ' LOTO ');
    await repository.leaveGroup('g1');
    expect(client.requests[0].path, 'community/groups/g%201/join');
    expect(client.requests[0].data, <String, Object?>{});
    expect(client.requests[1].data, {'code': 'LOTO'});
    expect(client.requests[2].method, 'POST');
    expect(client.requests[2].path, 'community/groups/g1/leave');
  });

  test('mensajes: última página sin parámetros, after y before', () async {
    client.responses['community/groups/g1/messages'] = {
      'messages': [_messageJson()],
      'cursor': '11',
      'hasMore': false,
      'hasMoreBefore': true,
      'group': {'status': 'active', 'memberCount': 5, 'lastSeq': 4},
      'serverNow': '2026-12-02T10:00:05.000000Z',
    };
    final latest = await repository.fetchMessages('g1');
    expect(latest.messages.single.clientKey, 'k1');
    expect(latest.cursor, 11);
    expect(latest.hasMoreBefore, true);
    await repository.fetchMessages('g1', after: 11, limit: 200);
    await repository.fetchMessages('g1', before: 4, limit: 50);
    expect(client.requests[0].data, <String, Object?>{});
    expect(client.requests[1].data, {'after': '11', 'limit': '200'});
    expect(client.requests[2].data, {'before': '4', 'limit': '50'});
  });

  test('un cursor detrás de lo purgado llega como reset', () async {
    client.responses['community/groups/g1/messages'] = {'reset': true};
    final page = await repository.fetchMessages('g1', after: 2);
    expect(page.reset, true);
    expect(page.messages, isEmpty);
  });

  test(
    'enviar manda body y clientKey y regresa la copia del servidor',
    () async {
      client.responses['community/groups/g1/messages'] = {
        'message': _messageJson(),
      };
      final message = await repository.sendMessage(
        'g1',
        body: 'Hola',
        clientKey: 'k1',
      );
      expect(message!.id, 'm1');
      expect(message.syncSeq, 11);
      expect(client.requests.single.method, 'POST');
      expect(client.requests.single.data, {'body': 'Hola', 'clientKey': 'k1'});
    },
  );

  test('el reintento de algo ya borrado no recrea el mensaje', () async {
    // Lápida.
    client.responses['community/groups/g1/messages'] = {
      'message': _messageJson(status: 'deleted'),
    };
    final tombstone = await repository.sendMessage(
      'g1',
      body: 'Hola',
      clientKey: 'k1',
    );
    expect(tombstone!.status, SocialMessageStatus.deleted);
    expect(tombstone.body, isEmpty);
    // O solo el aviso.
    client.responses['community/groups/g1/messages'] = {'deleted': true};
    expect(
      await repository.sendMessage('g1', body: 'Hola', clientKey: 'k1'),
      isNull,
    );
  });

  test('una respuesta sin mensaje deja el envío pendiente', () async {
    client.responses['community/groups/g1/messages'] = {'ok': true};
    await expectLater(
      repository.sendMessage('g1', body: 'Hola', clientKey: 'k1'),
      throwsA(isA<UnknownError>()),
    );
  });

  test('borrar y marcar leído', () async {
    client.responses['community/groups/g1/read'] = {'unreadCount': 3};
    await repository.deleteMessage('g1', 'm/1');
    final unread = await repository.markRead('g1', 9);
    expect(client.requests[0].method, 'DELETE');
    expect(client.requests[0].path, 'community/groups/g1/messages/m%2F1');
    expect(client.requests[1].path, 'community/groups/g1/read');
    expect(client.requests[1].data, {'seq': 9});
    expect(unread, 3);
  });
}
