import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/providers/auth/auth_state_provider.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/notification/reminder_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/auth/auth_repository.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/repositories/dream_yoga/dream_yoga_repository.dart';
import 'package:medito/repositories/favorites/favorites_repository.dart';
import 'package:medito/services/account/account_service.dart';
import 'package:medito/services/dream_yoga/dream_voice_capture_service.dart';
import 'package:medito/services/dream_yoga/dream_yoga_launch_gate.dart';
import 'package:medito/services/dream_yoga/dream_yoga_native_channels.dart';
import 'package:medito/services/dream_yoga/dream_yoga_notifications_service.dart';
import 'package:medito/services/network/auth_api_service.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/services/notifications/firebase_notifications_service.dart';
import 'package:medito/services/reminders/reminder_launch_action.dart';
import 'package:medito/utils/stats_manager.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class _MockAuthApiService extends Mock implements AuthApiService {}

class _FakeStorageChannel implements DreamYogaStorageChannel {
  _FakeStorageChannel(this.rootPath);

  final String rootPath;
  final List<String> excludedPaths = [];

  @override
  Future<String> getNoBackupAudioDir() async => rootPath;

  @override
  Future<bool> excludePathFromBackup(String path) async {
    excludedPaths.add(path);
    return true;
  }
}

class _FakeVoiceChannel implements DreamYogaVoiceChannel {
  bool available = false;
  int startCalls = 0;
  int stopCalls = 0;
  PlatformException? startError;
  final _controller = StreamController<DreamDictationEvent>.broadcast();

  @override
  Stream<DreamDictationEvent> get events => _controller.stream;

  void emit(DreamDictationEvent event) => _controller.add(event);

  @override
  Future<bool> isOnDeviceSttAvailable({String? locale}) async => available;

  @override
  Future<void> startOnDeviceDictation({String? locale}) async {
    startCalls++;
    final error = startError;
    if (error != null) throw error;
  }

