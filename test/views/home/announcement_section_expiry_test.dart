import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/home/announcement/announcement_model.dart';
import 'package:medito/providers/home/announcement_provider.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/views/home/widgets/announcement/announcement_widget.dart';
import 'package:medito/views/community/news_detail_view.dart';
import 'package:medito/views/home/widgets/announcement/home_announcement_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final base = DateTime.utc(2026, 12, 2, 18);
  late DateTime now;

  setUp(() => now = base);

  AnnouncementModel announcement(DateTime? expiresAt) => AnnouncementModel(
    id: 'a1',
    text: 'Retiro de fin de año',
    colorBackground: null,
    colorText: null,
    expiresAt: expiresAt?.toIso8601String(),
  );

  /// El proveedor siempre entrega el mismo comunicado, como si una recarga
  /// todavía no hubiera terminado (datos viejos en pantalla). Así se prueba
  /// que la vista oculta lo vencido por su cuenta.
  Future<void> pumpSection(WidgetTester tester, AnnouncementModel stale) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          announcementClockProvider.overrideWithValue(() => now),
          fetchLatestAnnouncementProvider.overrideWith((ref) async => stale),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: HomeAnnouncementSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('se oculta al vencer aunque el proveedor siga entregándolo', (
    tester,
  ) async {
    await pumpSection(
      tester,
      announcement(base.add(const Duration(minutes: 5))),
    );
    expect(find.byType(AnnouncementWidget), findsOneWidget);

    now = base.add(const Duration(minutes: 5));
    await tester.pump(const Duration(minutes: 5));
    expect(find.byType(AnnouncementWidget), findsNothing);
  });

  testWidgets('al regresar a la app revisa el vencimiento', (tester) async {
    await pumpSection(tester, announcement(base.add(const Duration(hours: 1))));
    expect(find.byType(AnnouncementWidget), findsOneWidget);

    // En segundo plano el temporizador no corrió; el reloj sí avanzó.
    now = base.add(const Duration(hours: 2));
    ProviderScope.containerOf(
      tester.element(find.byType(HomeAnnouncementSection)),
    ).read(appResumeCountProvider.notifier).markResumed();
    await tester.pump();
    expect(find.byType(AnnouncementWidget), findsNothing);
  });

  testWidgets('sin expiresAt se sigue mostrando', (tester) async {
    await pumpSection(tester, announcement(null));
    await tester.pump(const Duration(days: 1));
    expect(find.byType(AnnouncementWidget), findsOneWidget);
  });

  testWidgets('tocar un comunicado abre su detalle', (tester) async {
    await pumpSection(
      tester,
      const AnnouncementModel(
        id: 'n1',
        text: 'Retiro de fin de año',
        colorBackground: null,
        colorText: null,
        title: 'Retiro de fin de año',
        body: 'Detalles del retiro.',
        publishedAt: '2026-12-01T18:00:00Z',
      ),
    );
    await tester.tap(find.byKey(const ValueKey('announcement_open_detail')));
    await tester.pumpAndSettle();
    expect(find.byType(NewsDetailView), findsOneWidget);
    expect(find.text('Detalles del retiro.'), findsOneWidget);
  });

  testWidgets('un aviso que no es comunicado no se abre', (tester) async {
    await pumpSection(tester, announcement(null));
    expect(
      find.byKey(const ValueKey('announcement_open_detail')),
      findsNothing,
    );
  });
}
