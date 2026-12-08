import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/bardo/bardo_entry.dart';
import 'package:medito/providers/bardo/bardo_provider.dart';
import 'package:medito/repositories/bardo/bardo_repository.dart';
import 'package:medito/views/end_screen/bardo_dedication_card.dart';

const _locale = Locale('es');
final _l10n = lookupAppLocalizations(_locale);

class _FakeBardoRepository implements BardoRepository {
  _FakeBardoRepository({
    List<BardoEntry>? entries,
    this.failDedicate = false,
  }) : entries = List<BardoEntry>.of(entries ?? const []);

  final List<BardoEntry> entries;
  bool failDedicate;
  final List<({String entryId, String? sessionId, String? note})> dedications =
      [];

  @override
  Future<List<BardoEntry>> fetchEntries({DateTime? now}) async =>
      List<BardoEntry>.of(entries);

  @override
  Future<BardoEntry> createEntry(
    CreateBardoEntryInput input, {
    DateTime? now,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<BardoEntry> updateEntry(
    String id,
    UpdateBardoEntryInput input, {
    DateTime? now,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<BardoDedicationResult> dedicateMerit({
    required String entryId,
    String? sessionId,
    String? note,
    DateTime? now,
  }) async {
    dedications.add((entryId: entryId, sessionId: sessionId, note: note));
    if (failDedicate) {
      throw Exception('sin conexión');
    }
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

Future<void> _pumpCard(
  WidgetTester tester, {
  required _FakeBardoRepository repository,
  required DateTime now,
  String? sessionId,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bardoRepositoryProvider.overrideWithValue(repository),
        bardoClockProvider.overrideWithValue(() => now),
      ],
      child: MaterialApp(
        locale: _locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BardoDedicationCard(sessionId: sessionId),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final fixedNow = DateTime.parse('2026-11-10T18:00:00.000Z');

  testWidgets('se oculta sin espacio cuando no hay plegarias activas', (
    tester,
  ) async {
    final repository = _FakeBardoRepository(entries: const []);
    await _pumpCard(
      tester,
      repository: repository,
      now: fixedNow,
      sessionId: 'session-empty',
    );

    expect(find.byKey(const ValueKey('bardo_dedication_card')), findsNothing);
    expect(find.text(_l10n.bardoEndScreenTitle), findsNothing);
    expect(tester.getSize(find.byType(BardoDedicationCard)), Size.zero);
  });

  testWidgets('se oculta cuando solo hay plegarias archivadas (día > 52)', (
    tester,
  ) async {
    final repository = _FakeBardoRepository(
      entries: const [
        BardoEntry(
          id: 'archived-1',
          subjectKind: BardoSubjectKind.person,
          subjectName: 'Jorge Salazar',
          deathDate: '2026-09-01',
          deathTime: '09:00',
          timezone: 'America/Mexico_City',
          meritCount: 40,
        ),
      ],
    );
    await _pumpCard(
      tester,
      repository: repository,
      now: fixedNow,
      sessionId: 'session-archived',
    );

    expect(find.byKey(const ValueKey('bardo_dedication_card')), findsNothing);
    expect(tester.getSize(find.byType(BardoDedicationCard)), Size.zero);
  });

  testWidgets(
    'dedicar en 1 toque envía sessionId una sola vez y actualiza el conteo tranquilo',
    (tester) async {
      final repository = _FakeBardoRepository(
        entries: const [
          BardoEntry(
            id: 'bardo-1',
            subjectKind: BardoSubjectKind.person,
            subjectName: 'María del Carmen',
            deathDate: '2026-11-01',
            deathTime: '09:00',
            timezone: 'America/Mexico_City',
            meritCount: 11,
          ),
        ],
      );

      await _pumpCard(
        tester,
        repository: repository,
        now: fixedNow,
        sessionId: 'session-abc-123',
      );

      expect(
        find.byKey(const ValueKey('bardo_dedication_card')),
        findsOneWidget,
      );
      expect(find.text(_l10n.bardoEndScreenTitle), findsOneWidget);
      expect(find.text('María del Carmen'), findsOneWidget);
      expect(find.text(_l10n.bardoMeritCount(11)), findsOneWidget);

      final button = find.byKey(const ValueKey('bardo_end_dedicate_bardo-1'));
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(repository.dedications, hasLength(1));
      expect(repository.dedications.single.entryId, 'bardo-1');
      expect(repository.dedications.single.sessionId, 'session-abc-123');
      expect(find.text(_l10n.bardoMeritCount(12)), findsOneWidget);
      expect(find.text(_l10n.bardoDedicatedDone), findsOneWidget);

      // Segundo toque no dispara una segunda llamada.
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(repository.dedications, hasLength(1));
    },
  );

  testWidgets('revierte el conteo optimista si el servidor falla', (
    tester,
  ) async {
    final repository = _FakeBardoRepository(
      entries: const [
        BardoEntry(
          id: 'bardo-err',
          subjectKind: BardoSubjectKind.pet,
          subjectName: 'Luna',
          deathDate: '2026-11-09',
          deathTime: '10:00',
          timezone: 'America/Mexico_City',
          meritCount: 3,
        ),
      ],
      failDedicate: true,
    );

    await _pumpCard(
      tester,
      repository: repository,
      now: fixedNow,
      sessionId: 'session-fail',
    );

    await tester.tap(
      find.byKey(const ValueKey('bardo_end_dedicate_bardo-err')),
    );
    await tester.pumpAndSettle();

    expect(repository.dedications, hasLength(1));
    expect(find.text(_l10n.bardoMeritCount(3)), findsOneWidget);
    expect(find.text(_l10n.bardoDedicateButton), findsOneWidget);
  });
}
