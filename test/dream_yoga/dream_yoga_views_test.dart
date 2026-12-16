import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/network/http_api_service_provider.dart';
import 'package:medito/providers/notification/reminder_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/repositories/dream_yoga/dream_yoga_repository.dart';
import 'package:medito/services/dream_yoga/dream_yoga_native_channels.dart';
import 'package:medito/services/dream_yoga/dream_yoga_notifications_service.dart';
import 'package:medito/services/network/auth_api_service.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:medito/services/reminders/reminder_launch_action.dart';
import 'package:medito/views/account/email_link_sheet.dart';
import 'package:medito/views/dream_yoga/dream_capture_sheet.dart';
import 'package:medito/views/dream_yoga/dream_daytime_practice_view.dart';
import 'package:medito/views/dream_yoga/dream_night_ritual_screen.dart';
import 'package:medito/views/dream_yoga/dream_patterns_view.dart';
import 'package:medito/views/dream_yoga/dream_yoga_hub_screen.dart';
import 'package:medito/views/dream_yoga/dream_yoga_theme.dart';
import 'package:medito/views/root/root_page_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class _StaticFeaturesNotifier extends FeaturesNotifier {
  _StaticFeaturesNotifier(this._features);
  final CommunityFeatures _features;

  @override
  CommunityFeatures build() => _features;
}

class _FakeStorageChannel implements DreamYogaStorageChannel {
  _FakeStorageChannel(this.rootPath);
  final String rootPath;
  bool throwOnGetDir = false;

  @override
  Future<String> getNoBackupAudioDir() async {
    if (throwOnGetDir) {
      throw const FileSystemException('disk full');
    }
    return rootPath;
  }

  @override
  Future<bool> excludePathFromBackup(String path) async => true;
}

class _FakeVoiceChannel implements DreamYogaVoiceChannel {
  bool available = false;
  Completer<void>? startGate;
  int startCalls = 0;
  int stopCalls = 0;
  final _controller = StreamController<DreamDictationEvent>.broadcast();

  @override
  Stream<DreamDictationEvent> get events => _controller.stream;

  @override
  Future<bool> isOnDeviceSttAvailable({String? locale}) async => available;

  @override
  Future<void> startOnDeviceDictation({String? locale}) async {
    startCalls++;
    if (startGate != null) {
      await startGate!.future;
    }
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

class _FakeEmailLinkClient implements EmailLinkClient {
  int confirmCalls = 0;
  Object? confirmError;

  @override
  Future<void> requestCode(String email) async {}

  @override
  Future<EmailLinkConfirmResult> confirmCode({
    required String email,
    required String code,
  }) async {
    confirmCalls++;
    if (confirmError != null) throw confirmError!;
    return EmailLinkConfirmResult(reloadState: false, email: email);
  }
}

class _StubAuthApiService implements AuthApiService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeRecorder implements DreamAudioRecorder {
  Completer<bool>? permissionGate;
  int startCalls = 0;
  int stopCalls = 0;
  bool _recording = false;

  @override
  Future<bool> hasPermission() async {
    if (permissionGate != null) {
      return permissionGate!.future;
    }
    return true;
  }

  @override
  Future<void> startRecording({required String outputPath}) async {
    startCalls++;
    _recording = true;
    File(outputPath).writeAsBytesSync([1, 2, 3]);
  }

  @override
  Future<String?> stopRecording() async {
    stopCalls++;
    _recording = false;
    return null;
  }

  @override
  Future<void> cancelRecording() async {
    _recording = false;
  }

  @override
  Future<bool> isRecording() async => _recording;

  @override
  Future<void> dispose() async {}
}

class _FakeNotificationsAdapter implements DreamYogaNotificationsAdapter {
  final List<int> scheduledIds = [];
  final List<int> cancelledIds = [];

  @override
  Future<void> ensureInitialized() async {}

  @override
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    required String payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    scheduledIds.add(id);
  }

  @override
  Future<void> cancel({required int id}) async {
    cancelledIds.add(id);
  }
}

class _FakeNotificationsPlugin extends Fake
    implements FlutterLocalNotificationsPlugin {
  NotificationAppLaunchDetails? launchDetails;

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async => true;

  @override
  Future<NotificationAppLaunchDetails?>
  getNotificationAppLaunchDetails() async => launchDetails;

  @override
  Future<void> cancel({required int id, String? tag}) async {}
}

class _FakeCommunityRepo extends Fake implements CommunityRepository {
  CommunityFeatures liveFeatures = const CommunityFeatures(dreamYoga: true);

  @override
  Future<CommunityFeatures> fetchFeatures() async => liveFeatures;
}

class _FakeDreamYogaRepo extends Fake implements DreamYogaRepository {
  DreamYogaConfig config = _buildConfig();
  DreamYogaUserSettings settings = _buildSettings();
  List<DreamYogaEntry> entries = [];
  DreamYogaProspectiveDay? prospectiveDay;
  DreamYogaNightSession? nightSession;
  DreamYogaPatternsSummary patterns = _buildPatterns();

  final List<CreateDreamYogaEntryInput> createdInputs = [];
  final List<(String, UpdateDreamYogaEntryInput)> updatedInputs = [];
  final List<String> deletedIds = [];
  final List<(String, DreamProspectiveTargetStatus)> updatedTargets = [];
  final List<UpdateDreamYogaUserSettingsInput> settingsUpdates = [];
  Completer<DreamYogaNightSession>? upsertNightGate;
  int incrementCalls = 0;
  int ensureCalls = 0;

  @override
  Future<DreamYogaConfig> fetchConfig() async => config;

  @override
  Future<DreamYogaUserSettings> fetchSettings() async => settings;

