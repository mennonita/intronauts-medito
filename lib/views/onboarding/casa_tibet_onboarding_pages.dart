import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/utils/logger.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:medito/widgets/onboarding/progress_indicator_widget.dart';
import 'package:permission_handler/permission_handler.dart';

/// Bienvenida contemplativa de 3 pasos para la marca Casa Tíbet (A-09):
/// 1. Bienvenida a la práctica y a la sangha.
/// 2. Herramientas abiertas (temporizador, calendario y sadhanas).
/// 3. Permiso opcional de recordatorio diario.
///
/// Sin pantallas de donativos, marketing ni seguimiento.
class CasaTibetOnboardingPages extends ConsumerStatefulWidget {
  const CasaTibetOnboardingPages({
    super.key,
    required this.onComplete,
    this.onRequestReminderPermission,
  });

  final VoidCallback onComplete;
  final Future<void> Function()? onRequestReminderPermission;

  @override
  ConsumerState<CasaTibetOnboardingPages> createState() =>
      _CasaTibetOnboardingPagesState();
}

class _CasaTibetOnboardingPagesState
    extends ConsumerState<CasaTibetOnboardingPages> {
  final _controller = PageController();
  int _pageIndex = 0;
  bool _requestingReminder = false;

  static const _totalSteps = 3;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _goNext() async {
    if (!_controller.hasClients) return;
    if (_pageIndex + 1 >= _totalSteps) {
      widget.onComplete();
      return;
    }
    await _controller.nextPage(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _enableRemindersAndFinish() async {
    if (_requestingReminder) return;
    setState(() => _requestingReminder = true);
    try {
      if (widget.onRequestReminderPermission != null) {
        await widget.onRequestReminderPermission!();
      } else {
        await Permission.notification.request();
      }
    } catch (e) {
      AppLogger.w('ONBOARDING', 'No se pudo solicitar permiso de recordatorio: $e');
    } finally {
      if (mounted) {
        setState(() => _requestingReminder = false);
        widget.onComplete();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      key: const ValueKey('casa_tibet_onboarding'),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: AdaptivePageBody(
          maxWidth: 640,
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _controller,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (index) => setState(() => _pageIndex = index),
                  children: [
                    _WelcomeStep(
                      onContinue: _goNext,
                      l10n: l10n,
                    ),
                    _OpenToolsStep(
                      onContinue: _goNext,
                      l10n: l10n,
                    ),
                    _RemindersStep(
                      l10n: l10n,
                      requesting: _requestingReminder,
                      onEnable: _enableRemindersAndFinish,
                      onSkip: widget.onComplete,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: padding16),
                child: OnboardingProgressIndicator(
                  currentIndex: _pageIndex,
                  totalSteps: _totalSteps,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep({required this.onContinue, required this.l10n});

  final VoidCallback onContinue;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);

    return Padding(
      key: const ValueKey('casa_tibet_onboarding_step_1'),
      padding: const EdgeInsets.all(padding24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Icon(
            Icons.self_improvement,
            size: 64,
            color: context.brandAccent,
          ),
          const SizedBox(height: padding24),
          Text(
            l10n.casaTibetOnboardingWelcomeTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: padding16),
          Text(
            l10n.casaTibetOnboardingWelcomeBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: muted,
              fontSize: 17,
              height: 1.55,
            ),
          ),
          const Spacer(),
          SizedBox(
            height: 52,
            child: FilledButton(
              key: const ValueKey('casa_tibet_onboarding_next_1'),
              onPressed: onContinue,
              child: Text(l10n.casaTibetOnboardingContinue),
            ),
          ),
        ],
      ),
    );
  }
}

class _OpenToolsStep extends StatelessWidget {
  const _OpenToolsStep({required this.onContinue, required this.l10n});

  final VoidCallback onContinue;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);

    return Padding(
      key: const ValueKey('casa_tibet_onboarding_step_2'),
      padding: const EdgeInsets.all(padding24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
                const SizedBox(height: padding16),
                Text(
                  l10n.casaTibetOnboardingToolsTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: padding8),
                Text(
                  l10n.casaTibetOnboardingToolsBody,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: padding24),
                _ToolHighlightTile(
                  icon: Icons.timer_outlined,
                  title: l10n.casaTibetOnboardingToolTimerTitle,
                  description: l10n.casaTibetOnboardingToolTimerDesc,
                ),
                const SizedBox(height: padding12),
                _ToolHighlightTile(
                  icon: Icons.event_outlined,
                  title: l10n.casaTibetOnboardingToolCalendarTitle,
                  description: l10n.casaTibetOnboardingToolCalendarDesc,
                ),
                const SizedBox(height: padding12),
                _ToolHighlightTile(
                  icon: Icons.menu_book_outlined,
                  title: l10n.casaTibetOnboardingToolSadhanasTitle,
                  description: l10n.casaTibetOnboardingToolSadhanasDesc,
                ),
              ],
            ),
          ),
          const SizedBox(height: padding12),
          SizedBox(
            height: 52,
            child: FilledButton(
              key: const ValueKey('casa_tibet_onboarding_next_2'),
              onPressed: onContinue,
              child: Text(l10n.casaTibetOnboardingContinue),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolHighlightTile extends StatelessWidget {
  const _ToolHighlightTile({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.72);
    return Container(
      padding: const EdgeInsets.all(padding16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacityValue(0.22),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.brandAccent, size: 28),
          const SizedBox(width: padding16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RemindersStep extends StatelessWidget {
  const _RemindersStep({
    required this.l10n,
    required this.requesting,
    required this.onEnable,
    required this.onSkip,
  });

  final AppLocalizations l10n;
  final bool requesting;
  final VoidCallback onEnable;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);

    return Padding(
      key: const ValueKey('casa_tibet_onboarding_step_3'),
      padding: const EdgeInsets.all(padding24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Icon(
            Icons.notifications_none_outlined,
            size: 60,
            color: context.brandAccent,
          ),
          const SizedBox(height: padding24),
          Text(
            l10n.casaTibetOnboardingRemindersTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: padding16),
          Text(
            l10n.casaTibetOnboardingRemindersBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: muted,
              fontSize: 17,
              height: 1.55,
            ),
          ),
          const Spacer(),
          SizedBox(
            height: 52,
            child: FilledButton(
              key: const ValueKey('casa_tibet_onboarding_enable_reminders'),
              onPressed: requesting ? null : onEnable,
              child: requesting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.casaTibetOnboardingEnableReminders),
            ),
          ),
          const SizedBox(height: padding12),
          SizedBox(
            height: 48,
            child: TextButton(
              key: const ValueKey('casa_tibet_onboarding_skip_reminders'),
              onPressed: requesting ? null : onSkip,
              child: Text(l10n.casaTibetOnboardingSkipReminders),
            ),
          ),
        ],
      ),
    );
  }
}
