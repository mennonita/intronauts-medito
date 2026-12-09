import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/auth/auth_tokens.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/models/track/track_preset.dart';
import 'package:medito/providers/me/me_provider.dart';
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
  _RenderFixture(
    List<Future<HttpClientResponse> Function()> responses, {
    String? userId,
  }) {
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
      overrides: [
        httpApiServiceProvider.overrideWithValue(http),
        if (userId != null)
          meProvider.overrideWithValue(AsyncData(MeModel(id: userId))),
      ],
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

  test('usa respaldo local con UUIDv4 cuando no hay conexión (PRESET-01)', () async {
    final uuidV4Pattern = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      caseSensitive: false,
    );
    final fixture = _RenderFixture([
      () async => throw const SocketException('Network unreachable'),
      () async => throw const SocketException('Network unreachable'),
      () async => throw const SocketException('Network unreachable'),
      () async => throw const SocketException('Network unreachable'),
    ], userId: 'user-offline');

    const offlinePreset = TrackPreset(
      id: '',
      name: 'Sin red',
      isLastUsed: true,
      selectedParts: [
        SelectedPartChoice(partId: 'refugio', variantId: 'short'),
        SelectedPartChoice(partId: 'shamatha'),
      ],
      pausesMs: [20000, 30000],
    );

    final saved = await fixture.repository.saveTrackPreset(
      'practice',
      offlinePreset,
    );
    expect(uuidV4Pattern.hasMatch(saved.id), isTrue);
    expect(saved.id, isNot(startsWith('local-')));

    final listed = await fixture.repository.listTrackPresets('practice');
    expect(listed, [saved]);

    await fixture.repository.deleteTrackPreset('practice', saved.id);
    final afterDelete = await fixture.repository.listTrackPresets('practice');
    expect(afterDelete, isEmpty);
  });

  test(
    'guarda preset offline, sincroniza al reconectar sin perderlo y aísla por usuario (PRESET-01)',
    () async {
      const serverRemoteId = '11111111-1111-4111-8111-111111111111';
      const serverCreatedId = '22222222-2222-4222-8222-222222222222';
      final fixtureA = _RenderFixture([
        // 1. Offline save fails with network error.
        () async => throw const SocketException('Network unreachable'),
        // 2. Reconnect listTrackPresets flushes pending create (POST without presetId).
        () async => _Response(
          HttpStatus.created,
          jsonEncode({
            'preset': {
              'id': serverCreatedId,
              'name': 'Creado offline',
              'isLastUsed': true,
              'config': {
                'selectedParts': [
                  {
                    'id': 'refugio',
                    'enabled': true,
                    'variant': 'short',
                    'pauseAfterSeconds': 20,
                  },
                  {
                    'id': 'shamatha',
                    'enabled': true,
                    'variant': 'full',
                    'pauseAfterSeconds': 30,
                  },
                ],
              },
            },
          }),
        ),
        // 3. listTrackPresets fetches remote list containing both remote + newly synced preset.
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({
            'presets': [
              {
                'id': serverRemoteId,
                'name': 'Remoto existente',
                'isLastUsed': false,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'full',
                      'pauseAfterSeconds': 10,
                    },
                    {
                      'id': 'shamatha',
                      'enabled': true,
                      'variant': 'full',
                      'pauseAfterSeconds': 30,
                    },
                  ],
                },
              },
              {
                'id': serverCreatedId,
                'name': 'Creado offline',
                'isLastUsed': true,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'short',
                      'pauseAfterSeconds': 20,
                    },
                    {
                      'id': 'shamatha',
                      'enabled': true,
                      'variant': 'full',
                      'pauseAfterSeconds': 30,
                    },
                  ],
                },
              },
            ],
          }),
        ),
        // 4. Subsequent listTrackPresets makes only GET (pending queue was cleared after sync).
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({
            'presets': [
              {
                'id': serverRemoteId,
                'name': 'Remoto existente',
                'isLastUsed': false,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'full',
                      'pauseAfterSeconds': 10,
                    },
                    {
                      'id': 'shamatha',
                      'enabled': true,
                      'variant': 'full',
                      'pauseAfterSeconds': 30,
                    },
                  ],
                },
              },
              {
                'id': serverCreatedId,
                'name': 'Creado offline',
                'isLastUsed': true,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'short',
                      'pauseAfterSeconds': 20,
                    },
                    {
                      'id': 'shamatha',
                      'enabled': true,
                      'variant': 'full',
                      'pauseAfterSeconds': 30,
                    },
                  ],
                },
              },
            ],
          }),
        ),
      ], userId: 'user-a');

      const offlinePreset = TrackPreset(
        id: '',
        name: 'Creado offline',
        isLastUsed: true,
        selectedParts: [
          SelectedPartChoice(partId: 'refugio', variantId: 'short'),
          SelectedPartChoice(partId: 'shamatha'),
        ],
        pausesMs: [20000, 30000],
      );

      final localSaved = await fixtureA.repository.saveTrackPreset(
        'practice',
        offlinePreset,
      );
      expect(localSaved.id, isNotEmpty);

      // Account B must not see Account A's offline cached/pending preset.
      final fixtureB = _RenderFixture([
        () async => throw const SocketException('Network unreachable'),
      ], userId: 'user-b');
      expect(await fixtureB.repository.listTrackPresets('practice'), isEmpty);

      // Account A reconnects: flushes pending create (without presetId) and fetches remote.
      final synced = await fixtureA.repository.listTrackPresets('practice');
      expect(synced.map((p) => p.id).toList(), [
        serverRemoteId,
        serverCreatedId,
      ]);
      expect(synced.last.pausesMs, [20000, 30000]);

      // The flushed POST body must NOT include a non-server presetId (Platform would 404).
      final flushPostBody = fixtureA.bodies[1]! as Map<String, dynamic>;
      expect(flushPostBody.containsKey('presetId'), isFalse);
      expect(flushPostBody['name'], 'Creado offline');

      // Pending queue is cleared once server confirmed; next list makes only 1 GET.
      final pathsBefore = fixtureA.paths.length;
      final listedAgain = await fixtureA.repository.listTrackPresets(
        'practice',
      );
      expect(listedAgain, hasLength(2));
      expect(fixtureA.paths.length - pathsBefore, 1);
    },
  );

  test(
    'conserva preset offline fusionado si el GET remoto responde antes de poder vaciar el POST pendiente (PRESET-01)',
    () async {
      const serverRemoteId = '33333333-3333-4333-8333-333333333333';
      final fixture = _RenderFixture([
        // 1. Offline save fails.
        () async => throw const SocketException('Network unreachable'),
        // 2. Flush POST still fails with 503/network error.
        () async => throw const SocketException('POST temporarily down'),
        // 3. Remote GET succeeds with only the pre-existing remote preset.
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({
            'presets': [
              {
                'id': serverRemoteId,
                'name': 'Remoto',
                'isLastUsed': false,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'full',
                      'pauseAfterSeconds': 10,
                    },
                    {
                      'id': 'shamatha',
                      'enabled': true,
                      'variant': 'full',
                      'pauseAfterSeconds': 30,
                    },
                  ],
                },
              },
            ],
          }),
        ),
      ], userId: 'user-merge');

      final localSaved = await fixture.repository.saveTrackPreset(
        'practice',
        const TrackPreset(
          id: '',
          name: 'Pendiente local',
          isLastUsed: true,
          selectedParts: [
            SelectedPartChoice(partId: 'refugio', variantId: 'short'),
            SelectedPartChoice(partId: 'shamatha'),
          ],
          pausesMs: [20000, 30000],
        ),
      );

      final merged = await fixture.repository.listTrackPresets('practice');
      expect(merged.map((p) => p.id).toList(), [serverRemoteId, localSaved.id]);
    },
  );

  test(
    'preserva edición offline agregada mientras otro flush está en vuelo (PRESET-01)',
    () async {
      const serverFirstId = '44444444-4444-4444-8444-444444444444';
      const serverSecondId = '55555555-5555-4555-8555-555555555555';
      final flushPostStarted = Completer<void>();
      final releaseFlushPost = Completer<void>();

      final fixture = _RenderFixture([
        // 1. Offline save #1 fails.
        () async => throw const SocketException('Network unreachable'),
        // 2. listTrackPresets starts flushing #1 (held mid-flight).
        () async {
          if (!flushPostStarted.isCompleted) flushPostStarted.complete();
          await releaseFlushPost.future;
          return _Response(
            HttpStatus.created,
            jsonEncode({
              'preset': {
                'id': serverFirstId,
                'name': 'Primero offline',
                'isLastUsed': false,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'short',
                      'pauseAfterSeconds': 10,
                    },
                  ],
                },
              },
            }),
          );
        },
        // 3. Concurrent offline save #2 fails while flush #1 is in flight.
        () async => throw const SocketException('Network unreachable'),
        // 4. GET after flush #1 returns serverFirstId only (#2 still pending).
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({
            'presets': [
              {
                'id': serverFirstId,
                'name': 'Primero offline',
                'isLastUsed': false,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'short',
                      'pauseAfterSeconds': 10,
                    },
                  ],
                },
              },
            ],
          }),
        ),
        // 5. Next listTrackPresets flushes #2 (preserved in queue!).
        () async => _Response(
          HttpStatus.created,
          jsonEncode({
            'preset': {
              'id': serverSecondId,
              'name': 'Segundo durante flush',
              'isLastUsed': true,
              'config': {
                'selectedParts': [
                  {
                    'id': 'shamatha',
                    'enabled': true,
                    'variant': 'full',
                    'pauseAfterSeconds': 20,
                  },
                ],
              },
            },
          }),
        ),
        // 6. Final GET returns both presets.
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({
            'presets': [
              {
                'id': serverFirstId,
                'name': 'Primero offline',
                'isLastUsed': false,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'short',
                      'pauseAfterSeconds': 10,
                    },
                  ],
                },
              },
              {
                'id': serverSecondId,
                'name': 'Segundo durante flush',
                'isLastUsed': true,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'shamatha',
                      'enabled': true,
                      'variant': 'full',
                      'pauseAfterSeconds': 20,
                    },
                  ],
                },
              },
            ],
          }),
        ),
      ], userId: 'user-concurrent-edit');

      // Queue first offline preset.
      await fixture.repository.saveTrackPreset(
        'practice',
        const TrackPreset(
          id: '',
          name: 'Primero offline',
          isLastUsed: false,
          selectedParts: [
            SelectedPartChoice(partId: 'refugio', variantId: 'short'),
          ],
          pausesMs: [10000],
        ),
      );

      // Start flushing #1 via listTrackPresets and pause while POST is in flight.
      final listFuture = fixture.repository.listTrackPresets('practice');
      await flushPostStarted.future;

      // Add a second offline edit while #1's flush POST is still in flight!
      final secondLocal = await fixture.repository.saveTrackPreset(
        'practice',
        const TrackPreset(
          id: '',
          name: 'Segundo durante flush',
          isLastUsed: true,
          selectedParts: [
            SelectedPartChoice(partId: 'shamatha', variantId: 'full'),
          ],
          pausesMs: [20000],
        ),
      );

      // Release flush #1 -> must remove ONLY #1 and keep #2 intact!
      releaseFlushPost.complete();
      final afterFirstList = await listFuture;
      expect(afterFirstList.map((p) => p.id).toList(), [
        serverFirstId,
        secondLocal.id,
      ]);

      // Next listTrackPresets must flush #2 to the server (zero lost edits!).
      final afterSecondList = await fixture.repository.listTrackPresets(
        'practice',
      );
      expect(afterSecondList.map((p) => p.id).toList(), [
        serverFirstId,
        serverSecondId,
      ]);
      expect(
        fixture.bodies
            .whereType<Map<String, dynamic>>()
            .map((b) => b['name'])
            .toList(),
        [
          'Primero offline',
          'Primero offline',
          'Segundo durante flush',
          'Segundo durante flush',
        ],
      );
    },
  );

  test(
    'serializa flushes concurrentes de listTrackPresets para evitar duplicar POST create (PRESET-01)',
    () async {
      const serverCreatedId = '66666666-6666-4666-8666-666666666666';
      final flushPostStarted = Completer<void>();
      final releaseFlushPost = Completer<void>();
      var flushPostCount = 0;

      final fixture = _RenderFixture([
        // 1. Offline create fails.
        () async => throw const SocketException('Network unreachable'),
        // 2. Single serialized flush POST create (held while second listTrackPresets starts).
        () async {
          flushPostCount++;
          if (!flushPostStarted.isCompleted) flushPostStarted.complete();
          await releaseFlushPost.future;
          return _Response(
            HttpStatus.created,
            jsonEncode({
              'preset': {
                'id': serverCreatedId,
                'name': 'Único',
                'isLastUsed': true,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'short',
                      'pauseAfterSeconds': 15,
                    },
                  ],
                },
              },
            }),
          );
        },
        // 3. GET for first listTrackPresets.
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({
            'presets': [
              {
                'id': serverCreatedId,
                'name': 'Único',
                'isLastUsed': true,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'short',
                      'pauseAfterSeconds': 15,
                    },
                  ],
                },
              },
            ],
          }),
        ),
        // 4. GET for second listTrackPresets.
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({
            'presets': [
              {
                'id': serverCreatedId,
                'name': 'Único',
                'isLastUsed': true,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'short',
                      'pauseAfterSeconds': 15,
                    },
                  ],
                },
              },
            ],
          }),
        ),
      ], userId: 'user-concurrent-list');

      await fixture.repository.saveTrackPreset(
        'practice',
        const TrackPreset(
          id: '',
          name: 'Único',
          isLastUsed: true,
          selectedParts: [
            SelectedPartChoice(partId: 'refugio', variantId: 'short'),
          ],
          pausesMs: [15000],
        ),
      );

      // Fire two concurrent listTrackPresets calls triggering flush simultaneously.
      final list1 = fixture.repository.listTrackPresets('practice');
      await flushPostStarted.future;
      final list2 = fixture.repository.listTrackPresets('practice');
      await Future<void>.delayed(Duration.zero);

      releaseFlushPost.complete();
      final results = await Future.wait([list1, list2]);

      expect(flushPostCount, 1);
      expect(results[0].map((p) => p.id).toList(), [serverCreatedId]);
      expect(results[1].map((p) => p.id).toList(), [serverCreatedId]);
      // Total POST bodies: 1 initial failed offline save + 1 serialized flush create (NOT 2).
      expect(fixture.bodies, hasLength(2));
    },
  );

  test(
    'PRESET-01: eliminar preset mientras su create está en vuelo nunca lo re-agrega y ejecuta DELETE con el UUID del servidor',
    () async {
      const serverCreatedId = '77777777-7777-4777-8777-777777777777';
      final createPostStarted = Completer<void>();
      final releaseCreatePost = Completer<void>();

      final fixture = _RenderFixture([
        // 1. Offline create fails and queues pending create with local UUID.
        () async => throw const SocketException('Network unreachable'),
        // 2. listTrackPresets starts flushing create POST (held mid-flight).
        () async {
          if (!createPostStarted.isCompleted) createPostStarted.complete();
          await releaseCreatePost.future;
          return _Response(
            HttpStatus.created,
            jsonEncode({
              'preset': {
                'id': serverCreatedId,
                'name': 'Borrado en vuelo',
                'isLastUsed': true,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'short',
                      'pauseAfterSeconds': 10,
                    },
                  ],
                },
              },
            }),
          );
        },
        // 3. Immediate DELETE /tracks/practice/presets/<serverCreatedId> triggered after create returns!
        () async => _Response(HttpStatus.noContent, ''),
        // 4. GET /tracks/practice/presets returns empty list (preset deleted on server).
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({'presets': <Object>[]}),
        ),
        // 5. Subsequent GET confirms pending queue is completely empty (1 request only).
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({'presets': <Object>[]}),
        ),
      ], userId: 'user-delete-in-flight-create');

      final localPreset = await fixture.repository.saveTrackPreset(
        'practice',
        const TrackPreset(
          id: '',
          name: 'Borrado en vuelo',
          isLastUsed: true,
          selectedParts: [
            SelectedPartChoice(partId: 'refugio', variantId: 'short'),
          ],
          pausesMs: [10000],
        ),
      );
      expect(localPreset.id, isNotEmpty);

      // Start flushing create via listTrackPresets and pause while POST is in flight.
      final listFuture = fixture.repository.listTrackPresets('practice');
      await createPostStarted.future;

      // Delete the local preset WHILE its create POST is still in flight!
      await fixture.repository.deleteTrackPreset('practice', localPreset.id);

      // Release create POST -> must NOT re-add locally, and must immediately DELETE serverCreatedId!
      releaseCreatePost.complete();
      final afterList = await listFuture;
      expect(afterList, isEmpty);

      expect(
        fixture.paths.map((uri) => uri.path).toList(),
        [
          'tracks/practice/presets', // failed offline save
          'tracks/practice/presets', // flushed create POST
          'tracks/practice/presets/$serverCreatedId', // immediate DELETE of server UUID
          'tracks/practice/presets', // GET after flush
        ],
      );

      // Next list makes only 1 GET (pending delete was confirmed and removed by mutationId).
      final pathsBefore = fixture.paths.length;
      expect(await fixture.repository.listTrackPresets('practice'), isEmpty);
      expect(fixture.paths.length - pathsBefore, 1);
    },
  );

  test(
    'PRESET-01: editar el mismo preset mientras un guardado anterior está en vuelo preserva la edición más nueva por mutationId',
    () async {
      const presetId = '88888888-8888-4888-8888-888888888888';
      final firstSaveStarted = Completer<void>();
      final releaseFirstSave = Completer<void>();

      final fixture = _RenderFixture([
        // 1. Direct online save V1 starts and hangs in flight.
        () async {
          if (!firstSaveStarted.isCompleted) firstSaveStarted.complete();
          await releaseFirstSave.future;
          return _Response(
            HttpStatus.ok,
            jsonEncode({
              'preset': {
                'id': presetId,
                'name': 'Versión 1',
                'isLastUsed': false,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'refugio',
                      'enabled': true,
                      'variant': 'short',
                      'pauseAfterSeconds': 10,
                    },
                  ],
                },
              },
            }),
          );
        },
        // 2. Concurrent edit V2 on the SAME presetId fails offline and queues pending update.
        () async => throw const SocketException('Network unreachable'),
        // 3. Next listTrackPresets flushes the preserved pending V2 update!
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({
            'preset': {
              'id': presetId,
              'name': 'Versión 2 más nueva',
              'isLastUsed': true,
              'config': {
                'selectedParts': [
                  {
                    'id': 'shamatha',
                    'enabled': true,
                    'variant': 'full',
                    'pauseAfterSeconds': 30,
                  },
                ],
              },
            },
          }),
        ),
        // 4. GET returns V2 from server.
        () async => _Response(
          HttpStatus.ok,
          jsonEncode({
            'presets': [
              {
                'id': presetId,
                'name': 'Versión 2 más nueva',
                'isLastUsed': true,
                'config': {
                  'selectedParts': [
                    {
                      'id': 'shamatha',
                      'enabled': true,
                      'variant': 'full',
                      'pauseAfterSeconds': 30,
                    },
                  ],
                },
              },
            ],
          }),
        ),
      ], userId: 'user-edit-during-inflight-save');

      final firstSaveFuture = fixture.repository.saveTrackPreset(
        'practice',
        const TrackPreset(
          id: presetId,
          name: 'Versión 1',
          isLastUsed: false,
          selectedParts: [
            SelectedPartChoice(partId: 'refugio', variantId: 'short'),
          ],
          pausesMs: [10000],
        ),
      );
      await firstSaveStarted.future;

      // User edits the SAME presetId to V2 while V1 save is still in flight (fails offline -> queued).
      final secondSaved = await fixture.repository.saveTrackPreset(
        'practice',
        const TrackPreset(
          id: presetId,
          name: 'Versión 2 más nueva',
          isLastUsed: true,
          selectedParts: [
            SelectedPartChoice(partId: 'shamatha', variantId: 'full'),
          ],
          pausesMs: [30000],
        ),
      );
      expect(secondSaved.name, 'Versión 2 más nueva');

      // Release V1 save -> MUST NOT remove V2's pending mutation by presetId or clobber local V2!
      releaseFirstSave.complete();
      await firstSaveFuture;

      // Reconnect listTrackPresets MUST flush V2 to server!
      final synced = await fixture.repository.listTrackPresets('practice');
      expect(synced.single.id, presetId);
      expect(synced.single.name, 'Versión 2 más nueva');
      expect(
        fixture.bodies
            .whereType<Map<String, dynamic>>()
            .map((b) => b['name'])
            .toList(),
        [
          'Versión 1',
          'Versión 2 más nueva',
          'Versión 2 más nueva',
        ],
      );
    },
  );

  test(
    'PRESET-01: editar en línea un preset local mientras su create está en vuelo espera el UUID del servidor y actualiza sin crear duplicados',
    () async {
      const serverCreatedId = '99999999-9999-4999-8999-999999999999';
      final createPostStarted = Completer<void>();
      final releaseCreatePost = Completer<void>();
      final serverPresets = <String, Map<String, Object?>>{};
      var createdServerCount = 0;
      var seenBodies = 0;

      late final _RenderFixture fixture;
      _Response handleOnlineRequest() {
        if (fixture.bodies.length == seenBodies) {
          // GET request (no body written).
          return _Response(
            HttpStatus.ok,
            jsonEncode({'presets': serverPresets.values.toList()}),
          );
        }
        seenBodies = fixture.bodies.length;
        final body = fixture.bodies.last! as Map<String, dynamic>;
        final presetId = body['presetId'] as String?;
        final id = (presetId != null && presetId.isNotEmpty)
            ? presetId
            : 'duplicate-${++createdServerCount}';
        final stored = <String, Object?>{
          'id': id,
          'name': body['name'],
          'isLastUsed': body['isLastUsed'],
          'config': body['config'],
        };
        serverPresets[id] = stored;
        return _Response(HttpStatus.ok, jsonEncode({'preset': stored}));
      }

      fixture = _RenderFixture([
        // 1. Offline initial creation fails -> stores local UUID + pending create.
        () async {
          seenBodies = fixture.bodies.length;
          throw const SocketException('Network unreachable');
        },
        // 2. Online flush starts creating the local preset (held mid-flight).
        () async {
          if (!createPostStarted.isCompleted) createPostStarted.complete();
          await releaseCreatePost.future;
          seenBodies = fixture.bodies.length;
          final body = fixture.bodies.last! as Map<String, dynamic>;
          expect(body.containsKey('presetId'), isFalse);
          createdServerCount++;
          final stored = <String, Object?>{
            'id': serverCreatedId,
            'name': body['name'],
            'isLastUsed': body['isLastUsed'],
            'config': body['config'],
          };
          serverPresets[serverCreatedId] = stored;
          return _Response(HttpStatus.created, jsonEncode({'preset': stored}));
        },
        // 3. After flush finishes create, concurrent online edit (or GET) runs.
        () async => handleOnlineRequest(),
        // 4. Remaining request (GET or update).
        () async => handleOnlineRequest(),
        // 5. Final GET to verify server state.
        () async => handleOnlineRequest(),
      ], userId: 'user-online-edit-during-create');

      // 1) Create preset offline -> local UUID queued as pending create.
      final localPreset = await fixture.repository.saveTrackPreset(
        'practice',
        const TrackPreset(
          id: '',
          name: 'Borrador inicial',
          isLastUsed: false,
          selectedParts: [
            SelectedPartChoice(partId: 'refugio', variantId: 'short'),
          ],
          pausesMs: [10000],
        ),
      );
      expect(localPreset.id, isNotEmpty);

      // 2) Device comes online: listTrackPresets starts flushing the create POST.
      final listFuture = fixture.repository.listTrackPresets('practice');
      await createPostStarted.future;

      // 3) WHILE create POST is in flight, user edits that local preset ONLINE!
      final editFuture = fixture.repository.saveTrackPreset(
        'practice',
        localPreset.copyWith(
          name: 'Editado en línea',
          isLastUsed: true,
          selectedParts: const [
            SelectedPartChoice(partId: 'shamatha', variantId: 'full'),
          ],
          pausesMs: const [30000],
        ),
      );

      // Yield microtasks: edit MUST wait and NOT fire a second POST before create finishes.
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(fixture.bodies.whereType<Map<String, dynamic>>(), hasLength(2));

      // 4) Release initial create -> edit wakes up and updates serverCreatedId with presetId!
      releaseCreatePost.complete();
      final editedSaved = await editFuture;
      await listFuture;

      expect(editedSaved.id, serverCreatedId);
      expect(editedSaved.name, 'Editado en línea');

      // Exactly 1 create (without presetId) and 1 update (WITH presetId == serverCreatedId)!
      final postBodies = fixture.bodies
          .whereType<Map<String, dynamic>>()
          .toList();
      expect(postBodies, hasLength(3)); // failed offline + flush create + online update
      expect(postBodies[1].containsKey('presetId'), isFalse);
      expect(postBodies[2]['presetId'], serverCreatedId);
      expect(postBodies[2]['name'], 'Editado en línea');

      // Server has ONLY 1 preset with the latest edited payload!
      expect(createdServerCount, 1);
      expect(serverPresets.keys.toList(), [serverCreatedId]);
      final finalList = await fixture.repository.listTrackPresets('practice');
      expect(finalList, hasLength(1));
      expect(finalList.single.id, serverCreatedId);
      expect(finalList.single.name, 'Editado en línea');
      expect(finalList.single.isLastUsed, isTrue);
      expect(finalList.single.pausesMs, [30000]);
    },
  );
}