  @override
  Future<DreamYogaUserSettings> updateSettings(
    UpdateDreamYogaUserSettingsInput input,
  ) async {
    settingsUpdates.add(input);
    settings = DreamYogaUserSettings(
      daytimeCuesEnabled: input.daytimeCuesEnabled ?? settings.daytimeCuesEnabled,
      daytimeCuesPerDay: input.daytimeCuesPerDay ?? settings.daytimeCuesPerDay,
      daytimeWindowStartHour:
          input.daytimeWindowStartHour ?? settings.daytimeWindowStartHour,
      daytimeWindowEndHour:
          input.daytimeWindowEndHour ?? settings.daytimeWindowEndHour,
      morningReminderTime: input.clearMorningReminderTime
          ? null
          : (input.morningReminderTime ?? settings.morningReminderTime),
      nightReminderTime: input.clearNightReminderTime
          ? null
          : (input.nightReminderTime ?? settings.nightReminderTime),
      wbtbOptIn: input.wbtbOptIn ?? settings.wbtbOptIn,
      wbtbDelayMinutes: input.wbtbDelayMinutes ?? settings.wbtbDelayMinutes,
      wbtbSafetyAcknowledgedAt: input.clearWbtbSafetyAcknowledgedAt
          ? null
          : (input.wbtbSafetyAcknowledgedAt ??
                settings.wbtbSafetyAcknowledgedAt),
      ultraDarkAmberMode: input.ultraDarkAmberMode ?? settings.ultraDarkAmberMode,
      preferredCaptureMode:
          input.preferredCaptureMode ?? settings.preferredCaptureMode,
      timezone: input.timezone ?? settings.timezone,
    );
    return settings;
  }

  @override
  Future<DreamYogaEntriesPage> fetchEntries({
    String? cursor,
    int limit = 30,
    String? q,
    DreamLucidityLevel? lucidityLevel,
    DreamSignCategory? signCategory,
    String? from,
    String? to,
  }) async {
    return DreamYogaEntriesPage(items: List.of(entries));
  }

  @override
  Future<DreamYogaEntry> createEntry(CreateDreamYogaEntryInput input) async {
    createdInputs.add(input);
    final now = DateTime.utc(2026, 12, 15, 7, 30);
    final entry = DreamYogaEntry(
      id: '11111111-1111-1111-1111-111111111111',
      dreamDate: input.dreamDate,
      recallLevel: input.recallLevel,
      lucidityLevel: input.lucidityLevel,
      practiceStage: input.practiceStage,
      dreamSigns: input.dreamSigns,
      title: input.title,
      narrative: input.narrative,
      captureMode: input.captureMode,
      hasLocalAudio: input.hasLocalAudio,
      wbtbUsed: input.wbtbUsed,
      nightRitualCompleted: input.nightRitualCompleted,
      mildIntentionUsed: input.mildIntentionUsed,
      createdAt: now,
      updatedAt: now,
    );
    entries = [entry, ...entries];
    return entry;
  }

