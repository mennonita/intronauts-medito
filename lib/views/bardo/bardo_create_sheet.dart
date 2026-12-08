import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/bardo/bardo_entry.dart';
import 'package:medito/providers/bardo/bardo_provider.dart';
import 'package:medito/utils/bardo_cycle.dart';
import 'package:timezone/timezone.dart' as tz;

const String _defaultBardoTimeZone = 'America/Mexico_City';

/// Abre la hoja modal para registrar una nueva plegaria del Bardo.
Future<BardoEntry?> showBardoCreateSheet(
  BuildContext context, {
  String? initialTimezone,
}) {
  return showModalBottomSheet<BardoEntry>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => BardoCreateSheet(initialTimezone: initialTimezone),
  );
}

/// Hoja accesible para dar de alta a una persona o mascota en el Bardo.
/// Valida localmente fecha, hora y cambio de horario con `computeBardoStage`
/// antes de enviar a `POST /medito/v1/bardo`.
class BardoCreateSheet extends ConsumerStatefulWidget {
  const BardoCreateSheet({super.key, this.initialTimezone});

  final String? initialTimezone;

  @override
  ConsumerState<BardoCreateSheet> createState() => _BardoCreateSheetState();
}

class _BardoCreateSheetState extends ConsumerState<BardoCreateSheet> {
  final _nameController = TextEditingController();
  final _relationController = TextEditingController();
  late final TextEditingController _dateController;
  final _timeController = TextEditingController();

  BardoSubjectKind _subjectKind = BardoSubjectKind.person;
  late final String _timezone;
  bool _submitting = false;
  String? _nameError;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _timezone = _resolveTimezone(widget.initialTimezone);
    final now = ref.read(bardoClockProvider)();
    _dateController = TextEditingController(
      text: _formatLocalDate(now, _timezone),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _relationController.dispose();
    _dateController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  static String _resolveTimezone(String? candidate) {
    ensureBardoTimeZonesInitialized();
    if (candidate != null && isValidBardoTimeZone(candidate)) {
      return candidate;
    }
    final localName = tz.local.name;
    if (isValidBardoTimeZone(localName) && localName != 'UTC') {
      return localName;
    }
    return _defaultBardoTimeZone;
  }

  static String _formatLocalDate(DateTime utcInstant, String timezone) {
    ensureBardoTimeZonesInitialized();
    final location = tz.getLocation(timezone);
    final local = tz.TZDateTime.fromMillisecondsSinceEpoch(
      location,
      utcInstant.toUtc().millisecondsSinceEpoch,
    );
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _pickDate() async {
    final now = ref.read(bardoClockProvider)();
    final parsed = DateTime.tryParse(_dateController.text.trim()) ?? now;
    final firstDate = DateTime(now.year - 1, 1, 1);
    final lastDate = DateTime(now.year, now.month, now.day);
    final initial = parsed.isAfter(lastDate)
        ? lastDate
        : parsed.isBefore(firstDate)
        ? firstDate
        : parsed;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
    setState(() {
      _dateController.text = formatted;
      _validationError = null;
    });
  }

  Future<void> _pickTime() async {
    TimeOfDay initial = TimeOfDay.now();
    final parts = _timeController.text.trim().split(':');
    if (parts.length >= 2) {
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null && h >= 0 && h <= 23 && m >= 0 && m <= 59) {
        initial = TimeOfDay(hour: h, minute: m);
      }
    }

    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      _timeController.text = formatted;
      _validationError = null;
    });
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final trimmedName = _nameController.text.trim();
    final trimmedDate = _dateController.text.trim();
    final trimmedTime = _timeController.text.trim();
    final trimmedRelation = _relationController.text.trim();

    if (trimmedName.isEmpty) {
      setState(() {
        _nameError = l10n.bardoNameLabel;
        _validationError = null;
      });
      return;
    }

    final now = ref.read(bardoClockProvider)();
    final stageCheck = computeBardoStage(
      deathDate: trimmedDate,
      deathTime: trimmedTime.isEmpty ? null : trimmedTime,
      timezone: _timezone,
      now: now,
    );

