import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/live/social_session_models.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
import 'package:medito/providers/social/live/server_clock_provider.dart';
import 'package:medito/providers/social/live/social_sessions_provider.dart';
import 'package:medito/views/social/live/social_session_room_view.dart';
import 'package:medito/views/social/widgets/social_messages.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Lista de sesiones de «Meditar juntos», en la hora local del teléfono. Las
/// que tienen la sala abierta o ya empezaron van resaltadas con su conteo.
class SocialSessionsView extends ConsumerStatefulWidget {
  const SocialSessionsView({super.key});

  /// Cada cuánto se vuelve a pedir la lista con la pantalla abierta.
  static const refreshInterval = Duration(seconds: 20);

  @override
  ConsumerState<SocialSessionsView> createState() => _SocialSessionsViewState();
}

class _SocialSessionsViewState extends ConsumerState<SocialSessionsView>
    with WidgetsBindingObserver {
  Timer? _refresh;
  bool _resumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh = Timer.periodic(SocialSessionsView.refreshInterval, (_) {
      // Sin consultas con la app en segundo plano o con otra pantalla encima.
      if (!_resumed || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
      unawaited(ref.read(socialSessionsProvider.notifier).refresh());
    });
    ref.listenManual<int>(appResumeCountProvider, (_, _) {
      unawaited(ref.read(socialSessionsProvider.notifier).refresh());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    _refresh?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _open(SocialSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SocialSessionRoomView(sessionId: session.id, initial: session),
      ),
    );
    if (!mounted) return;
    unawaited(ref.read(socialSessionsProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sessions = ref.watch(socialSessionsProvider);
    final nowMs = ref.watch(serverClockProvider).nowMs();
    final notifier = ref.read(socialSessionsProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.socialSessionsTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: RefreshIndicator(
          onRefresh: notifier.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(
              top: padding8,
              bottom: MediaQuery.paddingOf(context).bottom + padding24,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  padding16,
                  padding8,
                  padding16,
                  padding8,
                ),
                child: Text(l10n.socialLiveSessionsIntro),
              ),
              ...sessions.when(
                loading: () => const [
                  Padding(
                    padding: EdgeInsets.all(padding24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                error: (error, _) => [
                  Padding(
                    padding: const EdgeInsets.all(padding24),
                    child: Column(
                      children: [
                        Text(
                          socialErrorMessage(context, error),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: padding8),
                        TextButton(
                          key: const ValueKey('social_sessions_retry'),
                          onPressed: () =>
                              ref.invalidate(socialSessionsProvider),
                          child: Text(l10n.socialTryAgain),
                        ),
                      ],
                    ),
                  ),
                ],
                data: (list) {
                  final visible = [
                    for (final session in list)
                      if (!session.cancelled &&
                          session.phaseAt(nowMs) != SocialSessionPhase.ended)
                        session,
                  ];
                  if (visible.isEmpty) {
                    return [
                      Padding(
                        padding: const EdgeInsets.all(padding24),
                        child: Center(
                          child: Text(
                            l10n.socialLiveSessionsEmpty,
                            key: const ValueKey('social_sessions_empty'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ];
                  }
                  return [
                    for (final session in visible)
                      _SessionTile(
                        session: session,
                        phase: session.phaseAt(nowMs),
                        onTap: () => unawaited(_open(session)),
                      ),
                  ];
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fecha y hora de inicio en la zona del teléfono: «mié 9 dic, 7:00 p. m.».
String formatSessionStart(BuildContext context, DateTime startsAt) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return DateFormat.MMMEd(locale).add_jm().format(startsAt.toLocal());
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.session,
    required this.phase,
    required this.onTap,
  });

  final SocialSession session;
  final SocialSessionPhase phase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final open =
        phase == SocialSessionPhase.lobby || phase == SocialSessionPhase.live;
    final count = session.count;
    final status = switch (phase) {
      SocialSessionPhase.lobby => l10n.socialLiveSessionPhaseLobby,
      SocialSessionPhase.live => l10n.socialLiveSessionPhaseLive,
      _ => null,
    };
    final people = !open || count == null
        ? null
        : phase == SocialSessionPhase.lobby
        ? l10n.socialLiveSessionWaiting(count)
        : l10n.socialLiveSessionSitting(count);
    // Fondo y texto del mismo par del tema: con primaryContainer el texto
    // claro por defecto casi no se leía.
    final foreground = open ? theme.colorScheme.onPrimaryContainer : null;
    return Card(
      key: ValueKey('social_session_${session.id}'),
      margin: const EdgeInsets.symmetric(
        horizontal: padding16,
        vertical: padding8 / 2,
      ),
      color: open ? theme.colorScheme.primaryContainer : null,
      child: ListTile(
        onTap: onTap,
        textColor: foreground,
        iconColor: foreground,
        title: Text(session.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${formatSessionStart(context, session.startsAt)} · '
              '${l10n.socialLiveSessionMinutes(session.duration.inMinutes)}',
            ),
            if (status != null)
              Text(
                people == null ? status : '$status · $people',
                style: theme.textTheme.labelLarge?.copyWith(color: foreground),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
