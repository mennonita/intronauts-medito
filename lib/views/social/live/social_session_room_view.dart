import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/social/live/social_session_models.dart';
import 'package:medito/models/timer/timer_launch.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
import 'package:medito/providers/player/audio_state_provider.dart';
import 'package:medito/providers/player/player_provider.dart';
import 'package:medito/providers/social/live/server_clock_provider.dart';
import 'package:medito/providers/social/live/session_leave_queue.dart';
import 'package:medito/providers/social/live/session_room_controller.dart';
import 'package:medito/providers/social/social_generation_provider.dart';
import 'package:medito/repositories/social/live/social_sessions_repository.dart';
import 'package:medito/views/social/live/social_sessions_view.dart';
import 'package:medito/views/timer/timer_view.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Sala de una sesión de «Meditar juntos»: espera con cuenta regresiva,
/// relevo al temporizador sincronizado, entrada tarde, final y cancelación.
class SocialSessionRoomView extends ConsumerStatefulWidget {
  const SocialSessionRoomView({
    super.key,
    required this.sessionId,
    this.initial,
  });

  final String sessionId;
  final SocialSession? initial;

  /// Pantalla del temporizador sincronizado; las pruebas la reemplazan.
  static Widget Function(({int startMs, int endMs}) window) timerPageBuilder =
      (window) => TimerView(
        source: 'social_session',
        launch: TimerLaunch(sync: window),
      );

  @override
  ConsumerState<SocialSessionRoomView> createState() =>
      _SocialSessionRoomViewState();
}

