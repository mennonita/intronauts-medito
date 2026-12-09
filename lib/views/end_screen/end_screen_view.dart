import 'dart:async';

import 'package:medito/models/share/share_card_data.dart';
import 'package:medito/providers/milestones/practice_write_results_provider.dart';
import 'package:medito/services/milestones/milestone_store.dart';
import 'package:medito/services/milestones/practice_write_results.dart';
import 'package:medito/services/share/share_account.dart';
import 'package:medito/views/share/milestone_celebration.dart';
import 'package:medito/views/share/share_card_preview_sheet.dart';
import 'package:medito/providers/stats_provider.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:medito/config/brand.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/constants/strings/analytics_event_constants.dart';
import 'package:medito/constants/icons/medito_icons.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/local_all_stats.dart';
import 'package:medito/models/models.dart';
import 'package:medito/models/timer/timer_session.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/notification/reminder_provider.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/providers/review_service_provider.dart';
import 'package:medito/providers/settings/account_prompt_provider.dart';
import 'package:medito/providers/practice_history_provider.dart';
import 'package:medito/providers/subscription/subscription_provider.dart';
import 'package:medito/services/analytics/firebase_analytics_service.dart';
import 'package:medito/services/reminders/daily_reminders_service.dart';
import 'package:medito/services/review_service.dart';
import 'package:medito/utils/logger.dart';
import 'package:medito/utils/notification_permission_flow.dart';
import 'package:medito/utils/permission_handler.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:medito/views/bottom_navigation/bottom_navigation_bar_view.dart';
import 'package:medito/views/settings/sign_up_log_in_screen.dart';
import 'package:medito/views/settings/widgets/reminder_tile.dart'
    show
        ReminderChoice,
        ReminderChoiceCustom,
        ReminderChoiceOff,
        ReminderChoiceSlot,
        ReminderOptionsSheet;
import 'package:medito/views/player/widgets/bottom_actions/bottom_action_bar.dart';
import 'package:medito/views/root/root_page_view.dart';
import 'package:medito/widgets/medito_icon.dart';
import 'package:medito/widgets/snackbar_widget.dart';
import 'package:uuid/uuid.dart';

import 'bardo_dedication_card.dart';
import 'timer_completion_summary.dart';
import 'widgets/account_prompt_card.dart';
import 'widgets/animated_end_screen_section.dart';
import 'widgets/donation_widget.dart';
import 'widgets/return_message.dart';
import 'widgets/soft_ask_card.dart';
import 'widgets/zen_mode_animation.dart';

/// Tags every end-screen prompt event with where it came from, so they can be
/// swept with `source = 'end_screen'` alongside the events shared with other
/// surfaces (notifications_enabled, onboarding_signup_completed, ...).
const _endScreenSourceParams = <String, Object>{
  AnalyticsEventConstants.paramSource: AnalyticsEventConstants.sourceEndScreen,
};

class EndScreenView extends ConsumerStatefulWidget {
  final PlaybackRequest request;

  /// Historial anterior a la sesión que acaba de terminar.
  final LocalAllStats? priorStats;

  // Tiempo meditado del temporizador.
  final Duration? timerElapsed;
  final Object? playbackId;
  final ShareAccount? shareAccount;
  final AppBrand? brandOverride;
  final bool? donationsEnabledOverride;

  const EndScreenView({
    super.key,
    required this.request,
    this.priorStats,
    this.timerElapsed,
    this.playbackId,
    this.shareAccount,
    this.brandOverride,
    this.donationsEnabledOverride,
  });

  @override
  ConsumerState<EndScreenView> createState() => _EndScreenViewState();
}

