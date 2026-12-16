import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/dream_yoga/dream_yoga_models.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/providers/dream_yoga/dream_yoga_providers.dart';
import 'package:medito/repositories/community/community_repository.dart';
import 'package:medito/routes/routes.dart';
import 'package:medito/scaffold_messenger_key.dart';
import 'package:medito/services/dream_yoga/dream_yoga_launch_gate.dart';
import 'package:medito/services/dream_yoga/dream_yoga_notifications_service.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/utils/current_localizations.dart';
import 'package:medito/utils/logger.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/text_reader_view.dart';
import 'package:medito/views/dream_yoga/dream_capture_sheet.dart';
import 'package:medito/views/dream_yoga/dream_daytime_practice_view.dart';
import 'package:medito/views/dream_yoga/dream_night_ritual_screen.dart';
import 'package:medito/views/dream_yoga/dream_patterns_view.dart';
import 'package:medito/views/dream_yoga/dream_yoga_settings_screen.dart';
import 'package:medito/views/dream_yoga/dream_yoga_theme.dart';
import 'package:medito/views/journeys/journey_detail_screen.dart';
import 'package:medito/views/track/track_view.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Pestañas del ciclo de 24 h dentro del centro de Yoga de los Sueños.
enum DreamYogaTab { wake, daytime, night, patterns }

DateTime? _lastDreamYogaLifecycleSyncUtc;

@visibleForTesting
void resetDreamYogaLifecycleDebounceForTesting() {
  _lastDreamYogaLifecycleSyncUtc = null;
}

/// Verifica en vivo un toque cálido o frío de notificación de Yoga de los Sueños
/// mediante [DreamYogaLaunchGate] y navega solo si resulta autorizado.
Future<DreamYogaTapDecision> handleDreamYogaNotificationTap({
  required WidgetRef ref,
  required DreamYogaNotificationPayload payload,
  NavigatorState? navigator,
  ScaffoldMessengerState? messenger,
  AppLocalizations? l10n,
}) async {
  final decision = await ref
      .read(dreamYogaLaunchGateProvider)
      .handleTap(payload);

  if (!decision.allowed) {
    final targetMessenger = messenger ?? scaffoldMessengerKey.currentState;
    final message = (l10n ?? currentLocalizations()).dreamYogaLaunchUnavailable;
    targetMessenger?.showSnackBar(SnackBar(content: Text(message)));
    return decision;
  }

  final nav = navigator ?? navigatorKey.currentState;
  if (nav == null) return decision;

  final Widget destination;
  switch (decision.kind ?? payload.kind) {
    case DreamYogaNotificationKind.morning:
      destination = const DreamYogaHubScreen(
        initialTab: DreamYogaTab.wake,
        openCapture: true,
      );
    case DreamYogaNotificationKind.daytime:
      destination = const DreamYogaHubScreen(
        initialTab: DreamYogaTab.daytime,
      );
    case DreamYogaNotificationKind.evening:
      destination = DreamNightRitualScreen(
        fromWbtb: false,
        practiceDate: decision.practiceDate,
      );
    case DreamYogaNotificationKind.wbtb:
      destination = DreamNightRitualScreen(
        fromWbtb: true,
        practiceDate: decision.practiceDate,
      );
  }

  unawaited(nav.push(MaterialPageRoute<void>(builder: (_) => destination)));
  return decision;
}

