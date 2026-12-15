import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/dream_yoga/dream_yoga_theme.dart';

/// Vista 100 % privada de patrones personales de Yoga de los Sueños.
class DreamPatternsView extends ConsumerStatefulWidget {
  const DreamPatternsView({super.key, this.onUseForMild});

  final ValueChanged<String>? onUseForMild;

  @override
  ConsumerState<DreamPatternsView> createState() => _DreamPatternsViewState();
}

class _DreamPatternsViewState extends ConsumerState<DreamPatternsView> {
  static const _windows = <int>[7, 30, 90];
  int _selectedDays = 30;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.72);
    final patternsAsync = ref.watch(dreamYogaPatternsProvider(_selectedDays));

    return ListView(
      key: const ValueKey('dream_patterns_view'),
      padding: const EdgeInsets.fromLTRB(padding16, padding8, padding16, 96),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.lock_outline, size: 18, color: muted),
            const SizedBox(width: padding8),
            Expanded(
              child: Text(
                l10n.dreamYogaPatternsPrivacyNote,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: padding12),
        Wrap(
          spacing: padding8,
          runSpacing: padding8,
          children: [
            for (final days in _windows)
              ChoiceChip(
                key: ValueKey('dream_patterns_window_$days'),
                label: Text(l10n.dreamYogaPatternsWindowDays(days)),
                selected: _selectedDays == days,
                onSelected: (_) {
                  if (_selectedDays != days) {
                    setState(() => _selectedDays = days);
                  }
                },
              ),
          ],
        ),
        const SizedBox(height: padding16),
        patternsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(padding20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.dreamYogaLoadError,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: padding12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () =>
                        ref.invalidate(dreamYogaPatternsProvider(_selectedDays)),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ),
          data: (summary) => _PatternsContent(
            summary: summary,
            accent: accent,
            muted: muted,
            onUseForMild: widget.onUseForMild,
          ),
        ),
      ],
    );
  }
}

class _PatternsContent extends StatelessWidget {
  const _PatternsContent({
    required this.summary,
    required this.accent,
    required this.muted,
    required this.onUseForMild,
  });

