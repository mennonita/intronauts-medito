import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/bardo/bardo_entry.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/models/social/social_models.dart';
import 'package:medito/providers/bardo/bardo_provider.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/repositories/bardo/bardo_repository.dart';
import 'package:medito/views/account/paused_membership_screen.dart';
import 'package:medito/views/bardo/bardo_list_view.dart';
import 'package:medito/views/social/social_hub_view.dart';

const _locale = Locale('es');
final _l10n = lookupAppLocalizations(_locale);

class _FakeBardoRepository implements BardoRepository {
  _FakeBardoRepository({List<BardoEntry>? initialEntries})
    : entries = List<BardoEntry>.of(initialEntries ?? const []);

  final List<BardoEntry> entries;
  final List<CreateBardoEntryInput> createdInputs = [];
  final List<({String entryId, String? sessionId, String? note})> dedications =
      [];
  Completer<List<BardoEntry>>? fetchCompleter;
  Completer<BardoEntry>? createCompleter;
  Completer<BardoEntry>? updateCompleter;
  Completer<BardoDedicationResult>? dedicateCompleter;

  @override
  Future<List<BardoEntry>> fetchEntries({DateTime? now}) async {
    if (fetchCompleter != null) return fetchCompleter!.future;
    return List<BardoEntry>.of(entries);
  }

  @override
  Future<BardoEntry> createEntry(
    CreateBardoEntryInput input, {
    DateTime? now,
  }) async {
    createdInputs.add(input);
    if (createCompleter != null) return createCompleter!.future;
    final created = BardoEntry(
      id: 'created-${createdInputs.length}',
      subjectKind: input.subjectKind,
      subjectName: input.subjectName,
      relationNote: input.relationNote,
      deathDate: input.deathDate,
      deathTime: input.deathTime,
      timezone: input.timezone,
      meritCount: 0,
      userDedicated: false,
    );
    entries.insert(0, created);
    return created;
  }

  @override
  Future<BardoEntry> updateEntry(
    String id,
    UpdateBardoEntryInput input, {
    DateTime? now,
  }) async {
    if (updateCompleter != null) return updateCompleter!.future;
    final index = entries.indexWhere((e) => e.id == id);
    final updated = entries[index].copyWith(
      subjectName: input.subjectName,
      status: input.status,
    );
    entries[index] = updated;
    return updated;
  }

  @override
  Future<BardoDedicationResult> dedicateMerit({
    required String entryId,
    String? sessionId,
    String? note,
    DateTime? now,
  }) async {
    dedications.add((entryId: entryId, sessionId: sessionId, note: note));
    if (dedicateCompleter != null) return dedicateCompleter!.future;
    final index = entries.indexWhere((e) => e.id == entryId);
    final updated = entries[index].copyWith(
      meritCount: entries[index].meritCount + 1,
      userDedicated: true,
    );
    entries[index] = updated;
    return BardoDedicationResult(
      meritCount: updated.meritCount,
      userDedicated: true,
      entry: updated,
    );
  }
}

class _FixedFeaturesNotifier extends FeaturesNotifier {
  _FixedFeaturesNotifier(this._features);
  final CommunityFeatures _features;

  @override
  CommunityFeatures build() => _features;
}

class _StaticSocialProfileNotifier extends SocialProfileNotifier {
  @override
  Future<SocialProfile> build() async =>
      const SocialProfile(registered: true, name: 'Alumna');

  @override
  void refreshIfStale() {}
}

