import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('configuración nativa Android multimarca', () {
    final gradle = File('android/app/build.gradle').readAsStringSync();
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    test('define dimensiones brand y environment con ambos applicationId', () {
      expect(gradle, contains('flavorDimensions "brand", "environment"'));
      expect(gradle, contains('applicationId "mx.casatibet.app"'));
      expect(gradle, contains('applicationId "app.intronauts.mobile"'));
      expect(gradle, contains('"Casa Tíbet"'));
      expect(gradle, contains('"Intronauts"'));
      expect(gradle, contains('hostName: "casatibet.org.mx"'));
      expect(gradle, contains('hostName: "intronauts.app"'));
      expect(gradle, contains('appUrlScheme: "mx.casatibet.app"'));
      expect(gradle, contains('appUrlScheme: "app.intronauts.mobile"'));
    });

    test('aplica google-services solo de forma condicional', () {
      expect(
        gradle,
        contains("id 'com.google.gms.google-services' apply false"),
      );
      expect(gradle, contains("apply plugin: 'com.google.gms.google-services'"));
    });

    test('AndroidManifest usa placeholders de marca en lugar de Medito', () {
      expect(manifest, contains(r'android:scheme="${appUrlScheme}"'));
      expect(manifest, contains(r'android:host="${hostName}"'));
      expect(manifest, isNot(contains('android:scheme="org.meditofoundation"')));
      expect(manifest, isNot(contains('android:host="medito.app"')));
    });

    test('Kotlin lee el nombre y esquema desde recursos en lugar de texto fijo', () {
      final health = File(
        'android/app/src/main/kotlin/meditofoundation/medito/HealthConnectBridge.kt',
      ).readAsStringSync();
      final audio = File(
        'android/app/src/main/kotlin/meditofoundation/medito/AudioPlayerService.kt',
      ).readAsStringSync();
      final mainActivity = File(
        'android/app/src/main/kotlin/meditofoundation/medito/MainActivity.kt',
      ).readAsStringSync();

      expect(health, contains('R.string.app_name_override'));
      expect(health, isNot(contains('"Intronauts"')));
      expect(audio, contains('R.string.app_name_override'));
      expect(audio, isNot(contains('"Intronauts"')));
      expect(mainActivity, contains('R.string.app_name_override'));
      expect(mainActivity, isNot(contains('de Intronauts')));

      for (final widgetPath in [
        'android/app/src/main/kotlin/meditofoundation/medito/widget/UpNextWidget.kt',
        'android/app/src/main/kotlin/meditofoundation/medito/widget/MeditationWidget.kt',
        'android/app/src/main/kotlin/meditofoundation/medito/widget/ConsistencyWidget.kt',
        'android/app/src/main/kotlin/meditofoundation/medito/widget/TimerStartWidget.kt',
      ]) {
        final content = File(widgetPath).readAsStringSync();
        expect(
          content,
          isNot(contains('org.meditofoundation://')),
          reason: widgetPath,
        );
        expect(content, contains('R.string.app_url_scheme'), reason: widgetPath);
      }
    });
  });

  group('configuración nativa iOS multimarca', () {
    test('elimina Runner copy-Info.plist y declara permisos locales de voz para Yoga de los Sueños', () {
      expect(File('ios/Runner copy-Info.plist').existsSync(), isFalse);
      final infoPlist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(infoPlist, contains('NSMicrophoneUsageDescription'));
      expect(infoPlist, contains('NSSpeechRecognitionUsageDescription'));
      expect(infoPlist, contains(r'$(APP_DISPLAY_NAME)'));
      expect(infoPlist, contains(r'$(APP_URL_SCHEME)'));
      expect(infoPlist, contains(r'$(APP_GROUP_ID)'));
      expect(infoPlist, contains(r'$(FIREBASE_PLIST_NAME)'));
      expect(infoPlist, isNot(contains('org.meditofoundation')));
    });

    test('define xcconfig propios para Casa Tíbet e Intronauts y los enlaza', () {
      final ct = File('ios/Flutter/BrandCasaTibet.xcconfig').readAsStringSync();
      final intronauts = File(
        'ios/Flutter/BrandIntronauts.xcconfig',
      ).readAsStringSync();
      final debug = File('ios/Flutter/Debug.xcconfig').readAsStringSync();
      final release = File('ios/Flutter/Release.xcconfig').readAsStringSync();
      final widget = File('ios/Flutter/Widget.xcconfig').readAsStringSync();

      expect(ct, contains('APP_BUNDLE_ID = mx.casatibet.app'));
      expect(ct, contains('APP_WIDGET_BUNDLE_ID = mx.casatibet.app.widget'));
      expect(ct, contains('APP_GROUP_ID = group.mx.casatibet.app.widget'));
      expect(ct, contains('APP_DISPLAY_NAME = Casa Tíbet'));
      expect(ct, contains('APP_URL_SCHEME = mx.casatibet.app'));
      expect(ct, contains('FIREBASE_PLIST_NAME = GoogleService-Info-CasaTibet'));

      expect(intronauts, contains('APP_BUNDLE_ID = app.intronauts.mobile'));
      expect(
        intronauts,
        contains('APP_WIDGET_BUNDLE_ID = app.intronauts.mobile.widget'),
      );
      expect(
        intronauts,
        contains('APP_GROUP_ID = group.app.intronauts.mobile.widget'),
      );
      expect(intronauts, contains('APP_DISPLAY_NAME = Intronauts'));
      expect(intronauts, contains('APP_URL_SCHEME = app.intronauts.mobile'));
      expect(
        intronauts,
        contains('FIREBASE_PLIST_NAME = GoogleService-Info-Intronauts'),
      );

      expect(debug, contains('BrandActive.xcconfig'));
      expect(release, contains('BrandActive.xcconfig'));
      expect(widget, contains('BrandActive.xcconfig'));
    });

    test('entitlements de Release usan aps-environment=production y variables de marca', () {
      final releaseEntitlements = File(
        'ios/Runner/RunnerRelease.entitlements',
      ).readAsStringSync();
      final debugEntitlements = File(
        'ios/Runner/Runner.entitlements',
      ).readAsStringSync();
      final widgetEnt = File(
        'ios/MeditoWidget/MeditoWidgetExtension.entitlements',
      ).readAsStringSync();
      final widgetRelEnt = File(
        'ios/MeditoWidget/MeditoWidgetExtensionRelease.entitlements',
      ).readAsStringSync();

      expect(
        releaseEntitlements,
        contains('<key>aps-environment</key>\n\t<string>production</string>'),
      );
      expect(
        debugEntitlements,
        contains('<key>aps-environment</key>\n\t<string>development</string>'),
      );

      for (final text in [
        releaseEntitlements,
        debugEntitlements,
        widgetEnt,
        widgetRelEnt,
      ]) {
        expect(text, contains(r'$(APP_GROUP_ID)'));
        expect(text, isNot(contains('group.org.medito.widget')));
        expect(text, isNot(contains('org.meditofoundation')));
      }
    });

    test('project.pbxproj y Swift no conservan identificadores de Medito', () {
      final pbxproj = File(
        'ios/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync();
      expect(pbxproj, isNot(contains('Runner copy-Info.plist')));
      expect(pbxproj, isNot(contains('org.meditofoundation')));
      expect(pbxproj, contains(r'PRODUCT_BUNDLE_IDENTIFIER = "$(APP_BUNDLE_ID)";'));
      expect(
        pbxproj,
        contains(r'PRODUCT_BUNDLE_IDENTIFIER = "$(APP_WIDGET_BUNDLE_ID)";'),
      );
      expect(pbxproj, contains('CODE_SIGN_ENTITLEMENTS = Runner/RunnerRelease.entitlements;'));

      final appDelegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
      expect(appDelegate, contains('FIREBASE_PLIST_NAME'));
      expect(appDelegate, contains('Bundle.main.path(forResource:'));
      expect(appDelegate, contains('FirebaseApp.configure(options:'));
      expect(appDelegate, isNot(contains('FirebaseApp.configure()')));
      expect(appDelegate, isNot(contains('org.meditofoundation')));

      for (final swiftPath in [
        'ios/MeditoWidget/WidgetShared.swift',
        'ios/MeditoWidget/UpNextWidget.swift',
        'ios/MeditoWidget/ConsistencyWidget.swift',
        'ios/MeditoWidget/StreakWidget.swift',
      ]) {
        final content = File(swiftPath).readAsStringSync();
        expect(content, isNot(contains('group.org.medito.widget')), reason: swiftPath);
        expect(content, isNot(contains('org.meditofoundation')), reason: swiftPath);
      }
    });
  });
}
