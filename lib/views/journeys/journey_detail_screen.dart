import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/journeys/journey_models.dart';
import 'package:medito/providers/journeys/journeys_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/attention/attention_checkin_screen.dart';
import 'package:medito/views/track/track_view.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Detail view for a guided journey: overview, enrollment CTA, ordered steps,
/// step completion, and direct launch to step practices.
class JourneyDetailScreen extends ConsumerStatefulWidget {
  const JourneyDetailScreen({
    super.key,
    required this.journeyId,
    this.onOpenPractice,
  });

  final String journeyId;

  /// Optional hook for opening a practice track by `contentId` (useful in tests).
  final void Function(BuildContext context, String contentId)? onOpenPractice;

  @override
  ConsumerState<JourneyDetailScreen> createState() =>
      _JourneyDetailScreenState();
}

class _JourneyDetailScreenState extends ConsumerState<JourneyDetailScreen> {
  bool _enrolling = false;
  final Set<String> _completingSteps = <String>{};

  Future<void> _handleEnroll() async {
    if (_enrolling) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _enrolling = true);
    try {
      await ref.read(journeyDetailProvider(widget.journeyId).notifier).enroll();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(l10n.journeysLoadError)));
      }
    } finally {
      if (mounted) setState(() => _enrolling = false);
    }
  }

  Future<void> _handleCompleteStep(String stepId) async {
    if (_completingSteps.contains(stepId)) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _completingSteps.add(stepId));
    try {
      await ref
          .read(journeyDetailProvider(widget.journeyId).notifier)
          .completeStep(stepId);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(l10n.journeysLoadError)));
      }
    } finally {
      if (mounted) setState(() => _completingSteps.remove(stepId));
    }
  }

  void _openStepTarget(JourneyStep step) {
    if (step.kind == 'check-in') {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AttentionCheckinScreen()),
      );
      return;
    }
    final contentId = step.contentId;
    if (contentId == null) return;
    if (widget.onOpenPractice != null) {
      widget.onOpenPractice!(context, contentId);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TrackView(trackId: contentId)),
    );
  }

  bool _canOpenStepTarget(JourneyStep step) {
    if (step.kind == 'check-in') return true;
    if (step.contentId == null) return false;
    return step.contentType == null || step.contentType == 'audio';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final detailAsync = ref.watch(journeyDetailProvider(widget.journeyId));
    final title = detailAsync.value?.title ?? l10n.journeysTitle;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(padding24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.journeysLoadError,
                    key: const ValueKey('journey_detail_error_text'),
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: padding16),
                  OutlinedButton(
                    key: const ValueKey('journey_detail_retry_button'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () =>
                        ref.invalidate(journeyDetailProvider(widget.journeyId)),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ),
          data: (detail) {
            return RefreshIndicator(
              onRefresh: () => ref
                  .read(journeyDetailProvider(widget.journeyId).notifier)
                  .refresh(),
              child: ListView(
                key: const ValueKey('journey_detail_list'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  padding16,
                  padding12,
                  padding16,
                  padding24,
                ),
                children: [
                  _JourneyHeaderCard(
                    detail: detail,
                    enrolling: _enrolling,
                    onEnroll: _handleEnroll,
                  ),
                  const SizedBox(height: padding16),
                  for (var i = 0; i < detail.steps.length; i++)
                    _JourneyStepCard(
                      step: detail.steps[i],
                      displayIndex: i + 1,
                      enrolled: detail.enrolled,
                      completed: detail.isStepCompleted(detail.steps[i]),
                      completing: _completingSteps.contains(detail.steps[i].id),
                      onComplete: () => _handleCompleteStep(detail.steps[i].id),
                      onOpenPractice: _canOpenStepTarget(detail.steps[i])
                          ? () => _openStepTarget(detail.steps[i])
                          : null,
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _JourneyHeaderCard extends StatelessWidget {
  const _JourneyHeaderCard({
    required this.detail,
    required this.enrolling,
    required this.onEnroll,
  });

  final JourneyDetail detail;
  final bool enrolling;
  final VoidCallback onEnroll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);
    final description = detail.description ?? detail.summary;

    final badgeLabel = detail.isCompleted
        ? l10n.journeysCompletedBadge
        : detail.enrolled
        ? l10n.journeysEnrolledBadge
        : null;

    return Card(
      elevation: 0,
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withOpacityValue(0.22),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(padding16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    detail.title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (badgeLabel != null) ...[
                  const SizedBox(width: padding8),
                  Container(
                    key: const ValueKey('journey_detail_status_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: detail.isCompleted
                          ? accent.withOpacityValue(0.18)
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badgeLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: detail.isCompleted
                            ? accent
                            : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (description != null) ...[
              const SizedBox(height: padding12),
              Text(
                description,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: muted,
                  height: 1.45,
                ),
              ),
            ],
            if (detail.totalSteps > 0) ...[
              const SizedBox(height: padding16),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  key: const ValueKey('journey_detail_progress'),
                  value: detail.progress,
                  minHeight: 8,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              const SizedBox(height: padding8),
              Text(
                l10n.journeysProgressLabel(
                  detail.completedStepsCount,
                  detail.totalSteps,
                ),
                key: const ValueKey('journey_detail_progress_label'),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
            if (!detail.enrolled) ...[
              const SizedBox(height: padding16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('journey_enroll_button'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: enrolling ? null : onEnroll,
                  child: enrolling
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.journeysEnrollButton),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _JourneyStepCard extends StatelessWidget {
  const _JourneyStepCard({
    required this.step,
    required this.displayIndex,
    required this.enrolled,
    required this.completed,
    required this.completing,
    required this.onComplete,
    required this.onOpenPractice,
  });

  final JourneyStep step;
  final int displayIndex;
  final bool enrolled;
  final bool completed;
  final bool completing;
  final VoidCallback onComplete;
  final VoidCallback? onOpenPractice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);

    return Card(
      key: ValueKey('journey_step_${step.id}'),
      margin: const EdgeInsets.only(bottom: padding12),
      elevation: 0,
      color: completed ? accent.withOpacityValue(0.06) : theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: completed
              ? accent.withOpacityValue(0.45)
              : theme.colorScheme.outline.withOpacityValue(0.22),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(padding16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: completed
                      ? accent
                      : theme.colorScheme.surfaceContainerHighest,
                  foregroundColor: completed
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface,
                  child: completed
                      ? const Icon(Icons.check, size: 18)
                      : Text(
                          '$displayIndex',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
                const SizedBox(width: padding12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (step.summary != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          step.summary!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: muted,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (step.instructions != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          step.instructions!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (step.prompt != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          step.prompt!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: accent,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: padding12),
            Wrap(
              spacing: padding8,
              runSpacing: padding8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (onOpenPractice != null)
                  OutlinedButton.icon(
                    key: ValueKey('journey_step_open_practice_${step.id}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 44),
                    ),
                    onPressed: onOpenPractice,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(l10n.journeysOpenPracticeButton),
                  ),
                if (completed)
                  Chip(
                    key: ValueKey('journey_step_completed_${step.id}'),
                    avatar: Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: accent,
                    ),
                    label: Text(l10n.journeysStepCompletedLabel),
                    backgroundColor: accent.withOpacityValue(0.12),
                    side: BorderSide.none,
                  )
                else if (enrolled)
                  FilledButton.tonalIcon(
                    key: ValueKey('journey_step_complete_${step.id}'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 44),
                    ),
                    onPressed: completing ? null : onComplete,
                    icon: completing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_outlined),
                    label: Text(l10n.journeysStepCompleteButton),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