Future<void> _pumpBardoList(
  WidgetTester tester, {
  required _FakeBardoRepository repository,
  required DateTime now,
  String? initialTimezone,
  CommunityFeatures features = const CommunityFeatures(bardo: true),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        featuresProvider.overrideWith(() => _FixedFeaturesNotifier(features)),
        bardoRepositoryProvider.overrideWithValue(repository),
        bardoClockProvider.overrideWithValue(() => now),
      ],
      child: MaterialApp(
        locale: _locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BardoListView(initialTimezone: initialTimezone),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final fixedNow = DateTime.parse('2026-11-10T18:00:00.000Z');

  testWidgets(
    'muestra entradas de persona y mascota, resalta día de transición y dedica en 1 toque',
    (tester) async {
      final repository = _FakeBardoRepository(
        initialEntries: const [
          BardoEntry(
            id: 'entry-transition',
            subjectKind: BardoSubjectKind.person,
            subjectName: 'Elena Morales',
            relationNote: 'Abuela querida, en paz.',
            deathDate: '2026-11-01',
            deathTime: '09:00',
            timezone: 'America/Mexico_City',
            meritCount: 12,
          ),
          BardoEntry(
            id: 'entry-pet',
            subjectKind: BardoSubjectKind.pet,
            subjectName: 'Canela',
            relationNote: 'Compañera de 14 años.',
            deathDate: '2026-11-10',
            deathTime: '11:40',
            timezone: 'America/Mexico_City',
            meritCount: 1,
          ),
        ],
      );

      await _pumpBardoList(tester, repository: repository, now: fixedNow);

      expect(find.text('Elena Morales'), findsOneWidget);
      expect(find.text(_l10n.bardoSubjectPerson), findsOneWidget);
      expect(find.text(_l10n.bardoStageCycle(1, 10)), findsOneWidget);
      expect(
        find.byKey(const ValueKey('bardo_transition_badge_entry-transition')),
        findsOneWidget,
      );
      expect(find.text(_l10n.bardoTransitionDayBadge), findsOneWidget);
      expect(find.text(_l10n.bardoMeritCount(12)), findsOneWidget);

      expect(find.text('Canela'), findsOneWidget);
      expect(find.text(_l10n.bardoSubjectPet), findsOneWidget);
      expect(find.text(_l10n.bardoStageImmediate), findsOneWidget);
      expect(
        find.byKey(const ValueKey('bardo_transition_badge_entry-pet')),
        findsNothing,
      );
      expect(find.text(_l10n.bardoMeritCount(1)), findsOneWidget);

      // Comprueba accesibilidad: texto >= 18pt y botón >= 48dp.
      final noteText = tester.widget<Text>(
        find.text('Abuela querida, en paz.'),
      );
      expect(noteText.style?.fontSize, greaterThanOrEqualTo(18));

      final dedicateButton = find.byKey(
        const ValueKey('bardo_dedicate_button_entry-transition'),
      );
      expect(tester.getSize(dedicateButton).height, greaterThanOrEqualTo(48));

      await tester.tap(dedicateButton);
      await tester.pumpAndSettle();

      expect(repository.dedications, hasLength(1));
      expect(repository.dedications.single.entryId, 'entry-transition');
      expect(find.text(_l10n.bardoMeritCount(13)), findsOneWidget);
      expect(find.text(_l10n.bardoDedicatedDone), findsOneWidget);
    },
  );

  testWidgets('crea una plegaria válida para mascota y la agrega a la lista', (
    tester,
  ) async {
    final repository = _FakeBardoRepository();
    await _pumpBardoList(
      tester,
      repository: repository,
      now: fixedNow,
      initialTimezone: 'America/Mexico_City',
    );

    expect(find.byKey(const ValueKey('bardo_empty_state')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('bardo_add_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text(_l10n.bardoSubjectPet));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('bardo_create_name')),
      'Milo',
    );
    await tester.enterText(
      find.byKey(const ValueKey('bardo_create_relation')),
      'Gato de la familia',
    );
    await tester.enterText(
      find.byKey(const ValueKey('bardo_create_death_date')),
      '2026-11-08',
    );
    await tester.enterText(
      find.byKey(const ValueKey('bardo_create_death_time')),
      '08:30',
    );
    await tester.pump();

    await tester.ensureVisible(
      find.byKey(const ValueKey('bardo_create_submit')),
    );
    await tester.tap(find.byKey(const ValueKey('bardo_create_submit')));
    await tester.pumpAndSettle();

    expect(repository.createdInputs, hasLength(1));
    expect(repository.createdInputs.single.subjectName, 'Milo');
    expect(repository.createdInputs.single.subjectKind, BardoSubjectKind.pet);
    expect(repository.createdInputs.single.deathDate, '2026-11-08');
    expect(repository.createdInputs.single.deathTime, '08:30');
    expect(find.text('Milo'), findsOneWidget);
    expect(find.text(_l10n.bardoStageUnconscious), findsOneWidget);
  });

  testWidgets(
    'rechaza localmente fecha futura y hora inexistente DST sin llamar al servidor',
    (tester) async {
      final repository = _FakeBardoRepository();
      final springNow = DateTime.parse('2026-03-08T15:00:00.000Z');
      await _pumpBardoList(
        tester,
        repository: repository,
        now: springNow,
        initialTimezone: 'America/New_York',
      );

      await tester.tap(find.byKey(const ValueKey('bardo_add_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('bardo_create_name')),
        'Carlos Ruiz',
      );

      // 1) Fecha futura rechazada localmente.
      await tester.enterText(
        find.byKey(const ValueKey('bardo_create_death_date')),
        '2026-03-15',
      );
      await tester.enterText(
        find.byKey(const ValueKey('bardo_create_death_time')),
        '10:00',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('bardo_create_submit')),
      );
      await tester.tap(find.byKey(const ValueKey('bardo_create_submit')));
      await tester.pumpAndSettle();

      expect(find.text(_l10n.bardoErrorFutureDate), findsOneWidget);
      expect(repository.createdInputs, isEmpty);

      // 2) Salto de primavera DST (02:30 no existe en America/New_York el 2026-03-08).
      await tester.enterText(
        find.byKey(const ValueKey('bardo_create_death_date')),
        '2026-03-08',
      );
      await tester.enterText(
        find.byKey(const ValueKey('bardo_create_death_time')),
        '02:30',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('bardo_create_submit')),
      );
      await tester.tap(find.byKey(const ValueKey('bardo_create_submit')));
      await tester.pumpAndSettle();

      expect(find.text(_l10n.bardoErrorInvalidTime), findsOneWidget);
      expect(repository.createdInputs, isEmpty);
    },
  );

  testWidgets(
    'SocialHubView muestra Plegarias del Bardo bajo SocialGate cuando la membresía está pausada',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bardoRepositoryProvider.overrideWithValue(_FakeBardoRepository()),
            featuresProvider.overrideWith(
              () => _FixedFeaturesNotifier(
                const CommunityFeatures(bardo: true),
              ),
            ),
            meProvider.overrideWith(
              (_) async => const MeModel(
                id: 'u1',
                sanghaAccess: SanghaAccessInfo(
                  status: 'paused',
                  pausedSanghas: [
                    PausedSanghaContact(
                      id: 's1',
                      name: 'Sangha Ciudad de México',
                      contactName: 'Coordinación',
                      contactEmail: 'coord@casatibet.org.mx',
                    ),
                  ],
                ),
              ),
            ),
            socialProfileProvider.overrideWith(
              _StaticSocialProfileNotifier.new,
            ),
          ],
          child: const MaterialApp(
            locale: _locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SocialHubView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bardoTile = find.byKey(const ValueKey('social_hub_bardo'));
      expect(bardoTile, findsOneWidget);
      expect(find.text(_l10n.bardoTitle), findsOneWidget);

      await tester.tap(bardoTile);
      await tester.pumpAndSettle();

      expect(find.byType(PausedMembershipScreen), findsOneWidget);
    },
  );

  test(
    'BardoEntriesNotifier descarta respuestas en vuelo de cuenta A tras cambiar a cuenta B (AUTH-02)',
    () async {
      var activeUserId = 'user-a';
      const entryA = BardoEntry(
        id: 'shared-id',
        subjectKind: BardoSubjectKind.person,
        subjectName: 'Plegaria A',
        deathDate: '2026-11-08',
        deathTime: '08:00',
        timezone: 'America/Mexico_City',
        meritCount: 2,
      );
      const entryB = BardoEntry(
        id: 'shared-id',
        subjectKind: BardoSubjectKind.person,
        subjectName: 'Plegaria B',
        deathDate: '2026-11-09',
        deathTime: '10:00',
        timezone: 'America/Mexico_City',
        meritCount: 5,
      );

      final repo = _FakeBardoRepository(initialEntries: [entryA]);
      final container = ProviderContainer(
        overrides: [
          meProvider.overrideWith((_) async => MeModel(id: activeUserId)),
          bardoRepositoryProvider.overrideWithValue(repo),
          bardoClockProvider.overrideWithValue(() => fixedNow),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(bardoEntriesProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(meProvider.future);
      await container.read(bardoEntriesProvider.future);

      final refreshGate = Completer<List<BardoEntry>>();
      final createGate = Completer<BardoEntry>();
      final updateGate = Completer<BardoEntry>();
      final dedicateGate = Completer<BardoDedicationResult>();
      repo
        ..fetchCompleter = refreshGate
        ..createCompleter = createGate
        ..updateCompleter = updateGate
        ..dedicateCompleter = dedicateGate;

      final notifier = container.read(bardoEntriesProvider.notifier);
      final refreshFuture = notifier.refresh();
      final createFuture = notifier.createEntry(
        const CreateBardoEntryInput(
          subjectKind: BardoSubjectKind.pet,
          subjectName: 'Mascota A',
          deathDate: '2026-11-08',
          deathTime: '08:30',
          timezone: 'America/Mexico_City',
        ),
      );
      final updateFuture = notifier.updateEntry(
        'shared-id',
        const UpdateBardoEntryInput(subjectName: 'Editada A'),
      );
      final dedicateFuture = notifier.dedicateMerit('shared-id');

      // Switch to account B while A's requests are still in flight.
      activeUserId = 'user-b';
      repo
        ..fetchCompleter = null
        ..createCompleter = null
        ..updateCompleter = null
        ..dedicateCompleter = null
        ..entries.clear()
        ..entries.add(entryB);
      container.invalidate(meProvider);
      await container.read(meProvider.future);
      final listB = await container.read(bardoEntriesProvider.future);
      expect(listB.single.subjectName, 'Plegaria B');

      // Complete stale Account A requests (including a failed dedication rollback).
      refreshGate.complete([entryA]);
      createGate.complete(
        const BardoEntry(
          id: 'created-a',
          subjectKind: BardoSubjectKind.pet,
          subjectName: 'Mascota A',
          deathDate: '2026-11-08',
          deathTime: '08:30',
          timezone: 'America/Mexico_City',
        ),
      );
      updateGate.complete(entryA.copyWith(subjectName: 'Editada A'));
      dedicateGate.completeError(Exception('network fail for account A'));

      await refreshFuture;
      await createFuture;
      await updateFuture;
      await expectLater(dedicateFuture, throwsException);

      final after = container.read(bardoEntriesProvider).value!;
      expect(after, hasLength(1));
      expect(after.single.subjectName, 'Plegaria B');
      expect(after.single.meritCount, 5);
    },
  );
}