/// Cancela WBTB de forma incondicional al iniciar/reanudar la app, renueva la
/// ventana deslizante de 3 días de recordatorios (con debounce de 60 s) tras
/// verificar el acceso en vivo y ejecuta la reconciliación/migración de audio.
Future<void> syncDreamYogaLifecycle(WidgetRef ref, {bool force = false}) async {
  final notifications = ref.read(dreamYogaNotificationsServiceProvider);
  // DY-04: la alarma WBTB de una sola noche se cancela siempre al abrir o
  // reanudar la app, sin quedar bloqueada por el debounce de 60 s.
  try {
    await notifications.cancelWbtb();
  } catch (e) {
    AppLogger.w('DREAM_YOGA', 'Could not cancel WBTB on lifecycle sync: $e');
  }

  try {
    final nowUtc = ref.read(dreamYogaClockProvider)().toUtc();
    if (!force &&
        _lastDreamYogaLifecycleSyncUtc != null &&
        nowUtc.difference(_lastDreamYogaLifecycleSyncUtc!) <
            const Duration(seconds: 60)) {
      return;
    }

    final guard = ref.read(dreamYogaSessionGuardProvider);
    final accountId = guard.confirmedAccountId;
    final startEpoch = guard.currentAuthEpoch;
    final startGen = guard.sessionGeneration;
    if (guard.isAwaitingMeConfirmation || accountId.isEmpty) {
      return;
    }

    _lastDreamYogaLifecycleSyncUtc = nowUtc;
    final lifecycle = ref.read(dreamYogaLifecycleProvider);
    await lifecycle.onSessionConfirmed(
      currentAccountId: accountId,
      authEpoch: startEpoch,
    );

    if (guard.isAwaitingMeConfirmation ||
        guard.confirmedAccountId != accountId ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen) {
      return;
    }

    // Verifica /features en vivo en lugar de confiar en un `true` en caché.
    bool dreamYogaEnabled;
    try {
      final liveFeatures = await ref
          .read(communityRepositoryProvider)
          .fetchFeatures();
      dreamYogaEnabled = liveFeatures.dreamYoga;
    } catch (_) {
      dreamYogaEnabled = ref.read(featuresProvider).dreamYoga;
    }

    if (guard.isAwaitingMeConfirmation ||
        guard.confirmedAccountId != accountId ||
        guard.currentAuthEpoch != startEpoch ||
        guard.sessionGeneration != startGen) {
      return;
    }

    if (!dreamYogaEnabled) {
      await notifications.cancelAll();
      return;
    }

    final brand = ref.read(dreamYogaBrandKeyProvider);
    try {
      final config = await ref.read(dreamYogaConfigProvider.future);
      final settings = await ref.read(dreamYogaSettingsProvider.future);
      if (guard.isAwaitingMeConfirmation ||
          guard.confirmedAccountId != accountId ||
          guard.currentAuthEpoch != startEpoch ||
          guard.sessionGeneration != startGen) {
        return;
      }
      await notifications.syncSlidingWindow(
        config: config,
        settings: settings,
        accountId: accountId,
        brand: brand,
        force: force,
      );
    } on ApiRejectedError catch (e) {
      if (e.code == 'feature_disabled' ||
          e.statusCode == 403 ||
          e.statusCode == 404) {
        await notifications.cancelAll();
        return;
      }
      rethrow;
    }

    unawaited(lifecycle.reconcileOrphanedAudio());
  } catch (e) {
    AppLogger.w('DREAM_YOGA', 'Dream Yoga lifecycle sync skipped: $e');
  }
}

/// Centro de práctica del ciclo de 24 h de Yoga de los Sueños (Casa Tíbet).
class DreamYogaHubScreen extends ConsumerStatefulWidget {
  const DreamYogaHubScreen({
    super.key,
    this.initialTab = DreamYogaTab.wake,
    this.openCapture = false,
  });

  final DreamYogaTab initialTab;
  final bool openCapture;

  @override
  ConsumerState<DreamYogaHubScreen> createState() => _DreamYogaHubScreenState();
}

