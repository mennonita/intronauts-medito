import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/attention/attention_checkin_models.dart';
import 'package:medito/providers/attention/attention_checkin_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Quick contemplative attention check-in screen with recent check-ins history.
class AttentionCheckinScreen extends ConsumerStatefulWidget {
  const AttentionCheckinScreen({super.key});

  @override
  ConsumerState<AttentionCheckinScreen> createState() =>
      _AttentionCheckinScreenState();
}

class _AttentionCheckinScreenState
    extends ConsumerState<AttentionCheckinScreen> {
  final _noteController = TextEditingController();
  int? _selectedLevel;
  bool _submitting = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _clarityLabel(AppLocalizations l10n, int level) {
    switch (level) {
      case 1:
        return l10n.attentionLevelLow;
      case 3:
        return l10n.attentionLevelHigh;
      default:
        return l10n.attentionLevelMedium;
    }
  }

  String? _formatTimestamp(DateTime? timestamp) {
    final local = timestamp?.toLocal();
    if (local == null) return null;
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d · $hh:$mm';
  }

  Future<void> _submit() async {
    final level = _selectedLevel;
    if (level == null || _submitting) return;
    final l10n = AppLocalizations.of(context)!;

    setState(() => _submitting = true);
    try {
      await ref
          .read(attentionCheckinsProvider.notifier)
          .submitCheckin(
            clarityLevel: level,
            note: _noteController.text.trim(),
          );
      if (!mounted) return;
      _noteController.clear();
      setState(() {
        _selectedLevel = null;
        _submitting = false;
      });
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(l10n.attentionSubmittedToast)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(l10n.attentionLoadError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final checkinsAsync = ref.watch(attentionCheckinsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.attentionTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(attentionCheckinsProvider.notifier).refresh(),
          child: ListView(
            key: const ValueKey('attention_screen_list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              padding16,
              padding12,
              padding16,
              padding24,
            ),
            children: [
              Card(
                key: const ValueKey('attention_checkin_card'),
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
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.attentionPrompt,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.attentionClarityLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacityValue(
                            0.72,
                          ),
                        ),
                      ),
                      const SizedBox(height: padding16),
                      Row(
                        children: [
                          for (final level in const [1, 2, 3]) ...[
                            if (level > 1) const SizedBox(width: padding8),
                            Expanded(
                              child: _ClarityOptionButton(
                                key: ValueKey('attention_level_$level'),
                                label: _clarityLabel(l10n, level),
                                selected: _selectedLevel == level,
                                accent: accent,
                                onPressed: _submitting
                                    ? null
                                    : () => setState(
                                        () => _selectedLevel = level,
                                      ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: padding16),
                      TextField(
                        key: const ValueKey('attention_note_field'),
                        controller: _noteController,
                        enabled: !_submitting,
                        maxLength: 280,
                        minLines: 2,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: l10n.attentionNoteLabel,
                          hintText: l10n.attentionNoteHint,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: padding12),
                      FilledButton(
                        key: const ValueKey('attention_submit_button'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: (_selectedLevel == null || _submitting)
                            ? null
                            : _submit,
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(l10n.attentionSubmitButton),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: padding24),
              Text(
                l10n.attentionHistoryTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: padding12),
              checkinsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: padding24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => Card(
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
                      children: [
                        Text(
                          l10n.attentionLoadError,
                          key: const ValueKey('attention_error_text'),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: padding12),
                        OutlinedButton(
                          key: const ValueKey('attention_retry_button'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 44),
                          ),
                          onPressed: () =>
                              ref.invalidate(attentionCheckinsProvider),
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (checkins) {
                  if (checkins.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: padding24),
                      child: Text(
                        l10n.attentionHistoryEmpty,
                        key: const ValueKey('attention_history_empty'),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacityValue(
                            0.72,
                          ),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final checkin in checkins)
                        _AttentionHistoryCard(
                          checkin: checkin,
                          clarityLabel: _clarityLabel(
                            l10n,
                            checkin.clarityLevel,
                          ),
                          timestampLabel: _formatTimestamp(checkin.recordedAt),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClarityOptionButton extends StatelessWidget {
  const _ClarityOptionButton({
    super.key,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (selected) {
      return FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          backgroundColor: accent,
        ),
        onPressed: onPressed,
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        side: BorderSide(
          color: theme.colorScheme.outline.withOpacityValue(0.35),
        ),
      ),
      onPressed: onPressed,
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _AttentionHistoryCard extends StatelessWidget {
  const _AttentionHistoryCard({
    required this.checkin,
    required this.clarityLabel,
    required this.timestampLabel,
  });

  final AttentionCheckin checkin;
  final String clarityLabel;
  final String? timestampLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.72);

    return Card(
      key: ValueKey('attention_checkin_${checkin.id}'),
      margin: const EdgeInsets.only(bottom: padding12),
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
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withOpacityValue(0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    clarityLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                if (timestampLabel != null)
                  Text(
                    timestampLabel!,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
              ],
            ),
            if (checkin.note != null && checkin.note!.trim().isNotEmpty) ...[
              const SizedBox(height: padding8),
              Text(
                checkin.note!,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
