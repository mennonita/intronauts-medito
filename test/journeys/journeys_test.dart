import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/journeys/journey_models.dart';
import 'package:medito/models/me/me_model.dart';
import 'package:medito/providers/journeys/journeys_provider.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/repositories/journeys/journeys_repository.dart';
import 'package:medito/views/journeys/journey_detail_screen.dart';
import 'package:medito/views/journeys/journeys_list_screen.dart';

const _locale = Locale('es');
final _l10n = lookupAppLocalizations(_locale);

class _FakeJourneysRepository implements JourneysRepository {
  _FakeJourneysRepository({
    List<JourneySummary>? journeys,
    Map<String, JourneyDetail>? details,
  }) : journeys = List<JourneySummary>.of(journeys ?? const []),
       details = Map<String, JourneyDetail>.of(details ?? const {});

  List<JourneySummary> journeys;
  final Map<String, JourneyDetail> details;
  bool failList = false;
  bool failDetail = false;
  Completer<List<JourneySummary>>? listCompleter;
  Completer<JourneyDetail>? detailCompleter;
  Completer<JourneyEnrollmentResult>? enrollCompleter;
  Completer<JourneyStepCompletionResult>? completeStepCompleter;
  final List<String> enrolledIds = [];
  final List<({String journeyId, String stepId})> completedSteps = [];

  @override
  Future<List<JourneySummary>> fetchJourneys() async {
    if (listCompleter != null) return listCompleter!.future;
    if (failList) throw Exception('network error');
    return List<JourneySummary>.of(journeys);
  }

  @override
  Future<JourneyDetail> fetchJourneyDetail(String id) async {
    if (detailCompleter != null) return detailCompleter!.future;
    if (failDetail) throw Exception('detail error');
    final detail = details[id];
    if (detail == null) throw Exception('not found');
    return detail;
  }

  @override
  Future<JourneyEnrollmentResult> enroll(String id) async {
    enrolledIds.add(id);
    if (enrollCompleter != null) return enrollCompleter!.future;
    final existing = details[id];
    if (existing != null) {
      details[id] = existing.copyWith(enrolled: true, status: 'active');
    }
    return const JourneyEnrollmentResult(enrolled: true, status: 'active');
  }

  @override
  Future<JourneyStepCompletionResult> completeStep({
    required String journeyId,
    required String stepId,
  }) async {
    completedSteps.add((journeyId: journeyId, stepId: stepId));
    if (completeStepCompleter != null) return completeStepCompleter!.future;
    final existing = details[journeyId];
    if (existing != null) {
      final merged = {...existing.completedStepIds, stepId}.toList();
      final steps = existing.steps
          .map((s) => s.id == stepId ? s.copyWith(completed: true) : s)
          .toList();
      final allDone = steps.every((s) => s.completed);
      final status = allDone ? 'completed' : 'active';
      details[journeyId] = existing.copyWith(
        enrolled: true,
        status: status,
        completedStepIds: merged,
        steps: steps,
      );
      return JourneyStepCompletionResult(
        stepId: stepId,
        completed: true,
        journeyStatus: status,
        completedStepIds: merged,
      );
    }
    return JourneyStepCompletionResult(stepId: stepId, completed: true);
  }
}

