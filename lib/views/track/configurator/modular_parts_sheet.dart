import 'package:flutter/material.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/track/track.dart';
import 'package:medito/models/track/track_preset.dart';

/// Resultado al cerrar el selector de partes armables.
class ModularPartsSheetResult {
  const ModularPartsSheetResult({
    required this.choices,
    required this.rememberLastChoice,
    this.appliedPreset,
    this.resetToDefaults = false,
  });

  final List<SelectedPartChoice> choices;
  final bool rememberLastChoice;
  final TrackPreset? appliedPreset;
  final bool resetToDefaults;
}

/// Normaliza el grupo temático de una parte para agruparlo con etiquetas claras.
String normalizeModularSectionGroup(String? sectionGroup) {
  final normalized = sectionGroup?.trim().toLowerCase() ?? '';
  return switch (normalized) {
    'preliminares' ||
    'preliminaries' ||
    'apertura' ||
    'preparacion' ||
    'preparación' => 'preliminares',
    'practica' ||
    'práctica' ||
    'practice' ||
    'practica_principal' ||
    'main' => 'practica',
    'dedicatoria' ||
    'dedication' ||
    'cierre' ||
    'integracion' ||
    'integración' => 'dedicatoria',
    _ => 'other',
  };
}

String modularSectionGroupLabel(String groupKey, AppLocalizations l10n) =>
    switch (groupKey) {
      'preliminares' => l10n.modularGroupPreliminaries,
      'practica' => l10n.modularGroupPractice,
      'dedicatoria' => l10n.modularGroupDedication,
      _ => l10n.modularGroupOther,
    };

/// Hoja modal serena para personalizar partes, variantes y configuraciones
/// guardadas en meditaciones armables, con botones grandes (>=48dp) y texto legible.
class ModularPartsSheet extends StatefulWidget {
  const ModularPartsSheet({
    super.key,
    required this.parts,
    required this.initialChoices,
    required this.initialRememberLastChoice,
    required this.presets,
    required this.computeTotalSeconds,
    required this.onSavePreset,
    required this.onDeletePreset,
  });

  final List<TrackPart> parts;
  final List<SelectedPartChoice> initialChoices;
  final bool initialRememberLastChoice;
  final List<TrackPreset> presets;
  final int Function(List<SelectedPartChoice> choices) computeTotalSeconds;
  final Future<TrackPreset?> Function(
    String name,
    List<SelectedPartChoice> choices,
  )
  onSavePreset;
  final Future<void> Function(String presetId) onDeletePreset;

  @override
  State<ModularPartsSheet> createState() => _ModularPartsSheetState();
}

class _ModularPartsSheetState extends State<ModularPartsSheet> {
  late List<SelectedPartChoice> _choices;
  late List<TrackPreset> _presets;
  late bool _rememberLastChoice;
  TrackPreset? _appliedPreset;
  bool _resetToDefaults = false;

  bool _showSaveForm = false;
  bool _savingPreset = false;
  String? _statusMessage;
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _choices = List<SelectedPartChoice>.of(widget.initialChoices);
    _presets = [
      for (final preset in widget.presets)
        if (!preset.isLastUsed && preset.name.trim().isNotEmpty) preset,
    ];
    _rememberLastChoice = widget.initialRememberLastChoice;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  int get _enabledCount => _choices.where((choice) => choice.enabled).length;

  SelectedPartChoice _choiceFor(String partId) => _choices.firstWhere(
    (choice) => choice.partId == partId,
    orElse: () => SelectedPartChoice(partId: partId),
  );

  void _updateChoice(String partId, SelectedPartChoice next) {
    setState(() {
      _appliedPreset = null;
      _resetToDefaults = false;
      _statusMessage = null;
      _choices = [
        for (final choice in _choices)
          if (choice.partId == partId) next else choice,
      ];
    });
  }

  void _applyFullPreset() {
    setState(() {
      _appliedPreset = null;
      _resetToDefaults = true;
      _statusMessage = null;
      _choices = [
        for (final part in widget.parts)
          SelectedPartChoice(partId: part.id, enabled: true),
      ];
    });
  }

  void _applyPracticeOnlyPreset() {
    final hasPracticeGroup = widget.parts.any(
      (part) => normalizeModularSectionGroup(part.sectionGroup) == 'practica',
    );
    final next = <SelectedPartChoice>[
      for (final part in widget.parts)
        SelectedPartChoice(
          partId: part.id,
          enabled:
              !part.optional ||
              (hasPracticeGroup &&
                  normalizeModularSectionGroup(part.sectionGroup) ==
                      'practica'),
        ),
    ];
    // Garantiza al menos una parte activa aunque todas sean opcionales.
    if (!next.any((choice) => choice.enabled) && next.isNotEmpty) {
      next[0] = next[0].copyWith(enabled: true);
    }
    setState(() {
      _appliedPreset = null;
      _resetToDefaults = false;
      _statusMessage = null;
      _choices = next;
    });
  }