  final DreamYogaPatternsSummary summary;
  final Color accent;
  final Color muted;
  final ValueChanged<String>? onUseForMild;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final lucidityCounts = <DreamLucidityLevel, int>{
      DreamLucidityLevel.nonLucid: summary.nonLucidCount,
      DreamLucidityLevel.preLucid: summary.preLucidCount,
      DreamLucidityLevel.lucid: summary.lucidCount,
      DreamLucidityLevel.clearLight: summary.clearLightCount,
    };
    final maxLucidityCount = lucidityCounts.values.fold<int>(
      0,
      (prev, value) => value > prev ? value : prev,
    );
    final maxCategoryCount = summary.categoryCounts.values.fold<int>(
      0,
      (prev, value) => value > prev ? value : prev,
    );
    final totalStageEntries = summary.stageDistribution.values.fold<int>(
      0,
      (prev, value) => prev + value,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 320;
            final cardWidth = twoColumns
                ? (constraints.maxWidth - padding12) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: padding12,
              runSpacing: padding12,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _MetricCard(
                    key: const ValueKey('dream_patterns_recall_rate'),
                    label: l10n.dreamYogaMetricRecallRate,
                    value: '${summary.recallRatePct.round()}%',
                    detail: l10n.dreamYogaMetricRecallDetail(
                      summary.recalledEntries,
                      summary.totalEntries,
                    ),
                    accent: accent,
                    muted: muted,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _MetricCard(
                    key: const ValueKey('dream_patterns_streak'),
                    label: l10n.dreamYogaMetricStreak,
                    value: l10n.dreamYogaMetricStreakDays(
                      summary.currentRecallStreakDays,
                    ),
                    accent: accent,
                    muted: muted,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _MetricCard(
                    key: const ValueKey('dream_patterns_lucid'),
                    label: l10n.dreamYogaMetricLucid,
                    value: '${summary.lucidCount}',
                    detail: summary.preLucidCount > 0
                        ? l10n.dreamYogaMetricPreLucidDetail(
                            summary.preLucidCount,
                          )
                        : null,
                    accent: accent,
                    muted: muted,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _MetricCard(
                    key: const ValueKey('dream_patterns_prospective'),
                    label: l10n.dreamYogaMetricProspective,
                    value: '${summary.prospectiveHitRatePct.round()}%',
                    detail: l10n.dreamYogaMetricProspectiveDetail(
                      summary.prospectiveHitTargets,
                      summary.prospectiveTotalTargets,
                    ),
                    accent: accent,
                    muted: muted,
                  ),
                ),
                SizedBox(
                  width: constraints.maxWidth,
                  child: _MetricCard(
                    key: const ValueKey('dream_patterns_daytime_checks'),
                    label: l10n.dreamYogaMetricDaytimeChecks,
                    value: '${summary.totalDaytimeChecks}',
                    accent: accent,
                    muted: muted,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: padding16),
        Card(
          key: const ValueKey('dream_patterns_lucidity_breakdown'),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: theme.colorScheme.outline.withOpacityValue(0.2),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(padding16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.dreamYogaSectionLucidity,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: padding12),
                for (final level in DreamLucidityLevel.values) ...[
                  _CategoryBarRow(
                    key: ValueKey('dream_patterns_lucidity_${level.wire}'),
                    label: dreamLucidityLabel(l10n, level),
                    count: lucidityCounts[level] ?? 0,
                    maxCount: maxLucidityCount,
                    accent: accent,
                    muted: muted,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: padding16),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: theme.colorScheme.outline.withOpacityValue(0.2),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(padding16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.dreamYogaPatternsCategoriesTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: padding12),
                for (final category in DreamSignCategory.values) ...[
                  _CategoryBarRow(
                    key: ValueKey('dream_patterns_cat_${category.wire}'),
                    label: dreamSignCategoryLabel(l10n, category),
                    count: summary.categoryCounts[category] ?? 0,
                    maxCount: maxCategoryCount,
                    accent: accent,
                    muted: muted,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: padding16),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: theme.colorScheme.outline.withOpacityValue(0.2),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(padding16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.dreamYogaPatternsTopSignsTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: padding12),
                if (summary.topDreamSigns.isEmpty)
                  Text(
                    l10n.dreamYogaPatternsTopSignsEmpty,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  )
                else
                  for (var i = 0; i < summary.topDreamSigns.length; i++) ...[
                    if (i > 0) const Divider(height: 20),
                    _TopSignRow(
                      sign: summary.topDreamSigns[i],
                      accent: accent,
                      muted: muted,
                      onUseForMild: onUseForMild,
                    ),
                  ],
              ],
            ),
          ),
        ),
        const SizedBox(height: padding16),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: theme.colorScheme.outline.withOpacityValue(0.2),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(padding16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.dreamYogaPatternsStagesTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: padding12),
                for (final stage in DreamPracticeStage.values) ...[
                  _CategoryBarRow(
                    key: ValueKey('dream_patterns_stage_${stage.wire}'),
                    label: dreamPracticeStageLabel(l10n, stage),
                    count: summary.stageDistribution[stage] ?? 0,
                    maxCount: totalStageEntries,
                    accent: accent,
                    muted: muted,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.detail,
    required this.accent,
    required this.muted,
  });

  final String label;
  final String value;
  final String? detail;
  final Color accent;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withOpacityValue(0.2),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(padding14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: 4),
              Text(
                detail!,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryBarRow extends StatelessWidget {
  const _CategoryBarRow({
    super.key,
    required this.label,
    required this.count,
    required this.maxCount,
    required this.accent,
    required this.muted,
  });

  final String label;
  final int count;
  final int maxCount;
  final Color accent;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraction = maxCount > 0 ? (count / maxCount).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
            Text(
              '$count',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: count > 0 ? accent : muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: fraction,
            color: accent,
            backgroundColor: theme.colorScheme.outline.withOpacityValue(0.16),
          ),
        ),
      ],
    );
  }
}

class _TopSignRow extends StatelessWidget {
  const _TopSignRow({
    required this.sign,
    required this.accent,
    required this.muted,
    required this.onUseForMild,
  });

  final DreamTopSign sign;
  final Color accent;
  final Color muted;
  final ValueChanged<String>? onUseForMild;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sign.label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${dreamSignCategoryLabel(l10n, sign.category)} · ×${sign.count}',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ),
        ),
        if (onUseForMild != null)
          OutlinedButton(
            key: ValueKey('dream_patterns_mild_${sign.slug}'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 44),
              foregroundColor: accent,
            ),
            onPressed: () => onUseForMild!(sign.label),
            child: Text(l10n.dreamYogaPatternsUseForMild),
          ),
      ],
    );
  }
}
