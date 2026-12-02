import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

enum ShareOutcome { success, dismissed, unavailable }

Future<ShareOutcome> shareCard({
  required GlobalKey boundaryKey,
  required String fileStem,
  required Rect? origin,
  String? text,
}) => const ShareCardService().shareCard(
  boundaryKey: boundaryKey,
  fileStem: fileStem,
  origin: origin,
  text: text,
);

class ShareCardService {
  const ShareCardService({this.canShare});

  final bool Function()? canShare;
  static final _activePaths = <String>{};
  static int _lastMillis = 0;

  Future<ShareOutcome> shareCard({
    required GlobalKey boundaryKey,
    required String fileStem,
    required Rect? origin,
    String? text,
  }) async {
    if (canShare?.call() == false) return ShareOutcome.unavailable;
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || boundary.size.isEmpty) {
      return ShareOutcome.unavailable;
    }
    final image = await boundary.toImage(
      pixelRatio: (1080 / boundary.size.width).clamp(1.0, 4.0),
    );
    File? file;
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return ShareOutcome.unavailable;
      final temp = await getTemporaryDirectory();
      final folder = await Directory('${temp.path}/share_cards').create();
      await _cleanExpired(folder, DateTime.now());
      final millis = _lastMillis = math.max(
        _lastMillis + 1,
        DateTime.now().millisecondsSinceEpoch,
      );
      final stem = fileStem.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      file = File('${folder.path}/$stem-$millis.png');
      _activePaths.add(file.path);
      await file.writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      if (canShare?.call() == false) return ShareOutcome.unavailable;
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: text,
          sharePositionOrigin: origin,
        ),
      );
      return switch (result.status) {
        ShareResultStatus.success => ShareOutcome.success,
        ShareResultStatus.dismissed => ShareOutcome.dismissed,
        ShareResultStatus.unavailable => ShareOutcome.unavailable,
      };
    } finally {
      image.dispose();
      if (file != null) {
        await _delete(file);
        _activePaths.remove(file.path);
      }
    }
  }

  static Future<void> _cleanExpired(Directory folder, DateTime now) async {
    final cutoff = now.subtract(const Duration(hours: 1));
    // share_plus administra su propia copia.
    try {
      await for (final file in folder.list(followLinks: false)) {
        if (file is File &&
            file.path.endsWith('.png') &&
            !_activePaths.contains(file.path) &&
            (await file.lastModified()).isBefore(cutoff)) {
          await _delete(file);
        }
      }
    } on FileSystemException {
      // La limpieza es opcional si el sistema ya retiró un archivo.
    }
  }

  static Future<void> _delete(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // El siguiente intento volverá a limpiar los archivos vencidos.
    }
  }
}

Rect? shareButtonOrigin(GlobalKey key) {
  final box = key.currentContext?.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}
