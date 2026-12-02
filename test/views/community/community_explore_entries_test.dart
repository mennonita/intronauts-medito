import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/models/community/community_features.dart';
import 'package:medito/views/community/community_explore_entries.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'fake_community_repository.dart';

const _entryKeys = [
  'community_entry_calendar',
  'community_entry_news',
  'community_entry_texts',
  'community_entry_donate',
];

void main() {
  const allOn = CommunityFeatures(
    sanghas: true,
    events: true,
    announcements: true,
    texts: true,
    donations: true,
    donationUrl: 'https://example.org/donar-casa-tibet-prueba',
  );

  Future<void> pump(
    WidgetTester tester,
    FakeCommunityRepository repository, {
    List<Uri>? launched,
    Map<String, Object> prefs = const {},
  }) async {
    await tester.pumpWidget(
      await communityTestApp(
        repository: repository,
        launched: launched,
        prefs: prefs,
        child: const Scaffold(
          body: Column(
            mainAxisSize: MainAxisSize.min,
            children: [CommunityExploreEntries()],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectNoEntries(WidgetTester tester) {
    for (final key in _entryKeys) {
      expect(find.byKey(ValueKey(key)), findsNothing);
    }
    expect(tester.getSize(find.byType(CommunityExploreEntries)), Size.zero);
  }

  testWidgets('con todo apagado (Intronauts) no aparece nada', (tester) async {
    final repository = FakeCommunityRepository();
    await pump(tester, repository);
    expect(repository.featuresCalls, 1);
    expectNoEntries(tester);
  });

  testWidgets('si /features falla todo queda apagado, aunque hubiera caché', (
    tester,
  ) async {
    final repository = FakeCommunityRepository()
      ..featuresError = Exception('404');
    await pump(
      tester,
      repository,
      prefs: {
        SharedPreferenceConstants.communityFeaturesCache: jsonEncode(
          allOn.toJson(),
        ),
      },
    );
    expectNoEntries(tester);
  });

  testWidgets('cada acceso aparece solo con su bandera', (tester) async {
    final repository = FakeCommunityRepository()
      ..features = const CommunityFeatures(texts: true);
    await pump(tester, repository);
    expect(find.byKey(const ValueKey('community_entry_texts')), findsOneWidget);
    expect(find.text('Textos y oraciones'), findsOneWidget);
    for (final key in _entryKeys.where((k) => k != 'community_entry_texts')) {
      expect(find.byKey(ValueKey(key)), findsNothing);
    }
  });

  testWidgets('Donar aparece solo con donationUrl y la abre fuera de la app', (
    tester,
  ) async {
    final launched = <Uri>[];
    final repository = FakeCommunityRepository()..features = allOn;
    await pump(tester, repository, launched: launched);
    for (final key in _entryKeys) {
      expect(find.byKey(ValueKey(key)), findsOneWidget);
    }
    expect(find.text('Gracias por tu donativo.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('community_entry_donate')));
    await tester.pumpAndSettle();
    expect(launched, [
      Uri.parse('https://example.org/donar-casa-tibet-prueba'),
    ]);
  });

  testWidgets('donations sin donationUrl no muestra Donar', (tester) async {
    final repository = FakeCommunityRepository()
      ..features = const CommunityFeatures(events: true, donations: true);
    await pump(tester, repository);
    expect(find.byKey(const ValueKey('community_entry_donate')), findsNothing);
    expect(
      find.byKey(const ValueKey('community_entry_calendar')),
      findsOneWidget,
    );
  });

  testWidgets('arranca con la caché y guarda la respuesta nueva', (
    tester,
  ) async {
    final repository = FakeCommunityRepository()
      ..features = const CommunityFeatures(announcements: true);
    await pump(
      tester,
      repository,
      prefs: {
        SharedPreferenceConstants.communityFeaturesCache: jsonEncode(
          const CommunityFeatures(texts: true).toJson(),
        ),
      },
    );
    expect(find.byKey(const ValueKey('community_entry_news')), findsOneWidget);
    expect(find.byKey(const ValueKey('community_entry_texts')), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    final cached = jsonDecode(
      prefs.getString(SharedPreferenceConstants.communityFeaturesCache)!,
    );
    expect(cached['announcements'], isTrue);
    expect(cached['texts'], isFalse);
  });
}