Widget _wrapWithApp(
  Widget child, {
  required _FakeJourneysRepository repository,
}) {
  return ProviderScope(
    overrides: [journeysRepositoryProvider.overrideWithValue(repository)],
    child: MaterialApp(
      locale: _locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  group('Journey models', () {
    test('parses summary list and calculates progress cleanly', () {
      final items = JourneySummary.listFromJson([
        {
          'id': 'j-1',
          'slug': 'calm-foundations',
          'title': 'Fundamentos de calma',
          'summary': 'Siete días de atención a la respiración',
          'stepCount': 4,
          'enrolled': true,
          'completedStepsCount': 2,
          'status': 'active',
        },
        {'id': '', 'title': 'Invalid'},
      ]);

      expect(items, hasLength(1));
      expect(items.first.progress, closeTo(0.5, 0.001));
      expect(items.first.isCompleted, isFalse);
      expect(items.first.enrolled, isTrue);
    });

    test('parses journey detail and sorts steps by order', () {
      final detail = JourneyDetail.tryParse({
        'id': 'j-2',
        'slug': 'mindful-sleep',
        'title': 'Descanso consciente',
        'enrolled': true,
        'status': 'active',
        'completedStepIds': ['s-1'],
        'steps': [
          {'id': 's-2', 'order': 2, 'title': 'Segundo paso', 'completed': false},
          {
            'id': 's-1',
            'order': 1,
            'title': 'Primer paso',
            'contentId': 'track-101',
            'completed': false,
          },
        ],
      });

      expect(detail, isNotNull);
      expect(detail!.steps.map((s) => s.id), ['s-1', 's-2']);
      expect(detail.isStepCompleted(detail.steps.first), isTrue);
      expect(detail.completedStepsCount, 1);
      expect(detail.progress, closeTo(0.5, 0.001));
    });
  });

  group('JourneysListScreen', () {
    testWidgets('shows loading indicator while fetching', (tester) async {
      final completer = Completer<List<JourneySummary>>();
      final repo = _FakeJourneysRepository()..listCompleter = completer;

      await tester.pumpWidget(
        _wrapWithApp(const JourneysListScreen(), repository: repo),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(const []);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('journeys_empty_title')), findsOneWidget);
    });

    testWidgets('shows empty state when no journeys exist', (tester) async {
      final repo = _FakeJourneysRepository(journeys: const []);

      await tester.pumpWidget(
        _wrapWithApp(const JourneysListScreen(), repository: repo),
      );
      await tester.pumpAndSettle();

      expect(find.text(_l10n.journeysEmptyTitle), findsOneWidget);
      expect(find.text(_l10n.journeysEmptyBody), findsOneWidget);
    });

    testWidgets('shows error state and retries successfully', (tester) async {
      final repo = _FakeJourneysRepository(
        journeys: const [
          JourneySummary(
            id: 'j-1',
            slug: 'clarity',
            title: 'Ruta de claridad',
            summary: 'Prácticas breves diarias',
            stepCount: 3,
            enrolled: true,
            completedStepsCount: 1,
            status: 'active',
          ),
        ],
      )..failList = true;

      await tester.pumpWidget(
        _wrapWithApp(const JourneysListScreen(), repository: repo),
      );
      await tester.pumpAndSettle();

      expect(find.text(_l10n.journeysLoadError), findsOneWidget);

      repo.failList = false;
      await tester.tap(find.byKey(const ValueKey('journeys_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('Ruta de claridad'), findsOneWidget);
      expect(find.text(_l10n.journeysEnrolledBadge), findsOneWidget);
      expect(find.text(_l10n.journeysProgressLabel(1, 3)), findsOneWidget);
    });
  });

  group('JourneyDetailScreen', () {
    testWidgets(
      'enrolls, completes step, and opens practice with step contentId',
      (tester) async {
        String? openedPracticeId;
        final repo = _FakeJourneysRepository(
          journeys: const [
            JourneySummary(
              id: 'j-1',
              slug: 'calm',
              title: 'Atención serena',
              stepCount: 2,
              enrolled: false,
              completedStepsCount: 0,
              status: 'not_started',
            ),
          ],
          details: const {
            'j-1': JourneyDetail(
              id: 'j-1',
              slug: 'calm',
              title: 'Atención serena',
              description: 'Dos pasos para cultivar presencia.',
              enrolled: false,
              status: 'not_started',
              steps: [
                JourneyStep(
                  id: 's-1',
                  order: 1,
                  title: 'Respiración inicial',
                  summary: 'Cinco minutos de anclaje.',
                  contentId: 'track-breath-1',
                  completed: false,
                ),
                JourneyStep(
                  id: 's-2',
                  order: 2,
                  title: 'Escaneo corporal',
                  completed: false,
                ),
              ],
            ),
          },
        );

        await tester.pumpWidget(
          _wrapWithApp(
            JourneyDetailScreen(
              journeyId: 'j-1',
              onOpenPractice: (_, contentId) => openedPracticeId = contentId,
            ),
            repository: repo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('journey_enroll_button')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('journey_step_open_practice_s-1')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('journey_step_open_practice_s-1')),
        );
        await tester.pump();
        expect(openedPracticeId, 'track-breath-1');

        await tester.tap(find.byKey(const ValueKey('journey_enroll_button')));
        await tester.pumpAndSettle();

        expect(repo.enrolledIds, ['j-1']);
        expect(find.byKey(const ValueKey('journey_enroll_button')), findsNothing);
        expect(
          find.byKey(const ValueKey('journey_step_complete_s-1')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('journey_step_complete_s-1')));
        await tester.pumpAndSettle();

        expect(repo.completedSteps, [(journeyId: 'j-1', stepId: 's-1')]);
        expect(
          find.byKey(const ValueKey('journey_step_completed_s-1')),
          findsOneWidget,
        );
        expect(find.text(_l10n.journeysProgressLabel(1, 2)), findsOneWidget);
      },
    );
  });

  group('Journeys providers account isolation (AUTH-02)', () {
    test(
      'discards in-flight list refresh, detail refresh, enroll, and completeStep after account switch',
      () async {
        var activeUserId = 'user-a';
        const summaryA = JourneySummary(
          id: 'j-1',
          slug: 'calm',
          title: 'Ruta A',
          stepCount: 2,
          enrolled: true,
          completedStepsCount: 1,
          status: 'active',
        );
        const summaryB = JourneySummary(
          id: 'j-1',
          slug: 'calm',
          title: 'Ruta B',
          stepCount: 2,
          enrolled: false,
          completedStepsCount: 0,
          status: 'not_started',
        );
        const detailA = JourneyDetail(
          id: 'j-1',
          slug: 'calm',
          title: 'Ruta A',
          enrolled: true,
          status: 'active',
          completedStepIds: ['s-1'],
          steps: [
            JourneyStep(id: 's-1', order: 1, title: 'Paso 1', completed: true),
            JourneyStep(id: 's-2', order: 2, title: 'Paso 2', completed: false),
          ],
        );
        const detailB = JourneyDetail(
          id: 'j-1',
          slug: 'calm',
          title: 'Ruta B',
          enrolled: false,
          status: 'not_started',
          steps: [
            JourneyStep(id: 's-1', order: 1, title: 'Paso 1', completed: false),
            JourneyStep(id: 's-2', order: 2, title: 'Paso 2', completed: false),
          ],
        );

        final repo = _FakeJourneysRepository(
          journeys: const [summaryA],
          details: const {'j-1': detailA},
        );
        final container = ProviderContainer(
          overrides: [
            meProvider.overrideWith((_) async => MeModel(id: activeUserId)),
            journeysRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        final listSub = container.listen(journeysListProvider, (_, _) {});
        final detailSub = container.listen(
          journeyDetailProvider('j-1'),
          (_, _) {},
        );
        addTearDown(listSub.close);
        addTearDown(detailSub.close);

        await container.read(meProvider.future);
        await container.read(journeysListProvider.future);
        await container.read(journeyDetailProvider('j-1').future);

        final listGate = Completer<List<JourneySummary>>();
        final detailGate = Completer<JourneyDetail>();
        final enrollGate = Completer<JourneyEnrollmentResult>();
        final stepGate = Completer<JourneyStepCompletionResult>();
        repo
          ..listCompleter = listGate
          ..detailCompleter = detailGate
          ..enrollCompleter = enrollGate
          ..completeStepCompleter = stepGate;

        final listNotifier = container.read(journeysListProvider.notifier);
        final detailNotifier = container.read(
          journeyDetailProvider('j-1').notifier,
        );
        final listRefreshFuture = listNotifier.refresh();
        final detailRefreshFuture = detailNotifier.refresh();
        final enrollFuture = detailNotifier.enroll();
        final stepFuture = detailNotifier.completeStep('s-2');

        // Switch account to B while Account A operations are in flight.
        activeUserId = 'user-b';
        repo
          ..listCompleter = null
          ..detailCompleter = null
          ..enrollCompleter = null
          ..completeStepCompleter = null
          ..journeys = const [summaryB]
          ..details['j-1'] = detailB;
        container.invalidate(meProvider);
        await container.read(meProvider.future);
        await container.read(journeysListProvider.future);
        await container.read(journeyDetailProvider('j-1').future);

        // Resolve stale Account A operations.
        listGate.complete(const [summaryA]);
        detailGate.complete(detailA);
        enrollGate.complete(
          const JourneyEnrollmentResult(enrolled: true, status: 'active'),
        );
        stepGate.complete(
          const JourneyStepCompletionResult(
            stepId: 's-2',
            completed: true,
            journeyCompleted: true,
            journeyStatus: 'completed',
            completedStepIds: ['s-1', 's-2'],
            completedStepsCount: 2,
          ),
        );
        await Future.wait([
          listRefreshFuture,
          detailRefreshFuture,
          enrollFuture,
          stepFuture,
        ]);

        final listAfter = container.read(journeysListProvider).value!;
        final detailAfter = container.read(journeyDetailProvider('j-1')).value!;
        expect(listAfter.single.title, 'Ruta B');
        expect(listAfter.single.enrolled, isFalse);
        expect(listAfter.single.completedStepsCount, 0);
        expect(detailAfter.title, 'Ruta B');
        expect(detailAfter.enrolled, isFalse);
        expect(detailAfter.completedStepIds, isEmpty);

        // User B must not be blocked from enrolling or completing s-2.
        final bEnroll = await container
            .read(journeyDetailProvider('j-1').notifier)
            .enroll();
        expect(bEnroll?.enrolled, isTrue);
      },
    );
  });
}
