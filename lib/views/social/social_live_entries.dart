import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Entradas a las secciones en vivo: grupos con chat y «Meditar juntos».
///
/// Por ahora son marcadores; la ola 2C (`lib/**/social/live/**`) los
/// reemplaza con el chat y la sala sin cambiar estas firmas. El centro de
/// comunidad ya pasa los grupos por la puerta del nombre; «Meditar juntos»
/// no la necesita.
abstract final class SocialLiveEntries {
  /// Lista de grupos (ya registrado y no expulsado).
  static Widget groupsPage() => const _ComingSoonPage(groups: true);

  /// Lista de sesiones de «Meditar juntos».
  static Widget sessionsPage() => const _ComingSoonPage(groups: false);

  /// Subtítulo de «Meditar juntos» con la próxima sesión; `null` = el
  /// subtítulo general.
  static Widget? sessionsSubtitle(BuildContext context, WidgetRef ref) => null;
}

class _ComingSoonPage extends StatelessWidget {
  const _ComingSoonPage({required this.groups});

  final bool groups;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(groups ? l10n.socialGroupsTitle : l10n.socialSessionsTitle),
      ),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(padding24),
            child: Text(
              l10n.socialComingSoon,
              key: const ValueKey('social_live_coming_soon'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
