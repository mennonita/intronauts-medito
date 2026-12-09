import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/journeys/journey_models.dart';
import 'package:medito/providers/journeys/journeys_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/journeys/journey_detail_screen.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Calm list of guided journeys with progress indicators and pull-to-refresh.
class JourneysListScreen extends ConsumerWidget {
  const JourneysListScreen({super.key, this.onOpenJourney});

  /// Optional navigation override for tests or custom host routing.
  final void Function(BuildContext context, JourneySummary journey)?
  onOpenJourney;

  void _openDetail(BuildContext context, JourneySummary journey) {
    if (onOpenJourney != null) {
      onOpenJourney!(context, journey);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JourneyDetailScreen(journeyId: journey.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final journeysAsync = ref.watch(journeysListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.journeysTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: journeysAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(padding24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_off_outlined,
                    size: 44,
                    color: theme.colorScheme.onSurface.withOpacityValue(0.6),
                  ),
                  const SizedBox(height: padding12),
                  Text(
                    l10n.journeysLoadError,
                    key: const ValueKey('journeys_error_text'),
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: padding16),
                  OutlinedButton(
                    key: const ValueKey('journeys_retry_button'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => ref.invalidate(journeysListProvider),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ),
          data: (journeys) {
            if (journeys.isEmpty) {
              return RefreshIndicator(
                onRefresh: () =>
                    ref.read(journeysListProvider.notifier).refresh(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(padding24),
                  children: [
                    const SizedBox(height: 36),
                    Icon(
                      Icons.explore_outlined,
                      size: 48,
                      color: context.brandAccent,
                    ),
                    const SizedBox(height: padding16),
                    Text(
                      l10n.journeysEmptyTitle,
                      key: const ValueKey('journeys_empty_title'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: padding8),
                    Text(
                      l10n.journeysEmptyBody,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacityValue(
                          0.75,
                        ),
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(journeysListProvider.notifier).refresh(),
              child: ListView.builder(
                key: const ValueKey('journeys_list'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  padding16,
                  padding12,
                  padding16,
                  padding24,
                ),
                itemCount: journeys.length,
                itemBuilder: (context, index) {
                  final journey = journeys[index];
                  return _JourneySummaryCard(
                    journey: journey,
                    onTap: () => _openDetail(context, journey),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _JourneySummaryCard extends StatelessWidget {
  const _JourneySummaryCard({required this.journey, required this.onTap});

  final JourneySummary journey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.75);

    final badgeLabel = journey.isCompleted
        ? l10n.journeysCompletedBadge
        : journey.enrolled
        ? l10n.journeysEnrolledBadge
        : null;

    return Card(
      key: ValueKey('journey_card_${journey.id}'),
      margin: const EdgeInsets.only(bottom: padding12),
      elevation: 0,
      color: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withOpacityValue(0.22),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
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
                      journey.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (badgeLabel != null) ...[
                    const SizedBox(width: padding8),
                    Container(
                      key: ValueKey('journey_badge_${journey.id}'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: journey.isCompleted
                            ? accent.withOpacityValue(0.18)
                            : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badgeLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: journey.isCompleted
                              ? accent
                              : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (journey.summary != null) ...[
                const SizedBox(height: padding8),
                Text(
                  journey.summary!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: muted,
                    height: 1.4,
                  ),
                ),
              ],
              if (journey.stepCount > 0) ...[
                const SizedBox(height: padding16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    key: ValueKey('journey_progress_${journey.id}'),
                    value: journey.progress,
                    minHeight: 7,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
                const SizedBox(height: padding8),
                Text(
                  l10n.journeysProgressLabel(
                    journey.completedStepsCount,
                    journey.stepCount,
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