class _EndScreenViewState extends ConsumerState<EndScreenView>
    with TickerProviderStateMixin {
  final _analytics = FirebaseAnalyticsService();
  late final _shareAccount = widget.shareAccount ?? ShareAccount();
  late final String _bardoSessionId = widget.request.timerRunId.isNotEmpty
      ? widget.request.timerRunId
      : const Uuid().v4();
  bool _checkedMilestone = false;

  void _checkMilestone() {
    final id = widget.playbackId;
    if (id == null ||
        _checkedMilestone ||
        !_statsAnimationController.isCompleted) {
      return;
    }
    final result = ref.read(practiceWriteResultsProvider)[id];
    if (result == null) return;
    _checkedMilestone = true;
    if (!_shareAccount.isCurrent ||
        result.accountKey != _shareAccount.key ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final milestones = crossedSessionMilestones(result);
    if (milestones.isEmpty) return;
    showMilestoneCelebration(
      context,
      milestones: milestones,
      store: MilestoneStore(ref.read(sharedPreferencesProvider)),
      account: _shareAccount,
    );
  }

  void _queueMilestoneCheck() {
    if (widget.playbackId == null || _checkedMilestone) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkMilestone();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _shareSession() {
    final timer = widget.request.isTimer;
    final elapsed =
        widget.timerElapsed ??
        Duration(
          milliseconds: timer
              ? widget.request.plannedDurationMs
              : widget.request.duration,
        );
    unawaited(
      ShareCardPreviewSheet.show(
        context,
        account: _shareAccount,
        data: SessionCard(
          minutes: elapsed.inMinutes,
          trackTitle: timer ? null : widget.request.title,
          isTimer: timer,
        ),
      ),
    );
  }

  bool _reminderPromptImpressionLogged = false;
  bool _accountPromptImpressionLogged = false;

  /// Whether the OS notification permission is already granted. When it is,
  /// tapping the CTA raises no system dialog, so the soft-ask is skipped.
  bool _notificationsGranted = false;

  /// Permission is permanently denied, so no system prompt can be raised and
  /// the phone's settings are the only way back. The card says so rather than
  /// offering a button that silently bounces the user out to settings.
  bool _notificationsBlocked = false;

  late AnimationController _statsAnimationController;
  late AnimationController _reminderAnimationController;
  late AnimationController _cardAnimationController;
  bool _animationsStarted = false;
  Timer? _reminderAnimationDelay;
  Timer? _cardAnimationDelay;

  late Animation<Offset> _statsSlideAnimation;
  late Animation<double> _statsFadeAnimation;
  late Animation<Offset> _reminderSlideAnimation;
  late Animation<double> _reminderFadeAnimation;
  late Animation<Offset> _cardSlideAnimation;
  late Animation<double> _cardFadeAnimation;

  @override
  void initState() {
    super.initState();
    _loadStats();
    _logScreenView();
    _checkNotificationPermission();

    _statsAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..addStatusListener((_) => _queueMilestoneCheck());

    _reminderAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _cardAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _statsSlideAnimation =
        Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _statsAnimationController,
            curve: Curves.easeOutCubic,
          ),
        );

    _statsFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _statsAnimationController, curve: Curves.easeOut),
    );

    _reminderSlideAnimation =
        Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _reminderAnimationController,
            curve: Curves.easeOutCubic,
          ),
        );

    _reminderFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _reminderAnimationController,
        curve: Curves.easeOut,
      ),
    );

    _cardSlideAnimation =
        Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _cardAnimationController,
            curve: Curves.easeOutCubic,
          ),
        );

    _cardFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _cardAnimationController, curve: Curves.easeOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _reminderAnimationDelay?.cancel();
      _cardAnimationDelay?.cancel();
      _statsAnimationController.value = 1;
      _reminderAnimationController.value = 1;
      _cardAnimationController.value = 1;
    } else if (!_animationsStarted) {
      _startAnimations();
    }
    _animationsStarted = true;
  }

  void _startAnimations() {
    _statsAnimationController.forward();
    _reminderAnimationDelay = Timer(
      const Duration(milliseconds: 200),
      _reminderAnimationController.forward,
    );
    _cardAnimationDelay = Timer(
      const Duration(milliseconds: 400),
      _cardAnimationController.forward,
    );
  }

  @override
  void dispose() {
    if (widget.playbackId case final id?) {
      // El proveedor puede tener otros oyentes durante el desmontaje.
      scheduleMicrotask(() => PracticeWriteResults.instance.forget(id));
    }
    _reminderAnimationDelay?.cancel();
    _cardAnimationDelay?.cancel();
    _statsAnimationController.dispose();
    _reminderAnimationController.dispose();
    _cardAnimationController.dispose();
    super.dispose();
  }

  Future<void> _logScreenView() async {
    await _analytics.logScreenView(screenName: 'EndScreenView');
  }

  void _loadStats() {
    // handleStats already wrote this session's completion to local stats
    // and pushed it through statsProvider before we got here, so there's
    // no refresh() needed. Just gate the review prompt on the current
    // stats being available.
    final reviewService = ref.read(reviewServiceProvider);
    unawaited(
      reviewService.maybeRequestAfterSit(
        ref.read(playerProvider.notifier).takeSitOutcome(),
      ),
    );
  }

  void _navigateToHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) =>
            const RootPageView(firstChild: BottomNavigationBarView()),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveBrand =
        widget.brandOverride ?? ref.watch(subscriptionBrandProvider);
    final isCasaTibetBrand = effectiveBrand == AppBrand.casaTibet;
    final effectiveDonationsEnabled =
        widget.donationsEnabledOverride ?? donationsEnabled;
    if (widget.playbackId case final id?) {
      ref.listen(
        practiceWriteResultsProvider.select((results) => results[id]),
        (_, _) {
          _queueMilestoneCheck();
        },
      );
      if (ModalRoute.isCurrentOf(context) == true) _queueMilestoneCheck();
    }
    return Scaffold(
      bottomNavigationBar: BottomActionBar(
        leftItem: BottomActionBarItem(
          child: MeditoIcon(
            assetName: MeditoIcons.xmark,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          onTap: () => Navigator.pop(context),
          semanticLabel: AppLocalizations.of(context)!.close,
        ),
        leftCenterItem: BottomActionBarItem(
          child: const SizedBox.shrink(),
          onTap: null,
        ),
        rightCenterItem: BottomActionBarItem(
          child: const SizedBox.shrink(),
          onTap: null,
        ),
        rightItem: BottomActionBarItem(
          child: MeditoIcon(
            assetName: MeditoIcons.home,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          onTap: _navigateToHome,
          semanticLabel: AppLocalizations.of(context)!.home,
        ),
        layout: BottomActionBarLayout.edgeAligned,
      ),
      body: AdaptivePageBody(
        maxWidth: 640,
        child: SingleChildScrollView(
          child: SafeArea(
            child: Column(
              children: [
                if (widget.request.isTimer)
                  TimerCompletionSummary(
                    request: widget.request,
                    timerElapsed: widget.timerElapsed,
                    onShare: _shareSession,
                  ),
                SlideTransition(
                  position: _statsSlideAnimation,
                  child: FadeTransition(
                    opacity: _statsFadeAnimation,
                    child: ref.watch(zenModeProvider)
                        ? const ZenModeAnimation()
                        : _buildStatsArea(),
                  ),
                ),
                if (!widget.request.isTimer)
                  TextButton.icon(
                    onPressed: _shareSession,
                    icon: const Icon(Icons.share_outlined),
                    label: Text(AppLocalizations.of(context)!.share),
                  ),
                if (ref.watch(featuresProvider).bardo)
                  BardoDedicationCard(sessionId: _bardoSessionId),
                SlideTransition(
                  position: _reminderSlideAnimation,
                  child: FadeTransition(
                    opacity: _reminderFadeAnimation,
                    // The reminder and account soft-asks are mutually exclusive
                    // (see shouldShowAccountPromptProvider), so they share this
                    // animation slot; only one ever renders.
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedEndScreenSection(child: _buildReminderPrompt()),
                        if (emailLoginEnabled)
                          AnimatedEndScreenSection(
                            child: _buildAccountPrompt(),
                          ),
                      ],
                    ),
                  ),
                ),
                if (effectiveDonationsEnabled && !isCasaTibetBrand)
                  SlideTransition(
                    position: _cardSlideAnimation,
                    child: FadeTransition(
                      opacity: _cardFadeAnimation,
                      child: _buildCard(brandOverride: effectiveBrand),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Padding _buildCard({AppBrand? brandOverride}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: padding16),
      child: DonationWidget(brandOverride: brandOverride),
    );
  }

  Widget _buildStatsArea() {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return ref
        .watch(practiceHistoryProvider)
        .when(
          loading: () => const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => const SizedBox.shrink(),
          data: (history) {
            final pauseDays = returnPauseDays(ref, history, widget.priorStats);
            final today = history.today;
            final lastFiveDays = List.generate(
              5,
              (index) =>
                  DateTime(today.year, today.month, today.day - 4 + index),
            );

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ReturnMessage(
                    returns: history.returns,
                    pauseDays: pauseDays,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontFamily: googleSans,
                      color: context.brandAccent,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildDayLettersAndIcons(lastFiveDays, history.days),
                  if (pauseDays == null) ...[
                    const SizedBox(height: 24),
                    Text(
                      l10n.dailyPracticeMessage,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ],
                ],
              ),
            );
          },
        );
  }

  Widget _buildDayLettersAndIcons(
    List<DateTime> lastFiveDays,
    Set<DateTime> daysMeditated,
  ) {
    var dayLetters = lastFiveDays.map((day) {
      switch (day.weekday) {
        case 1:
          return AppLocalizations.of(context)!.monday;
        case 2:
          return AppLocalizations.of(context)!.tuesday;
        case 3:
          return AppLocalizations.of(context)!.wednesday;
        case 4:
          return AppLocalizations.of(context)!.thursday;
        case 5:
          return AppLocalizations.of(context)!.friday;
        case 6:
          return AppLocalizations.of(context)!.saturday;
        case 7:
          return AppLocalizations.of(context)!.sunday;
        default:
          return '';
      }
    }).toList();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(dayLetters.length, (index) {
        final isMeditated = daysMeditated.contains(lastFiveDays[index]);
        final isConsecutive =
            isMeditated &&
            ((index > 0 && daysMeditated.contains(lastFiveDays[index - 1])) ||
                (index + 1 < lastFiveDays.length &&
                    daysMeditated.contains(lastFiveDays[index + 1])));

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                dayLetters[index],
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontFamily: googleSans,
                  fontSize: 14,
                  fontWeight: isMeditated ? FontWeight.w600 : FontWeight.w500,
                  height: 1.2,
                  color: isMeditated
                      ? context.brandAccent
                      : ColorConstants.moon,
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: 36,
                height: 36,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isConsecutive
                              ? Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.12)
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                    if (isMeditated)
                      MeditoIcon(
                        assetName: MeditoIcons.checkCircleSolid,
                        size: 32,
                        color: context.brandAccent,
                      )
                    else
                      _buildCircle(32, ColorConstants.moon),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildCircle(double size, Color colour) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: colour),
    );
  }

  Future<void> _dismissReminderPromptForever() async {
    await ref.read(reminderPromptDismissedProvider.notifier).dismissForever();
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .logEvent(
            name: AnalyticsEventConstants.endScreenReminderPromptDismissed,
            parameters: _endScreenSourceParams,
          ),
    );
    if (mounted) {
      showSnackBar(
        context,
        AppLocalizations.of(context)!.reminderPromptDismissedMessage,
      );
    }
  }

  Widget _buildReminderPrompt() {
    // shouldShowReminderPromptProvider is false whenever reminders are on, so
    // this card only ever renders in the "off" state and vanishes on success.
    final shouldShow = ref.watch(shouldShowReminderPromptProvider);

    if (!shouldShow) {
      return const SizedBox.shrink();
    }

    if (!_reminderPromptImpressionLogged) {
      _reminderPromptImpressionLogged = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(
            ref
                .read(analyticsServiceProvider)
                .logEvent(
                  name: AnalyticsEventConstants.endScreenReminderPromptShown,
                  parameters: _endScreenSourceParams,
                ),
          );
        }
      });
    }

    final l10n = AppLocalizations.of(context)!;
    return SoftAskCard(
      title: l10n.dailyReminders,
      body: l10n.enableNotificationsBody,
      ctaLabel: _notificationsBlocked
          ? l10n.turnOnInSettings
          : l10n.turnOnReminders,
      onCta: _enableReminders,
      onSnooze: _snoozeReminderPrompt,
      onDismiss: _dismissReminderPromptForever,
    );
  }

  /// End-screen soft-ask inviting an anonymous user to attach an email so their
  /// practice history survives a reinstall or a new phone. Gated by
  /// [shouldShowAccountPromptProvider]; shares the reminder animation slot.
  Widget _buildAccountPrompt() {
    final shouldShow = ref.watch(shouldShowAccountPromptProvider);
    if (!shouldShow) {
      return const SizedBox.shrink();
    }

    if (!_accountPromptImpressionLogged) {
      _accountPromptImpressionLogged = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(
            ref
                .read(analyticsServiceProvider)
                .logEvent(
                  name: AnalyticsEventConstants.endScreenAccountPromptShown,
                  parameters: _endScreenSourceParams,
                ),
          );
        }
      });
    }

    return AccountPromptCard(
      onSave: _openAccountConversion,
      onSnooze: _snoozeAccountPrompt,
      onDismiss: _dismissAccountPromptForever,
    );
  }

  /// Opens the existing sign-in sheet to link an email to the current
  /// (anonymous) account. Uses `fromSettings: true` so a successful link pops
  /// back to this end screen instead of restarting onboarding. The account-
  /// forking fix (deployed 2026-09-02) means the server reuses this client_id,
  /// so local stats are preserved rather than wiped.
  Future<void> _openAccountConversion() async {
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .logEvent(
            name: AnalyticsEventConstants.endScreenAccountPromptTapped,
            parameters: _endScreenSourceParams,
          ),
    );

    // Make sure the session that just finished is on the server before we link
    // the email, so nothing done pre-conversion is left behind.
    unawaited(ref.read(statsManagerProvider).sync(force: true));

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const SignUpLogInPage(
          fromSettings: true,
          source: AnalyticsEventConstants.sourceEndScreen,
        ),
      ),
    );

    if (!mounted) return;
    // Refresh identity + stats so the card disappears once an email is attached.
    ref.invalidate(meProvider);
    ref.read(statsProvider.notifier).refresh();
  }

  Future<void> _snoozeAccountPrompt() async {
    await ref.read(accountPromptDismissedProvider.notifier).snooze();
  }

  Future<void> _dismissAccountPromptForever() async {
    await ref.read(accountPromptDismissedProvider.notifier).dismissForever();
  }

  Future<void> _checkNotificationPermission() async {
    final status = await Permission.notification.status;
    if (mounted) {
      setState(() {
        _notificationsGranted = status.isGranted;
        _notificationsBlocked = status.isPermanentlyDenied;
      });
    }
  }

  /// Permission is permanently denied: explain, offer the phone's settings,
  /// and if they come back having granted it, finish enabling the reminder so
  /// they do not have to find this card and tap it a second time.
  ///
  /// Returns true if permission is now granted.
  Future<bool> _recoverBlockedPermission() async {
    final analytics = ref.read(analyticsServiceProvider);
    const params = _endScreenSourceParams;

    unawaited(
      analytics.logEvent(
        name: AnalyticsEventConstants.notificationSettingsPromptShown,
        parameters: params,
      ),
    );

    final go = await showNotificationsBlockedDialog(context);
    if (!go) return false;

    unawaited(
      analytics.logEvent(
        name: AnalyticsEventConstants.notificationSettingsOpened,
        parameters: params,
      ),
    );

    final granted = await openSettingsAndAwaitPermission();
    if (!mounted) return false;

    setState(() {
      _notificationsGranted = granted;
      _notificationsBlocked = !granted;
    });

    if (!granted) return false;

    unawaited(
      analytics.logEvent(
        name: AnalyticsEventConstants.notificationPermissionRecovered,
        parameters: params,
      ),
    );
    return true;
  }

  Future<void> _snoozeReminderPrompt() async {
    await ref.read(reminderPromptDismissedProvider.notifier).snooze();
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .logEvent(
            name: AnalyticsEventConstants.endScreenReminderPromptSnoozed,
            parameters: _endScreenSourceParams,
          ),
    );
  }

  /// Logs the soft-ask funnel around [showNotificationPermissionPrimer].
  Future<bool> _confirmPermissionPrompt() async {
    unawaited(
      ref
          .read(analyticsServiceProvider)
          .logEvent(
            name: AnalyticsEventConstants.endScreenReminderPrimerShown,
            parameters: _endScreenSourceParams,
          ),
    );

    final proceed = await showNotificationPermissionPrimer(context);

    if (!proceed) {
      unawaited(
        ref
            .read(analyticsServiceProvider)
            .logEvent(
              name: AnalyticsEventConstants.endScreenReminderPrimerDeclined,
              parameters: _endScreenSourceParams,
            ),
      );
      return false;
    }
    return true;
  }

  /// The same Morning / Evening / Night / Custom sheet as the Settings tile.
  /// Returns the chosen time and the slot id for analytics, or null if the
  /// user closed the sheet (or the custom picker) without choosing.
  Future<(TimeOfDay, String)?> _pickReminderTime() async {
    final analytics = ref.read(analyticsServiceProvider);
    unawaited(
      analytics.logEvent(
        name: AnalyticsEventConstants.endScreenReminderSheetShown,
        parameters: _endScreenSourceParams,
      ),
    );

    final choice = await showModalBottomSheet<ReminderChoice>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).bottomSheetTheme.backgroundColor,
      // Reminders are off whenever this card offers to turn them on, so the
      // sheet never shows its "Turn off" row here.
      builder: (_) => const ReminderOptionsSheet(current: null, enabled: false),
    );
    if (!mounted) return null;

    (TimeOfDay, String)? result;
    switch (choice) {
      case ReminderChoiceSlot(:final slot):
        result = (slot.time, slot.analyticsId);
      case ReminderChoiceCustom():
        final picked = await showTimePicker(
          context: context,
          initialTime: const TimeOfDay(hour: 7, minute: 0),
          initialEntryMode: TimePickerEntryMode.input,
        );
        if (picked != null) result = (picked, 'custom');
      case ReminderChoiceOff():
      case null:
        result = null;
    }

    if (result == null) {
      unawaited(
        analytics.logEvent(
          name: AnalyticsEventConstants.endScreenReminderSheetDismissed,
          parameters: _endScreenSourceParams,
        ),
      );
    }
    return result;
  }

  Future<void> _enableReminders() async {
    try {
      // No system prompt is coming for these users — route them to settings
      // instead of raising a dialog that cannot appear. Done before the time
      // sheet so someone who won't grant permission never picks a time for
      // nothing; if they come back with it granted, the sheet follows.
      if (_notificationsBlocked) {
        final recovered = await _recoverBlockedPermission();
        if (!recovered || !mounted) return;
      }

      // Time first, permission second — same order as onboarding's chips and
      // the Settings tile. Replaces the old silent "same time tomorrow"
      // default that the other two surfaces had already dropped.
      final pick = await _pickReminderTime();
      if (pick == null || !mounted) return;
      final (time, slotId) = pick;

      if (!_notificationsGranted) {
        // Only worth asking when a system dialog is actually coming; if
        // permission is already granted this just adds a tap.
        final proceed = await _confirmPermissionPrompt();
        if (!proceed || !mounted) return;
      }

      final accepted = await PermissionHandler.requestNotificationPermission(
        context,
      );
      if (!accepted) {
        unawaited(
          ref
              .read(analyticsServiceProvider)
              .logEvent(
                name: AnalyticsEventConstants.endScreenReminderOsDenied,
                parameters: _endScreenSourceParams,
              ),
        );
        return;
      }
      if (!mounted) return;

      final prefs = ref.read(sharedPreferencesProvider);
      final service = DailyRemindersService(
        prefs: prefs,
        reminders: ref.read(reminderProvider),
      );

      final anchor = await service.enableAt(
        time,
        l10n: AppLocalizations.of(context),
      );
      await ref.read(reminderEnabledProvider.notifier).setEnabled(true);
      await ref.read(reminderTimeProvider.notifier).setTime(time);

      unawaited(
        ref
            .read(analyticsServiceProvider)
            .logEvent(
              name: AnalyticsEventConstants.notificationsEnabled,
              parameters: {
                AnalyticsEventConstants.paramSource:
                    AnalyticsEventConstants.sourceEndScreen,
                // Same params as the onboarding set-tap and the Settings tile
                // so all three surfaces are comparable.
                AnalyticsEventConstants.paramReminderSlot: slotId,
                AnalyticsEventConstants.paramReminderHour: anchor.hour,
                AnalyticsEventConstants.paramReminderMinute: anchor.minute,
              },
            ),
      );

      // No setState: reminderEnabledProvider flipping to true hides the card.
    } catch (e, s) {
      // Previously swallowed: the user tapped the button, granted permission,
      // and got no reminder, no feedback and no event — invisible in both the
      // UI and analytics.
      AppLogger.e('END_SCREEN', 'Failed to enable daily reminders: $e', s);
      unawaited(
        ref
            .read(analyticsServiceProvider)
            .logEvent(
              name: AnalyticsEventConstants.endScreenReminderEnableFailed,
              parameters: _endScreenSourceParams,
            ),
      );
    }
  }
}
