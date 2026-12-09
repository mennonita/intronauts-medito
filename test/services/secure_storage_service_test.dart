import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/services/secure_storage_service.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../firebase_mock.dart'; // Go up one directory

class MockSecureStorage extends Mock implements SecureStorage {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

void main() async {
  // Make main async
  // Firebase testing setup
  setupFirebaseAuthMocks(); // Should resolve now
  await Firebase.initializeApp();

  // Add Flutter test binding initialization
  TestWidgetsFlutterBinding.ensureInitialized();

  // Set up the method channel mocking for FlutterSecureStorage
  const secureStorageChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );
  final log = <MethodCall>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(secureStorageChannel, (
        MethodCall methodCall,
      ) async {
        log.add(methodCall);
        switch (methodCall.method) {
          case 'read':
            return null;
          case 'write':
          case 'delete':
            return null;
          default:
            return null;
        }
      });

  late SecureStorageService secureStorageService;
  late MockSecureStorage mockSecureStorage;

  setUp(() {
    mockSecureStorage = MockSecureStorage();

    // Inject mock SharedPreferences instance
    SharedPreferences.setMockInitialValues({});

    secureStorageService = SecureStorageService(storage: mockSecureStorage);
  });

  group('SecureStorageService', () {
    test(
      'clearUserEmail removes the prefs copy even if the keystore delete throws',
      () async {
        SharedPreferences.setMockInitialValues({
          SecureStorageService.userEmailPrefsKey: 'gone@example.com',
        });
        when(
          () => mockSecureStorage.delete(key: any(named: 'key')),
        ).thenThrow(PlatformException(code: 'keystore-broken'));

        await secureStorageService.clearUserEmail();

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(SecureStorageService.userEmailPrefsKey), isNull);
        expect(await secureStorageService.getUserEmail(), isNull);
      },
    );

    const testToken = 'test-refresh-token';
    const testKey = 'medito_refresh_token';
    const backupTestKey = 'medito_backup_refresh_token';

    test(
      'getRefreshToken retrieves from secure storage first, ignoring SharedPreferences',
      () async {
        // Setup: Both storages have a token. Secure storage should be prioritized.
        SharedPreferences.setMockInitialValues({
          backupTestKey: 'some-other-token',
        });

        // Mock secure storage to return the main test token
        when(
          () => mockSecureStorage.read(key: testKey),
        ).thenAnswer((_) async => testToken);

        final result = await secureStorageService.getRefreshToken();

        expect(result, equals(testToken));
        // Verify secure storage WAS called and its value was used.
        verify(() => mockSecureStorage.read(key: testKey)).called(1);
      },
    );

    test(
      'getRefreshToken retrieves from SharedPreferences fallback if secure storage is empty',
      () async {
        SharedPreferences.setMockInitialValues({});
        when(
          () => mockSecureStorage.read(key: testKey),
        ).thenAnswer((_) async => testToken);

        final result = await secureStorageService.getRefreshToken();

        expect(result, equals(testToken));
        verify(() => mockSecureStorage.read(key: testKey)).called(1);
      },
    );

    test('clearRefreshToken deletes from both storages', () async {
      SharedPreferences.setMockInitialValues({
        backupTestKey: 'some_encrypted_token',
      });
      when(
        () => mockSecureStorage.delete(key: testKey),
      ).thenAnswer((_) async {});

      await secureStorageService.clearRefreshToken();

      verify(() => mockSecureStorage.delete(key: testKey)).called(1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(backupTestKey), isFalse);
    });

    group('getRefreshToken fallback logic', () {
      test(
        'retrieves plain text token from SharedPreferences when secure storage is empty',
        () async {
          // Setup: Secure storage empty, SharedPreferences has plain text token
          SharedPreferences.setMockInitialValues({backupTestKey: testToken});
          when(
            () => mockSecureStorage.read(key: testKey),
          ).thenAnswer((_) async => null);

          // Action
          final result = await secureStorageService.getRefreshToken();

          // Verify
          expect(result, equals(testToken));
          verify(
            () => mockSecureStorage.read(key: testKey),
          ).called(1); // Should check secure storage first
        },
      );

      test(
        'retrieves and decrypts token from SharedPreferences for backward compatibility',
        () async {
          // Setup: Secure storage empty, SharedPreferences has encrypted token
          final tempService = SecureStorageService();
          final encryptedToken = tempService.encryptToken(testToken);
          SharedPreferences.setMockInitialValues({
            backupTestKey: encryptedToken,
          });
          when(
            () => mockSecureStorage.read(key: testKey),
          ).thenAnswer((_) async => null);

          // Action
          final result = await secureStorageService.getRefreshToken();

          // Verify
          expect(result, equals(testToken));
          verify(() => mockSecureStorage.read(key: testKey)).called(1);
        },
      );

      test(
        'returns null and clears if token from SharedPreferences is corrupted',
        () async {
          // Setup: Secure storage empty, SharedPreferences has corrupted token
          const corruptedToken = 'this-is-a-bad-token-\u0000';
          SharedPreferences.setMockInitialValues({
            backupTestKey: corruptedToken,
          });
          when(
            () => mockSecureStorage.read(key: testKey),
          ).thenAnswer((_) async => null);
          // Mock the clear operation, as it will be called on the primary storage too
          when(
            () => mockSecureStorage.delete(key: testKey),
          ).thenAnswer((_) async {});

          // Action
          final result = await secureStorageService.getRefreshToken();

          // Verify
          expect(result, isNull);
          verify(() => mockSecureStorage.read(key: testKey)).called(1);
          // Verify that the clear function was called on secure storage
          verify(() => mockSecureStorage.delete(key: testKey)).called(1);
          // Verify that the corrupted token was cleared from the backup
          final prefs = await SharedPreferences.getInstance();
          expect(prefs.containsKey(backupTestKey), isFalse);
        },
      );
    });

    // --- New Tests for Error Handling ---

    test(
      'getRefreshToken returns null if primary storage fails and backup is empty',
      () async {
        // Setup: SharedPreferences empty, SecureStorage read throws
        SharedPreferences.setMockInitialValues({});
        final exception = PlatformException(code: 'read_failed');
        when(
          () => mockSecureStorage.read(key: any(named: 'key')),
        ).thenThrow(exception);

        // Action
        final result = await secureStorageService.getRefreshToken();

        // Assert
        expect(result, isNull);
        verify(() => mockSecureStorage.read(key: testKey)).called(1);
      },
    );

    test(
      'getRefreshToken retrieves from backup when primary storage throws an error',
      () async {
        // Setup: SharedPreferences has a valid token, SecureStorage read throws
        SharedPreferences.setMockInitialValues({backupTestKey: testToken});
        final exception = PlatformException(code: 'read_failed');
        when(
          () => mockSecureStorage.read(key: any(named: 'key')),
        ).thenThrow(exception);

        // Action
        final result = await secureStorageService.getRefreshToken(
          logFailureToFirebase: false,
        );

        // Assert
        expect(result, equals(testToken));
        verify(() => mockSecureStorage.read(key: testKey)).called(1);
      },
    );

    test(
      'getRefreshToken returns null when token not found and isLoggedIn is true',
      () async {
        // Setup: Both storages return null, isLoggedIn is true
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.isLoggedIn: true,
        });
        when(
          () => mockSecureStorage.read(key: testKey),
        ).thenAnswer((_) async => null);

        // Action
        final result = await secureStorageService.getRefreshToken(
          logFailureToFirebase: false,
        );

        // Verify
        expect(result, isNull);
        verify(() => mockSecureStorage.read(key: testKey)).called(1);
      },
    );

    test(
      'getRefreshToken returns null when token not found and isLoggedIn is false',
      () async {
        // Setup: Both storages return null, isLoggedIn is false
        SharedPreferences.setMockInitialValues({
          SharedPreferenceConstants.isLoggedIn: false,
        });
        when(
          () => mockSecureStorage.read(key: testKey),
        ).thenAnswer((_) async => null);

        // Action
        final result = await secureStorageService.getRefreshToken();

        // Verify
        expect(result, isNull);
        verify(() => mockSecureStorage.read(key: testKey)).called(1);
      },
    );

    test(
      'AUTH-01: retrying storeRefreshToken from an older session aborts on epoch change and never overwrites recovered refresh token',
      () async {
        var sessionEpoch = 1;
        String? primaryStored;
        final firstAttemptFailed = Completer<void>();
        final writeAttempts = <String>[];

        when(
          () => mockSecureStorage.write(
            key: testKey,
            value: any(named: 'value'),
          ),
        ).thenAnswer((inv) async {
          final value = inv.namedArguments[#value] as String;
          writeAttempts.add(value);
          if (value == 'old-session-refresh-token' && writeAttempts.length == 1) {
            if (!firstAttemptFailed.isCompleted) {
              firstAttemptFailed.complete();
            }
            // Triggers internal iOS -25308 retry backoff inside SecureStorageService.
            throw PlatformException(
              code: '-25308',
              message: 'User interaction is not allowed',
            );
          }
          primaryStored = value;
        });

        // Old session starts storing refresh token and enters retry backoff.
        final staleStore = secureStorageService.storeRefreshToken(
          'old-session-refresh-token',
          expectedEpoch: 1,
          currentEpoch: () => sessionEpoch,
        );
        await firstAttemptFailed.future;

        // Recovery rotates session epoch and stores the new refresh token.
        sessionEpoch = 2;
        final recoveredStore = secureStorageService.storeRefreshToken(
          'recovered-new-refresh-token',
          expectedEpoch: 2,
          currentEpoch: () => sessionEpoch,
        );

        await expectLater(staleStore, throwsA(isA<UnauthorizedError>()));
        await recoveredStore;

        // Old session never retried after epoch bumped; recovered token wins in BOTH storages.
        expect(primaryStored, 'recovered-new-refresh-token');
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(backupTestKey), 'recovered-new-refresh-token');
        expect(writeAttempts, [
          'old-session-refresh-token',
          'recovered-new-refresh-token',
        ]);
      },
    );

    test(
      'AUTH-01: delayed in-flight storeRefreshToken from an older session is serialized and never overwrites recovered refresh token',
      () async {
        var sessionEpoch = 1;
        String? primaryStored;
        final oldWriteStarted = Completer<void>();
        final releaseOldWrite = Completer<void>();

        when(
          () => mockSecureStorage.write(
            key: testKey,
            value: any(named: 'value'),
          ),
        ).thenAnswer((inv) async {
          final value = inv.namedArguments[#value] as String;
          if (value == 'old-delayed-refresh-token') {
            if (!oldWriteStarted.isCompleted) oldWriteStarted.complete();
            await releaseOldWrite.future;
          }
          primaryStored = value;
        });

        // Old session's primary write hangs in flight.
        final staleStore = secureStorageService.storeRefreshToken(
          'old-delayed-refresh-token',
          expectedEpoch: 1,
          currentEpoch: () => sessionEpoch,
        );
        await oldWriteStarted.future;

        // Recovery bumps epoch and writes recovered refresh token while old write is still pending.
        sessionEpoch = 2;
        final recoveredStore = secureStorageService.storeRefreshToken(
          'recovered-serialized-token',
          expectedEpoch: 2,
          currentEpoch: () => sessionEpoch,
        );

        // Release old write -> aborts before backup write, then serialized recovered write overwrites both.
        releaseOldWrite.complete();
        await expectLater(staleStore, throwsA(isA<UnauthorizedError>()));
        await recoveredStore;

        expect(primaryStored, 'recovered-serialized-token');
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(backupTestKey), 'recovered-serialized-token');
      },
    );

    test(
      'AUTH-01: backup refresh-token restore is serialized through _enqueueTokenOp and never overwrites a newer recovered refresh token when session epoch advances',
      () async {
        var sessionEpoch = 1;
        String? primaryStored;
        final readStarted = Completer<void>();
        final releasePrimaryReadFailure = Completer<void>();
        final writeAttempts = <String>[];

        SharedPreferences.setMockInitialValues({
          backupTestKey: 'old-session-backup-refresh-token',
        });

        when(() => mockSecureStorage.read(key: testKey)).thenAnswer((_) async {
          if (!readStarted.isCompleted) readStarted.complete();
          await releasePrimaryReadFailure.future;
          throw PlatformException(code: 'read_failed');
        });
        when(
          () => mockSecureStorage.write(
            key: testKey,
            value: any(named: 'value'),
          ),
        ).thenAnswer((inv) async {
          final value = inv.namedArguments[#value] as String;
          writeAttempts.add(value);
          primaryStored = value;
        });

        // Old session starts getRefreshToken; primary read hangs then fails -> falls back to backup.
        final staleRead = secureStorageService.getRefreshToken(
          logFailureToFirebase: false,
          expectedEpoch: 1,
          currentEpoch: () => sessionEpoch,
        );
        await readStarted.future;

        // Recovery rotates epoch and persists the newer refresh token.
        sessionEpoch = 2;
        await secureStorageService.storeRefreshToken(
          'newer-recovered-refresh-token',
          expectedEpoch: 2,
          currentEpoch: () => sessionEpoch,
        );

        // Now old primary read fails and attempts backup restore -> MUST abort and NEVER overwrite!
        releasePrimaryReadFailure.complete();
        await staleRead;

        expect(primaryStored, 'newer-recovered-refresh-token');
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(backupTestKey), 'newer-recovered-refresh-token');
        expect(writeAttempts, ['newer-recovered-refresh-token']);
      },
    );
  });
}
