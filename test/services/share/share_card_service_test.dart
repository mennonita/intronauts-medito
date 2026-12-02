import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medito/services/share/share_card_service.dart';

void main() {
  testWidgets('genera PNG a 1080, limpia archivos vencidos y borra su copia', (
    tester,
  ) async {
    final temp = Directory.systemTemp.createTempSync('share-card-test-');
    addTearDown(() => temp.deleteSync(recursive: true));
    final now = DateTime.now();
    final expired = File('${temp.path}/share_cards/expired.png')
      ..createSync(recursive: true)
      ..setLastModifiedSync(now.subtract(const Duration(minutes: 61)));
    final fresh = File('${temp.path}/share_cards/fresh.png')..createSync();
    final pluginFile = File('${temp.path}/share_plus/plugin.png')
      ..createSync(recursive: true)
      ..setLastModifiedSync(now.subtract(const Duration(hours: 2)));
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathChannel, (_) async => temp.path);
    addTearDown(() => messenger.setMockMethodCallHandler(pathChannel, null));
    final posted = <File>[];
    messenger.setMockMethodCallHandler(shareChannel, (call) async {
      final args = call.arguments as Map<Object?, Object?>;
      final file = File((args['paths'] as List).single as String);
      posted.add(file);
      expect(file.parent.path, '${temp.path}/share_cards');
      final bytes = file.readAsBytesSync();
      final png = ByteData.sublistView(bytes);
      expect(png.getUint32(0), 0x89504e47);
      expect(png.getUint32(16), 1080);
      expect(png.getUint32(20), 1920);
      expect(args['mimeTypes'], ['image/png']);
      expect(args['originX'], 12.0);
      expect(args['text'], 'Intronauts');
      expect(expired.existsSync(), isFalse);
      expect(fresh.existsSync(), isTrue);
      expect(pluginFile.existsSync(), isTrue);
      return posted.length == 1 ? 'completed' : '';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(shareChannel, null));

    final key = GlobalKey();
    tester.view.physicalSize = const Size(800, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: const SizedBox(
              width: 360,
              height: 640,
              child: ColoredBox(color: Colors.blue),
            ),
          ),
        ),
      ),
    );

    Future<ShareOutcome> share() => shareCard(
      boundaryKey: key,
      fileStem: 'story',
      origin: const Rect.fromLTWH(12, 24, 40, 40),
      text: 'Intronauts',
    );
    await tester.runAsync(() async {
      expect(await share(), ShareOutcome.success);
      expect(await share(), ShareOutcome.dismissed);
      expect(posted.map((file) => file.path).toSet(), hasLength(2));
      expect(posted.every((file) => !file.existsSync()), isTrue);

      var checks = 0;
      expect(
        await ShareCardService(
          canShare: () => checks++ == 0,
        ).shareCard(boundaryKey: key, fileStem: 'story', origin: null),
        ShareOutcome.unavailable,
      );
      expect(posted, hasLength(2));
      expect(fresh.parent.listSync(), hasLength(1));
    });
  });
}
