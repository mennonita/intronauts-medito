import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/social/live/server_clock.dart';
import 'package:medito/providers/social/live/social_sessions_provider.dart';
import 'package:medito/repositories/social/live/social_sessions_repository.dart';

import '../../../views/social/live/fake_social_sessions_repository.dart';

void main() {
  late FakeSocialSessionsRepository server;
  late ProviderContainer container;

  setUp(() {
    var monotonic = 0;
    server = FakeSocialSessionsRepository(
      clock: ServerClock(monotonicMs: () => monotonic += 10),
      serverStartMs: kSessionStart.millisecondsSinceEpoch - 600000,
    );
    container = ProviderContainer(
      overrides: [socialSessionsRepositoryProvider.overrideWithValue(server)],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
  });

  Future<void> load() async {
    container.listen(socialSessionsProvider, (_, _) {});
    await container.read(socialSessionsProvider.future);
  }

  test('un fallo pasajero conserva la lista', () async {
    await load();
    server.failures.add(const NetworkConnectionError());
    await container.read(socialSessionsProvider.notifier).refresh();
    expect(container.read(socialSessionsProvider).value, hasLength(1));
  });

  for (final code in ['banned', 'unauthorized']) {
    test('un rechazo `$code` borra la lista guardada (CM-2C-11)', () async {
      await load();
      server.failures.add(ApiRejectedError(statusCode: 403, code: code));
      await container.read(socialSessionsProvider.notifier).refresh();
      final state = container.read(socialSessionsProvider);
      // La pantalla dibuja el aviso, no la lista vieja.
      expect(
        state.when(
          data: (_) => 'lista',
          error: (_, _) => 'aviso',
          loading: () => 'cargando',
        ),
        'aviso',
      );
    });
  }
}