    if (stageCheck is BardoStageError) {
      final errorMessage = switch (stageCheck.reason) {
        BardoStageErrorReason.futureDeathTime => l10n.bardoErrorFutureDate,
        BardoStageErrorReason.nonexistentLocalTime => l10n.bardoErrorInvalidTime,
        BardoStageErrorReason.invalidLocalTime => l10n.bardoErrorInvalidTime,
        BardoStageErrorReason.invalidTimeZone => l10n.bardoErrorInvalidTime,
      };
      setState(() {
        _nameError = null;
        _validationError = errorMessage;
      });
      return;
    }

    setState(() {
      _nameError = null;
      _validationError = null;
      _submitting = true;
    });

    try {
      final created = await ref
          .read(bardoEntriesProvider.notifier)
          .createEntry(
            CreateBardoEntryInput(
              subjectName: trimmedName,
              subjectKind: _subjectKind,
              deathDate: trimmedDate,
              deathTime: trimmedTime.isEmpty ? null : trimmedTime,
              timezone: _timezone,
              relationNote: trimmedRelation.isEmpty ? null : trimmedRelation,
            ),
          );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } on ApiRejectedError catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _validationError = error.message.trim().isNotEmpty
            ? error.message
            : l10n.bardoErrorInvalidTime;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _validationError = l10n.socialTryAgain;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bodyStyle = theme.textTheme.bodyLarge?.copyWith(fontSize: 18);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        padding16,
        padding8,
        padding16,
        padding24 + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          key: const ValueKey('bardo_create_sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.bardoCreateTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 22,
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
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: padding16),
            SegmentedButton<BardoSubjectKind>(
              key: const ValueKey('bardo_create_subject_kind'),
              style: SegmentedButton.styleFrom(
                minimumSize: const Size(48, 48),
                textStyle: bodyStyle,
              ),
              segments: [
                ButtonSegment(
                  value: BardoSubjectKind.person,
                  icon: const Icon(Icons.person_outline),
                  label: Text(l10n.bardoSubjectPerson),
                ),
                ButtonSegment(
                  value: BardoSubjectKind.pet,
                  icon: const Icon(Icons.pets_outlined),
                  label: Text(l10n.bardoSubjectPet),
                ),
              ],
              selected: {_subjectKind},
              onSelectionChanged: _submitting
                  ? null
                  : (selection) => setState(() {
                      _subjectKind = selection.first;
                    }),
            ),
            const SizedBox(height: padding16),
            TextField(
              key: const ValueKey('bardo_create_name'),
              controller: _nameController,
              enabled: !_submitting,
              style: bodyStyle,
              maxLength: 120,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
              decoration: InputDecoration(
                labelText: l10n.bardoNameLabel,
                border: const OutlineInputBorder(),
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: padding12),
            TextField(
              key: const ValueKey('bardo_create_relation'),
              controller: _relationController,
              enabled: !_submitting,
              style: bodyStyle,
              maxLength: 1000,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.bardoRelationLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: padding12),
            TextField(
              key: const ValueKey('bardo_create_death_date'),
              controller: _dateController,
              enabled: !_submitting,
              style: bodyStyle,
              keyboardType: TextInputType.datetime,
              onChanged: (_) {
                if (_validationError != null) {
                  setState(() => _validationError = null);
                }
              },
              decoration: InputDecoration(
                labelText: l10n.bardoDeathDateLabel,
                hintText: 'AAAA-MM-DD',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  key: const ValueKey('bardo_create_date_picker'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: _submitting ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                ),
              ),
            ),
            const SizedBox(height: padding16),
            TextField(
              key: const ValueKey('bardo_create_death_time'),
              controller: _timeController,
              enabled: !_submitting,
              style: bodyStyle,
              keyboardType: TextInputType.datetime,
              onChanged: (_) {
                if (_validationError != null) {
                  setState(() => _validationError = null);
                }
              },
              decoration: InputDecoration(
                labelText: l10n.bardoDeathTimeLabel,
                hintText: 'HH:mm',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  key: const ValueKey('bardo_create_time_picker'),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: _submitting ? null : _pickTime,
                  icon: const Icon(Icons.schedule_outlined),
                ),
              ),
            ),
            if (_validationError != null) ...[
              const SizedBox(height: padding16),
              Text(
                _validationError!,
                key: const ValueKey('bardo_create_error'),
                style: bodyStyle?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: padding24),
            FilledButton(
              key: const ValueKey('bardo_create_submit'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                textStyle: bodyStyle?.copyWith(fontWeight: FontWeight.w600),
              ),
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.bardoSaveButton),
            ),
          ],
        ),
      ),
    );
  }
}
