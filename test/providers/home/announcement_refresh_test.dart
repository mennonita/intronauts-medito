import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/models/home/announcement/announcement_model.dart';
import 'package:medito/providers/home/announcement_provider.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/repositories/home/home_repository.dart';
import 'package:medito/services/network/http_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Client extends Fake implements HttpApiService {}

/// Lo que responde el servidor falso; vive fuera del repositorio porque el
/// proveedor del repositorio se puede recrear.
class _Server {
  AnnouncementModel? next;
  int calls = 0;

  /// Si no es `null`, la respuesta queda pendiente hasta completarla.
  Completer<AnnouncementModel?>? pending;
}

class _FakeHomeRepository extends HomeRepositoryImpl {
  _FakeHomeRepository(Ref ref, this.server)
    : super(ref: ref, client: _Client());

  final _Server server;

  @override
  Future<AnnouncementModel?> fetchLatestAnnouncement() async {
    server.calls++;
    final pending = server.pending;
    if (pending != null) return pending.future;
    return server.next;
  }
}

AnnouncementModel _announcement(String id, {DateTime? expiresAt}) =>
    AnnouncementModel(
      id: id,
      text: 'Retiro de fin de año',
      colorBackground: null,
      colorText: null,
      expiresAt: expiresAt?.toUtc().toIso8601String(),
    );

/// Lo que vería la sección de Inicio: el mismo `when` que usa
/// HomeAnnouncementSection (los datos previos se muestran durante un
/// refresco, no durante una recarga).
AnnouncementModel? _visible(AsyncValue<AnnouncementModel?> state) =>
    state.when(data: (a) => a, loading: () => null, error: (_, _) => null);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  final base = DateTime.utc(2026, 12, 2, 18);
  late DateTime now;
  late _Server repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    now = base;
    repository = _Server();
  });

  ProviderContainer makeContainer() => ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      announcementClockProvider.overrideWithValue(() => now),
      homeRepositoryProvider.overrideWith(
        (ref) => _FakeHomeRepository(ref, repository),
      ),
    ],
    retry: (_, _) => null,
  );

  test(
    'se oculta al llegar a expiresAt aunque el servidor lo siga mandando',
    () {
      fakeAsync((async) {
        final container = makeContainer();
        addTearDown(container.dispose);
        repository.next = _announcement(
          'a1',
          expiresAt: base.add(const Duration(minutes: 5)),
        );
        final sub = container.listen(
          fetchLatestAnnouncementProvider,
          (_, _) {},
        );
        async.elapse(Duration.zero);
        expect(sub.read().value?.id, 'a1');

        // Un instante antes de vencer sigue visible.
        now = base.add(const Duration(minutes: 4, seconds: 59));
        async.elapse(const Duration(minutes: 4, seconds: 59));
        expect(sub.read().value?.id, 'a1');

        now = base.add(const Duration(minutes: 5, seconds: 1));
        async.elapse(const Duration(seconds: 2));
        // Durante la recarga no se muestra el comunicado vencido…
        final state = sub.read();
        expect(state.isLoading ? null : state.value, isNull);
        async.elapse(Duration.zero);
        // …y tras recargar queda oculto.
        expect(sub.read().hasValue, isTrue);
        expect(sub.read().value, isNull);
      });
    },
  );

  test('un comunicado que ya venció no se muestra', () {
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      repository.next = _announcement(
        'viejo',
        expiresAt: base.subtract(const Duration(seconds: 1)),
      );
      final sub = container.listen(fetchLatestAnnouncementProvider, (_, _) {});
      async.elapse(Duration.zero);
      expect(sub.read().value, isNull);
    });
  });

  test('sin expiresAt se comporta como antes', () {
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      repository.next = _announcement('a1');
      final sub = container.listen(fetchLatestAnnouncementProvider, (_, _) {});
      async.elapse(Duration.zero);
      async.elapse(const Duration(days: 30));
      expect(sub.read().value?.id, 'a1');
      expect(repository.calls, 1);
    });
  });

  test('vuelve a pedir el comunicado al regresar la app al frente', () {
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      repository.next = _announcement('a1');
      final sub = container.listen(fetchLatestAnnouncementProvider, (_, _) {});
      async.elapse(Duration.zero);
      expect(repository.calls, 1);

      repository.next = _announcement('a2');
      container.read(appResumeCountProvider.notifier).markResumed();
      async.elapse(Duration.zero);
      expect(repository.calls, 2);
      expect(sub.read().value?.id, 'a2');
    });
  });

  test(
    'vuelve a pedirlo cuando Inicio vuelve a verse, no en otras pestañas',
    () {
      fakeAsync((async) {
        final container = makeContainer();
        addTearDown(container.dispose);
        repository.next = _announcement('a1');
        container.listen(fetchLatestAnnouncementProvider, (_, _) {});
        async.elapse(Duration.zero);
        expect(repository.calls, 1);

        final tabs = container.read(mainTabIndexProvider.notifier);
        tabs.select(1);
        async.elapse(Duration.zero);
        tabs.select(2);
        async.elapse(Duration.zero);
        expect(repository.calls, 1);

        tabs.select(kHomeTabIndex);
        async.elapse(Duration.zero);
        expect(repository.calls, 2);
      });
    },
  );

  test('al regresar con el comunicado ya vencido se oculta de inmediato', () {
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      repository.next = _announcement(
        'a1',
        expiresAt: base.add(const Duration(minutes: 1)),
      );
      final sub = container.listen(fetchLatestAnnouncementProvider, (_, _) {});
      async.elapse(Duration.zero);
      expect(sub.read().value?.id, 'a1');

      // En segundo plano el temporizador no corrió; el reloj sí avanzó.
      now = base.add(const Duration(hours: 1));
      container.read(appResumeCountProvider.notifier).markResumed();
      final state = sub.read();
      expect(state.isLoading ? null : state.value, isNull);
      async.elapse(Duration.zero);
      expect(sub.read().value, isNull);
    });
  });

  test('una recarga lenta que cruza expiresAt no deja visible el comunicado', () {
    fakeAsync((async) {
      final container = makeContainer();
      addTearDown(container.dispose);
      repository.next = _announcement(
        'a1',
        expiresAt: base.add(const Duration(minutes: 5)),
      );
      final sub = container.listen(fetchLatestAnnouncementProvider, (_, _) {});
      async.elapse(Duration.zero);
      expect(_visible(sub.read())?.id, 'a1');

      // Al volver a Inicio se pide de nuevo y la respuesta se queda colgada.
      repository.pending = Completer();
      final tabs = container.read(mainTabIndexProvider.notifier);
      tabs.select(1);
      tabs.select(kHomeTabIndex);
      async.elapse(Duration.zero);
      expect(repository.calls, 2);
      // Mientras tanto se sigue viendo el comunicado vigente.
      expect(_visible(sub.read())?.id, 'a1');

      now = base.add(const Duration(minutes: 5));
      async.elapse(const Duration(minutes: 5));
      expect(_visible(sub.read()), isNull);

      // La respuesta colgada llega tarde con el mismo comunicado: sigue oculto.
      repository.pending!.complete(repository.next);
      repository.pending = null;
      async.elapse(Duration.zero);
      expect(_visible(sub.read()), isNull);
    });
  });
}
