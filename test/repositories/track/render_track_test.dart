import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/auth/auth_tokens.dart';
import 'package:medito/models/track/track_preset.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/repositories/track/track_repository.dart';
import 'package:medito/services/network/auth_api_service.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Client extends Mock implements HttpClient {}

class _Headers extends Mock implements HttpHeaders {}

class _Request extends Mock implements HttpClientRequest {}

class _Auth extends Mock implements AuthApiService {}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(this.statusCode, [this.body = '{}']);

  @override
  final int statusCode;
  final String body;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream.value(utf8.encode(body)).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _result = (
  url: 'https://example.test/session.mp3?exp=123&sig=abc',
  durationMs: 155123,
  fileId: 'render-key',
);

_Response _ok() => _Response(
  HttpStatus.ok,
  jsonEncode({
    'url': _result.url,
    'durationMs': _result.durationMs,
    'fileId': _result.fileId,
  }),
);

class _RenderFixture {
  _RenderFixture(List<Future<HttpClientResponse> Function()> responses) {
    final client = _Client();
    var index = 0;
    Future<HttpClientRequest> handleUrl(Invocation invocation) async {
      final uri = invocation.positionalArguments.single as Uri;
      paths.add(uri);
      final respond = responses[index++];
      final request = _Request();
      final headers = _Headers();
      when(() => request.uri).thenReturn(uri);
      when(() => request.headers).thenReturn(headers);
      when(
        () => headers.set(HttpHeaders.authorizationHeader, any()),
      ).thenAnswer((call) => tokens.add(call.positionalArguments[1] as String));
      when(() => request.add(any())).thenAnswer((call) {
        bodies.add(jsonDecode(utf8.decode(call.positionalArguments.single)));
      });
      when(request.close).thenAnswer((_) => respond());
      return request;
    }

    when(() => client.getUrl(any())).thenAnswer(handleUrl);
    when(() => client.postUrl(any())).thenAnswer(handleUrl);
    when(() => client.deleteUrl(any())).thenAnswer(handleUrl);
    when(auth.getStoredRefreshToken).thenAnswer((_) async => 'refresh');
    when(() => auth.refreshToken('refresh')).thenAnswer(
      (_) async => AuthTokens(
        accessToken: 'new',
        refreshToken: 'refresh',
        expiresIn: 3600,
        clientId: 'client',
      ),
    );
    when(auth.clearAuthTokens).thenAnswer((_) async {});
    http = HttpOverrides.runZoned(
      () => HttpApiService.internal(authService: auth),
      createHttpClient: (_) => client,
    )..setAuthHeader('old');
    final container = ProviderContainer(
      overrides: [httpApiServiceProvider.overrideWithValue(http)],
    );
    addTearDown(container.dispose);
    repository = container.read(trackRepositoryProvider);
  }

  final auth = _Auth();
  late final HttpApiService http;
  late final TrackRepository repository;
  final paths = <Uri>[];
  final bodies = <Object?>[];
  final tokens = <String>[];