  @override
  Future<DreamYogaEntry> updateEntry(
    String id,
    UpdateDreamYogaEntryInput input,
  ) async {
    updatedInputs.add((id, input));
    final now = DateTime.utc(2026, 12, 15, 7, 45);
    final idx = entries.indexWhere((e) => e.id == id);
    final existing = idx >= 0 ? entries[idx] : null;
    final updated = DreamYogaEntry(
      id: id,
      dreamDate: existing?.dreamDate ?? '2026-12-15',
      recallLevel: input.recallLevel ?? existing?.recallLevel ?? DreamRecallLevel.partial,
      lucidityLevel: input.lucidityLevel ?? existing?.lucidityLevel ?? DreamLucidityLevel.nonLucid,
      practiceStage: input.practiceStage ?? existing?.practiceStage ?? DreamPracticeStage.recall,
      dreamSigns: input.dreamSigns ?? existing?.dreamSigns ?? const [],
      title: input.clearTitle ? null : (input.title ?? existing?.title),
      narrative: input.clearNarrative ? null : (input.narrative ?? existing?.narrative),
      captureMode: input.captureMode ?? existing?.captureMode ?? DreamCaptureMode.text,
      hasLocalAudio: input.hasLocalAudio ?? existing?.hasLocalAudio ?? false,
      wbtbUsed: input.wbtbUsed ?? existing?.wbtbUsed ?? false,
      nightRitualCompleted: input.nightRitualCompleted ?? existing?.nightRitualCompleted ?? false,
      mildIntentionUsed: input.mildIntentionUsed ?? existing?.mildIntentionUsed ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    if (idx >= 0) entries[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteEntry(String id) async {
    deletedIds.add(id);
    entries = entries.where((e) => e.id != id).toList();
  }

  @override
  Future<DreamYogaProspectiveDay?> fetchProspectiveDay(
    String practiceDate,
  ) async => prospectiveDay;

  @override
  Future<DreamYogaProspectiveDay> ensureProspectiveDay(
    String practiceDate,
  ) async {
    ensureCalls++;
    prospectiveDay ??= _buildProspectiveDay(practiceDate);
    return prospectiveDay!;
  }

  @override
  Future<DreamYogaProspectiveDay> updateProspectiveTarget(
    String practiceDate,
    String targetId,
    DreamProspectiveTargetStatus status,
  ) async {
    updatedTargets.add((targetId, status));
    final current = prospectiveDay ?? _buildProspectiveDay(practiceDate);
    final updatedList = current.targets
        .map(
          (t) => t.id == targetId
              ? t.copyWith(
                  status: status,
                  hitAt: status == DreamProspectiveTargetStatus.hit
                      ? DateTime.utc(2026, 12, 15, 13, 0)
                      : null,
                  clearHitAt: status != DreamProspectiveTargetStatus.hit,
                )
              : t,
        )
        .toList();
    prospectiveDay = DreamYogaProspectiveDay(
      id: current.id,
      practiceDate: current.practiceDate,
      poolVersion: current.poolVersion,
      revision: current.revision + 1,
      targets: updatedList,
      mergedHistory: current.mergedHistory,
      daytimeChecksCount: current.daytimeChecksCount,
      createdAt: current.createdAt,
      updatedAt: DateTime.utc(2026, 12, 15, 13, 0),
    );
    return prospectiveDay!;
  }

  @override
  Future<DreamYogaProspectiveDay> incrementDaytimeCheck(
    String practiceDate,
  ) async {
    incrementCalls++;
    final current = prospectiveDay ?? _buildProspectiveDay(practiceDate);
    prospectiveDay = DreamYogaProspectiveDay(
      id: current.id,
      practiceDate: current.practiceDate,
      poolVersion: current.poolVersion,
      revision: current.revision + 1,
      targets: current.targets,
      mergedHistory: current.mergedHistory,
      daytimeChecksCount: current.daytimeChecksCount + 1,
      createdAt: current.createdAt,
      updatedAt: DateTime.utc(2026, 12, 15, 13, 5),
    );
    return prospectiveDay!;
  }

  @override
  Future<DreamYogaNightSession?> fetchNightSession(String practiceDate) async =>
      nightSession;

  @override
  Future<DreamYogaNightSession> upsertNightSession(
    String practiceDate,
    UpsertDreamYogaNightSessionInput input,
  ) async {
    if (upsertNightGate != null) {
      final result = await upsertNightGate!.future;
      nightSession = result;
      return result;
    }
    final now = DateTime.utc(2026, 12, 15, 22, 0);
    nightSession = DreamYogaNightSession(
      id: 'ns-1',
      practiceDate: practiceDate,
      stepsCompleted: input.stepsCompleted ?? const [],
      focusDreamSignLabel: input.focusDreamSignLabel,
      mildAffirmationSet: input.mildAffirmationSet ?? false,
      dedicationCompleted: input.dedicationCompleted ?? false,
      wbtbPlanned: input.wbtbPlanned ?? false,
      completedAt: input.completedAt,
      createdAt: now,
      updatedAt: now,
    );
    return nightSession!;
  }

  @override
  Future<DreamYogaPatternsSummary> fetchPatterns({
    int days = 30,
    String? today,
  }) async => patterns;

  @override
  DreamYogaConfig? readCachedConfig({
    required String accountId,
    String? brandKey,
  }) => null;

  @override
  Future<void> writeCachedConfig(
    DreamYogaConfig config, {
    required String accountId,
    String? brandKey,
  }) async {}

  @override
  DreamYogaUserSettings? readCachedSettings({
    required String accountId,
    String? brandKey,
  }) => null;

  @override
  Future<void> writeCachedSettings(
    DreamYogaUserSettings settings, {
    required String accountId,
    String? brandKey,
  }) async {}

  @override
  Future<void> clearCache() async {}
}

DreamYogaConfig _buildConfig({bool wbtbEnabled = true}) {
  return DreamYogaConfig(
    daytimePrompts: const [
      DreamDaytimePrompt(
        id: 'p-1',
        category: DreamDaytimePromptCategory.illusoryNature,
        text: 'Observa este instante como si fuera un sueño.',
      ),
    ],
    prospectiveMemoryPool: const [
      DreamProspectivePoolItem(id: 't1', text: 'La próxima vez que abras una puerta'),
      DreamProspectivePoolItem(id: 't2', text: 'La próxima vez que bebas agua'),
      DreamProspectivePoolItem(id: 't3', text: 'La próxima vez que escuches una campana'),
      DreamProspectivePoolItem(id: 't4', text: 'La próxima vez que mires tus manos'),
    ],
    poolVersion: 1,
    nightRitualSteps: const [
      DreamNightRitualStep(
        id: 'step-posture',
        order: 1,
        kind: DreamNightRitualStepKind.posture,
        title: 'Postura del león durmiente',
        body: 'Recuéstate sobre tu costado derecho con calma.',
        optionalDurationSeconds: 60,
      ),
      DreamNightRitualStep(
        id: 'step-throat',
        order: 2,
        kind: DreamNightRitualStepKind.visualization,
        title: 'Visualización A roja en la garganta',
        body: 'Imagina una luz suave y clara en tu garganta.',
      ),
      DreamNightRitualStep(
        id: 'step-mild',
        order: 3,
        kind: DreamNightRitualStepKind.mildIntention,
        title: 'Intención MILD',
        body: 'Recuerda tu signo onírico principal al quedarte dormido.',
      ),
      DreamNightRitualStep(
        id: 'step-dedication',
        order: 4,
        kind: DreamNightRitualStepKind.dedication,
        title: 'Dedicación de mérito',
        body: 'Dedica tu descanso lúcido al beneficio de todos los seres.',
      ),
    ],
    wbtbEnabled: wbtbEnabled,
    wbtbSafetyNotice:
        'Cuida tu descanso: evita WBTB si tienes insomnio o cansancio extremo.',
    linkedContent: const DreamYogaLinkedContent(
      audios: [
        DreamYogaLinkedItem(
          id: 'audio-1',
          title: 'Meditación nocturna de claridad',
          subtitle: '12 min',
        ),
      ],
      texts: [
        DreamYogaLinkedItem(
          id: 'text-1',
          title: 'Sadhana del Yoga de los Sueños',
        ),
      ],
      journeys: [
        DreamYogaLinkedItem(
          id: 'journey-1',
          title: 'Introducción al Milam',
        ),
      ],
    ),
  );
}

DreamYogaUserSettings _buildSettings({
  bool ultraDark = true,
  bool wbtbOptIn = false,
  DateTime? wbtbAckAt,
}) {
  return DreamYogaUserSettings(
    daytimeCuesEnabled: true,
    daytimeCuesPerDay: 4,
    daytimeWindowStartHour: 9,
    daytimeWindowEndHour: 21,
    morningReminderTime: '07:30',
    nightReminderTime: '22:00',
    wbtbOptIn: wbtbOptIn,
    wbtbDelayMinutes: 300,
    wbtbSafetyAcknowledgedAt: wbtbAckAt,
    ultraDarkAmberMode: ultraDark,
    preferredCaptureMode: DreamCaptureMode.text,
    timezone: 'America/Mexico_City',
  );
}

DreamYogaProspectiveDay _buildProspectiveDay(String date) {
  final now = DateTime.utc(2026, 12, 15, 9, 0);
  return DreamYogaProspectiveDay(
    id: 'day-1',
    practiceDate: date,
    poolVersion: 1,
    revision: 1,
    targets: const [
      DreamProspectiveTarget(
        id: 't1',
        text: 'La próxima vez que abras una puerta',
        status: DreamProspectiveTargetStatus.pending,
      ),
      DreamProspectiveTarget(
        id: 't2',
        text: 'La próxima vez que bebas agua',
        status: DreamProspectiveTargetStatus.pending,
      ),
      DreamProspectiveTarget(
        id: 't3',
        text: 'La próxima vez que escuches una campana',
        status: DreamProspectiveTargetStatus.pending,
      ),
      DreamProspectiveTarget(
        id: 't4',
        text: 'La próxima vez que mires tus manos',
        status: DreamProspectiveTargetStatus.pending,
      ),
    ],
    mergedHistory: const [],
    daytimeChecksCount: 2,
    createdAt: now,
    updatedAt: now,
  );
}

DreamYogaPatternsSummary _buildPatterns() {
  return const DreamYogaPatternsSummary(
    windowDays: 30,
    totalEntries: 10,
    recalledEntries: 8,
    recallRatePct: 80.0,
    lucidCount: 2,
    preLucidCount: 1,
    clearLightCount: 3,
    currentRecallStreakDays: 5,
    totalDaytimeChecks: 17,
    categoryCounts: {
      DreamSignCategory.innerAwareness: 4,
      DreamSignCategory.action: 3,
      DreamSignCategory.form: 2,
      DreamSignCategory.context: 1,
    },
    topDreamSigns: [
      DreamTopSign(
        category: DreamSignCategory.action,
        label: 'Volar sobre montañas',
        slug: 'volar-sobre-montanas',
        count: 4,
      ),
      DreamTopSign(
        category: DreamSignCategory.context,
        label: 'Templo antiguo',
        slug: 'templo-antiguo',
        count: 2,
      ),
    ],
    suggestedMildSign: DreamTopSign(
      category: DreamSignCategory.action,
      label: 'Volar sobre montañas',
      slug: 'volar-sobre-montanas',
      count: 4,
    ),
    prospectiveTotalTargets: 12,
    prospectiveHitTargets: 9,
    prospectiveHitRatePct: 75.0,
    stageDistribution: {
      DreamPracticeStage.recall: 5,
      DreamPracticeStage.recognition: 3,
      DreamPracticeStage.stabilization: 1,
      DreamPracticeStage.transformation: 0,
      DreamPracticeStage.illusoryEmptiness: 1,
      DreamPracticeStage.clearLightSleep: 0,
    },
  );
}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Mexico_City'));
  });

