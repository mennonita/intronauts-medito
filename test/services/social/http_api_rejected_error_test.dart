// CM-20: los rechazos con motivo (403/409/422/429 con `code`) llegan como
// ApiRejectedError, tanto en la primera respuesta como en el reintento que
// sigue a renovar el token. Lo demás se comporta como siempre.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/constants.dart' hide AuthTokens;
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/auth/auth_tokens.dart';
import 'package:medito/services/network/auth_api_service.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthApiService extends Mock implements AuthApiService {}

typedef _Reply = ({int status, Object? body});

void main() {
  late HttpServer server;
  late List<_Reply> replies;
  late List<String?> authHeaders;
  late _MockAuthApiService auth;
  late HttpApiService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      SharedPreferenceConstants.isLoggedIn: true,
      SharedPreferenceConstants.userId: 'device',
    });
    replies = [];
    authHeaders = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      authHeaders.add(request.headers.value(HttpHeaders.authorizationHeader));
      await request.drain<void>();
      final reply = replies.isEmpty
          ? (status: 200, body: <String, Object>{})
          : replies.removeAt(0);
      request.response.statusCode = reply.status;
      request.response.headers.contentType = ContentType.json;
      final body = reply.body;
      if (body != null) {
        request.response.write(body is String ? body : jsonEncode(body));
      }
      await request.response.close();
    });
    auth = _MockAuthApiService();
    service = HttpApiService.internal(
      authService: auth,
      baseUrlForTesting: 'http://${server.address.host}:${server.port}/',
    );
    service.setAuthHeader('old-token');
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('un 403 con code muted llega como ApiRejectedError', () async {
    replies.add((
      status: 403,
      body: {'error': 'Estás en silencio.', 'code': 'muted'},
    ));

    final error = await service
        .postRequest('community/posts', body: {'body': 'hola'})
        .then<Object?>((_) => null, onError: (Object e) => e);

    expect(error, isA<ApiRejectedError>());
    final rejected = error! as ApiRejectedError;
    expect(rejected.statusCode, 403);
    expect(rejected.code, 'muted');
    expect(rejected.retryAfterSeconds, isNull);
    expect(rejected.message, 'Estás en silencio.');
  });

  for (final status in [409, 422]) {
    test('un $status con code también es ApiRejectedError', () async {
      replies.add((
        status: status,
        body: {'error': 'x', 'code': 'name_invalid'},
      ));
      await expectLater(
        service.getRequest('community/me'),
        throwsA(
          isA<ApiRejectedError>()
              .having((e) => e.statusCode, 'statusCode', status)
              .having((e) => e.code, 'code', 'name_invalid'),
        ),
      );
    });
  }

  test('401 → renueva el token → 429 trae retryAfterSeconds', () async {
    when(() => auth.getStoredRefreshToken()).thenAnswer((_) async => 'R');
    when(() => auth.refreshToken('R')).thenAnswer(
      (_) async => AuthTokens(
        accessToken: 'new-token',
        refreshToken: 'R',
        expiresIn: 7200,
        clientId: 'device',
      ),
    );
    replies
      ..add((status: 401, body: {'error': 'expired'}))
      ..add((
        status: 429,
        body: {
          'error': 'Demasiadas publicaciones.',
          'code': 'rate_limited',
          'retryAfterSeconds': 125,
        },
      ));

    await expectLater(
      service.postRequest('community/posts', body: {'body': 'hola'}),
      throwsA(
        isA<ApiRejectedError>()
            .having((e) => e.statusCode, 'statusCode', 429)
            .having((e) => e.code, 'code', 'rate_limited')
            .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 125),
      ),
    );
    expect(authHeaders, ['Bearer old-token', 'Bearer new-token']);
  });

  test('un 404 not_found de la comunidad social llega como rechazo', () async {
    replies.add((
      status: 404,
      body: {'error': 'No existe', 'code': 'not_found'},
    ));
    await expectLater(
      service.postRequest('community/posts/x/comments', body: {'body': 'a'}),
      throwsA(
        isA<ApiRejectedError>()
            .having((e) => e.statusCode, 'statusCode', 404)
            .having((e) => e.code, 'code', 'not_found'),
      ),
    );
  });

  test('fuera de la comunidad social un 404 se comporta como hoy', () async {
    replies
      ..add((status: 404, body: {'error': 'No existe', 'code': 'not_found'}))
      ..add((status: 404, body: {'error': 'No existe'}))
      ..add((status: 404, body: {'code': 'other'}));
    await expectLater(
      service.getRequest('events/x'),
      throwsA(isA<UnknownError>()),
    );
    await expectLater(
      service.getRequest('community/posts/x'),
      throwsA(isA<UnknownError>()),
    );
    await expectLater(
      service.getRequest('community/posts/x'),
      throwsA(isA<UnknownError>()),
    );
  });

  test('un 403 sin code o sin JSON no cambia de comportamiento', () async {
    replies
      ..add((status: 403, body: {'error': 'Prohibido'}))
      ..add((status: 422, body: 'no es json'))
      ..add((status: 429, body: {'code': 7}));
    for (var i = 0; i < 3; i++) {
      final error = await service
          .getRequest('community/me')
          .then<Object?>((_) => null, onError: (Object e) => e);
      expect(error, isA<UnknownError>(), reason: 'respuesta $i');
    }
  });

  test('un 500 con code no es un rechazo con motivo', () async {
    replies.add((status: 500, body: {'error': 'x', 'code': 'muted'}));
    await expectLater(
      service.getRequest('community/me'),
      throwsA(isNot(isA<ApiRejectedError>())),
    );
  });

  test('una respuesta correcta se sigue leyendo igual', () async {
    replies.add((
      status: 201,
      body: {
        'post': {'id': 'p1'},
      },
    ));
    final response = await service.postRequest(
      'community/posts',
      body: {'body': 'hola'},
    );
    expect(response['post'], {'id': 'p1'});
  });
}
