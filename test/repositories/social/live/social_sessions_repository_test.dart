import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/models/social/live/social_session_models.dart';
import 'package:medito/repositories/social/live/social_sessions_repository.dart';
import 'package:medito/services/network/http_api_service.dart';

/// Cliente falso: cada petición «tarda» [roundTripMs] en el reloj que solo
/// avanza.
class _Client extends Fake implements HttpApiService {
  _Client(this.advance);

  final void Function(int ms) advance;
  int roundTripMs = 100;
  final responses = <String, Map<String, dynamic>>{};
  final requests = <({String method, String path, Object? data})>[];

  /// Pasa mientras la petición va en camino.
  void Function()? onRequest;

  Map<String, dynamic> _reply(String method, String path, Object? data) {
    requests.add((method: method, path: path, data: data));
    onRequest?.call();
    advance(roundTripMs);
    return responses[path] ?? {};
  }

  @override
  Future<Map<String, dynamic>> getRequest(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async => _reply('GET', path, queryParams);

  @override
  Future<Map<String, dynamic>> postRequest(String path, {dynamic body}) async =>
      _reply('POST', path, body);

  @override
  Future<Map<String, dynamic>> deleteRequest(
    String path, {
    dynamic body,
  }) async => _reply('DELETE', path, body);
}

Map<String, dynamic> _sessionJson({
  String id = 's1',
  String status = 'scheduled',
  String phase = 'lobby',
  int? count = 4,
}) => {
  'id': id,
  'title': 'Sesión de la tarde',
  'description': null,
  'startsAt': '2026-12-09T01:00:00.000Z',
  'endsAt': '2026-12-09T01:20:00.000Z',
  'durationSeconds': 1200,
  'status': status,
  'phase': phase,
  'count': count,
};

void main() {
  var monotonic = 1000;
  late ServerClock clock;
  late _Client client;
  late SocialSessionsRepositoryImpl repository;

  setUp(() {
    monotonic = 1000;
    clock = ServerClock(monotonicMs: () => monotonic);
    client = _Client((ms) => monotonic += ms);
    repository = SocialSessionsRepositoryImpl(client: client, clock: clock);
  });

  test('lista: GET community/sessions y la hora del servidor queda como '
      'muestra del reloj', () async {
    client.responses['community/sessions'] = {
      'serverNow': '2026-12-09T00:50:00.000Z',
      'results': [
        _sessionJson(),
        _sessionJson(id: 's2', status: 'cancelled', phase: 'upcoming'),
        {'id': 'rota'},
      ],
    };
    final sessions = await repository.fetchSessions();
    expect(client.requests.single.path, 'community/sessions');
    expect(sessions.map((s) => s.id), ['s1', 's2']);
    expect(sessions.first.phase, SocialSessionPhase.lobby);
    expect(sessions.first.count, 4);
    expect(sessions.first.duration, const Duration(minutes: 20));
    expect(sessions.last.cancelled, isTrue);

    // La muestra se toma a la mitad del viaje de 100 ms.
    final serverNow = DateTime.utc(2026, 12, 9, 0, 50).millisecondsSinceEpoch;
    expect(clock.nowMs(), serverNow + 50);
  });

  test('si la app volvió mientras la respuesta venía, su hora no alimenta '
      'el reloj (CM-2C-08)', () async {
    client.responses['community/sessions'] = {
      'serverNow': '2026-12-09T00:50:00.000Z',
      'results': <Object>[],
    };
    client.onRequest = clock.discardSamples;
    await repository.fetchSessions();
    expect(clock.hasSample, isFalse);
    client.onRequest = null;
    await repository.fetchSessions();
    expect(clock.hasSample, isTrue);
  });

  test('detalle con el total al terminar', () async {
    client.responses['community/sessions/s1'] = {
      ..._sessionJson(phase: 'ended', count: null),
      'serverNow': '2026-12-09T01:30:00.000Z',
      'participantsCount': 12,
    };
    final session = await repository.fetchSession('s1');
    expect(session.phase, SocialSessionPhase.ended);
    expect(session.count, isNull);
    expect(session.participantsCount, 12);
    expect(clock.hasSample, isTrue);
  });

  test('latido: modo, entrada, apertura y relevo; la respuesta es la '
      'ventana vigente', () async {
    client.responses['community/sessions/s1/presence'] = {
      'serverNow': '2026-12-09T00:59:50.000Z',
      'startsAt': '2026-12-09T01:00:00.000Z',
      'endsAt': '2026-12-09T01:20:00.000Z',
      'status': 'scheduled',
      'phase': 'lobby',
      'count': 7,
    };
    final presence = await repository.heartbeat(
      's1',
      entryId: 'e1',
      open: true,
      handoff: true,
    );
    await repository.heartbeat('s1', entryId: 'e1', sitting: true);
    await repository.heartbeat('s1', entryId: 'e1');
    expect(client.requests.map((r) => '${r.method} ${r.path}').toSet(), {
      'POST community/sessions/s1/presence',
    });
    expect(client.requests.map((r) => r.data).toList(), [
      {'mode': 'foreground', 'entryId': 'e1', 'open': true, 'handoff': true},
      {'mode': 'sitting', 'entryId': 'e1'},
      {'mode': 'foreground', 'entryId': 'e1'},
    ]);
    expect(presence.count, 7);
    expect(presence.cancelled, isFalse);
    expect(presence.phase, SocialSessionPhase.lobby);
    expect(
      presence.startMs,
      DateTime.utc(2026, 12, 9, 1).millisecondsSinceEpoch,
    );
  });

  test('latido de una sesión cancelada', () async {
    client.responses['community/sessions/s1/presence'] = {
      'serverNow': '2026-12-09T00:50:00.000Z',
      'startsAt': '2026-12-09T01:00:00.000Z',
      'endsAt': '2026-12-09T01:20:00.000Z',
      'status': 'cancelled',
      'phase': 'lobby',
      'count': 0,
    };
    final presence = await repository.heartbeat('s1', entryId: 'e1');
    expect(presence.cancelled, isTrue);
  });

  test('una respuesta de presencia incompleta es un error', () async {
    client.responses['community/sessions/s1/presence'] = {'count': 3};
    expect(
      () => repository.heartbeat('s1', entryId: 'e1'),
      throwsA(isA<FormatException>()),
    );
  });

  test('soltar el lugar: DELETE con la entrada en el cuerpo', () async {
    await repository.leave('s 1', entryId: 'e9');
    expect(client.requests.single.method, 'DELETE');
    expect(client.requests.single.path, 'community/sessions/s%201/presence');
    expect(client.requests.single.data, {'entryId': 'e9'});
  });
}
