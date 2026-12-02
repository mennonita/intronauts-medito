import 'package:flutter/material.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/utils/logger.dart';

/// Abre [uri] en el navegador del sistema; si no se puede, avisa.
Future<void> openExternal(
  BuildContext context,
  ExternalUrlLauncher launcher,
  Uri uri,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final message = AppLocalizations.of(context)!.communityLinkError;
  var opened = false;
  try {
    opened = await launcher(uri);
  } catch (e) {
    AppLogger.w('COMMUNITY', 'Could not open external link: $e');
  }
  if (!opened) {
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }
}
