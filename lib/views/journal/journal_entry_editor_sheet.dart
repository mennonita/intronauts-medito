import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/journal/practice_journal_models.dart';
import 'package:medito/providers/journal/practice_journal_provider.dart';

/// Opens the modal bottom sheet to create or edit a private practice journal entry.
Future<PracticeJournalEntry?> showJournalEntryEditorSheet(
  BuildContext context, {
  PracticeJournalEntry? existing,
}) {
  return showModalBottomSheet<PracticeJournalEntry>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => JournalEntryEditorSheet(existing: existing),
  );
}

/// Modal editor for creating or updating a practice, dream, or reflection note.
class JournalEntryEditorSheet extends ConsumerStatefulWidget {
  const JournalEntryEditorSheet({super.key, this.existing});

  final PracticeJournalEntry? existing;

  @override
  ConsumerState<JournalEntryEditorSheet> createState() =>
      _JournalEntryEditorSheetState();
}

class _JournalEntryEditorSheetState
    extends ConsumerState<JournalEntryEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late JournalEntryType _entryType;
  bool _saving = false;
  String? _bodyError;
  String? _submitError;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _entryType = widget.existing?.entryType ?? JournalEntryType.practice;
    _titleController = TextEditingController(
      text: widget.existing?.title ?? '',
    );
    _bodyController = TextEditingController(text: widget.existing?.body ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    final trimmedBody = _bodyController.text.trim();
    final trimmedTitle = _titleController.text.trim();

    if (trimmedBody.isEmpty) {
      setState(() {
        _bodyError = l10n.journalEntryBodyLabel;
        _submitError = null;
      });
      return;
    }

    setState(() {
      _bodyError = null;
      _submitError = null;
      _saving = true;
    });

    try {
      final notifier = ref.read(practiceJournalProvider.notifier);
      final saved = _isEditing
          ? await notifier.updateEntry(
              widget.existing!.id,
              UpdateJournalEntryInput(
                entryType: _entryType,
                title: trimmedTitle,
                body: trimmedBody,
              ),
            )
          : await notifier.createEntry(
              CreateJournalEntryInput(
                entryType: _entryType,
                title: trimmedTitle.isEmpty ? null : trimmedTitle,
                body: trimmedBody,
              ),
            );
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(l10n.journalSavedToast)));
      Navigator.of(context).pop(saved);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _submitError = l10n.journalLoadError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        padding16,
        padding8,
        padding16,
        padding24 + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          key: const ValueKey('journal_editor_sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? l10n.journalEditEntry : l10n.journalNewEntry,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.close,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: padding16),
            SegmentedButton<JournalEntryType>(
              key: const ValueKey('journal_editor_type_selector'),
              style: SegmentedButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
              segments: [
                ButtonSegment(
                  value: JournalEntryType.practice,
                  label: Text(l10n.journalEntryTypePractice),
                ),
                ButtonSegment(
                  value: JournalEntryType.dream,
                  label: Text(l10n.journalEntryTypeDream),
                ),
                ButtonSegment(
                  value: JournalEntryType.reflection,
                  label: Text(l10n.journalEntryTypeReflection),
                ),
              ],
              selected: {_entryType},
              onSelectionChanged: _saving
                  ? null
                  : (selection) => setState(() {
                      _entryType = selection.first;
                    }),
            ),
            const SizedBox(height: padding16),
            TextField(
              key: const ValueKey('journal_editor_title_field'),
              controller: _titleController,
              enabled: !_saving,
              maxLength: 160,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.journalEntryTitleLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: padding12),
            TextField(
              key: const ValueKey('journal_editor_body_field'),
              controller: _bodyController,
              enabled: !_saving,
              minLines: 4,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_bodyError != null) setState(() => _bodyError = null);
              },
              decoration: InputDecoration(
                labelText: l10n.journalEntryBodyLabel,
                border: const OutlineInputBorder(),
                errorText: _bodyError,
              ),
            ),
            if (_submitError != null) ...[
              const SizedBox(height: padding12),
              Text(
                _submitError!,
                key: const ValueKey('journal_editor_error'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: padding24),
            FilledButton(
              key: const ValueKey('journal_editor_save_button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.journalSaveButton),
            ),
          ],
        ),
      ),
    );
  }
}