  setUp(() {
    ReminderLaunchAction.resetForTesting();
    resetDreamYogaLifecycleDebounceForTesting();
  });

  tearDown(() {
    ReminderLaunchAction.resetForTesting();
    ReminderProvider.resetForTesting();
  });

  Future<SharedPreferences> createPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  List<dynamic> buildOverrides({
    required SharedPreferences prefs,
    required _FakeDreamYogaRepo repo,
    required _FakeStorageChannel storage,
    required _FakeVoiceChannel voice,
    required _FakeNotificationsAdapter notifAdapter,
    _FakeRecorder? recorder,
    _FakeCommunityRepo? communityRepo,
    CommunityFeatures features = const CommunityFeatures(dreamYoga: true),
    DateTime? clockNow,
    DateTime Function()? clock,
    String accountId = 'user-1',
    String brand = 'casa_tibet',
  }) {
    DateTime nowFn() =>
        clock != null ? clock() : (clockNow ?? DateTime(2026, 12, 15, 7, 30));
    final guard = DreamYogaSessionGuard(
      readAuthEpoch: () => 1,
      prefs: prefs,
      initialAccountId: accountId,
    );
    return [
      sharedPreferencesProvider.overrideWithValue(prefs),
      featuresProvider.overrideWith(() => _StaticFeaturesNotifier(features)),
      meProvider.overrideWith((ref) async => MeModel(id: accountId)),
      communityRepositoryProvider.overrideWithValue(
        communityRepo ?? (_FakeCommunityRepo()..liveFeatures = features),
      ),
      dreamYogaBrandKeyProvider.overrideWithValue(brand),
      dreamYogaClockProvider.overrideWithValue(nowFn),
      dreamYogaStorageChannelProvider.overrideWithValue(storage),
      dreamYogaVoiceChannelProvider.overrideWithValue(voice),
      dreamYogaAudioRecorderProvider.overrideWithValue(
        recorder ?? _FakeRecorder(),
      ),
      dreamYogaNotificationsAdapterProvider.overrideWithValue(notifAdapter),
      dreamYogaRepositoryProvider.overrideWithValue(repo),
      dreamYogaSessionGuardProvider.overrideWithValue(guard),
    ];
  }

  testWidgets(
    'DreamCaptureSheet usa fondo ultra-oscuro #080606, muestra 4 categorías LaBerge, etapa Wallace, aviso honesto sin STT y guarda con relato vacío',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_capture_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo();
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel()..available = false;
      final notifAdapter = _FakeNotificationsAdapter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
          ).cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DreamCaptureSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Fondo literal ultra-oscuro sin luz azul (#080606).
      final material = tester.widget<Material>(
        find.byKey(const ValueKey('dream_capture_surface')),
      );
      expect(material.color, const Color(0xFF080606));
      expect(DreamYogaColors.background, const Color(0xFF080606));

      // Aviso honesto y botón deshabilitado cuando STT local no está disponible.
      final dictateButton = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey('dream_capture_dictate_button')),
      );
      expect(dictateButton.onPressed, isNull);
      expect(
        find.byKey(const ValueKey('dream_capture_stt_unavailable_notice')),
        findsOneWidget,
      );

      // 4 categorías de signos oníricos de LaBerge.
      expect(find.text('Conciencia interna'), findsOneWidget);
      expect(find.text('Acción'), findsOneWidget);
      expect(find.text('Forma'), findsOneWidget);
      expect(find.text('Contexto'), findsOneWidget);

      // Seleccionar recuerdo "Vívido" y etapa Wallace "Reconocimiento".
      await tester.tap(find.byKey(const ValueKey('dream_recall_vivid')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('dream_stage_recognition')),
      );
      await tester.tap(find.byKey(const ValueKey('dream_stage_recognition')));
      await tester.pumpAndSettle();

      // Guardar con relato vacío funciona para cualquier nivel de recuerdo.
      await tester.ensureVisible(
        find.byKey(const ValueKey('dream_capture_save_button')),
      );
      await tester.tap(find.byKey(const ValueKey('dream_capture_save_button')));
      await tester.pumpAndSettle();