class _SocialSessionRoomViewState extends ConsumerState<SocialSessionRoomView>
    with WidgetsBindingObserver {
  late final SessionRoomController _room;
  ValueNotifier<String?>? _syncExpired;
  ValueNotifier<String?>? _startFailed;
  final _progress = PlaybackProgressProbe();

  @override
  void initState() {
    super.initState();
    final generation = ref.read(socialGenerationProvider);
    _room =
        SessionRoomController(
            sessionId: widget.sessionId,
            repository: ref.read(socialSessionsRepositoryProvider),
            clock: ref.read(serverClockProvider),
            // UUIDv7 con la hora del servidor: el servidor ordena las
            // entradas por esa hora y descarta las viejas (CM-2C-07).
            newEntryId: () => newSessionEntryId(ref.read(serverClockProvider)),
            leaveQueue: ref.read(sessionLeaveQueueProvider),
            account: generation,
            isCurrent: () =>
                mounted && ref.read(socialGenerationProvider) == generation,
            initial: widget.initial,
          )
          ..onStartTimer = _openTimer
          ..addListener(_onRoomChanged);
    WidgetsBinding.instance.addObserver(this);
    // El reloj del servidor descarta sus muestras al volver; el latido
    // inmediato de la sala trae una nueva.
    ref.listenManual<int>(appResumeCountProvider, (_, _) {
      _room.onAppResumed();
    });
    // El temporizador de esta sesión: su `runId`, la confirmación de que el
    // audio avanzó y los avisos de que no pudo empezar.
    ref.listenManual(playerProvider, (_, request) {
      if (request != null && request.timerSyncAnchorServerMs != null) {
        _room.onTimerRun(request.timerRunId);
      }
    });
    // `sitting` solo con avance real del audio, no con el salto de inicio
    // ni con un `playing` que aún no suena (CM-2C-04).
    ref.listenManual(audioStateProvider, (_, audio) {
      final runId = audio.runId;
      if (runId == null) return;
      if (_progress.observe(
        runId: runId,
        playing: audio.isPlaying,
        positionMs: audio.position,
      )) {
        _room.onPlaybackConfirmed(runId);
      }
    });
    // Otra cuenta o salida de la comunidad: esta sala ya no es mía (CM-36).
    ref.listenManual<int>(socialGenerationProvider, (previous, next) {
      if (previous != next) _closeSelf();
    });
    final player = ref.read(playerProvider.notifier);
    _syncExpired = player.timerSyncExpired..addListener(_onSyncExpired);
    _startFailed = player.timerStartFailed..addListener(_onStartFailed);
    _room.open();
  }

  void _onSyncExpired() => _room.onSyncExpired(_syncExpired?.value);

  void _onStartFailed() => _room.onStartFailed(_startFailed?.value);

  void _onRoomChanged() {
    if (mounted) setState(() {});
  }

  /// Cierra la sala esté o no al frente.
  void _closeSelf() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    final navigator = Navigator.of(context);
    if (route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _room.onAppResumed();
    } else {
      _room.onAppPaused();
    }
  }

  Future<void> _openTimer(({int startMs, int endMs}) window) async {
    final result = await Navigator.of(context).push<TimerSyncStart>(
      MaterialPageRoute(
        builder: (_) => SocialSessionRoomView.timerPageBuilder(window),
      ),
    );
    await _room.onTimerClosed(switch (result) {
      TimerSyncStart.tooLate => SessionTimerOutcome.tooLate,
      TimerSyncStart.failed => SessionTimerOutcome.failed,
      null => null,
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    try {
      _syncExpired?.removeListener(_onSyncExpired);
      _startFailed?.removeListener(_onStartFailed);
    } catch (_) {
      // El proveedor ya se desechó junto con sus avisos.
    }
    _room
      ..removeListener(_onRoomChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final session = _room.session;
    final notice = switch (_room.notice) {
      SessionRoomNotice.ending => l10n.socialLiveSessionEnding,
      SessionRoomNotice.alreadyEnded => l10n.socialLiveSessionEnded,
      null => null,
    };
    return Scaffold(
      appBar: AppBar(title: Text(session?.title ?? l10n.socialSessionsTitle)),
      body: AdaptivePageBody(
        maxWidth: 560,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(padding24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (session != null) ...[
                  Text(
                    '${formatSessionStart(context, session.startsAt)} · '
                    '${l10n.socialLiveSessionMinutes(session.duration.inMinutes)}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: padding24),
                ],
                ..._stage(context, l10n, theme),
                if (notice != null) ...[
                  const SizedBox(height: padding16),
                  Text(
                    notice,
                    key: const ValueKey('social_session_notice'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ],
                if (_room.connectionLost) ...[
                  const SizedBox(height: padding16),
                  Text(
                    l10n.socialLiveSessionConnectionLost,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _stage(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    Widget headline(String text, {String? key}) => Text(
      text,
      key: key == null ? null : ValueKey(key),
      textAlign: TextAlign.center,
      style: theme.textTheme.headlineSmall,
    );
    Widget body(String text, {String? key}) => Padding(
      padding: const EdgeInsets.only(top: padding12),
      child: Text(
        text,
        key: key == null ? null : ValueKey(key),
        textAlign: TextAlign.center,
      ),
    );
    final count = _room.count;
    switch (_room.stage) {
      case SessionRoomStage.loading:
        return const [CircularProgressIndicator()];
      case SessionRoomStage.upcoming:
        return [headline(l10n.socialLiveSessionNotOpen)];
      case SessionRoomStage.lobby:
        final seconds = _room.secondsToStart;
        return [
          if (seconds != null)
            headline(
              l10n.socialLiveSessionStartsIn(_clock(seconds)),
              key: 'social_session_countdown',
            ),
          if (count != null)
            body(
              l10n.socialLiveSessionWaiting(count),
              key: 'social_session_count',
            ),
          body(l10n.socialLiveSessionLobbyHint),
        ];
      case SessionRoomStage.starting || SessionRoomStage.sitting:
        return [
          const CircularProgressIndicator(),
          body(l10n.socialLiveSessionPreparing),
        ];
      case SessionRoomStage.live:
        final minutes = _room.minutesSinceStart;
        return [
          headline(
            minutes == null || minutes < 1
                ? l10n.socialLiveSessionJustStarted
                : l10n.socialLiveSessionStartedAgo(minutes),
            key: 'social_session_started',
          ),
          if (count != null)
            body(
              l10n.socialLiveSessionSitting(count),
              key: 'social_session_count',
            ),
          if (_room.canJoin) ...[
            const SizedBox(height: padding24),
            FilledButton(
              key: const ValueKey('social_session_join'),
              onPressed: () => unawaited(_room.join()),
              child: Text(l10n.socialLiveSessionJoinNow),
            ),
          ],
        ];
      case SessionRoomStage.ended:
        final total = _room.participantsCount;
        return [
          headline(
            total == null || total < 1
                ? l10n.socialLiveSessionEnded
                : l10n.socialLiveSessionMeditated(total),
            key: 'social_session_ended',
          ),
        ];
      case SessionRoomStage.cancelled:
        return [
          headline(
            l10n.socialLiveSessionCancelled,
            key: 'social_session_cancelled',
          ),
        ];
      case SessionRoomStage.banned:
        return [headline(l10n.socialBannedTitle), body(l10n.socialBannedBody)];
      case SessionRoomStage.unavailable:
        return [headline(l10n.socialErrorNotFound)];
    }
  }

  /// «4:05» o «1:02:03».
  static String _clock(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = (seconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
  }
}
