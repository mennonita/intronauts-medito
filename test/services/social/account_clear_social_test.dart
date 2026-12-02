// CM-36: borrar la cuenta borra lo social antes de cerrar la sesión local.
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/http/http_constants.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/repositories/auth/auth_repository.dart';
import 'package:medito/services/account/account_service.dart';
import 'package:medito/services/account/playback_account.dart';
import 'package:medito/utils/health_sync_queue.dart';
import 'package:medito/utils/stats_manager.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../stats_service_test.mocks.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.order);

  final List<String> order;

  @override
  Future<void> signOutLocally() async => order.add('signOutLocally');

  @override
  Future<bool> signOut() async {
    order.add('signOut');
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeStatsManager implements StatsManager {
  @override
  Future<void> clearAllStats({bool preservePending = false}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUp(() {
    PlaybackAccount.resetForTesting();
    PlaybackAccount.bindsNatively = false;
    HealthSyncQueue.resetForTesting();
    addTearDown(PlaybackAccount.resetForTesting);
    addTearDown(HealthSyncQueue.resetForTesting);
  });

  test('eliminar la cuenta borra lo social antes de cerrar sesión', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferenceConstants.userId: 'client-id',
      SharedPreferenceConstants.socialPendingItems: '[]',
    });
    final prefs = await SharedPreferences.getInstance();
    final order = <String>[];
    final http = MockHttpApiService();
    when(
      http.deleteRequest(HTTPConstants.me, body: anyNamed('body')),
    ).thenAnswer((_) async => {'deleted': true});

    final service = AccountService(
      httpApiService: http,
      authRepository: _FakeAuthRepository(order),
      preferences: prefs,
      statsManager: _FakeStatsManager(),
      clearPlayback: () async {},
      clearSocial: () async {
        order.add('clearSocial');
        await prefs.remove(SharedPreferenceConstants.socialPendingItems);
      },
      retryDelay: Duration.zero,
    );

    await service.deleteAccount(reason: DeleteAccountReason.switchingApp);

    expect(order, ['clearSocial', 'signOutLocally']);
    expect(
      prefs.containsKey(SharedPreferenceConstants.socialPendingItems),
      isFalse,
    );
  });

  test('CM-64: cerrar sesión borra lo social antes de salir', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferenceConstants.userId: 'client-id',
      SharedPreferenceConstants.socialPendingItems: '[]',
    });
    final prefs = await SharedPreferences.getInstance();
    final order = <String>[];
    final service = AccountService(
      httpApiService: MockHttpApiService(),
      authRepository: _FakeAuthRepository(order),
      preferences: prefs,
      statsManager: _FakeStatsManager(),
      clearMantraCounter: () async {},
      clearHealthQueue: () async {},
      holdHealthSync: () => () {},
      clearSocial: () async {
        order.add('clearSocial');
        await prefs.remove(SharedPreferenceConstants.socialPendingItems);
      },
      retryDelay: Duration.zero,
    );

    await service.signOut();

    expect(order, ['clearSocial', 'signOut']);
    expect(
      prefs.containsKey(SharedPreferenceConstants.socialPendingItems),
      isFalse,
    );
  });
}