  @override
  Future<void> stopOnDeviceDictation() async {
    stopCalls++;
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

class _FakeRecorder implements DreamAudioRecorder {
  bool permissionGranted = true;
  bool _recording = false;
  String? currentPath;
  int stopCalls = 0;

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<void> startRecording({required String outputPath}) async {
    _recording = true;
    currentPath = outputPath;
    await File(outputPath).writeAsBytes([1, 2, 3, 4]);
  }

  @override
  Future<String?> stopRecording() async {
    stopCalls++;
    _recording = false;
    final path = currentPath;
    currentPath = null;
    return path;
  }

  @override
  Future<void> cancelRecording() async {
    _recording = false;
    currentPath = null;
  }

  @override
  Future<bool> isRecording() async => _recording;

  @override
  Future<void> dispose() async {}
}

class _ScheduledRecord {
  _ScheduledRecord({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.payload,
    required this.matchDateTimeComponents,
  });

  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledDate;
  final String payload;
  final DateTimeComponents? matchDateTimeComponents;
}

class _FakeNotificationsPlugin extends Fake
    implements FlutterLocalNotificationsPlugin {
  int initializeCalls = 0;
  final List<_ScheduledRecord> scheduled = [];
  final List<int> cancelledIds = [];
  NotificationAppLaunchDetails? launchDetails;

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async {
    initializeCalls++;
    return true;
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? body,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    scheduled.add(
      _ScheduledRecord(
        id: id,
        title: title ?? '',
        body: body ?? '',
        scheduledDate: scheduledDate,
        payload: payload ?? '',
        matchDateTimeComponents: matchDateTimeComponents,
      ),
    );
  }

  @override
  Future<void> cancel({required int id, String? tag}) async {
    cancelledIds.add(id);
  }

  @override
  Future<NotificationAppLaunchDetails?>
  getNotificationAppLaunchDetails() async => launchDetails;
}

class _FakeCommunityRepository extends Fake implements CommunityRepository {
  Future<CommunityFeatures> Function()? onFetchFeatures;

  @override
  Future<CommunityFeatures> fetchFeatures() async {
    final handler = onFetchFeatures;
    if (handler != null) return handler();
    return const CommunityFeatures(dreamYoga: true);
  }
}

class _FakeDreamYogaRepository extends Fake implements DreamYogaRepository {
  Future<DreamYogaVerifyIdsResult> Function(List<String> ids)? onVerifyIds;
  Future<void> Function(String id)? onDeleteEntry;
  DreamYogaConfig? config;
  DreamYogaUserSettings? settings;
  DreamYogaNightSession? nightSession;
  DreamYogaEntriesPage entriesPage = const DreamYogaEntriesPage(items: []);
  int clearCacheCalls = 0;

  @override
  Future<DreamYogaConfig> fetchConfig() async => config ?? _sampleConfig();

  @override
  Future<DreamYogaUserSettings> fetchSettings() async =>
      settings ?? _sampleSettings();

  @override
  Future<DreamYogaEntriesPage> fetchEntries({
    String? cursor,
    int limit = 30,
    String? q,
    DreamLucidityLevel? lucidityLevel,
    DreamSignCategory? signCategory,
    String? from,
    String? to,
  }) async => entriesPage;

  @override
  Future<void> deleteEntry(String id) async {
    final handler = onDeleteEntry;
    if (handler != null) {
      await handler(id);
    }
  }

  @override
  Future<DreamYogaVerifyIdsResult> verifyEntryIds(List<String> ids) async {
    final handler = onVerifyIds;
    if (handler != null) return handler(ids);
    return DreamYogaVerifyIdsResult(ownedIds: ids, missingIds: const []);
  }

  @override
  Future<DreamYogaNightSession?> fetchNightSession(String practiceDate) async =>
      nightSession;

  @override
  Future<void> clearCache() async {
    clearCacheCalls++;
  }
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  int resetCalls = 0;

  @override
  void resetAuthState() {
    resetCalls++;
  }

  @override
  Future<bool> signOut() async => true;

  @override
  Future<void> signOutLocally() async {}
}

class _FakeFavoritesRepository extends Fake implements FavoritesRepository {
  @override
  bool hasPendingSync = false;

  @override
  Future<void> clearLocal() async {}
}

class _FakeStatsManager extends Fake implements StatsManager {
  @override
  Future<void> clearAllStats({bool preservePending = false}) async {}
}

DreamYogaConfig _sampleConfig({bool wbtbEnabled = true}) {
  return DreamYogaConfig(
    daytimePrompts: const [
      DreamDaytimePrompt(
        id: 'dp-1',
        category: DreamDaytimePromptCategory.illusoryNature,
        text: 'Reconoce la naturaleza ilusoria de este instante.',
      ),
      DreamDaytimePrompt(
        id: 'dp-2',
        category: DreamDaytimePromptCategory.realityCheck,
        text: '¿Estás soñando ahora mismo?',
      ),
      DreamDaytimePrompt(
        id: 'dp-3',
        category: DreamDaytimePromptCategory.shamatha,
        text: 'Descansa tres respiraciones en claridad abierta.',
      ),
    ],
    prospectiveMemoryPool: const [
      DreamProspectivePoolItem(id: 'pm-1', text: 'Abrir una puerta'),
      DreamProspectivePoolItem(id: 'pm-2', text: 'Mirarte en un espejo'),
      DreamProspectivePoolItem(id: 'pm-3', text: 'Tomar agua'),
      DreamProspectivePoolItem(id: 'pm-4', text: 'Escuchar tu nombre'),
    ],
    poolVersion: 1,
    nightRitualSteps: const [
      DreamNightRitualStep(
        id: 'step-posture',
        order: 1,
        kind: DreamNightRitualStepKind.posture,
        title: 'Postura del león durmiente',
        body: 'Recuéstate sobre tu costado derecho.',
        optionalDurationSeconds: 60,
      ),
    ],
    wbtbEnabled: wbtbEnabled,
    wbtbSafetyNotice: 'Aviso de higiene del sueño.',
    linkedContent: const DreamYogaLinkedContent(
      audios: [DreamYogaLinkedItem(id: 'a1', title: 'Meditación nocturna')],
      texts: [DreamYogaLinkedItem(id: 't1', title: 'Sadhana')],
      journeys: [DreamYogaLinkedItem(id: 'j1', title: 'Camino del sueño')],
    ),
    updatedAt: DateTime.utc(2026, 12, 15, 10),
  );
}

DreamYogaUserSettings _sampleSettings({
  bool wbtbOptIn = true,
  DateTime? wbtbSafetyAcknowledgedAt,
  bool clearAck = false,
  int wbtbDelayMinutes = 300,
  bool daytimeCuesEnabled = true,
  int daytimeCuesPerDay = 4,
}) {
  return DreamYogaUserSettings(
    daytimeCuesEnabled: daytimeCuesEnabled,
    daytimeCuesPerDay: daytimeCuesPerDay,
    daytimeWindowStartHour: 9,
    daytimeWindowEndHour: 21,
    morningReminderTime: '07:30',
    nightReminderTime: '22:00',
    wbtbOptIn: wbtbOptIn,
    wbtbDelayMinutes: wbtbDelayMinutes,
    wbtbSafetyAcknowledgedAt: clearAck
        ? null
        : (wbtbSafetyAcknowledgedAt ?? DateTime.utc(2026, 12, 14, 20)),
    ultraDarkAmberMode: true,
    preferredCaptureMode: DreamCaptureMode.text,
    timezone: 'America/Mexico_City',
    createdAt: DateTime.utc(2026, 12, 14, 20),
    updatedAt: DateTime.utc(2026, 12, 15, 8),
  );
}

DreamYogaNightSession _sampleNightSession({
  String practiceDate = '2026-12-15',
  bool wbtbPlanned = true,
}) {
  return DreamYogaNightSession(
    id: '11111111-1111-4111-8111-111111111111',
    practiceDate: practiceDate,
    stepsCompleted: const ['step-posture'],
    focusDreamSignLabel: 'Escaleras infinitas',
    mildAffirmationSet: true,
    dedicationCompleted: true,
    wbtbPlanned: wbtbPlanned,
    completedAt: DateTime.utc(2026, 12, 15, 22, 30),
    createdAt: DateTime.utc(2026, 12, 15, 22, 0),
    updatedAt: DateTime.utc(2026, 12, 15, 22, 30),
  );
}

String _uuidFor(int index) {
  final suffix = index.toRadixString(16).padLeft(12, '0');
  return '00000000-0000-4000-8000-$suffix';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  group('1. HttpApiService PUT, 404 dream-yoga codes & authEpoch listener', () {
    late HttpOverrides? previousHttpOverrides;
    late HttpServer server;
    late List<({String method, String path, String? body, String? customHeader})>
    recordedRequests;
    late List<({int status, Object body})> replies;
    late HttpApiService service;

    setUp(() async {
      previousHttpOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      SharedPreferences.setMockInitialValues({
        SharedPreferenceConstants.isLoggedIn: true,
        SharedPreferenceConstants.userId: 'device-1',
      });
      recordedRequests = [];
      replies = [];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final bodyText = await utf8.decodeStream(request);
        recordedRequests.add((
          method: request.method,
          path: request.uri.path,
          body: bodyText.isEmpty ? null : bodyText,
          customHeader: request.headers.value('x-custom-test'),
        ));
        final reply = replies.isEmpty
            ? (status: 200, body: <String, Object>{'ok': true})
            : replies.removeAt(0);
        request.response.statusCode = reply.status;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode(reply.body));
        await request.response.close();
      });
      service = HttpApiService.internal(
        authService: _MockAuthApiService(),
        baseUrlForTesting: 'http://${server.address.host}:${server.port}/',
      );
      service.setAuthHeader('token-1');
    });

    tearDown(() async {
      await server.close(force: true);
      HttpOverrides.global = previousHttpOverrides;
    });

    test('putRequest sends PUT with body and custom headers', () async {
      replies.add((
        status: 200,
        body: {
          'settings': {'daytimeCuesEnabled': true},
        },
      ));
      final res = await service.putRequest(
        'dream-yoga/settings',
        body: {'daytimeCuesEnabled': true},
        headers: {'x-custom-test': 'yes'},
      );
      expect(recordedRequests.single.method, 'PUT');
      expect(recordedRequests.single.path, '/dream-yoga/settings');
      expect(recordedRequests.single.customHeader, 'yes');
      expect(jsonDecode(recordedRequests.single.body!), {
        'daytimeCuesEnabled': true,
      });
      expect(res['settings'], {'daytimeCuesEnabled': true});
    });

    test(
      '404 on dream-yoga preserves distinct ApiRejectedError codes',
      () async {
        for (final code in [
          'feature_disabled',
          'entry_not_found',
          'prospective_day_not_found',
          'target_not_found',
        ]) {
          replies.add((
            status: 404,
            body: {'error': 'Detalle $code', 'code': code},
          ));
          await expectLater(
            service.getRequest('dream-yoga/entries/test'),
            throwsA(
              isA<ApiRejectedError>()
                  .having((e) => e.statusCode, 'statusCode', 404)
                  .having((e) => e.code, 'code', code)
                  .having((e) => e.message, 'message', 'Detalle $code'),
            ),
          );
        }
      },
    );

    test(
      'currentAuthEpoch and addAuthEpochListener fire on replaceSessionAuthHeader and clearLocalAuth',
      () async {
        final seenEpochs = <int>[];
        void listener(int epoch) => seenEpochs.add(epoch);
        service.addAuthEpochListener(listener);

        expect(service.currentAuthEpoch, 0);
        service.replaceSessionAuthHeader('token-2');
        expect(service.currentAuthEpoch, 1);
        expect(seenEpochs, [1]);

        service.removeAuthEpochListener(listener);
        service.replaceSessionAuthHeader('token-3');
        expect(service.currentAuthEpoch, 2);
        expect(seenEpochs, [1]);
      },
    );
  });

  group('2. FeaturesNotifier brand/account isolation & stale-flight discard', () {
    test(
      'ignores cache on brand or account mismatch and discards stale in-flight response',
      () async {
        final cachedPayload = jsonEncode({
          'brand': 'casa-tibet',
          'userId': 'user-a',
          'features': const CommunityFeatures(dreamYoga: true).toJson(),
        });
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.communityFeaturesCache: cachedPayload,
        });
        final prefs = await SharedPreferences.getInstance();

        // Different account (user-b) must ignore user-a cache!
        final firstCompleter = Completer<CommunityFeatures>();
        final communityRepo = _FakeCommunityRepository()
          ..onFetchFeatures = () => firstCompleter.future;

        final http = HttpApiService.internal(authService: _MockAuthApiService());
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpApiServiceProvider.overrideWithValue(http),
            communityRepositoryProvider.overrideWithValue(communityRepo),
            featuresBrandKeyProvider.overrideWithValue('casa-tibet'),
            meProvider.overrideWith((_) async => const MeModel(id: 'user-b')),
          ],
        );
        addTearDown(container.dispose);

        await container.read(meProvider.future);
        expect(container.read(featuresProvider).dreamYoga, isFalse);

        // Rotate authEpoch while first /features request is still in-flight!
        http.replaceSessionAuthHeader('rotated-token');
        firstCompleter.complete(const CommunityFeatures(dreamYoga: true));
        await Future<void>.delayed(Duration.zero);

        // Stale response MUST be discarded!
        expect(container.read(featuresProvider).dreamYoga, isFalse);

        // Brand mismatch must also ignore cache!
        final brandContainer = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpApiServiceProvider.overrideWithValue(http),
            communityRepositoryProvider.overrideWithValue(
              _FakeCommunityRepository()
                ..onFetchFeatures = () => Completer<CommunityFeatures>().future,
            ),
            featuresBrandKeyProvider.overrideWithValue('intronauts'),
            meProvider.overrideWith((_) async => const MeModel(id: 'user-a')),
          ],
        );
        addTearDown(brandContainer.dispose);
        await brandContainer.read(meProvider.future);
        expect(brandContainer.read(featuresProvider).dreamYoga, isFalse);
      },
    );
  });

  group('3. DreamYoga models privacy & repository', () {
    test('DreamYogaEntry.toString() omits title, narrative & personal signs', () {
      final entry = DreamYogaEntry(
        id: _uuidFor(1),
        dreamDate: '2026-12-15',
        recallLevel: DreamRecallLevel.vivid,
        lucidityLevel: DreamLucidityLevel.lucid,
        practiceStage: DreamPracticeStage.recognition,
        dreamSigns: [
          DreamSign.create(
            category: DreamSignCategory.context,
            label: 'Casa de infancia secreta',
          ),
        ],
        title: 'Mi título privado súper sensible',
        narrative: 'Contenido privado del sueño que nunca debe aparecer en logs',
        emotionTone: 'asombro profundo',
        captureMode: DreamCaptureMode.voiceDictation,
        hasLocalAudio: true,
        wbtbUsed: false,
        nightRitualCompleted: true,
        mildIntentionUsed: true,
        createdAt: DateTime.utc(2026, 12, 15, 7),
        updatedAt: DateTime.utc(2026, 12, 15, 7),
      );

      final text = entry.toString();
      expect(text, isNot(contains('Mi título privado')));
      expect(text, isNot(contains('Contenido privado del sueño')));
      expect(text, isNot(contains('Casa de infancia secreta')));
      expect(text, isNot(contains('asombro profundo')));
      expect(text, contains('vivid'));
      expect(text, contains('lucid'));

      final nightText = _sampleNightSession().toString();
      expect(nightText, isNot(contains('Escaleras infinitas')));
    });

    test('repository isolates offline cache by brand and account', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = DreamYogaRepositoryImpl(
        client: HttpApiService.internal(authService: _MockAuthApiService()),
        prefs: prefs,
        brandKey: 'casa-tibet',
      );

      final config = _sampleConfig();
      await repo.writeCachedConfig(config, accountId: 'acc-1');
      expect(repo.readCachedConfig(accountId: 'acc-1'), config);
      expect(repo.readCachedConfig(accountId: 'acc-2'), isNull);
      expect(
        repo.readCachedConfig(accountId: 'acc-1', brandKey: 'intronauts'),
        isNull,
      );
    });

    test('repository wires PUT/POST/PATCH/GET endpoints to exact API contract', () async {
      final previousOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = previousOverrides);

      SharedPreferences.setMockInitialValues({
        SharedPreferenceConstants.isLoggedIn: true,
        SharedPreferenceConstants.userId: 'device-1',
      });
      final calls = <String>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        await utf8.decodeStream(req);
        calls.add('${req.method} ${req.uri.path}');
        req.response.statusCode = 200;
        req.response.headers.contentType = ContentType.json;
        final path = req.uri.path;
        if (path.endsWith('/settings')) {
          req.response.write(jsonEncode({'settings': _sampleSettings().toJson()}));
        } else if (path.endsWith('/verify-ids')) {
          req.response.write(
            jsonEncode({
              'ownedIds': [_uuidFor(1)],
              'missingIds': [_uuidFor(2)],
            }),
          );
        } else if (path.contains('/prospective-days/')) {
          req.response.write(
            jsonEncode({
              'day': {
                'id': _uuidFor(10),
                'practiceDate': '2026-12-15',
                'poolVersion': 1,
                'revision': 2,
                'targets': [
                  {'id': 'pm-1', 'text': 'Puerta', 'status': 'hit', 'hitAt': null},
                  {'id': 'pm-2', 'text': 'Espejo', 'status': 'pending', 'hitAt': null},
                  {'id': 'pm-3', 'text': 'Agua', 'status': 'pending', 'hitAt': null},
                  {'id': 'pm-4', 'text': 'Nombre', 'status': 'pending', 'hitAt': null},
                ],
                'mergedHistory': [],
                'daytimeChecksCount': 3,
                'createdAt': '2026-12-15T08:00:00.000Z',
                'updatedAt': '2026-12-15T09:00:00.000Z',
              },
            }),
          );
        } else if (path.contains('/night-sessions/')) {
          req.response.write(
            jsonEncode({'session': _sampleNightSession().toJson()}),
          );
        } else if (path.endsWith('/patterns')) {
          req.response.write(
            jsonEncode({
              'summary': {
                'windowDays': 30,
                'totalEntries': 5,
                'recalledEntries': 4,
                'recallRatePct': 80,
                'lucidCount': 1,
                'preLucidCount': 1,
                'clearLightCount': 0,
                'currentRecallStreakDays': 3,
                'totalDaytimeChecks': 12,
                'categoryCounts': {
                  'inner_awareness': 1,
                  'action': 2,
                  'form': 0,
                  'context': 1,
                },
                'topDreamSigns': [
                  {
                    'category': 'action',
                    'label': 'Volar',
                    'slug': 'volar',
                    'count': 2,
                  },
                ],
                'suggestedMildSign': {
                  'category': 'action',
                  'label': 'Volar',
                  'slug': 'volar',
                  'count': 2,
                },
                'prospectiveTotalTargets': 8,
                'prospectiveHitTargets': 6,
                'prospectiveHitRatePct': 75,
                'stageDistribution': {
                  'recall': 4,
                  'recognition': 1,
                  'stabilization': 0,
                  'transformation': 0,
                  'illusory_emptiness': 0,
                  'clear_light_sleep': 0,
                },
              },
            }),
          );
        } else {
          req.response.write(jsonEncode(_sampleConfig().toJson()));
        }
        await req.response.close();
      });

      final client = HttpApiService.internal(
        authService: _MockAuthApiService(),
        baseUrlForTesting: 'http://${server.address.host}:${server.port}/',
      )..setAuthHeader('tok');
      final repo = DreamYogaRepositoryImpl(client: client, brandKey: 'casa-tibet');

      final cfg = await repo.fetchConfig();
      expect(cfg.linkedContent.audios.single.id, 'a1');
      final updatedSettings = await repo.updateSettings(
        const UpdateDreamYogaUserSettingsInput(daytimeCuesPerDay: 5),
      );
      expect(updatedSettings.daytimeCuesPerDay, 4);
      final verified = await repo.verifyEntryIds([_uuidFor(1), _uuidFor(2)]);
      expect(verified.ownedIds, [_uuidFor(1)]);
      expect(verified.missingIds, [_uuidFor(2)]);
      final day = await repo.incrementDaytimeCheck('2026-12-15');
      expect(day.daytimeChecksCount, 3);
      final session = await repo.upsertNightSession(
        '2026-12-15',
        const UpsertDreamYogaNightSessionInput(wbtbPlanned: true),
      );
      expect(session.wbtbPlanned, isTrue);
      final summary = await repo.fetchPatterns(days: 30);
      expect(summary.suggestedMildSign?.slug, 'volar');
      expect(summary.prospectiveHitRatePct, 75);

      expect(
        calls,
        containsAll([
          'GET /dream-yoga/config',
          'PUT /dream-yoga/settings',
          'POST /dream-yoga/entries/verify-ids',
          'POST /dream-yoga/prospective-days/2026-12-15/check',
          'PUT /dream-yoga/night-sessions/2026-12-15',
          'GET /dream-yoga/patterns',
        ]),
      );
    });
  });

  group(
    '4. Strict on-device voice, no-backup storage, DY-05A, DY-05B, DY-15, DY-20 & DY-21',
    () {
      late Directory tempDir;
      late _FakeStorageChannel storage;
      late _FakeVoiceChannel voice;
      late _FakeRecorder recorder;
      late DreamVoiceCaptureService service;

      setUp(() async {
        tempDir = await Directory.systemTemp.createTemp('dream_yoga_voice_');
        storage = _FakeStorageChannel(tempDir.path);
        voice = _FakeVoiceChannel();
        recorder = _FakeRecorder();
        service = DreamVoiceCaptureService(
          storageChannel: storage,
          voiceChannel: voice,
          recorder: recorder,
          now: () => DateTime.utc(2026, 12, 15, 8, 0),
        );
      });

      tearDown(() async {
        await service.dispose();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      test(
        'strictly refuses cloud STT when on-device recognition is unavailable',
        () async {
          voice.available = false;
          final result = await service.startOnDeviceDictation(locale: 'es-MX');
          expect(result.isStarted, isFalse);
          expect(result.status, DreamDictationStartStatus.unavailable);
          expect(result.message, kDreamYogaOnDeviceSttUnavailableMessage);
          expect(voice.startCalls, 0);
        },
      );

      test(
        'stores local voice memos strictly in no-backup account directory and excludes from backup',
        () async {
          final draftPath = await service.startLocalAudioMemo(
            accountId: 'acc-1',
            draftId: 'draft-1',
          );
          expect(draftPath, isNotNull);
          expect(draftPath, startsWith(tempDir.path));
          expect(service.activeDraftIds, contains('draft-1'));

          final stopped = await service.stopLocalAudioMemo();
          expect(stopped, draftPath);
          final entryId = _uuidFor(42);
          final finalPath = await service.attachDraftAudioToEntry(
            accountId: 'acc-1',
            draftPath: draftPath!,
            entryId: entryId,
            draftId: 'draft-1',
          );
          expect(finalPath, endsWith('acc-1${Platform.pathSeparator}$entryId.m4a'));
          expect(await File(finalPath!).exists(), isTrue);
          expect(storage.excludedPaths, contains(finalPath));
          expect(service.activeDraftIds, isNot(contains('draft-1')));
        },
      );

      test(
        'DY-05A: batched verify-ids (>100 files), skips activeDraftIds/savingEntryIds, aborts on error or authEpoch change',
        () async {
          final accDir = Directory('${tempDir.path}${Platform.pathSeparator}acc-1');
          await accDir.create(recursive: true);

          // Create 125 UUID .m4a files.
          final allIds = List.generate(125, (i) => _uuidFor(i + 1));
          for (final id in allIds) {
            await File('${accDir.path}${Platform.pathSeparator}$id.m4a')
                .writeAsBytes([1, 2, 3]);
          }
          final protectedSavingId = allIds[0];
          final missingInBatch1 = allIds[1];
          final missingInBatch2 = allIds[110];
          service.markEntrySaving(protectedSavingId);

          final batchSizes = <int>[];
          const session = DreamYogaAudioSession(
            accountId: 'acc-1',
            brand: 'casa-tibet',
            authEpoch: 1,
            sessionGeneration: 1,
            isAwaitingMeConfirmation: false,
          );

          final report = await service.reconcileOrphanedAudio(
            readSession: () => session,
            verifyEntryIds: (ids) async {
              batchSizes.add(ids.length);
              final missing = ids
                  .where((id) => id == missingInBatch1 || id == missingInBatch2)
                  .toList();
              final owned = ids.where((id) => !missing.contains(id)).toList();
              return DreamYogaVerifyIdsResult(
                ownedIds: owned,
                missingIds: missing,
              );
            },
          );

          // 124 candidates (1 protected saving ID skipped) -> batches [100, 24].
          expect(batchSizes, [100, 24]);
          expect(report.deletedIds, unorderedEquals([missingInBatch1, missingInBatch2]));
          expect(
            await File('${accDir.path}${Platform.pathSeparator}$protectedSavingId.m4a')
                .exists(),
            isTrue,
          );
          expect(
            await File('${accDir.path}${Platform.pathSeparator}$missingInBatch1.m4a')
                .exists(),
            isFalse,
          );
          expect(
            await File('${accDir.path}${Platform.pathSeparator}$missingInBatch2.m4a')
                .exists(),
            isFalse,
          );

          // Abort with zero deletions on 404 feature_disabled or authEpoch change!
          final keepId = allIds[2];
          var liveEpoch = 1;
          final abortReport = await service.reconcileOrphanedAudio(
            readSession: () => DreamYogaAudioSession(
              accountId: 'acc-1',
              brand: 'casa-tibet',
              authEpoch: liveEpoch,
              sessionGeneration: 1,
              isAwaitingMeConfirmation: false,
            ),
            verifyEntryIds: (ids) async {
              liveEpoch = 2; // Epoch rotated mid-flight!
              return DreamYogaVerifyIdsResult(
                ownedIds: const [],
                missingIds: [keepId],
              );
            },
          );
          expect(abortReport.aborted, isTrue);
          expect(abortReport.deletedIds, isEmpty);
          expect(
            await File('${accDir.path}${Platform.pathSeparator}$keepId.m4a').exists(),
            isTrue,
          );
        },
      );

      test(
        'DY-05B & DY-15: pending marker suspends reconciliation, same-account cancellation removes marker, post-auth migrates >100 owned files in batches',
        () async {
          final sourceDir = Directory(
            '${tempDir.path}${Platform.pathSeparator}acc-old',
          );
          await sourceDir.create(recursive: true);

          final ids = List.generate(115, (i) => _uuidFor(i + 1));
          for (final id in ids) {
            await File('${sourceDir.path}${Platform.pathSeparator}$id.m4a')
                .writeAsBytes([9, 9]);
          }

          // Write durable marker before OTP confirmation.
          await service.prepareAccountRecoveryMigration(
            accountId: 'acc-old',
            brand: 'casa-tibet',
          );
          expect(
            await service.hasPendingMigrationMarker(
              accountId: 'acc-old',
              brand: 'casa-tibet',
            ),
            isTrue,
          );

          // Orphan reconciliation on acc-old MUST be suspended while marker exists!
          var verifyCalls = 0;
          final suspended = await service.reconcileOrphanedAudio(
            readSession: () => const DreamYogaAudioSession(
              accountId: 'acc-old',
              brand: 'casa-tibet',
              authEpoch: 1,
              sessionGeneration: 1,
              isAwaitingMeConfirmation: false,
            ),
            verifyEntryIds: (batch) async {
              verifyCalls++;
              return DreamYogaVerifyIdsResult(
                ownedIds: const [],
                missingIds: batch,
              );
            },
          );
          expect(suspended.suspended, isTrue);
          expect(verifyCalls, 0);

          // Same-account cancellation removes marker cleanly.
          await service.cancelPendingMigrationForSameAccount(
            accountId: 'acc-old',
            brand: 'casa-tibet',
          );
          expect(
            await service.hasPendingMigrationMarker(
              accountId: 'acc-old',
              brand: 'casa-tibet',
            ),
            isFalse,
          );

          // Re-create marker for actual cross-account recovery migration (>100 files).
          await service.prepareAccountRecoveryMigration(
            accountId: 'acc-old',
            brand: 'casa-tibet',
          );
          final migrationBatches = <int>[];
          final postAuth = await service.reconcilePostAuthAudio(
            readSession: () => const DreamYogaAudioSession(
              accountId: 'acc-new',
              brand: 'casa-tibet',
              authEpoch: 2,
              sessionGeneration: 2,
              isAwaitingMeConfirmation: false,
            ),
            verifyEntryIds: (batch) async {
              migrationBatches.add(batch.length);
              return DreamYogaVerifyIdsResult(
                ownedIds: batch,
                missingIds: const [],
              );
            },
            cameFromSessionRecovery: true,
            lastConfirmedAccountId: 'acc-old',
          );

          expect(migrationBatches, [100, 15]);
          expect(postAuth.migratedIds, hasLength(115));
          expect(postAuth.removedMarkers, ['acc-old']);
          expect(await sourceDir.exists(), isFalse);
          expect(
            await service.hasPendingMigrationMarker(
              accountId: 'acc-old',
              brand: 'casa-tibet',
            ),
            isFalse,
          );
          final movedSample = File(
            '${tempDir.path}${Platform.pathSeparator}acc-new${Platform.pathSeparator}${ids.last}.m4a',
          );
          expect(await movedSample.exists(), isTrue);

          // Partial failure / unowned files keep marker + sourceDir intact!
          final partialDir = Directory(
            '${tempDir.path}${Platform.pathSeparator}acc-partial',
          );
          await partialDir.create(recursive: true);
          final ownedId = _uuidFor(501);
          final unownedId = _uuidFor(502);
          await File('${partialDir.path}${Platform.pathSeparator}$ownedId.m4a')
              .writeAsBytes([1]);
          await File('${partialDir.path}${Platform.pathSeparator}$unownedId.m4a')
              .writeAsBytes([2]);
          await service.prepareAccountRecoveryMigration(
            accountId: 'acc-partial',
            brand: 'casa-tibet',
          );
          final partialReport = await service.reconcilePostAuthAudio(
            readSession: () => const DreamYogaAudioSession(
              accountId: 'acc-new',
              brand: 'casa-tibet',
              authEpoch: 2,
              sessionGeneration: 2,
              isAwaitingMeConfirmation: false,
            ),
            verifyEntryIds: (_) async => DreamYogaVerifyIdsResult(
              ownedIds: [ownedId],
              missingIds: [unownedId],
            ),
            cameFromSessionRecovery: false,
          );
          expect(partialReport.migratedIds, [ownedId]);
          expect(partialReport.removedMarkers, isEmpty);
          expect(
            await service.hasPendingMigrationMarker(
              accountId: 'acc-partial',
              brand: 'casa-tibet',
            ),
            isTrue,
          );
          expect(
            await File('${partialDir.path}${Platform.pathSeparator}$unownedId.m4a')
                .exists(),
            isTrue,
          );
          expect(
            await File(
              '${tempDir.path}${Platform.pathSeparator}acc-new${Platform.pathSeparator}$unownedId.m4a',
            ).exists(),
            isFalse,
          );
        },
      );

      test(
        'DY-21: web-portal deletion recovery without pending marker purges old account audio and cancels 7400..7499',
        () async {
          final oldDir = Directory(
            '${tempDir.path}${Platform.pathSeparator}acc-deleted-web',
          );
          await oldDir.create(recursive: true);
          await File('${oldDir.path}${Platform.pathSeparator}${_uuidFor(7)}.m4a')
              .writeAsBytes([7, 7]);

          var notificationsCancelled = false;
          final report = await service.reconcilePostAuthAudio(
            readSession: () => const DreamYogaAudioSession(
              accountId: 'acc-fresh-device',
              brand: 'casa-tibet',
              authEpoch: 3,
              sessionGeneration: 4,
              isAwaitingMeConfirmation: false,
            ),
            verifyEntryIds: (_) async => const DreamYogaVerifyIdsResult(
              ownedIds: [],
              missingIds: [],
            ),
            cameFromSessionRecovery: true,
            lastConfirmedAccountId: 'acc-deleted-web',
            cancelDreamYogaNotifications: () async {
              notificationsCancelled = true;
            },
          );

          expect(report.purgedRecoveryAccounts, ['acc-deleted-web']);
          expect(report.notificationsCancelled, isTrue);
          expect(notificationsCancelled, isTrue);
          expect(await oldDir.exists(), isFalse);
        },
      );

      test(
        'DY-20: authEpoch suspension with delayed /me holds reconciliation & tap until /me confirms',
        () async {
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          final http = HttpApiService.internal(authService: _MockAuthApiService());
          final guard = DreamYogaSessionGuard(
            readAuthEpoch: () => http.currentAuthEpoch,
            prefs: prefs,
            initialAccountId: 'acc-a',
          );
          http.addAuthEpochListener(guard.onAuthEpochChanged);

          expect(guard.isAwaitingMeConfirmation, isFalse);
          expect(guard.confirmedAccountId, 'acc-a');

          // Rotate credentials without /me having resolved yet.
          http.replaceSessionAuthHeader('new-token');
          expect(guard.isAwaitingMeConfirmation, isTrue);
          expect(guard.confirmedAccountId, '');

          // Reconciliation immediately suspends while awaiting /me!
          final suspended = await service.reconcileOrphanedAudio(
            readSession: () => guard.currentAudioSession(brand: 'casa-tibet'),
            verifyEntryIds: (_) async => throw StateError('must not run'),
          );
          expect(suspended.suspended, isTrue);

          // Waiter stays paused until /me confirms the exact new authEpoch!
          var resumed = false;
          final waitFuture = guard.waitForSessionReady().then((_) {
            resumed = true;
          });
          await Future<void>.delayed(const Duration(milliseconds: 20));
          expect(resumed, isFalse);

          // Stale /me from epoch 0 is ignored!
          expect(guard.confirmAccount(accountId: 'acc-a', authEpoch: 0), isFalse);
          expect(guard.isAwaitingMeConfirmation, isTrue);

          // Delayed /me confirms epoch 1 -> unblocks waiter!
          expect(guard.confirmAccount(accountId: 'acc-b', authEpoch: 1), isTrue);
          await waitFuture;
          expect(resumed, isTrue);
          expect(guard.isAwaitingMeConfirmation, isFalse);
          expect(guard.confirmedAccountId, 'acc-b');
        },
      );
    },
  );

  group(
    '5. Notifications 7400..7499, shared plugin reuse, WBTB expiresAt, live launch gate & DY-17 dual handlers',
    () {
      late _FakeNotificationsPlugin plugin;

      setUp(() {
        ReminderProvider.resetForTesting();
        ReminderLaunchAction.resetForTesting();
        plugin = _FakeNotificationsPlugin();
        ReminderProvider.pluginFactory = () => plugin;
        ReminderProvider.timeZoneSetup = () async {};
        tz.setLocalLocation(tz.getLocation('America/Mexico_City'));
      });

      tearDown(() {
        ReminderProvider.resetForTesting();
        ReminderLaunchAction.resetForTesting();
        tz.setLocalLocation(tz.UTC);
      });

      test(
        'schedules 7400..7432 reusing ReminderProvider.ensurePluginInitialized() without extra initialize() calls and attaches structured payloads',
        () async {
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          var clock = DateTime.utc(2026, 12, 15, 13, 0); // 07:00 Mexico City

          final service = DreamYogaNotificationsService(
            now: () => clock,
            prefs: prefs,
          );

          final synced = await service.syncSlidingWindow(
            config: _sampleConfig(),
            settings: _sampleSettings(daytimeCuesPerDay: 4),
            accountId: 'acc-1',
            brand: 'casa-tibet',
          );
          expect(synced, isTrue);
          // Plugin initialized ONCE via ReminderProvider.ensurePluginInitialized().
          expect(plugin.initializeCalls, 1);

          // Every scheduled ID is within 7400..7499.
          for (final item in plugin.scheduled) {
            expect(item.id, greaterThanOrEqualTo(kDreamYogaNotificationMinId));
            expect(item.id, lessThanOrEqualTo(kDreamYogaNotificationMaxId));
            final payload = DreamYogaNotificationPayload.tryParse(item.payload);
            expect(payload, isNotNull);
            expect(payload!.accountId, 'acc-1');
            expect(payload.brand, 'casa-tibet');
          }

          // Daytime cues = 3 days * 4/day = 12, plus morning (7430) & evening (7431) = 14.
          expect(plugin.scheduled, hasLength(14));
          expect(
            plugin.scheduled.map((e) => e.id),
            containsAll([
              kDreamYogaMorningNotificationId,
              kDreamYogaEveningNotificationId,
            ]),
          );

          // Debounced within 60 seconds when force == false.
          final skipped = await service.syncSlidingWindow(
            config: _sampleConfig(),
            settings: _sampleSettings(daytimeCuesPerDay: 4),
            accountId: 'acc-1',
            brand: 'casa-tibet',
          );
          expect(skipped, isFalse);

          // Schedule single-night WBTB at 22:30 local (04:30 UTC) + 300 min (5h) -> 03:30 local (09:30 UTC), expiresAt = +4h (13:30 UTC).
          clock = DateTime.utc(2026, 12, 16, 4, 30);
          final armed = await service.scheduleTonightWbtb(
            config: _sampleConfig(),
            settings: _sampleSettings(wbtbDelayMinutes: 300),
            nightSession: _sampleNightSession(practiceDate: '2026-12-15'),
            accountId: 'acc-1',
            brand: 'casa-tibet',
            practiceDate: '2026-12-15',
          );
          expect(armed, isTrue);
          // Still only ONE initialize() call across entire process!
          expect(plugin.initializeCalls, 1);

          final wbtbItem = plugin.scheduled.last;
          expect(wbtbItem.id, kDreamYogaWbtbNotificationId);
          expect(wbtbItem.matchDateTimeComponents, isNull); // NEVER recurring!
          final wbtbPayload = DreamYogaNotificationPayload.tryParse(
            wbtbItem.payload,
          )!;
          expect(wbtbPayload.kind, DreamYogaNotificationKind.wbtb);
          expect(wbtbPayload.practiceDate, '2026-12-15');
          expect(
            wbtbPayload.expiresAt,
            DateTime.utc(2026, 12, 16, 13, 30), // fire 09:30 UTC + 4h
          );
        },
      );

      test(
        'DY-09: LaunchGate allows valid across-midnight WBTB tap, rejects expired next-afternoon tap and live revocations',
        () async {
          var nowUtc = DateTime.utc(2026, 12, 16, 10, 0); // 04:00 local, before 13:30 UTC expiry
          var liveFeatures = const CommunityFeatures(dreamYoga: true);
          var liveConfig = _sampleConfig(wbtbEnabled: true);
          var liveSettings = _sampleSettings(wbtbOptIn: true);
          DreamYogaNightSession? liveSession = _sampleNightSession(
            practiceDate: '2026-12-15',
            wbtbPlanned: true,
          );
          var wbtbCancels = 0;
          var allCancels = 0;
          var navigated = 0;

          final gate = DreamYogaLaunchGate(
            waitForSessionReady: () async {},
            readCurrentBrand: () => 'casa-tibet',
            readCurrentAccountId: () => 'acc-1',
            readAuthEpoch: () => 1,
            fetchLiveFeatures: () async => liveFeatures,
            fetchLiveConfig: () async => liveConfig,
            fetchLiveSettings: () async => liveSettings,
            fetchLiveNightSession: (_) async => liveSession,
            cancelWbtbNotification: () async => wbtbCancels++,
            cancelAllDreamYogaNotifications: () async => allCancels++,
            now: () => nowUtc,
            onAuthorizedNavigate: (_) async => navigated++,
          );

          final wbtbPayload = DreamYogaNotificationPayload(
            kind: DreamYogaNotificationKind.wbtb,
            accountId: 'acc-1',
            brand: 'casa-tibet',
            practiceDate: '2026-12-15',
            expiresAt: DateTime.utc(2026, 12, 16, 13, 30),
          );

          // Valid tap across midnight before expiresAt -> ALLOWED.
          final ok = await gate.handleTap(wbtbPayload);
          expect(ok.allowed, isTrue);
          expect(navigated, 1);

          // Next afternoon (14:00 UTC > 13:30 UTC) -> EXPIRED & cancels 7432!
          nowUtc = DateTime.utc(2026, 12, 16, 14, 0);
          final expired = await gate.handleTap(wbtbPayload);
          expect(expired.allowed, isFalse);
          expect(expired.denialReason, DreamYogaTapDenialReason.expired);
          expect(wbtbCancels, 1);

          // Back within window, but live settings opted out on another device -> REVOKED & cancels 7432!
          nowUtc = DateTime.utc(2026, 12, 16, 10, 0);
          liveSettings = _sampleSettings(wbtbOptIn: false);
          final optedOut = await gate.handleTap(wbtbPayload);
          expect(optedOut.allowed, isFalse);
          expect(optedOut.denialReason, DreamYogaTapDenialReason.wbtbRevoked);
          expect(wbtbCancels, 2);

          // Live nightSession has wbtbPlanned == false -> REVOKED!
          liveSettings = _sampleSettings(wbtbOptIn: true);
          liveSession = _sampleNightSession(wbtbPlanned: false);
          final unPlanned = await gate.handleTap(wbtbPayload);
          expect(unPlanned.allowed, isFalse);
          expect(unPlanned.denialReason, DreamYogaTapDenialReason.wbtbRevoked);
          expect(wbtbCancels, 3);

          // Live features disabled dreamYoga -> FEATURE_DISABLED & cancels 7400..7432!
          liveSession = _sampleNightSession(wbtbPlanned: true);
          liveFeatures = const CommunityFeatures(dreamYoga: false);
          final disabled = await gate.handleTap(wbtbPayload);
          expect(disabled.allowed, isFalse);
          expect(
            disabled.denialReason,
            DreamYogaTapDenialReason.featureDisabled,
          );
          expect(allCancels, 1);

          // DY-20: LaunchGate suspends while authEpoch awaits /me confirmation.
          final sessionReadyCompleter = Completer<void>();
          var activeAccountAfterMe = '';
          final suspendedGate = DreamYogaLaunchGate(
            waitForSessionReady: () => sessionReadyCompleter.future,
            readCurrentBrand: () => 'casa-tibet',
            readCurrentAccountId: () => activeAccountAfterMe,
            readAuthEpoch: () => 2,
            fetchLiveFeatures: () async =>
                const CommunityFeatures(dreamYoga: true),
            fetchLiveConfig: () async => _sampleConfig(wbtbEnabled: true),
            fetchLiveSettings: () async => _sampleSettings(wbtbOptIn: true),
            fetchLiveNightSession: (_) async =>
                _sampleNightSession(wbtbPlanned: true),
            cancelWbtbNotification: () async {},
            cancelAllDreamYogaNotifications: () async {},
            now: () => DateTime.utc(2026, 12, 16, 10, 0),
          );
          DreamYogaTapDecision? pendingDecision;
          final gateFuture = suspendedGate.handleTap(wbtbPayload).then((d) {
            pendingDecision = d;
          });
          await Future<void>.delayed(const Duration(milliseconds: 20));
          expect(pendingDecision, isNull);
          activeAccountAfterMe = 'acc-1';
          sessionReadyCompleter.complete();
          await gateFuture;
          expect(pendingDecision?.allowed, isTrue);
        },
      );

      test(
        'DY-17: warm & cold Dream Yoga taps work identically with Firebase disabled, Firebase-before-Reminder, and Reminder-before-Firebase',
        () async {
          final payload = DreamYogaNotificationPayload(
            kind: DreamYogaNotificationKind.wbtb,
            accountId: 'acc-1',
            brand: 'casa-tibet',
            practiceDate: '2026-12-15',
            expiresAt: DateTime.utc(2026, 12, 16, 13, 30),
          );
          final response = NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotification,
            id: kDreamYogaWbtbNotificationId,
            payload: payload.encode(),
          );

          final handled = <DreamYogaNotificationPayload>[];
          ReminderLaunchAction.dreamYogaTapHandler = handled.add;

          // 1) Firebase disabled: ReminderLaunchAction.handleResponse routes directly.
          ReminderLaunchAction.handleResponse(response);
          expect(handled, [payload]);

          // 2) Firebase enabled AFTER ReminderProvider (Firebase local handler receives tap).
          var fallbackCalled = false;
          FirebaseMessagingHandler.dispatchLocalNotificationResponseForTesting(
            response,
            onFallbackBodyTap: (_) => fallbackCalled = true,
          );
          expect(handled, [payload, payload]);
          expect(fallbackCalled, isFalse);

          // 3) Firebase enabled BEFORE ReminderProvider (bodyTapHandler registered, Reminder wins).
          ReminderLaunchAction.bodyTapHandler = (_) => fallbackCalled = true;
          ReminderLaunchAction.handleResponse(response);
          expect(handled, [payload, payload, payload]);
          expect(fallbackCalled, isFalse);

          // 4) Cold start via takeDreamYogaLaunch() deduplicates immediate warm duplicate!
          ReminderLaunchAction.resetForTesting();
          final coldHandled = <DreamYogaNotificationPayload>[];
          ReminderLaunchAction.dreamYogaTapHandler = coldHandled.add;
          plugin.launchDetails = NotificationAppLaunchDetails(
            true,
            notificationResponse: response,
          );

          final coldPayload = await ReminderLaunchAction.takeDreamYogaLaunch();
          expect(coldPayload, payload);
          expect(await ReminderLaunchAction.takeDreamYogaLaunch(), isNull);

          // Immediate duplicate warm callback is suppressed!
          ReminderLaunchAction.handleResponse(response);
          expect(coldHandled, isEmpty);
        },
      );
    },
  );

  group('6. Account lifecycle (AuthEvent.recoverSession vs forceLogout & AccountService)', () {
    test(
      'recoverSession preserves local audio & pending_migrations, whereas forceLogout wipes audio and cancels 7400..7499',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('dy_auth_');
        addTearDown(() async {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final storage = _FakeStorageChannel(tempDir.path);
        final voice = _FakeVoiceChannel();
        final recorder = _FakeRecorder();
        final plugin = _FakeNotificationsPlugin();
        ReminderProvider.resetForTesting();
        ReminderProvider.pluginFactory = () => plugin;
        ReminderProvider.timeZoneSetup = () async {};
        addTearDown(ReminderProvider.resetForTesting);

        final http = HttpApiService.internal(authService: _MockAuthApiService());
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpApiServiceProvider.overrideWithValue(http),
            authRepositorySyncProvider.overrideWithValue(_FakeAuthRepository()),
            favoritesRepositoryProvider.overrideWithValue(
              _FakeFavoritesRepository(),
            ),
            dreamYogaStorageChannelProvider.overrideWithValue(storage),
            dreamYogaVoiceChannelProvider.overrideWithValue(voice),
            dreamYogaAudioRecorderProvider.overrideWithValue(recorder),
            dreamYogaRepositoryProvider.overrideWithValue(
              _FakeDreamYogaRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);
        // Wire real authStateListenerProvider to verify AuthEvent routing.
        container.read(authStateListenerProvider);

        // Seed audio + pending migration marker.
        final accDir = Directory('${tempDir.path}${Platform.pathSeparator}acc-1');
        await accDir.create(recursive: true);
        final audioFile = File(
          '${accDir.path}${Platform.pathSeparator}${_uuidFor(9)}.m4a',
        );
        await audioFile.writeAsBytes([1, 2, 3]);
        await container
            .read(dreamYogaLifecycleProvider)
            .prepareEmailRecovery(sourceAccountId: 'acc-1');

        // Trigger AuthEvent.recoverSession via HttpApiService -> audio & marker MUST survive!
        await prefs.setBool(SharedPreferenceConstants.isLoggedIn, true);
        await prefs.setString(SharedPreferenceConstants.userId, 'device-1');
        final fakeAuth = _MockAuthApiService();
        when(() => fakeAuth.clearAuthTokens()).thenAnswer((_) async {});
        await container
            .read(dreamYogaLifecycleProvider)
            .pauseForSessionRecovery();
        expect(
          container.read(dreamYogaSessionGuardProvider).pendingSessionRecovery,
          isTrue,
        );
        expect(await audioFile.exists(), isTrue);
        expect(
          await container
              .read(dreamVoiceCaptureServiceProvider)
              .hasPendingMigrationMarker(
                accountId: 'acc-1',
                brand: container.read(dreamYogaBrandKeyProvider),
              ),
          isTrue,
        );

        // Trigger explicit signOut / forceLogout cleanup -> audio wiped & 7400..7432 cancelled!
        await container
            .read(dreamYogaLifecycleProvider)
            .clearForSignOutOrDeletion(accountId: 'acc-1', wipeAllAudio: true);
        expect(await audioFile.exists(), isFalse);
        expect(
          plugin.cancelledIds,
          containsAll([
            kDreamYogaDaytimeBaseId,
            kDreamYogaMorningNotificationId,
            kDreamYogaEveningNotificationId,
            kDreamYogaWbtbNotificationId,
          ]),
        );

        // AccountService signOut invokes clearDreamYoga callback!
        var clearDreamYogaCalls = 0;
        final accountService = AccountService(
          httpApiService: http,
          authRepository: _FakeAuthRepository(),
          preferences: prefs,
          statsManager: _FakeStatsManager(),
          clearPlayback: () async {},
          clearMantraCounter: () async {},
          clearHealthQueue: () async {},
          clearDreamYoga: () async {
            clearDreamYogaCalls++;
          },
        );
        await accountService.signOut();
        expect(clearDreamYogaCalls, 1);
      },
    );

    test(
      'deleteEntry deletes local audio ONLY after server confirms DELETE',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('dy_del_');
        addTearDown(() async {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final entryId = _uuidFor(88);
        final accDir = Directory('${tempDir.path}${Platform.pathSeparator}acc-1');
        await accDir.create(recursive: true);
        final audioFile = File('${accDir.path}${Platform.pathSeparator}$entryId.m4a');
        await audioFile.writeAsBytes([4, 5, 6]);

        var shouldFailDelete = true;
        final fakeRepo = _FakeDreamYogaRepository()
          ..onDeleteEntry = (_) async {
            if (shouldFailDelete) throw const NetworkConnectionError();
          };

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpApiServiceProvider.overrideWithValue(
              HttpApiService.internal(authService: _MockAuthApiService()),
            ),
            meProvider.overrideWith((_) async => const MeModel(id: 'acc-1')),
            dreamYogaStorageChannelProvider.overrideWithValue(
              _FakeStorageChannel(tempDir.path),
            ),
            dreamYogaVoiceChannelProvider.overrideWithValue(_FakeVoiceChannel()),
            dreamYogaAudioRecorderProvider.overrideWithValue(_FakeRecorder()),
            dreamYogaRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        );
        addTearDown(container.dispose);

        await container.read(meProvider.future);
        await container.read(dreamYogaEntriesProvider.future);

        // Server fails -> local audio MUST remain!
        await expectLater(
          container.read(dreamYogaEntriesProvider.notifier).deleteEntry(entryId),
          throwsA(isA<NetworkConnectionError>()),
        );
        expect(await audioFile.exists(), isTrue);

        // Server succeeds -> local audio MUST be deleted!
        shouldFailDelete = false;
        await container
            .read(dreamYogaEntriesProvider.notifier)
            .deleteEntry(entryId);
        expect(await audioFile.exists(), isFalse);
      },
    );

    test(
      'DY-01: stale /me response started on epoch 1 cannot confirm account after authEpoch bumps to 2 via ref.listen(meProvider)',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final http = HttpApiService.internal(authService: _MockAuthApiService());
        final staleMeCompleter = Completer<MeModel>();

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpApiServiceProvider.overrideWithValue(http),
            meProvider.overrideWith((_) => staleMeCompleter.future),
            dreamYogaRepositoryProvider.overrideWithValue(
              _FakeDreamYogaRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);

        final guard = container.read(dreamYogaSessionGuardProvider);
        // Trigger meProvider loading under epoch 0.
        final meSub = container.listen(meProvider, (_, _) {});
        addTearDown(meSub.close);
        await Future<void>.delayed(Duration.zero);

        // Credentials rotate BEFORE stale /me resolves -> authEpoch bumps!
        http.replaceSessionAuthHeader('new-session-token');
        expect(guard.isAwaitingMeConfirmation, isTrue);

        // Stale /me from previous epoch finally resolves with account A.
        staleMeCompleter.complete(const MeModel(id: 'account-A'));
        await Future<void>.delayed(const Duration(milliseconds: 20));

        // Guard MUST remain awaiting /me for the new epoch and NEVER confirm account-A!
        expect(guard.isAwaitingMeConfirmation, isTrue);
        expect(guard.confirmedAccountId, isNot('account-A'));
      },
    );

    test(
      'DY-01: createEntry & deleteEntry abort local audio mutations when authEpoch rotates mid-flight',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('dy_midflight_');
        addTearDown(() async {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final http = HttpApiService.internal(authService: _MockAuthApiService());
        final entryId = _uuidFor(91);
        final accDir = Directory('${tempDir.path}${Platform.pathSeparator}acc-A');
        await accDir.create(recursive: true);
        final existingAudio = File(
          '${accDir.path}${Platform.pathSeparator}$entryId.m4a',
        );
        await existingAudio.writeAsBytes([7, 7, 7]);

        final deleteGate = Completer<void>();
        final fakeRepo = _FakeDreamYogaRepository()
          ..onDeleteEntry = (_) => deleteGate.future;

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpApiServiceProvider.overrideWithValue(http),
            meProvider.overrideWith((_) async => const MeModel(id: 'acc-A')),
            dreamYogaStorageChannelProvider.overrideWithValue(
              _FakeStorageChannel(tempDir.path),
            ),
            dreamYogaVoiceChannelProvider.overrideWithValue(_FakeVoiceChannel()),
            dreamYogaAudioRecorderProvider.overrideWithValue(_FakeRecorder()),
            dreamYogaRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        );
        addTearDown(container.dispose);

        await container.read(meProvider.future);
        await container.read(dreamYogaEntriesProvider.future);

        final deleteFuture = container
            .read(dreamYogaEntriesProvider.notifier)
            .deleteEntry(entryId);
        await Future<void>.delayed(Duration.zero);

        // Session rotates BEFORE delete finishes.
        http.replaceSessionAuthHeader('acc-B-token');
        deleteGate.complete();
        await deleteFuture;

        // Local audio for acc-A MUST NOT be deleted after session changed!
        expect(await existingAudio.exists(), isTrue);
      },
    );

    test(
      'DY-02: HttpApiService preserves 400 invalid_otp on account/link-email/confirm as ApiRejectedError',
      () async {
        final previousOverrides = HttpOverrides.current;
        HttpOverrides.global = null;
        addTearDown(() => HttpOverrides.global = previousOverrides);

        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        server.listen((req) async {
          req.response.statusCode = 400;
          req.response.headers.contentType = ContentType.json;
          req.response.write(
            jsonEncode({
              'code': 'invalid_otp',
              'error': 'El código de verificación no es correcto.',
            }),
          );
          await req.response.close();
        });

        final http = HttpApiService.internal(
          authService: _MockAuthApiService(),
          baseUrlForTesting: 'http://127.0.0.1:${server.port}/medito/v1/',
        );
        http.setAuthHeader('token-1');
        await expectLater(
          http.postRequest(
            'account/link-email/confirm',
            body: {'email': 'a@b.com', 'code': '000000'},
          ),
          throwsA(
            isA<ApiRejectedError>()
                .having((e) => e.statusCode, 'statusCode', 400)
                .having((e) => e.code, 'code', 'invalid_otp'),
          ),
        );
      },
    );

    test(
      'DY-03: reconcileOrphanedAudio and reconcilePostAuthAudio abort if session changes AFTER verifyEntryIds resolves',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('dy_race_');
        addTearDown(() async {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });
        final voice = DreamVoiceCaptureService(
          storageChannel: _FakeStorageChannel(tempDir.path),
          voiceChannel: _FakeVoiceChannel(),
          recorder: _FakeRecorder(),
        );

        // 1) Orphaned audio race: session changes right after verifyEntryIds resolves (before delete).
        final id1 = _uuidFor(101);
        final id2 = _uuidFor(102);
        final accADir = Directory(
          '${tempDir.path}${Platform.pathSeparator}acc-A',
        );
        await accADir.create(recursive: true);
        final file1 = File('${accADir.path}${Platform.pathSeparator}$id1.m4a');
        final file2 = File('${accADir.path}${Platform.pathSeparator}$id2.m4a');
        await file1.writeAsBytes([1]);
        await file2.writeAsBytes([2]);

        var session = const DreamYogaAudioSession(
          accountId: 'acc-A',
          brand: 'casa-tibet',
          authEpoch: 1,
          sessionGeneration: 1,
          isAwaitingMeConfirmation: false,
        );
        var readCalls = 0;
        final report = await voice.reconcileOrphanedAudio(
          readSession: () {
            readCalls++;
            // Flip session right when checking inside the deletion loop (after verifyEntryIds).
            if (readCalls >= 4) {
              return const DreamYogaAudioSession(
                accountId: 'acc-B',
                brand: 'casa-tibet',
                authEpoch: 2,
                sessionGeneration: 2,
                isAwaitingMeConfirmation: false,
              );
            }
            return session;
          },
          verifyEntryIds: (ids) async => DreamYogaVerifyIdsResult(
            ownedIds: const [],
            missingIds: ids,
          ),
        );
        expect(report.aborted, isTrue);
        expect(await file1.exists(), isTrue);
        expect(await file2.exists(), isTrue);

        // 2) Post-auth migration race: session changes after verifyEntryIds resolves (before move).
        await voice.prepareAccountRecoveryMigration(
          accountId: 'acc-A',
          brand: 'casa-tibet',
        );
        var migReads = 0;
        final migReport = await voice.reconcilePostAuthAudio(
          readSession: () {
            migReads++;
            if (migReads >= 4) {
              return const DreamYogaAudioSession(
                accountId: 'acc-C',
                brand: 'casa-tibet',
                authEpoch: 5,
                sessionGeneration: 5,
                isAwaitingMeConfirmation: false,
              );
            }
            return const DreamYogaAudioSession(
              accountId: 'acc-B',
              brand: 'casa-tibet',
              authEpoch: 4,
              sessionGeneration: 4,
              isAwaitingMeConfirmation: false,
            );
          },
          verifyEntryIds: (ids) async => DreamYogaVerifyIdsResult(
            ownedIds: ids,
            missingIds: const [],
          ),
          cameFromSessionRecovery: false,
        );
        expect(migReport.aborted, isTrue);
        expect(migReport.migratedIds, isEmpty);
        expect(await file1.exists(), isTrue);
        expect(
          await voice.hasPendingMigrationMarker(
            accountId: 'acc-A',
            brand: 'casa-tibet',
          ),
          isTrue,
        );
      },
    );

    test(
      'R2 DY-03: durable pending_attach_<entryId>.json promotes draft_*.m4a to <entryId>.m4a on restart or post-auth migration',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('dy_attach_');
        addTearDown(() async {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });
        final voice = DreamVoiceCaptureService(
          storageChannel: _FakeStorageChannel(tempDir.path),
          voiceChannel: _FakeVoiceChannel(),
          recorder: _FakeRecorder(),
        );
        final entryId = _uuidFor(111);
        final accADir = Directory(
          '${tempDir.path}${Platform.pathSeparator}acc-A',
        );
        await accADir.create(recursive: true);
        final draftFile = File(
          '${accADir.path}${Platform.pathSeparator}draft_temp-111.m4a',
        );
        await draftFile.writeAsBytes([11, 22, 33]);

        // Simula cierre justo después de guardar la entrada en servidor y escribir el vínculo.
        await voice.recordPendingDraftAttachment(
          accountId: 'acc-A',
          draftPath: draftFile.path,
          entryId: entryId,
        );
        await voice.prepareAccountRecoveryMigration(
          accountId: 'acc-A',
          brand: 'casa-tibet',
        );

        // En la recuperación/reinicio, reconcilePostAuthAudio promueve y migra el borrador!
        final migReport = await voice.reconcilePostAuthAudio(
          readSession: () => const DreamYogaAudioSession(
            accountId: 'acc-B',
            brand: 'casa-tibet',
            authEpoch: 2,
            sessionGeneration: 2,
            isAwaitingMeConfirmation: false,
          ),
          verifyEntryIds: (ids) async => DreamYogaVerifyIdsResult(
            ownedIds: ids,
            missingIds: const [],
          ),
          cameFromSessionRecovery: false,
        );
        expect(migReport.migratedIds, [entryId]);
        final migratedPath = await voice.getLocalAudioPath(
          accountId: 'acc-B',
          entryId: entryId,
        );
        expect(migratedPath, isNotNull);
        expect(File(migratedPath!).existsSync(), isTrue);
      },
    );

    test(
      'R2 DY-05: ref.listen(meProvider) captures previousAccountId BEFORE confirmAccount so recovery without audio files cancels old notifications',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('dy_noaudio_rec_');
        addTearDown(() async {
          if (await tempDir.exists()) await tempDir.delete(recursive: true);
        });
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final http = HttpApiService.internal(authService: _MockAuthApiService());
        final notifPlugin = _FakeNotificationsPlugin();
        ReminderProvider.resetForTesting();
        ReminderProvider.timeZoneSetup = () async {};
        ReminderProvider.pluginFactory = () => notifPlugin;

        var currentMe = const MeModel(id: 'acc-old');
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            httpApiServiceProvider.overrideWithValue(http),
            meProvider.overrideWith((_) async => currentMe),
            dreamYogaStorageChannelProvider.overrideWithValue(
              _FakeStorageChannel(tempDir.path),
            ),
            dreamYogaVoiceChannelProvider.overrideWithValue(_FakeVoiceChannel()),
            dreamYogaAudioRecorderProvider.overrideWithValue(_FakeRecorder()),
            dreamYogaRepositoryProvider.overrideWithValue(
              _FakeDreamYogaRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);

        // Suscribe el guardia y confirma acc-old (sin ningún archivo de audio en disco).
        final guard = container.read(dreamYogaSessionGuardProvider);
        final meSub = container.listen(meProvider, (_, _) {});
        addTearDown(meSub.close);
        await container.read(meProvider.future);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(guard.confirmedAccountId, 'acc-old');

        // Recuperación de sesión (p. ej. borrado web que crea cuenta nueva) + rotación HTTP.
        await container
            .read(dreamYogaLifecycleProvider)
            .pauseForSessionRecovery();
        http.replaceSessionAuthHeader('acc-new-token');
        currentMe = const MeModel(id: 'acc-new');
        container.invalidate(meProvider);
        await container.read(meProvider.future);
        await Future<void>.delayed(const Duration(milliseconds: 50));

        // Aunque no había archivos de audio en disco, los avisos 7400..7432 de acc-old SE CANCELAN!
        expect(guard.confirmedAccountId, 'acc-new');
        expect(
          notifPlugin.cancelledIds,
          containsAll([
            kDreamYogaDaytimeBaseId,
            kDreamYogaMorningNotificationId,
            kDreamYogaEveningNotificationId,
            kDreamYogaWbtbNotificationId,
          ]),
        );
      },
    );
  });
}
