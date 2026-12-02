import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/views/social/live/social_groups_view.dart';
import 'package:medito/views/social/live/social_sessions_view.dart';

/// Entradas a las secciones en vivo: grupos con chat y «Meditar juntos»
/// (`lib/**/social/live/**`). El centro de comunidad ya pasa los grupos por
/// la puerta del nombre; «Meditar juntos» no la necesita.
abstract final class SocialLiveEntries {
  /// Lista de grupos (ya registrado y no expulsado).
  static Widget groupsPage() => const SocialGroupsView();

  /// Lista de sesiones de «Meditar juntos».
  static Widget sessionsPage() => const SocialSessionsView();

  /// Subtítulo de «Meditar juntos» cuando hay una sesión con la sala abierta
  /// o en curso; `null` = el subtítulo general.
  static Widget? sessionsSubtitle(BuildContext context, WidgetRef ref) {
    final live = ref.watch(
      socialProfileProvider.select((profile) => profile.value?.liveSession),
    );
    if (live == null || !live.isLobbyOrLive) return null;
    final l10n = AppLocalizations.of(context)!;
    return Column(
      key: const ValueKey('social_hub_sessions_live'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(live.title),
        Text(
          live.phase == 'live'
              ? l10n.socialLiveSessionPhaseLive
              : l10n.socialLiveSessionPhaseLobby,
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ],
    );
  }
}