  Future<RenderedTrack> render() => repository.renderTrack(
    'practice',
    'revision',
    ['first', 'last'],
    [30000],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => registerFallbackValue(Uri()));

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      SharedPreferenceConstants.isLoggedIn: true,
    });
    await SharedPreferences.getInstance();
  });

  for (final retry in [false, true]) {
    testWidgets('admite una respuesta lenta, reintento: $retry', (
      tester,
    ) async {
      final fixture = _RenderFixture([
        if (retry) () async => _Response(HttpStatus.unauthorized),
        () => Future.delayed(const Duration(seconds: 239), _ok),
      ]);
      final result = expectLater(fixture.render(), completion(_result));
      await tester.pump();
      await tester.pump(const Duration(seconds: 239));
      await result;

      final requestCount = retry ? 2 : 1;
      expect(
        fixture.paths.map((uri) => uri.path),
        List.filled(requestCount, 'tracks/practice/render'),
      );
      expect(
        fixture.bodies,
        List.filled(requestCount, {
          'partsRevision': 'revision',
          'partIds': ['first', 'last'],
          'pausesMs': [30000],
        }),
      );
      expect(fixture.tokens, ['Bearer old', if (retry) 'Bearer new']);
    });

    test('conserva el error 409, reintento: $retry', () async {
      final fixture = _RenderFixture([
        if (retry) () async => _Response(HttpStatus.unauthorized),
        () async => _Response(HttpStatus.conflict),
      ]);
      await expectLater(fixture.render(), throwsA(isA<ConflictError>()));
      expect(fixture.tokens, ['Bearer old', if (retry) 'Bearer new']);
      expect(fixture.http.retryCountForTesting, 0);
    });
  }

  testWidgets('agota el tiempo del reintento a los 240 segundos', (
    tester,
  ) async {
    final fixture = _RenderFixture([
      () async => _Response(HttpStatus.unauthorized),
      () => Completer<HttpClientResponse>().future,
    ]);
    final result = expectLater(fixture.render(), throwsA(isA<TimeoutError>()));
    await tester.pump();
    await tester.pump(const Duration(seconds: 240));
    await result;
    expect(fixture.tokens, ['Bearer old', 'Bearer new']);
  });

  test('rechaza la URL si la sesión termina durante el reintento', () async {
    final pending = Completer<HttpClientResponse>();
    final retried = Completer<void>();
    final fixture = _RenderFixture([
      () async => _Response(HttpStatus.unauthorized),
      () {
        retried.complete();
        return pending.future;
      },
    ]);
    final result = expectLater(
      fixture.render(),
      throwsA(isA<UnauthorizedError>()),
    );
    await retried.future;
    await fixture.http.clearLocalAuth();
    pending.complete(_ok());
    await result;
    expect(fixture.tokens, ['Bearer old', 'Bearer new']);
  });

  test('envía selectedParts al renderizar una meditación armable', () async {
    final fixture = _RenderFixture([() async => _ok()]);
    final rendered = await fixture.repository.renderTrack(
      'practice',
      'revision-mod',
      ['refugio', 'shamatha'],
      [45000],
      selectedParts: const [
        {'partId': 'refugio', 'variantId': 'short'},
        {'partId': 'shamatha', 'variantId': null},
      ],
    );
    expect(rendered, _result);
    expect(fixture.paths.single.path, 'tracks/practice/render');
    expect(fixture.bodies.single, {
      'partsRevision': 'revision-mod',
      'partIds': ['refugio', 'shamatha'],
      'pausesMs': [45000],
      'selectedParts': [
        {'partId': 'refugio', 'variantId': 'short'},
        {'partId': 'shamatha'},
      ],
    });
  });

  test('propaga ApiRejectedError modular_entitlement_required en 403', () async {
    final fixture = _RenderFixture([
      () async => _Response(
        HttpStatus.forbidden,
        jsonEncode({
          'code': 'modular_entitlement_required',
          'error': 'Requiere membresía activa.',
        }),
      ),
    ]);
    await expectLater(
      fixture.render(),
      throwsA(
        isA<ApiRejectedError>()
            .having((e) => e.statusCode, 'statusCode', 403)
            .having((e) => e.code, 'code', 'modular_entitlement_required'),
      ),
    );
  });

  test('lista, guarda y elimina configuraciones de partes en servidor', () async {
    final fixture = _RenderFixture([
      () async => _Response(
        HttpStatus.ok,
        jsonEncode({
          'results': [
            {
              'id': 'preset-1',
              'name': 'Mañana',
              'isLastUsed': false,
              'config': {
                'selectedParts': [
                  {
                    'id': 'refugio',
                    'enabled': true,
                    'variant': 'short',
                    'pauseAfterSeconds': 30,
                  },
                  {
                    'id': 'shamatha',
                    'enabled': true,
                    'variant': 'full',
                    'pauseAfterSeconds': 0,
                  },
                ],
              },
            },
          ],
        }),
      ),
      () async => _Response(
        HttpStatus.created,
        jsonEncode({
          'id': 'preset-2',
          'name': 'Breve',
          'isLastUsed': true,
          'selectedParts': [
            {'partId': 'refugio', 'variantId': 'silence', 'enabled': true},
            {'partId': 'shamatha', 'enabled': true},
          ],
          'pausesMs': [15000],
        }),
      ),
      () async => _Response(HttpStatus.noContent, ''),
    ]);

    final listed = await fixture.repository.listTrackPresets('practice');
    expect(listed, hasLength(1));
    expect(listed.single.id, 'preset-1');
    expect(listed.single.pausesMs, [30000]);

    const toSave = TrackPreset(
      id: '',
      name: 'Breve',
      isLastUsed: true,
      selectedParts: [
        SelectedPartChoice(partId: 'refugio', variantId: 'silence'),
        SelectedPartChoice(partId: 'shamatha'),
      ],
      pausesMs: [15000],
    );
    final saved = await fixture.repository.saveTrackPreset('practice', toSave);
    expect(saved.id, 'preset-2');
    expect(saved.isLastUsed, isTrue);

    await fixture.repository.deleteTrackPreset('practice', 'preset-1');
    expect(fixture.paths.map((uri) => uri.path), [
      'tracks/practice/presets',
      'tracks/practice/presets',
      'tracks/practice/presets/preset-1',
    ]);
  });

  test('usa respaldo local en SharedPreferences cuando no hay conexión', () async {
    final fixture = _RenderFixture([
      () async => throw const SocketException('Network unreachable'),
      () async => throw const SocketException('Network unreachable'),
      () async => throw const SocketException('Network unreachable'),
      () async => throw const SocketException('Network unreachable'),
    ]);

    const offlinePreset = TrackPreset(
      id: '',
      name: 'Sin red',
      isLastUsed: true,
      selectedParts: [
        SelectedPartChoice(partId: 'refugio', variantId: 'short'),
        SelectedPartChoice(partId: 'shamatha'),
      ],
      pausesMs: [20000],
    );

    final saved = await fixture.repository.saveTrackPreset(
      'practice',
      offlinePreset,
    );
    expect(saved.id, startsWith('local-'));

    final listed = await fixture.repository.listTrackPresets('practice');
    expect(listed, [saved]);

    await fixture.repository.deleteTrackPreset('practice', saved.id);
    final afterDelete = await fixture.repository.listTrackPresets('practice');
    expect(afterDelete, isEmpty);
  });
}
