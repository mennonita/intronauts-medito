import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/live/social_session_models.dart';
import 'package:medito/providers/social/live/server_clock_provider.dart';
import 'package:medito/providers/social/live/social_sessions_provider.dart';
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

  /// Subtítulo de «Meditar juntos» con la próxima sesión (o la que está en
  /// curso); `null` = el subtítulo general (CM-2C-23).
  static Widget? sessionsSubtitle(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final sessions = ref.watch(socialSessionsProvider).value;
    final nowMs = ref.watch(serverClockProvider).nowMs();
    final next = sessions == null ? null : nextSocialSession(sessions, nowMs);
    if (next != null) {
      final phase = next.phaseAt(nowMs);
      return _subtitle(context, next.title, switch (phase) {
        SocialSessionPhase.live => l10n.socialLiveSessionPhaseLive,
        SocialSessionPhase.lobby => l10n.socialLiveSessionPhaseLobby,
        _ => formatSessionStart(context, next.startsAt),
      });
    }
    // Mientras llega la lista, la sesión abierta que trae el perfil.
    final live = ref.watch(
      socialProfileProvider.select((profile) => profile.value?.liveSession),
    );
    if (live == null || !live.isLobbyOrLive) return null;
    return _subtitle(
      context,
      live.title,
      live.phase == 'live'
          ? l10n.socialLiveSessionPhaseLive
          : l10n.socialLiveSessionPhaseLobby,
    );
  }

  static Widget _subtitle(BuildContext context, String title, String detail) =>
      Column(
        key: const ValueKey('social_hub_sessions_live'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title),
          Text(detail, style: Theme.of(context).textTheme.labelLarge),
        ],
      );
}

/// La sesión en curso o la próxima por empezar, sin canceladas ni
/// terminadas.
SocialSession? nextSocialSession(List<SocialSession> sessions, int? nowMs) {
  SocialSession? best;
  for (final session in sessions) {
    if (session.cancelled) continue;
    if (session.phaseAt(nowMs) == SocialSessionPhase.ended) continue;
    if (best == null || session.startMs < best.startMs) best = session;
  }
  return best;
}
