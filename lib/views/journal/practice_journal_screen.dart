import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/journal/practice_journal_models.dart';
import 'package:medito/providers/journal/practice_journal_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/journal/journal_entry_editor_sheet.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Calm private practice journal supporting practice, dream, and reflection entries.
class PracticeJournalScreen extends ConsumerWidget {
  const PracticeJournalScreen({super.key});

  String _typeLabel(AppLocalizations l10n, JournalEntryType type) {
    switch (type) {
      case JournalEntryType.practice:
        return l10n.journalEntryTypePractice;
      case JournalEntryType.dream:
        return l10n.journalEntryTypeDream;
      case JournalEntryType.reflection:
        return l10n.journalEntryTypeReflection;
    }
  }

  IconData _typeIcon(JournalEntryType type) {
    switch (type) {
      case JournalEntryType.practice:
        return Icons.self_improvement_outlined;
      case JournalEntryType.dream:
        return Icons.nights_stay_outlined;
      case JournalEntryType.reflection:
        return Icons.auto_awesome_outlined;
    }
  }

  String? _formatDate(PracticeJournalEntry entry) {
    if (entry.practiceDate != null && entry.practiceDate!.trim().isNotEmpty) {
      return entry.practiceDate!.trim();
    }
    final ts = entry.createdAt?.toLocal();
    if (ts == null) return null;
    final y = ts.year.toString().padLeft(4, '0');
    final m = ts.month.toString().padLeft(2, '0');
    final d = ts.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final journalAsync = ref.watch(practiceJournalProvider);
    final selectedType = ref.watch(journalTypeFilterProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.journalTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('journal_new_entry_button'),
        onPressed: () => showJournalEntryEditorSheet(context),
        icon: const Icon(Icons.edit_note_outlined),
        label: Text(l10n.journalNewEntry),
      ),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: journalAsync.when(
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
                    l10n.journalLoadError,
                    key: const ValueKey('journal_error_text'),
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: padding16),
                  OutlinedButton(
                    key: const ValueKey('journal_retry_button'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => ref.invalidate(practiceJournalProvider),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          ),
          data: (journalState) {
            final filtered = journalState.filteredBy(selectedType);

            return RefreshIndicator(
              onRefresh: () =>
                  ref.read(practiceJournalProvider.notifier).refresh(),
              child: ListView(
                key: const ValueKey('journal_list'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  padding16,
                  padding12,
                  padding16,
                  96,
                ),
                children: [
                  Wrap(
                    spacing: padding8,
                    runSpacing: padding8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        key: const ValueKey('journal_summary_pill'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withOpacityValue(0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.menu_book_outlined,
                              size: 18,
                              color: accent,
                            ),
                            const SizedBox(width: padding8),
                            Text(
                              l10n.journalSummaryTotal(
                                journalState.summary.totalEntries,
                              ),
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: padding12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          key: const ValueKey('journal_filter_all'),
                          label: Text(l10n.all),
                          selected: selectedType == null,
                          onSelected: (_) => ref
                              .read(journalTypeFilterProvider.notifier)
                              .select(null),
                        ),
                        const SizedBox(width: padding8),
                        for (final type in JournalEntryType.values) ...[
                          ChoiceChip(
                            key: ValueKey('journal_filter_${type.wire}'),
                            label: Text(_typeLabel(l10n, type)),
                            selected: selectedType == type,
                            onSelected: (_) => ref
                                .read(journalTypeFilterProvider.notifier)
                                .select(type),
                          ),
                          const SizedBox(width: padding8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: padding16),
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Column(
                        children: [
                          Icon(
                            Icons.auto_stories_outlined,
                            size: 48,
                            color: accent,
                          ),
                          const SizedBox(height: padding16),
                          Text(
                            l10n.journalEmptyTitle,
                            key: const ValueKey('journal_empty_title'),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: padding8),
                          Text(
                            l10n.journalEmptyBody,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withOpacityValue(0.75),
                              height: 1.4,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    for (final entry in filtered)
                      _JournalEntryCard(
                        entry: entry,
                        typeLabel: _typeLabel(l10n, entry.entryType),
                        typeIcon: _typeIcon(entry.entryType),
                        dateLabel: _formatDate(entry),
                        onTap: () => showJournalEntryEditorSheet(
                          context,
                          existing: entry,
                        ),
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

class _JournalEntryCard extends StatelessWidget {
  const _JournalEntryCard({
    required this.entry,
    required this.typeLabel,
    required this.typeIcon,
    required this.dateLabel,
    required this.onTap,
  });

  final PracticeJournalEntry entry;
  final String typeLabel;
  final IconData typeIcon;
  final String? dateLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.72);

    return Card(
      key: ValueKey('journal_entry_${entry.id}'),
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
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(typeIcon, size: 15, color: accent),
                        const SizedBox(width: 6),
                        Text(
                          typeLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (dateLabel != null)
                    Text(
                      dateLabel!,
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                ],
              ),
              if (entry.title != null && entry.title!.trim().isNotEmpty) ...[
                const SizedBox(height: padding12),
                Text(
                  entry.title!,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: padding8),
              Text(
                entry.body,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacityValue(0.88),
                  height: 1.45,
                ),
              ),
              if (entry.moodTag != null && entry.moodTag!.trim().isNotEmpty) ...[
                const SizedBox(height: padding12),
                Chip(
                  label: Text(entry.moodTag!),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