  void _applySavedPreset(TrackPreset preset) {
    final byId = {
      for (final choice in preset.selectedParts) choice.partId: choice,
    };
    final next = <SelectedPartChoice>[
      for (final part in widget.parts)
        _sanitizeChoiceForPart(part, byId[part.id]),
    ];
    if (!next.any((choice) => choice.enabled) && next.isNotEmpty) {
      next[0] = next[0].copyWith(enabled: true);
    }
    setState(() {
      _appliedPreset = preset;
      _resetToDefaults = false;
      _statusMessage = null;
      _choices = next;
    });
  }

  SelectedPartChoice _sanitizeChoiceForPart(
    TrackPart part,
    SelectedPartChoice? raw,
  ) {
    if (raw == null) {
      return SelectedPartChoice(
        partId: part.id,
        enabled: !part.optional || part.defaultEnabled,
      );
    }
    final enabled = !part.optional ? true : raw.enabled;
    final matchedVariant = part.variantById(raw.variantId);
    final variantId =
        matchedVariant == null ||
            (matchedVariant.kind == 'full' && matchedVariant.id == 'full')
        ? null
        : matchedVariant.id;
    return SelectedPartChoice(
      partId: part.id,
      enabled: enabled,
      variantId: variantId,
    );
  }

  Future<void> _submitSavePreset() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _savingPreset) return;
    setState(() {
      _savingPreset = true;
      _statusMessage = null;
    });
    try {
      final saved = await widget.onSavePreset(name, _choices);
      if (!mounted) return;
      if (saved != null) {
        final l10n = AppLocalizations.of(context)!;
        setState(() {
          _presets = [
            for (final preset in _presets)
              if (preset.id != saved.id) preset,
            saved,
          ];
          _showSaveForm = false;
          _nameController.clear();
          _statusMessage = l10n.modularPresetSaved;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _savingPreset = false);
      }
    }
  }

  Future<void> _deleteSavedPreset(TrackPreset preset) async {
    await widget.onDeletePreset(preset.id);
    if (!mounted) return;
    setState(() {
      _presets = [
        for (final item in _presets)
          if (item.id != preset.id) item,
      ];
      if (_appliedPreset?.id == preset.id) {
        _appliedPreset = null;
      }
    });
  }

  void _confirmAndClose() {
    Navigator.of(context).pop(
      ModularPartsSheetResult(
        choices: _choices,
        rememberLastChoice: _rememberLastChoice,
        appliedPreset: _appliedPreset,
        resetToDefaults: _resetToDefaults,
      ),
    );
  }

  List<({String groupKey, List<TrackPart> parts})> _groupedParts() {
    final orderedKeys = <String>[];
    final buckets = <String, List<TrackPart>>{};
    for (final part in widget.parts) {
      final key = normalizeModularSectionGroup(part.sectionGroup);
      if (!buckets.containsKey(key)) {
        orderedKeys.add(key);
        buckets[key] = <TrackPart>[];
      }
      buckets[key]!.add(part);
    }
    return [
      for (final key in orderedKeys) (groupKey: key, parts: buckets[key]!),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final groups = _groupedParts();
    final estimatedSeconds = widget.computeTotalSeconds(_choices);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.modularSheetTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: l10n.dismiss,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildQuickPresetsBar(l10n, theme),
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _statusMessage!,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 16,
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ],
                    if (_showSaveForm) ...[
                      const SizedBox(height: 12),
                      _buildSavePresetForm(l10n, theme),
                    ],
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        l10n.modularRememberLastChoice,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      value: _rememberLastChoice,
                      onChanged: (value) =>
                          setState(() => _rememberLastChoice = value),
                    ),
                    const SizedBox(height: 8),
                    for (final group in groups) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 10),
                        child: Text(
                          modularSectionGroupLabel(group.groupKey, l10n),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      for (final part in group.parts)
                        _buildPartCard(part, l10n, theme),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.trackConfiguratorTotalDuration,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: 18,
                          ),
                        ),
                      ),
                      Text(
                        _formatSeconds(estimatedSeconds),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _confirmAndClose,
                      child: Text(
                        l10n.continueText,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickPresetsBar(AppLocalizations l10n, ThemeData theme) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: OutlinedButton(
            onPressed: _applyFullPreset,
            child: Text(
              l10n.modularPresetFull,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: OutlinedButton(
            onPressed: _applyPracticeOnlyPreset,
            child: Text(
              l10n.modularPresetPracticeOnly,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
        for (final preset in _presets)
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: InputChip(
              label: Text(preset.name, style: const TextStyle(fontSize: 16)),
              selected: _appliedPreset?.id == preset.id,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onPressed: () => _applySavedPreset(preset),
              onDeleted: () => _deleteSavedPreset(preset),
              deleteButtonTooltipMessage: l10n.delete,
            ),
          ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: TextButton.icon(
            onPressed: () => setState(() => _showSaveForm = !_showSaveForm),
            icon: const Icon(Icons.bookmark_add_outlined),
            label: Text(
              l10n.modularSavePreset,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSavePresetForm(AppLocalizations l10n, ThemeData theme) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              style: const TextStyle(fontSize: 18),
              decoration: InputDecoration(
                hintText: l10n.modularPresetNameHint,
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submitSavePreset(),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: TextButton(
                    onPressed: _savingPreset
                        ? null
                        : () => setState(() {
                            _showSaveForm = false;
                            _nameController.clear();
                          }),
                    child: Text(
                      l10n.cancel,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: ElevatedButton(
                    onPressed: _savingPreset ? null : _submitSavePreset,
                    child: _savingPreset
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            l10n.modularSavePreset,
                            style: const TextStyle(fontSize: 16),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPartCard(
    TrackPart part,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    final choice = _choiceFor(part.id);
    final durationSeconds = choice.enabled
        ? (part.effectiveDurationMs(choice.variantId) / 1000).round()
        : 0;
    final options = _optionsForPart(part, l10n);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    part.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  choice.enabled
                      ? _formatSeconds(durationSeconds)
                      : l10n.modularVariantSkip,
                  style: theme.textTheme.bodyMedium?.copyWith(fontSize: 16),
                ),
              ],
            ),
            if (options.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in options)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: ChoiceChip(
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        label: Text(
                          option.label,
                          style: const TextStyle(fontSize: 16),
                        ),
                        selected: option.isSelected(choice),
                        onSelected: option.isDisabled(choice, _enabledCount)
                            ? null
                            : (_) => _updateChoice(
                                part.id,
                                option.apply(part.id),
                              ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<_PartOption> _optionsForPart(TrackPart part, AppLocalizations l10n) {
    if (!part.isCustomizable) return const <_PartOption>[];
    final options = <_PartOption>[];

    if (part.variants.isNotEmpty) {
      final hasFullVariant = part.variants.any(
        (variant) => variant.kind == 'full',
      );
      if (!hasFullVariant) {
        options.add(
          _PartOption(
            label: l10n.modularVariantFull,
            enabled: true,
            variantId: null,
            matchesDefaultFull: true,
          ),
        );
      }
      for (final variant in part.variants) {
        final label = variant.label.trim().isNotEmpty
            ? variant.label.trim()
            : switch (variant.kind) {
                'short' => l10n.modularVariantShort,
                'silence' => l10n.modularVariantSilence,
                _ => l10n.modularVariantFull,
              };
        final isDefaultFull = variant.kind == 'full' && variant.id == 'full';
        options.add(
          _PartOption(
            label: label,
            enabled: true,
            variantId: isDefaultFull ? null : variant.id,
            matchesDefaultFull: isDefaultFull,
          ),
        );
      }
    } else if (part.optional) {
      options.add(
        _PartOption(
          label: l10n.modularVariantFull,
          enabled: true,
          variantId: null,
          matchesDefaultFull: true,
        ),
      );
    }

    if (part.optional) {
      options.add(
        _PartOption(
          label: l10n.modularVariantSkip,
          enabled: false,
          variantId: null,
          matchesDefaultFull: false,
        ),
      );
    }

    return options;
  }

  String _formatSeconds(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

class _PartOption {
  const _PartOption({
    required this.label,
    required this.enabled,
    required this.variantId,
    required this.matchesDefaultFull,
  });

  final String label;
  final bool enabled;
  final String? variantId;
  final bool matchesDefaultFull;

  bool isSelected(SelectedPartChoice choice) {
    if (!enabled) return !choice.enabled;
    if (!choice.enabled) return false;
    if (matchesDefaultFull) {
      return choice.variantId == null || choice.variantId == 'full';
    }
    return choice.variantId == variantId;
  }

  bool isDisabled(SelectedPartChoice choice, int enabledCount) {
    // Evita saltar la única parte activa de la meditación.
    return !enabled && choice.enabled && enabledCount <= 1;
  }

  SelectedPartChoice apply(String partId) =>
      SelectedPartChoice(partId: partId, enabled: enabled, variantId: variantId);
}
