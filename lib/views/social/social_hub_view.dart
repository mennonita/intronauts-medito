import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
import 'package:medito/providers/social/live/social_sessions_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/bardo/bardo_list_view.dart';
import 'package:medito/views/social/intentions/social_intentions_view.dart';
import 'package:medito/views/social/questions/social_questions_view.dart';
import 'package:medito/views/social/social_gate.dart';
import 'package:medito/views/social/social_live_entries.dart';
import 'package:medito/views/social/social_profile_view.dart';
import 'package:medito/views/social/wall/social_wall_view.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Centro de comunidad: una entrada por sección activa y el perfil.
class SocialHubView extends ConsumerStatefulWidget {
  const SocialHubView({super.key});

  /// Cada cuánto se vuelve a pedir la próxima sesión mientras se ve.
  static const sessionsRefreshInterval = Duration(seconds: 60);

  @override
  ConsumerState<SocialHubView> createState() => _SocialHubViewState();
}

class _SocialHubViewState extends ConsumerState<SocialHubView>
    with WidgetsBindingObserver {
  Timer? _sessionsTimer;
  bool _resumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(socialProfileProvider.notifier).refreshIfStale();
      _refreshSessions();
    });
    // El subtítulo de «Meditar juntos» pide su lista por su cuenta: al abrir,
    // al volver a la app, al regresar de otra pantalla y cada 60 s mientras
    // se ve (CM-2C-R3-06).
    _sessionsTimer = Timer.periodic(SocialHubView.sessionsRefreshInterval, (_) {
      if (!_resumed || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
      _refreshSessions();
    });
    ref.listenManual<int>(appResumeCountProvider, (_, _) => _refreshSessions());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    _sessionsTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _refreshSessions() {
    if (!mounted || !ref.read(featuresProvider).sessions) return;
    unawaited(ref.read(socialSessionsProvider.notifier).refresh());
  }

  void _push(Widget page) => unawaited(
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)).then((
      _,
    ) {
      _refreshSessions();
    }),
  );

  void _pushGated(String title, WidgetBuilder builder) =>
      _push(SocialGate(title: title, builder: builder));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final features = ref.watch(featuresProvider);
    final profile = ref.watch(socialProfileProvider).value;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.7);

    Widget tile({
      required Key key,
      required IconData icon,
      required String title,
      required Widget subtitle,
      required VoidCallback onTap,
      bool dot = false,
    }) => ListTile(
      key: key,
      leading: Badge(
        isLabelVisible: dot,
        smallSize: 8,
        child: Icon(icon, color: context.brandAccent),
      ),
      title: Text(title, style: theme.textTheme.titleMedium),
      subtitle: DefaultTextStyle.merge(
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
        child: subtitle,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );

    final live = profile?.liveSession;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.socialHubTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: ListView(
          key: const ValueKey('social_hub'),
          padding: const EdgeInsets.symmetric(vertical: padding8),
          children: [
            if (features.feed)
              tile(
                key: const ValueKey('social_hub_wall'),
                icon: Icons.dynamic_feed_outlined,
                title: l10n.socialWallTitle,
                subtitle: Text(l10n.socialWallSubtitle),
                onTap: () => _pushGated(
                  l10n.socialWallTitle,
                  (_) => const SocialWallView(),
                ),
              ),
            if (features.groups)
              tile(
                key: const ValueKey('social_hub_groups'),
                icon: Icons.forum_outlined,
                title: l10n.socialGroupsTitle,
                subtitle: Text(l10n.socialGroupsSubtitle),
                dot: (profile?.unreadGroups ?? 0) > 0,
                onTap: () => _pushGated(
                  l10n.socialGroupsTitle,
                  (_) => SocialLiveEntries.groupsPage(),
                ),
              ),
            if (features.sessions)
              tile(
                key: const ValueKey('social_hub_sessions'),
                icon: Icons.self_improvement,
                title: l10n.socialSessionsTitle,
                subtitle:
                    SocialLiveEntries.sessionsSubtitle(context, ref) ??
                    Text(live?.title ?? l10n.socialSessionsSubtitle),
                dot: live?.isLobbyOrLive ?? false,
                // Sin puerta: «Meditar juntos» solo muestra un conteo.
                onTap: () => _push(SocialLiveEntries.sessionsPage()),
              ),
            if (features.questions)
              tile(
                key: const ValueKey('social_hub_questions'),
                icon: Icons.help_outline,
                title: l10n.socialQuestionsTitle,
                subtitle: Text(l10n.socialQuestionsSubtitle),
                dot: (profile?.answeredUnseen ?? 0) > 0,
                onTap: () => _pushGated(
                  l10n.socialQuestionsTitle,
                  (_) => const SocialQuestionsView(),
                ),
              ),
            if (features.intentions)
              tile(
                key: const ValueKey('social_hub_intentions'),
                icon: Icons.spa_outlined,
                title: l10n.socialIntentionsTitle,
                subtitle: Text(l10n.socialIntentionsSubtitle),
                onTap: () => _pushGated(
                  l10n.socialIntentionsTitle,
                  (_) => const SocialIntentionsView(),
                ),
              ),
            if (features.bardo)
              tile(
                key: const ValueKey('social_hub_bardo'),
                icon: Icons.wb_twilight_outlined,
                title: l10n.bardoTitle,
                subtitle: Text(l10n.bardoSubtitle),
                onTap: () => _pushGated(
                  l10n.bardoTitle,
                  (_) => const BardoListView(),
                ),
              ),
            const Divider(),
            tile(
              key: const ValueKey('social_hub_profile'),
              icon: Icons.person_outline,
              title: l10n.socialProfileTitle,
              subtitle: Text(
                profile?.registered == true && profile?.name != null
                    ? profile!.name!
                    : l10n.socialProfileSubtitleUnregistered,
              ),
              onTap: () => _pushGated(
                l10n.socialProfileTitle,
                (_) => const SocialProfileView(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