class _DreamYogaHubScreenState extends ConsumerState<DreamYogaHubScreen> {
  late DreamYogaTab _activeTab;
  bool _initialCaptureOpened = false;
  DreamLucidityLevel? _lucidityFilter;
  DreamSignCategory? _categoryFilter;
  String? _selectedMildSign;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    if (widget.openCapture) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _initialCaptureOpened) return;
        if (!ref.read(featuresProvider).dreamYoga) return;
        _initialCaptureOpened = true;
        unawaited(_openCaptureSheet());
      });
    }
  }

  Future<void> _openCaptureSheet({DreamYogaEntry? existing}) async {
    final settings = ref.read(dreamYogaSettingsProvider).value;
    final ultraDark = settings?.ultraDarkAmberMode ?? true;
    final saved = await showDreamCaptureSheet(
      context,
      existing: existing,
      ultraDark: ultraDark,
    );
    if (saved != null && mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.dreamYogaEntrySaved)),
      );
    }
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DreamYogaSettingsScreen()),
    );
  }

  void _openNightRitual({String? focusSign}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DreamNightRitualScreen(
          initialFocusDreamSign: focusSign ?? _selectedMildSign,
        ),
      ),
    );
  }

  Future<void> _applyFilters({
    required DreamLucidityLevel? lucidity,
    required DreamSignCategory? category,
  }) async {
    setState(() {
      _lucidityFilter = lucidity;
      _categoryFilter = category;
    });
    try {
      await ref
          .read(dreamYogaEntriesProvider.notifier)
          .refresh(lucidityLevel: lucidity, signCategory: category);
    } catch (_) {}
  }

  Future<void> _confirmAndDeleteEntry(DreamYogaEntry entry) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('dream_entry_delete_dialog'),
        title: Text(l10n.dreamYogaDeleteConfirmTitle),
        content: Text(l10n.dreamYogaDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('dream_entry_delete_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.dreamYogaDeleteConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(dreamYogaEntriesProvider.notifier).deleteEntry(entry.id);
      ref.invalidate(dreamYogaPatternsProvider);
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(l10n.dreamYogaEntryDeleted)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(l10n.dreamYogaDeleteError)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final enabled = ref.watch(featuresProvider.select((f) => f.dreamYoga));

    if (!enabled) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.dreamYogaTitle)),
        body: AdaptivePageBody(
          maxWidth: 760,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(padding24),
              child: Column(
                key: const ValueKey('dream_yoga_feature_disabled'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.nights_stay_outlined, size: 48, color: accent),
                  const SizedBox(height: padding16),
                  Text(
                    l10n.dreamYogaUnavailable,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final now = ref.watch(dreamYogaClockProvider)();

    return Scaffold(
      key: const ValueKey('dream_yoga_hub_screen'),
      appBar: AppBar(
        title: Text(l10n.dreamYogaTitle),
        actions: [
          IconButton(
            key: const ValueKey('dream_yoga_settings_button'),
            tooltip: l10n.dreamYogaSettingsTooltip,
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      floatingActionButton: _activeTab == DreamYogaTab.wake
          ? FloatingActionButton.extended(
              key: const ValueKey('dream_yoga_new_entry_button'),
              onPressed: () => _openCaptureSheet(),
              icon: const Icon(Icons.nights_stay_outlined),
              label: Text(l10n.dreamYogaRecordDreamCta),
            )
          : null,
      body: AdaptivePageBody(
        maxWidth: 760,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                padding16,
                padding8,
                padding16,
                padding8,
              ),
              child: Column(
                children: [
                  _TimeOfDayHeroCard(
                    now: now,
                    onWakeAction: () => _openCaptureSheet(),
                    onDaytimeAction: () =>
                        setState(() => _activeTab = DreamYogaTab.daytime),
                    onNightAction: () => _openNightRitual(),
                  ),
                  const SizedBox(height: padding12),
                  _HubSegmentedTabs(
                    activeTab: _activeTab,
                    onSelect: (tab) => setState(() => _activeTab = tab),
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (_activeTab) {
                DreamYogaTab.wake => _buildWakeJournalTab(context),
                DreamYogaTab.daytime => DreamDaytimePracticeView(
                  onOpenSettings: _openSettings,
                ),
                DreamYogaTab.night => _buildNightTab(context, now),
                DreamYogaTab.patterns => DreamPatternsView(
                  onUseForMild: (signLabel) {
                    setState(() => _selectedMildSign = signLabel);
                    _openNightRitual(focusSign: signLabel);
                  },
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWakeJournalTab(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.72);
    final entriesAsync = ref.watch(dreamYogaEntriesProvider);

    return entriesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(padding24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.dreamYogaLoadError, textAlign: TextAlign.center),
              const SizedBox(height: padding12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => ref.invalidate(dreamYogaEntriesProvider),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      ),
      data: (page) {
        final filtered = page.items.where((entry) {
          if (_lucidityFilter != null &&
              entry.lucidityLevel != _lucidityFilter) {
            return false;
          }
          if (_categoryFilter != null &&
              !entry.dreamSigns.any((s) => s.category == _categoryFilter)) {
            return false;
          }
          return true;
        }).toList();

        return RefreshIndicator(
          onRefresh: () => ref
              .read(dreamYogaEntriesProvider.notifier)
              .refresh(
                lucidityLevel: _lucidityFilter,
                signCategory: _categoryFilter,
              ),
          child: ListView(
            key: const ValueKey('dream_yoga_entries_list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              padding16,
              4,
              padding16,
              104,
            ),
            children: [
              // Filtros por lucidez
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      key: const ValueKey('dream_filter_lucidity_all'),
                      label: Text(l10n.dreamYogaFilterAll),
                      selected: _lucidityFilter == null,
                      onSelected: (_) => _applyFilters(
                        lucidity: null,
                        category: _categoryFilter,
                      ),
                    ),
                    const SizedBox(width: padding8),
                    for (final level in DreamLucidityLevel.values) ...[
                      ChoiceChip(
                        key: ValueKey('dream_filter_lucidity_${level.wire}'),
                        label: Text(dreamLucidityLabel(l10n, level)),
                        selected: _lucidityFilter == level,
                        onSelected: (_) => _applyFilters(
                          lucidity: _lucidityFilter == level ? null : level,
                          category: _categoryFilter,
                        ),
                      ),
                      const SizedBox(width: padding8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: padding8),
              // Filtros por las 4 categorías de signos oníricos de LaBerge
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final category in DreamSignCategory.values) ...[
                      FilterChip(
                        key: ValueKey('dream_filter_cat_${category.wire}'),
                        label: Text(dreamSignCategoryLabel(l10n, category)),
                        selected: _categoryFilter == category,
                        onSelected: (selected) => _applyFilters(
                          lucidity: _lucidityFilter,
                          category: selected ? category : null,
                        ),
                      ),
                      const SizedBox(width: padding8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: padding12),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Icon(
                        Icons.nights_stay_outlined,
                        size: 48,
                        color: accent,
                      ),
                      const SizedBox(height: padding16),
                      Text(
                        l10n.dreamYogaEmptyJournalTitle,
                        key: const ValueKey('dream_yoga_empty_journal'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: padding8),
                      Text(
                        l10n.dreamYogaEmptyJournalBody,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: muted,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else ...[
                for (final entry in filtered)
                  _DreamEntryCard(
                    key: ValueKey('dream_entry_card_${entry.id}'),
                    entry: entry,
                    accent: accent,
                    muted: muted,
                    onTap: () => _openCaptureSheet(existing: entry),
                    onDelete: () => _confirmAndDeleteEntry(entry),
                  ),
                if (page.nextCursor != null && page.nextCursor!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: padding8),
                    child: OutlinedButton(
                      key: const ValueKey('dream_yoga_load_more'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                      ),
                      onPressed: () =>
                          ref.read(dreamYogaEntriesProvider.notifier).loadMore(),
                      child: Text(l10n.dreamYogaLoadMore),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildNightTab(BuildContext context, DateTime now) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.72);
    final todayDate = dreamYogaFormatLocalDate(now);

    final configAsync = ref.watch(dreamYogaConfigProvider);
    final sessionAsync = ref.watch(dreamYogaNightSessionProvider(todayDate));
    final session = sessionAsync.value;
    final linked = configAsync.value?.linkedContent;

    return ListView(
      key: const ValueKey('dream_yoga_night_tab'),
      padding: const EdgeInsets.fromLTRB(padding16, padding8, padding16, 48),
      children: [
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: accent.withOpacityValue(0.35)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(padding16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.bedtime_outlined, color: accent),
                    const SizedBox(width: padding8),
                    Expanded(
                      child: Text(
                        l10n.dreamYogaNightTabSummaryTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (session?.completedAt != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withOpacityValue(0.16),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          l10n.dreamYogaNightTabCompletedBadge,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: padding8),
                Text(
                  l10n.dreamYogaNightTabSummaryBody,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: muted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: padding16),
                FilledButton.icon(
                  key: const ValueKey('dream_yoga_open_night_ritual'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  onPressed: () => _openNightRitual(),
                  icon: const Icon(Icons.nights_stay_outlined),
                  label: Text(l10n.dreamYogaNightTabOpenCta),
                ),
              ],
            ),
          ),
        ),
        if (linked != null && !linked.isEmpty) ...[
          const SizedBox(height: padding20),
          Text(
            l10n.dreamYogaLinkedContentTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: padding12),
          if (linked.audios.isNotEmpty) ...[
            _LinkedGroupLabel(l10n.dreamYogaLinkedAudiosLabel),
            for (final audio in linked.audios)
              _LinkedContentTile(
                key: ValueKey('dream_linked_audio_${audio.id}'),
                icon: Icons.headphones_outlined,
                item: audio,
                accent: accent,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TrackView(trackId: audio.id),
                  ),
                ),
              ),
            const SizedBox(height: padding12),
          ],
          if (linked.texts.isNotEmpty) ...[
            _LinkedGroupLabel(l10n.dreamYogaLinkedTextsLabel),
            for (final textItem in linked.texts)
              _LinkedContentTile(
                key: ValueKey('dream_linked_text_${textItem.id}'),
                icon: Icons.menu_book_outlined,
                item: textItem,
                accent: accent,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TextReaderView(
                      textId: textItem.id,
                      title: textItem.title,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: padding12),
          ],
          if (linked.journeys.isNotEmpty) ...[
            _LinkedGroupLabel(l10n.dreamYogaLinkedJourneysLabel),
            for (final journey in linked.journeys)
              _LinkedContentTile(
                key: ValueKey('dream_linked_journey_${journey.id}'),
                icon: Icons.route_outlined,
                item: journey,
                accent: accent,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => JourneyDetailScreen(journeyId: journey.id),
                  ),
                ),
              ),
          ],
        ],
      ],
    );
  }
}

class _TimeOfDayHeroCard extends StatelessWidget {
  const _TimeOfDayHeroCard({
    required this.now,
    required this.onWakeAction,
    required this.onDaytimeAction,
    required this.onNightAction,
  });

  final DateTime now;
  final VoidCallback onWakeAction;
  final VoidCallback onDaytimeAction;
  final VoidCallback onNightAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;
    final hour = now.toLocal().hour;

    final IconData icon;
    final String title;
    final String body;
    final String cta;
    final VoidCallback action;

    if (hour >= 4 && hour <= 10) {
      icon = Icons.wb_twilight_outlined;
      title = l10n.dreamYogaHeroWakeTitle;
      body = l10n.dreamYogaHeroWakeBody;
      cta = l10n.dreamYogaHeroWakeCta;
      action = onWakeAction;
    } else if (hour >= 11 && hour <= 20) {
      icon = Icons.wb_sunny_outlined;
      title = l10n.dreamYogaHeroDaytimeTitle;
      body = l10n.dreamYogaHeroDaytimeBody;
      cta = l10n.dreamYogaHeroDaytimeCta;
      action = onDaytimeAction;
    } else {
      icon = Icons.nights_stay_outlined;
      title = l10n.dreamYogaHeroNightTitle;
      body = l10n.dreamYogaHeroNightBody;
      cta = l10n.dreamYogaHeroNightCta;
      action = onNightAction;
    }

    return Card(
      key: const ValueKey('dream_yoga_hero_card'),
      margin: EdgeInsets.zero,
      elevation: 0,
      color: accent.withOpacityValue(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent.withOpacityValue(0.32)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(padding14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacityValue(
                            0.78,
                          ),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonal(
                key: const ValueKey('dream_yoga_hero_cta'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 44),
                ),
                onPressed: action,
                child: Text(cta),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubSegmentedTabs extends StatelessWidget {
  const _HubSegmentedTabs({required this.activeTab, required this.onSelect});

  final DreamYogaTab activeTab;
  final ValueChanged<DreamYogaTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent = context.brandAccent;

    final tabs = <(DreamYogaTab, String, String)>[
      (DreamYogaTab.wake, l10n.dreamYogaTabWake, 'dream_yoga_tab_wake'),
      (
        DreamYogaTab.daytime,
        l10n.dreamYogaTabDaytime,
        'dream_yoga_tab_daytime',
      ),
      (DreamYogaTab.night, l10n.dreamYogaTabNight, 'dream_yoga_tab_night'),
      (
        DreamYogaTab.patterns,
        l10n.dreamYogaTabPatterns,
        'dream_yoga_tab_patterns',
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacityValue(0.2),
        ),
      ),
      child: Row(
        children: [
          for (final (tab, label, keyName) in tabs)
            Expanded(
              child: InkWell(
                key: ValueKey(keyName),
                borderRadius: BorderRadius.circular(10),
                onTap: () => onSelect(tab),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: activeTab == tab
                        ? accent.withOpacityValue(0.18)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: activeTab == tab
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: activeTab == tab
                          ? accent
                          : theme.colorScheme.onSurface.withOpacityValue(0.75),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DreamEntryCard extends StatelessWidget {
  const _DreamEntryCard({
    super.key,
    required this.entry,
    required this.accent,
    required this.muted,
    required this.onTap,
    required this.onDelete,
  });

  final DreamYogaEntry entry;
  final Color accent;
  final Color muted;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final displayTitle = (entry.title != null && entry.title!.trim().isNotEmpty)
        ? entry.title!.trim()
        : l10n.dreamYogaUntitledEntry;

    return Card(
      margin: const EdgeInsets.only(bottom: padding12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outline.withOpacityValue(0.22),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${entry.dreamDate} · ${dreamPracticeStageLabel(l10n, entry.practiceStage)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: ValueKey('dream_entry_delete_${entry.id}'),
                    tooltip: l10n.dreamYogaDeleteEntryTooltip,
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: padding8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _MiniBadge(
                    label: dreamRecallLabel(l10n, entry.recallLevel),
                    background: theme.colorScheme.surfaceContainerHighest,
                    foreground: theme.colorScheme.onSurface,
                  ),
                  _MiniBadge(
                    label: dreamLucidityLabel(l10n, entry.lucidityLevel),
                    background: accent.withOpacityValue(0.16),
                    foreground: accent,
                  ),
                  if (entry.hasLocalAudio)
                    _MiniBadge(
                      label: l10n.dreamYogaLocalAudioBadge,
                      background: theme.colorScheme.surfaceContainerHighest,
                      foreground: theme.colorScheme.onSurface,
                      icon: Icons.graphic_eq_outlined,
                    ),
                ],
              ),
              if (entry.narrative != null &&
                  entry.narrative!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  entry.narrative!.trim(),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
              ],
              if (entry.dreamSigns.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final sign in entry.dreamSigns)
                      _MiniBadge(
                        label:
                            '${dreamSignCategoryLabel(l10n, sign.category)} · ${sign.label}',
                        background: theme.colorScheme.outline.withOpacityValue(
                          0.12,
                        ),
                        foreground: theme.colorScheme.onSurface,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkedGroupLabel extends StatelessWidget {
  const _LinkedGroupLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: padding8),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.onSurface.withOpacityValue(0.72),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LinkedContentTile extends StatelessWidget {
  const _LinkedContentTile({
    super.key,
    required this.icon,
    required this.item,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final DreamYogaLinkedItem item;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: padding8),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: theme.colorScheme.outline.withOpacityValue(0.2),
        ),
      ),
      child: ListTile(
        leading: Icon(icon, color: accent),
        title: Text(item.title),
        subtitle: item.subtitle != null ? Text(item.subtitle!) : null,
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