      expect(repo.createdInputs.length, 1);
      expect(repo.createdInputs.first.recallLevel, DreamRecallLevel.vivid);
      expect(
        repo.createdInputs.first.practiceStage,
        DreamPracticeStage.recognition,
      );
      expect(repo.createdInputs.first.narrative, isNull);
    },
  );

  testWidgets(
    'Confirmar borrado en DreamYogaHubScreen borra audio local solo tras confirmar en servidor',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_delete_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      const entryId = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
      final accountDir = Directory('${tmpDir.path}/user-1');
      accountDir.createSync(recursive: true);
      final localAudio = File('${accountDir.path}/$entryId.m4a');
      localAudio.writeAsBytesSync([9, 8, 7]);

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo()
        ..entries = [
          DreamYogaEntry(
            id: entryId,
            dreamDate: '2026-12-15',
            recallLevel: DreamRecallLevel.partial,
            lucidityLevel: DreamLucidityLevel.lucid,
            practiceStage: DreamPracticeStage.recognition,
            dreamSigns: const [],
            title: 'Sueño con nota local',
            captureMode: DreamCaptureMode.audioLocal,
            hasLocalAudio: true,
            wbtbUsed: false,
            nightRitualCompleted: true,
            mildIntentionUsed: true,
            createdAt: DateTime.utc(2026, 12, 15, 7, 0),
            updatedAt: DateTime.utc(2026, 12, 15, 7, 0),
          ),
        ];
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final notifAdapter = _FakeNotificationsAdapter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
          ).cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DreamYogaHubScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(localAudio.existsSync(), isTrue);
      await tester.tap(find.byKey(const ValueKey('dream_entry_delete_$entryId')));
      await tester.pumpAndSettle();

      // Antes de confirmar, el audio local sigue intacto.
      expect(localAudio.existsSync(), isTrue);

      await tester.tap(find.byKey(const ValueKey('dream_entry_delete_confirm')));
      for (var i = 0; i < 10 && localAudio.existsSync(); i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      await tester.pumpAndSettle();

      expect(repo.deletedIds, [entryId]);
      expect(localAudio.existsSync(), isFalse);
    },
  );

  testWidgets(
    'DreamDaytimePracticeView muestra 4 objetivos congelados, actualiza objetivo atómico y persiste contador de naturaleza ilusoria al reconstruir',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_daytime_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo();
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final notifAdapter = _FakeNotificationsAdapter();

      final overrides = buildOverrides(
        prefs: prefs,
        repo: repo,
        storage: storage,
        voice: voice,
        notifAdapter: notifAdapter,
        clockNow: DateTime(2026, 12, 15, 14, 0),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides.cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DreamDaytimePracticeView()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.ensureCalls, 1);
      expect(find.textContaining('abras una puerta'), findsOneWidget);
      expect(find.textContaining('bebas agua'), findsOneWidget);
      expect(find.textContaining('escuches una campana'), findsOneWidget);
      expect(find.textContaining('mires tus manos'), findsOneWidget);
      expect(find.text('Pausas de naturaleza ilusoria hoy: 2'), findsOneWidget);

      // Tocar «¿Es esto un sueño? (+1)» incrementa el contador persistente.
      await tester.tap(find.byKey(const ValueKey('dream_daytime_check_button')));
      await tester.pumpAndSettle();
      expect(repo.incrementCalls, 1);
      expect(find.text('Pausas de naturaleza ilusoria hoy: 3'), findsOneWidget);

      // Tocar «¡Lo noté!» actualiza el objetivo atómicamente.
      await tester.ensureVisible(
        find.byKey(const ValueKey('dream_target_hit_t1')),
      );
      await tester.tap(find.byKey(const ValueKey('dream_target_hit_t1')));
      await tester.pumpAndSettle();
      expect(repo.updatedTargets, [('t1', DreamProspectiveTargetStatus.hit)]);

      // Reconstruir el árbol completo (nuevo ProviderScope usando el mismo repo persistido).
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides.cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DreamDaytimePracticeView()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pausas de naturaleza ilusoria hoy: 3'), findsOneWidget);
    },
  );

  testWidgets(
    'DreamNightRitualScreen muestra pasos del admin, autocompleta signo MILD principal y exige consentimiento WBTB antes de activar',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_night_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo();
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final notifAdapter = _FakeNotificationsAdapter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
            clockNow: DateTime(2026, 12, 15, 22, 0),
          ).cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DreamNightRitualScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pasos configurados por el admin.
      expect(find.textContaining('Postura del león durmiente'), findsOneWidget);
      expect(
        find.textContaining('Visualización A roja en la garganta'),
        findsOneWidget,
      );
      expect(find.text('3. Intención MILD'), findsOneWidget);
      expect(find.text('4. Dedicación de mérito'), findsOneWidget);

      // Signo onírico #1 autocompletado en el campo MILD.
      final mildField = tester.widget<TextField>(
        find.byKey(const ValueKey('dream_night_mild_sign_field')),
      );
      expect(mildField.controller?.text, 'Volar sobre montañas');

      // Intentar activar WBTB abre el diálogo obligatorio de consentimiento.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('dream_night_wbtb_switch')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dream_night_wbtb_switch')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('dream_wbtb_consent_dialog')),
        findsOneWidget,
      );
      expect(find.textContaining('insomnio'), findsOneWidget);

      // Cancelar mantiene WBTB apagado.
      await tester.tap(find.byKey(const ValueKey('dream_wbtb_consent_cancel')));
      await tester.pumpAndSettle();
      var wbtbSwitch = tester.widget<SwitchListTile>(
        find.byKey(const ValueKey('dream_night_wbtb_switch')),
      );
      expect(wbtbSwitch.value, isFalse);

      // Aceptar registra consentimiento y activa WBTB.
      await tester.tap(find.byKey(const ValueKey('dream_night_wbtb_switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dream_wbtb_consent_accept')));
      await tester.pumpAndSettle();

      wbtbSwitch = tester.widget<SwitchListTile>(
        find.byKey(const ValueKey('dream_night_wbtb_switch')),
      );
      expect(wbtbSwitch.value, isTrue);
      expect(repo.settings.wbtbOptIn, isTrue);
      expect(repo.settings.wbtbSafetyAcknowledgedAt, isNotNull);
    },
  );

  testWidgets(
    'DreamPatternsView muestra barras de 4 categorías, tasa de recuerdo, pausas ilusorias y callback «Usar en mi MILD»',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_patterns_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo();
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final notifAdapter = _FakeNotificationsAdapter();

      String? selectedMild;

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
          ).cast(),
          child: MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: DreamPatternsView(
                onUseForMild: (label) => selectedMild = label,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('80%'), findsOneWidget);
      expect(find.text('17'), findsOneWidget);
      // DY-08: desglose explícito de las 4 categorías de lucidez con valores distintos (4, 1, 2, 3).
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('dream_patterns_lucidity_non_lucid')),
          matching: find.text('4'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('dream_patterns_lucidity_pre_lucid')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('dream_patterns_lucidity_lucid')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('dream_patterns_lucidity_clear_light')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dream_patterns_cat_inner_awareness')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dream_patterns_cat_action')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dream_patterns_cat_form')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dream_patterns_cat_context')),
        findsOneWidget,
      );

      final mildBtn = find.byKey(
        const ValueKey('dream_patterns_mild_volar-sobre-montanas'),
      );
      await tester.scrollUntilVisible(
        mildBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(mildBtn);
      await tester.pumpAndSettle();

      expect(selectedMild, 'Volar sobre montañas');
    },
  );

  testWidgets(
    'Toque cálido autorizado navega vía DreamYogaLaunchGate y toque expirado queda bloqueado',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_warm_tap_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo()
        ..settings = _buildSettings(
          wbtbOptIn: true,
          wbtbAckAt: DateTime.utc(2026, 12, 15, 21, 0),
        )
        ..nightSession = DreamYogaNightSession(
          id: 'ns-1',
          practiceDate: '2026-12-15',
          stepsCompleted: const ['step-posture'],
          mildAffirmationSet: true,
          dedicationCompleted: true,
          wbtbPlanned: true,
          createdAt: DateTime.utc(2026, 12, 15, 22, 0),
          updatedAt: DateTime.utc(2026, 12, 15, 22, 0),
        );
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final notifAdapter = _FakeNotificationsAdapter();
      final now = DateTime.utc(2026, 12, 16, 3, 30);

      late WidgetRef capturedRef;
      final navKey = GlobalKey<NavigatorState>();
      final messengerKey = GlobalKey<ScaffoldMessengerState>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
            clockNow: now,
          ).cast(),
          child: MaterialApp(
            locale: const Locale('es'),
            navigatorKey: navKey,
            scaffoldMessengerKey: messengerKey,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) {
                capturedRef = ref;
                return const Scaffold(body: Text('Inicio'));
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      ReminderLaunchAction.dreamYogaTapHandler = (payload) {
        unawaited(
          handleDreamYogaNotificationTap(
            ref: capturedRef,
            payload: payload,
            navigator: navKey.currentState,
            messenger: messengerKey.currentState,
          ),
        );
      };

      // 1) Toque cálido EXPIRADO -> bloqueado, permanece en Inicio y muestra aviso neutral.
      final expiredPayload = DreamYogaNotificationPayload(
        kind: DreamYogaNotificationKind.wbtb,
        accountId: 'user-1',
        brand: 'casa_tibet',
        practiceDate: '2026-12-15',
        expiresAt: now.subtract(const Duration(minutes: 5)),
      );
      ReminderLaunchAction.handleResponse(
        NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          id: kDreamYogaWbtbNotificationId,
          payload: expiredPayload.encode(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DreamNightRitualScreen), findsNothing);
      expect(find.text('Inicio'), findsOneWidget);
      expect(
        notifAdapter.cancelledIds,
        contains(kDreamYogaWbtbNotificationId),
      );

      // 2) Toque cálido AUTORIZADO de WBTB -> abre DreamNightRitualScreen(fromWbtb: true).
      final validPayload = DreamYogaNotificationPayload(
        kind: DreamYogaNotificationKind.wbtb,
        accountId: 'user-1',
        brand: 'casa_tibet',
        practiceDate: '2026-12-15',
        expiresAt: now.add(const Duration(hours: 2)),
      );
      ReminderLaunchAction.handleResponse(
        NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          id: kDreamYogaWbtbNotificationId,
          payload: validPayload.encode(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DreamNightRitualScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('dream_night_wbtb_banner')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Arranque en frío en RootPageView verifica DreamYogaLaunchGate (autorizado navega; revocado bloquea)',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_cold_tap_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo();
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final notifAdapter = _FakeNotificationsAdapter();
      final now = DateTime.utc(2026, 12, 15, 13, 0);

      // Caso A: autorizado -> abre DreamYogaHubScreen en pestaña Día.
      final validPayload = DreamYogaNotificationPayload(
        kind: DreamYogaNotificationKind.daytime,
        accountId: 'user-1',
        brand: 'casa_tibet',
        practiceDate: '2026-12-15',
        expiresAt: now.add(const Duration(hours: 4)),
      );
      final fakePlugin = _FakeNotificationsPlugin()
        ..launchDetails = NotificationAppLaunchDetails(
          true,
          notificationResponse: NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotification,
            id: kDreamYogaDaytimeBaseId,
            payload: validPayload.encode(),
          ),
        );
      ReminderProvider.resetForTesting();
      ReminderProvider.timeZoneSetup = () async {};
      ReminderProvider.pluginFactory = () => fakePlugin;

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('cold_start_scope_allowed'),
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
            clockNow: now,
          ).cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RootPageView(firstChild: Scaffold(body: Text('Raíz'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DreamYogaHubScreen), findsOneWidget);
      expect(find.byType(DreamDaytimePracticeView), findsOneWidget);

      // Caso B: acceso revocado en servidor -> bloquea y permanece en Raíz.
      ReminderLaunchAction.resetForTesting();
      final revokedRepo = _FakeCommunityRepo()
        ..liveFeatures = const CommunityFeatures(dreamYoga: false);
      ReminderProvider.resetForTesting();
      ReminderProvider.timeZoneSetup = () async {};
      ReminderProvider.pluginFactory = () => fakePlugin;

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('cold_start_scope_revoked'),
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
            communityRepo: revokedRepo,
            features: const CommunityFeatures(dreamYoga: false),
            clockNow: now,
          ).cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RootPageView(firstChild: Scaffold(body: Text('Raíz'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DreamYogaHubScreen), findsNothing);
      expect(find.text('Raíz'), findsOneWidget);
    },
  );

  testWidgets(
    'DY-04: syncDreamYogaLifecycle cancela WBTB sin quedar bloqueado por debounce y cancela todo si /features en vivo revoca acceso pese a caché en true',
    (tester) async {
      final tmpDir = Directory.systemTemp.createTempSync('dy_lifecycle_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo();
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final notifAdapter = _FakeNotificationsAdapter();
      final communityRepo = _FakeCommunityRepo()
        ..liveFeatures = const CommunityFeatures(dreamYoga: false);
      var clock = DateTime.utc(2026, 12, 16, 8, 0);

      late WidgetRef capturedRef;
      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
            communityRepo: communityRepo,
            // Caché obsoleta en true mientras /features en vivo devuelve false!
            features: const CommunityFeatures(dreamYoga: true),
            clock: () => clock,
          ).cast(),
          child: MaterialApp(
            home: Consumer(
              builder: (_, ref, _) {
                capturedRef = ref;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> runLifecycle() async {
        var done = false;
        Object? err;
        StackTrace? st;
        unawaited(
          syncDreamYogaLifecycle(capturedRef).then(
            (_) => done = true,
            onError: (Object e, StackTrace s) {
              err = e;
              st = s;
              done = true;
            },
          ),
        );
        for (var i = 0; i < 40 && !done; i++) {
          await tester.pump();
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
        }
        await tester.pump();
        if (err != null) Error.throwWithStackTrace(err!, st!);
        expect(
          done,
          isTrue,
          reason:
              'syncDreamYogaLifecycle did not complete; cancelled=${notifAdapter.cancelledIds}',
        );
      }

      await runLifecycle();
      // Canceló WBTB y, al confirmar acceso revocado en vivo, canceló TODOS los avisos 7400..7432.
      expect(
        notifAdapter.cancelledIds.where((id) => id == kDreamYogaWbtbNotificationId).length,
        greaterThanOrEqualTo(1),
      );
      expect(
        notifAdapter.cancelledIds,
        containsAll([
          kDreamYogaDaytimeBaseId,
          kDreamYogaMorningNotificationId,
          kDreamYogaEveningNotificationId,
          kDreamYogaWbtbNotificationId,
        ]),
      );

      final wbtbCancelsAfterFirst = notifAdapter.cancelledIds
          .where((id) => id == kDreamYogaWbtbNotificationId)
          .length;

      // Segunda llamada solo 10 segundos después (dentro del debounce de 60 s):
      // DEBE volver a cancelar WBTB (7432) de forma incondicional.
      clock = clock.add(const Duration(seconds: 10));
      await runLifecycle();
      final wbtbCancelsAfterSecond = notifAdapter.cancelledIds
          .where((id) => id == kDreamYogaWbtbNotificationId)
          .length;
      expect(wbtbCancelsAfterSecond, greaterThan(wbtbCancelsAfterFirst));
    },
  );

  testWidgets(
    'DY-05: DreamNightRitualScreen(fromWbtb: true) consume la alarma al abrir y guardar después de medianoche NO rearma WBTB',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_wbtb_post_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo()
        ..settings = _buildSettings(
          wbtbOptIn: true,
          wbtbAckAt: DateTime.utc(2026, 12, 15, 21, 0),
        )
        ..nightSession = DreamYogaNightSession(
          id: 'ns-wbtb',
          practiceDate: '2026-12-15',
          stepsCompleted: const ['step-posture'],
          mildAffirmationSet: true,
          dedicationCompleted: true,
          wbtbPlanned: true,
          createdAt: DateTime.utc(2026, 12, 15, 22, 0),
          updatedAt: DateTime.utc(2026, 12, 15, 22, 0),
        );
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final notifAdapter = _FakeNotificationsAdapter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
            // 03:30 de la madrugada (ya pasó medianoche respecto a 2026-12-15).
            clockNow: DateTime(2026, 12, 16, 3, 30),
          ).cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DreamNightRitualScreen(
              fromWbtb: true,
              practiceDate: '2026-12-15',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Al abrir desde WBTB se consume la alarma 7432 y se oculta el interruptor de armado.
      expect(
        notifAdapter.cancelledIds,
        contains(kDreamYogaWbtbNotificationId),
      );
      expect(find.byKey(const ValueKey('dream_night_wbtb_switch')), findsNothing);

      // Guardar el ritual después de medianoche NO programa otra alarma 7432 y deja wbtbPlanned=false.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('dream_night_save_button')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dream_night_save_button')));
      await tester.pumpAndSettle();

      expect(repo.nightSession?.wbtbPlanned, isFalse);
      expect(
        notifAdapter.scheduledIds.where((id) => id == kDreamYogaWbtbNotificationId),
        isEmpty,
      );
    },
  );

  testWidgets(
    'DY-06: cerrar DreamCaptureSheet mientras el permiso de micrófono/dictado está pendiente cancela y detiene el dictado al resolverse',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_dict_cancel_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo();
      final storage = _FakeStorageChannel(tmpDir.path);
      final permissionGate = Completer<void>();
      final voice = _FakeVoiceChannel()
        ..available = true
        ..startGate = permissionGate;
      final notifAdapter = _FakeNotificationsAdapter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
          ).cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DreamCaptureSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Toca dictado -> entra en espera del permiso nativo.
      await tester.tap(find.byKey(const ValueKey('dream_capture_dictate_button')));
      await tester.pump();
      expect(voice.startCalls, 1);

      // Cierra/desmonta la hoja ANTES de que el usuario responda al permiso.
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
      await tester.pump();
      expect(voice.stopCalls, greaterThanOrEqualTo(1));

      final stopsBeforeGrant = voice.stopCalls;
      // El permiso nativo se concede tarde -> la hoja ya cerró y el servicio vuelve a detenerlo.
      permissionGate.complete();
      await tester.pump();
      expect(voice.stopCalls, greaterThan(stopsBeforeGrant));
    },
  );

  testWidgets(
    'DY-02: EmailLinkSheet detiene confirmación si falla guardar marcador con audio local y limpia marcador al recibir 400 invalid_otp',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_email_otp_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      await prefs.setString(SharedPreferenceConstants.serverUserId, 'user-1');
      final http = HttpApiService.internal(authService: _StubAuthApiService());
      final emailClient = _FakeEmailLinkClient();

      // Caso A: falla el almacenamiento al escribir el marcador -> NO llama confirmCode.
      final failingStorage = _FakeStorageChannel(tmpDir.path)
        ..throwOnGetDir = true;
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('email_sheet_fail_marker'),
          overrides: [
            ...buildOverrides(
              prefs: prefs,
              repo: _FakeDreamYogaRepo(),
              storage: failingStorage,
              voice: _FakeVoiceChannel(),
              notifAdapter: _FakeNotificationsAdapter(),
            ),
            httpApiServiceProvider.overrideWithValue(http),
            emailLinkClientProvider.overrideWithValue(emailClient),
          ].cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: EmailLinkSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_email_field')),
        'practica@casatibet.org.mx',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('email_link_code_field')),
        '123456',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();
      expect(emailClient.confirmCalls, 0);

      // Caso B: 400 invalid_otp en la misma cuenta -> muestra error de código y retira el marcador.
      final workingStorage = _FakeStorageChannel(tmpDir.path);
      emailClient.confirmError = const ApiRejectedError(
        statusCode: 400,
        code: 'invalid_otp',
        message: 'El código de verificación no es correcto.',
      );

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('email_sheet_invalid_otp'),
          overrides: [
            ...buildOverrides(
              prefs: prefs,
              repo: _FakeDreamYogaRepo(),
              storage: workingStorage,
              voice: _FakeVoiceChannel(),
              notifAdapter: _FakeNotificationsAdapter(),
            ),
            httpApiServiceProvider.overrideWithValue(http),
            emailLinkClientProvider.overrideWithValue(emailClient),
          ].cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: EmailLinkSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('email_link_email_field')),
        'practica@casatibet.org.mx',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('email_link_code_field')),
        '999999',
      );
      await tester.tap(find.byKey(const ValueKey('email_link_submit')));
      for (var i = 0; i < 20; i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        if (emailClient.confirmCalls > 0 &&
            find.byKey(const ValueKey('email_link_error')).evaluate().isNotEmpty) {
          break;
        }
      }
      await tester.pumpAndSettle();

      expect(emailClient.confirmCalls, 1);
      final markerFile = File(
        '${tmpDir.path}/pending_migrations/casa_tibet__user-1.json',
      );
      expect(markerFile.existsSync(), isFalse);
    },
  );

  testWidgets(
    'R2 DY-01: cerrar DreamCaptureSheet mientras el permiso de grabación está pendiente impide que el micrófono empiece a grabar',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_rec_cancel_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final repo = _FakeDreamYogaRepo();
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final permissionGate = Completer<bool>();
      final recorder = _FakeRecorder()..permissionGate = permissionGate;
      final notifAdapter = _FakeNotificationsAdapter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
            recorder: recorder,
          ).cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DreamCaptureSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('dream_capture_audio_button')));
      await tester.pump();

      // Cierra la hoja ANTES de que el usuario otorgue permiso de micrófono.
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
      await tester.pump();

      // El permiso llega tarde -> nunca debe iniciar la grabación!
      permissionGate.complete(true);
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();

      expect(recorder.startCalls, 0);
    },
  );

  testWidgets(
    'R2 DY-02: apagar WBTB mientras el guardado nocturno está en vuelo impide programar la alarma 7432 cuando responde el servidor',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_wbtb_race_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      final saveGate = Completer<DreamYogaNightSession>();
      final repo = _FakeDreamYogaRepo()
        ..settings = _buildSettings(
          wbtbOptIn: true,
          wbtbAckAt: DateTime.utc(2026, 12, 15, 20, 0),
        )
        ..upsertNightGate = saveGate;
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final notifAdapter = _FakeNotificationsAdapter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
            clockNow: DateTime(2026, 12, 15, 22, 0),
          ).cast(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DreamNightRitualScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enciende WBTB y presiona Guardar (el servidor queda en vuelo).
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('dream_night_wbtb_switch')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dream_night_wbtb_switch')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('dream_night_save_button')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dream_night_save_button')));
      await tester.pump();

      // Antes de que responda el servidor, el usuario apaga el interruptor WBTB.
      await tester.tap(find.byKey(const ValueKey('dream_night_wbtb_switch')));
      await tester.pump();

      // Ahora responde el servidor con wbtbPlanned: true (respuesta rezagada).
      saveGate.complete(
        DreamYogaNightSession(
          id: 'ns-race',
          practiceDate: '2026-12-15',
          stepsCompleted: const [],
          mildAffirmationSet: false,
          dedicationCompleted: false,
          wbtbPlanned: true,
          createdAt: DateTime.utc(2026, 12, 15, 22, 0),
          updatedAt: DateTime.utc(2026, 12, 15, 22, 0),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        notifAdapter.scheduledIds.where((id) => id == kDreamYogaWbtbNotificationId),
        isEmpty,
      );
      expect(
        notifAdapter.cancelledIds,
        contains(kDreamYogaWbtbNotificationId),
      );
    },
  );

  testWidgets(
    'R2 DY-04: editar texto en otro teléfono conserva hasLocalAudio=true y abrir en el teléfono original encuentra el .m4a local aunque el flag fuera false',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tmpDir = Directory.systemTemp.createTempSync('dy_multidev_test');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final prefs = await createPrefs();
      const entryId = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
      final existingOnDeviceB = DreamYogaEntry(
        id: entryId,
        dreamDate: '2026-12-15',
        recallLevel: DreamRecallLevel.vivid,
        lucidityLevel: DreamLucidityLevel.lucid,
        practiceStage: DreamPracticeStage.recognition,
        dreamSigns: const [],
        title: 'Título original',
        narrative: 'Texto original',
        captureMode: DreamCaptureMode.audioLocal,
        hasLocalAudio: true,
        wbtbUsed: false,
        nightRitualCompleted: true,
        mildIntentionUsed: true,
        createdAt: DateTime.utc(2026, 12, 15, 7, 0),
        updatedAt: DateTime.utc(2026, 12, 15, 7, 0),
      );

      final repo = _FakeDreamYogaRepo()..entries = [existingOnDeviceB];
      final storage = _FakeStorageChannel(tmpDir.path);
      final voice = _FakeVoiceChannel();
      final notifAdapter = _FakeNotificationsAdapter();

      // Teléfono B (no tiene el archivo .m4a en disco): edita texto y guarda.
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('device_b_scope'),
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
          ).cast(),
          child: MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DreamCaptureSheet(existing: existingOnDeviceB)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('dream_capture_narrative_field')),
        'Texto editado desde teléfono B',
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('dream_capture_save_button')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('dream_capture_save_button')));
      await tester.pumpAndSettle();

      expect(repo.updatedInputs, hasLength(1));
      expect(repo.updatedInputs.first.$2.hasLocalAudio, isTrue);

      // Teléfono A (sí tiene el archivo .m4a en disco) con flag en false: igual carga el audio local.
      final accDir = Directory('${tmpDir.path}/user-1')..createSync(recursive: true);
      File('${accDir.path}/$entryId.m4a').writeAsBytesSync([1, 2, 3]);
      final entryWithFlagFalse = DreamYogaEntry(
        id: entryId,
        dreamDate: '2026-12-15',
        recallLevel: DreamRecallLevel.vivid,
        lucidityLevel: DreamLucidityLevel.lucid,
        practiceStage: DreamPracticeStage.recognition,
        dreamSigns: const [],
        title: 'Título',
        narrative: 'Texto',
        captureMode: DreamCaptureMode.text,
        hasLocalAudio: false,
        wbtbUsed: false,
        nightRitualCompleted: false,
        mildIntentionUsed: false,
        createdAt: DateTime.utc(2026, 12, 15, 7, 0),
        updatedAt: DateTime.utc(2026, 12, 15, 7, 0),
      );

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('device_a_scope'),
          overrides: buildOverrides(
            prefs: prefs,
            repo: repo,
            storage: storage,
            voice: voice,
            notifAdapter: notifAdapter,
          ).cast(),
          child: MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: DreamCaptureSheet(existing: entryWithFlagFalse)),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)),
        );
      }
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('dream_capture_play_audio_button')),
        findsOneWidget,
      );
    },
  );
}
