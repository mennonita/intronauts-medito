import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/http/http_constants.dart';
import '../../../models/community/community_json.dart';
import '../../../models/social/live/server_clock.dart';
import '../../../models/social/live/social_session_models.dart';
import '../../../providers/social/live/server_clock_provider.dart';
import '../../../services/network/http_api_service.dart';

/// Sesiones de «Meditar juntos» (`/medito/v1/community/sessions`). No piden
/// nombre: solo se muestra un conteo. Un rechazo del servidor llega como
/// `ApiRejectedError` con su código (`banned`, `closed`, `not_found`).
abstract class SocialSessionsRepository {
  Future<List<SocialSession>> fetchSessions();

  Future<SocialSession> fetchSession(String id);

  /// Latido de presencia. [entryId] identifica esta entrada a la sala;
  /// [open] va en el primer latido de la entrada, hasta que el servidor
  /// conteste; [handoff] en el latido justo antes de abrir el temporizador;
  /// [sitting] cuando el audio ya empezó a sonar.
  Future<SocialPresence> heartbeat(
    String id, {
    required String entryId,
    bool sitting = false,
    bool open = false,
    bool handoff = false,
  });

  /// Suelta el lugar de la entrada [entryId].
  Future<void> leave(String id, {required String entryId});
}

class SocialSessionsRepositoryImpl implements SocialSessionsRepository {
  SocialSessionsRepositoryImpl({
    required HttpApiService client,
    required ServerClock clock,
  }) : _client = client,
       _clock = clock;

  final HttpApiService _client;
  final ServerClock _clock;

  static String _path(String id, [String suffix = '']) =>
      '${HTTPConstants.socialSessions}/${Uri.encodeComponent(id)}$suffix';

  /// Cada respuesta con `serverNow` es una muestra del reloj del servidor,
  /// medida con el reloj que solo avanza (CM-41).
  Future<Map<String, dynamic>> _timed(
    Future<Map<String, dynamic>> Function() request,
  ) async {
    final epoch = _clock.epoch;
    final sent = _clock.monotonicMs();
    final response = await request();
    final received = _clock.monotonicMs();
    final serverNow = jsonDate(response['serverNow']);
    if (serverNow != null) {
      _clock.addSample(
        sentMs: sent,
        receivedMs: received,
        serverNowMs: serverNow.millisecondsSinceEpoch,
        epoch: epoch,
      );
    }
    return response;
  }

  @override
  Future<List<SocialSession>> fetchSessions() async {
    final response = await _timed(
      () => _client.getRequest(HTTPConstants.socialSessions),
    );
    return [
      for (final item in jsonObjectList(response['results']))
        ?SocialSession.tryParse(item),
    ];
  }

  @override
  Future<SocialSession> fetchSession(String id) async {
    final response = await _timed(() => _client.getRequest(_path(id)));
    final session = SocialSession.tryParse(response);
    if (session == null) {
      throw const FormatException('Sesión de comunidad incompleta');
    }
    return session;
  }

  @override
  Future<SocialPresence> heartbeat(
    String id, {
    required String entryId,
    bool sitting = false,
    bool open = false,
    bool handoff = false,
  }) async {
    final response = await _timed(
      () => _client.postRequest(
        _path(id, '/presence'),
        body: {
          'mode': sitting ? 'sitting' : 'foreground',
          'entryId': entryId,
          if (open) 'open': true,
          if (handoff) 'handoff': true,
        },
      ),
    );
    final presence = SocialPresence.tryParse(response);
    if (presence == null) {
      throw const FormatException('Respuesta de presencia incompleta');
    }
    return presence;
  }

  @override
  Future<void> leave(String id, {required String entryId}) async {
    await _client.deleteRequest(
      _path(id, '/presence'),
      body: {'entryId': entryId},
    );
  }
}

final socialSessionsRepositoryProvider = Provider<SocialSessionsRepository>(
  (ref) => SocialSessionsRepositoryImpl(
    client: HttpApiService(),
    clock: ref.watch(serverClockProvider),
  ),
);
