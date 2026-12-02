import 'dart:async';
import 'dart:math' as math;

import 'package:medito/models/share/share_card_data.dart';
import 'package:medito/providers/milestones/practice_write_results_provider.dart';
import 'package:medito/providers/stats_provider.dart';
import 'package:medito/services/milestones/milestone_store.dart';
import 'package:medito/services/milestones/practice_write_result.dart';
import 'package:medito/services/milestones/practice_write_results.dart';
import 'package:medito/services/share/share_account.dart';
import 'package:medito/views/player/start_session.dart';
import 'package:medito/views/share/milestone_celebration.dart';
import 'package:medito/views/share/share_card_preview_sheet.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/exceptions/app_error.dart';
import 'package:medito/models/models.dart';
import 'package:medito/providers/favorites/favorites_provider.dart';
import 'package:medito/providers/providers.dart';
import 'package:medito/routes/routes.dart';
import 'package:medito/services/analytics/firebase_analytics_service.dart';
import 'package:medito/views/pack/widgets/pack_item_widget.dart';
import 'package:medito/views/pack/widgets/pack_path_button.dart';
import 'package:medito/views/player/widgets/bottom_actions/pack_view_bottom_bar.dart';
import 'package:medito/views/player/widgets/bottom_actions/single_back_action_bar.dart';
import 'package:medito/views/tags/widgets/tag_chips.dart';
import 'package:medito/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/headers/description_widget.dart';

class PackView extends ConsumerStatefulWidget {
  const PackView({super.key, required this.id});

  final String id;

  @override
  ConsumerState<PackView> createState() => _PackViewState();
}

class _PackViewState extends ConsumerState<PackView>
    with AutomaticKeepAliveClientMixin<PackView> {
  final ScrollController _scrollController = ScrollController();
  // The inline play button and the Stack it docks into, measured on scroll.
  final _playButtonKey = GlobalKey();
  final _bodyKey = GlobalKey();

  /// Where the inline play button's slot sits at scroll offset 0. The slot's
  /// on-screen top is always this minus the offset (content below the app bar
  /// moves 1:1 with scrolling), so the floating button can be placed from the
  /// current offset without waiting a frame for a measurement.
  double? _playSlotTopAtZero;

  /// SliverAppBar.large's collapsed toolbar height (Material 3).
  static const _collapsedAppBarHeight = 64.0;
  final _analytics = FirebaseAnalyticsService();
  bool _markingAll = false;
  final _journeyOwner = Object();
  ShareAccount? _journeyAccount;
  bool _wasCurrent = true;

  JourneyOrigin _journeyOrigin(ShareAccount account) {
    final route = ModalRoute.of(context);
    return (
      packId: widget.id,
      owner: _journeyOwner,
      isOpen: () => mounted && route?.isActive == true && account.isCurrent,
      isCovered: () => route?.isCurrent == false,
      readCatalog: () => ref.read(packTrackIdsProvider).asData?.value,
    );
  }

  void _watchJourneyTrack(String trackId) {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    PracticeWriteResults.instance.openJourneyTrack(
      trackId,
      _journeyOrigin(ShareAccount()),
    );
  }

  Future<void> _startPackSession(
    BuildContext context,
    WidgetRef ref, {
    required String trackId,
    required String path,
  }) async {
    _watchJourneyTrack(trackId);
    try {
      await startSession(context, ref, trackId: trackId, path: path);
    } finally {
      if (mounted && ModalRoute.of(this.context)?.isCurrent == true) {
        PracticeWriteResults.instance.closeJourneyTrack(_journeyOwner);
      }
    }
  }

  void _queueJourney(PracticeWriteResult result) {
    if (!mounted ||
        !identical(result.journeyOrigin, _journeyOwner) ||
        result.journeyId != widget.id) {
      return;
    }
    final account = ShareAccount(accountKey: result.accountKey);
    if (!account.isCurrent) return;
    _journeyAccount = account;
    _scheduleJourneyCheck();
  }

  void _scheduleJourneyCheck() {
    if (_journeyAccount == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final account = _journeyAccount;
      _journeyAccount = null;
      if (account == null || !account.isCurrent) return;
      final pack = ref.read(packProvider(packId: widget.id)).value;
      if (pack == null) return;
      showMilestoneCelebration(
        context,
        milestones: [
          (
            id: 'journey-${widget.id}',
            data: JourneyCard(journeyTitle: pack.title),
          ),
        ],
        store: MilestoneStore(ref.read(sharedPreferencesProvider)),
        account: account,
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    _logScreenView();
  }

  Future<void> _logScreenView() async {
    await _analytics.logScreenView(
      screenName: 'PackView',
      parameters: {'packid': widget.id},
    );
  }

  @override
  void dispose() {
    PracticeWriteResults.instance.closeJourneyTrack(_journeyOwner);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final packAsyncValue = ref.watch(packProvider(packId: widget.id));
    ref.listen(practiceWriteResultsProvider, (previous, next) {
      for (final entry in next.entries) {
        if (!identical(previous?[entry.key], entry.value)) {
          _queueJourney(entry.value);
        }
      }
    });
    final isCurrent = ModalRoute.isCurrentOf(context) == true;
    if (isCurrent) {
      _scheduleJourneyCheck();
      if (!_wasCurrent) {
        PracticeWriteResults.instance.closeJourneyTrack(_journeyOwner);
      }
    }
    _wasCurrent = isCurrent;

    void popContext() => Navigator.pop(context);

    // Create a reusable back button widget
    final backButton = SingleBackButtonActionBar(onBackPressed: popContext);

    return Scaffold(
      bottomNavigationBar: packAsyncValue.when(
        data: (pack) => PackViewBottomBar(
          packId: widget.id,
          packName: pack.title,
          onBackPressed: popContext,
        ),
        loading: () => backButton,
        error: (_, _) => backButton,
      ),
      body: AdaptivePageBody(
        maxWidth: 960,
        child: packAsyncValue.when(
          skipLoadingOnRefresh: false,
          skipLoadingOnReload: false,
          data: (data) {
            final playable = PackPathButton.isPlayable(data);
            if (playable) {
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => mounted ? _measurePlaySlot() : null,
              );
            }
            final slotTop = _playSlotTopAtZero;
            final offset = _scrollController.hasClients
                ? _scrollController.offset
                : 0.0;
            return Stack(
              key: _bodyKey,
              children: [
                _buildScaffoldWithData(
                  data,
                  ref,
                  floatingPlay: playable && slotTop != null,
                ),
                // One button, drawn above the app bar: it rides with the
                // content, then sticks straddling the collapsed bar's edge
                // (Spotify-style). No swap between copies, so no jump.
                if (playable && slotTop != null)
                  Positioned(
                    top: math.max(slotTop - offset, _dockedPlayTop),
                    right: PackPathButton.rightInset,
                    child: PackPlayButton(
                      pack: data,
                      onStartSession: _startPackSession,
                    ),
                  ),
              ],
            );
          },
          error: (err, stack) {
            final error = err is AppError ? err : const UnknownError();
            return MeditoErrorWidget(
              error: error,
              onTap: () => ref.refresh(packDataProvider(packId: widget.id)),
              isLoading: packAsyncValue.isLoading,
            );
          },
          loading: () => const FolderShimmerWidget(),
        ),
      ),
    );
  }

  void _scrollListener() {
    setState(() => {});
  }

  /// Re-measures the play slot after layout (description, tags or text scale
  /// can move it); only rebuilds when it actually moved.
  void _measurePlaySlot() {
    final slot = _playButtonKey.currentContext?.findRenderObject();
    final body = _bodyKey.currentContext?.findRenderObject();
    if (slot is! RenderBox || body is! RenderBox || !slot.attached) return;
    final offset = _scrollController.hasClients
        ? _scrollController.offset
        : 0.0;
    final atZero = slot.localToGlobal(Offset.zero, ancestor: body).dy + offset;
    final previous = _playSlotTopAtZero;
    if (previous == null || (previous - atZero).abs() > 0.5) {
      setState(() => _playSlotTopAtZero = atZero);
    }
  }

  double get _dockedPlayTop =>
      MediaQuery.paddingOf(context).top +
      _collapsedAppBarHeight -
      PackPathButton.buttonSize / 2;

  RefreshIndicator _buildScaffoldWithData(
    PackModel pack,
    WidgetRef ref, {
    bool floatingPlay = false,
  }) {
    final complete = ref.watch(completedPackIdsProvider).contains(widget.id);
    final account = ShareAccount();
    return RefreshIndicator(
      onRefresh: () async {
        if (widget.id == 'favorites') {
          // If this is the favorites screen, refresh the favorites list from the server
          await ref.read(favoritesNotifierProvider.notifier).syncWithServer();
        }
        return ref.refresh(packDataProvider(packId: widget.id));
      },
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          MeditoAppBarLarge(
            scrollController: _scrollController,
            title: pack.title,
            hasLeading: false,
            coverUrl: pack.coverUrl ?? '',
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              // Description surface with the play button on its lower edge.
              PackPathButton(
                pack: pack,
                buttonKey: _playButtonKey,
                // El mismo inicio conserva el origen en ambos botones.
                // ignore: invalid_use_of_visible_for_testing_member
                onStartSession: _startPackSession,
                // The floating copy takes over once the slot is measured.
                hideButton: floatingPlay,
                child: Column(
                  children: [
                    DescriptionWidget(
                      description: pack.description ?? '',
                      endReserve: PackPathButton.endReserve,
                    ),
                    _packTags(pack),
                  ],
                ),
              ),
              if (complete)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => ShareCardPreviewSheet.show(
                      context,
                      account: account,
                      data: JourneyCard(journeyTitle: pack.title),
                    ),
                    icon: const Icon(Icons.share_outlined),
                    label: Text(AppLocalizations.of(context)!.share),
                  ),
                ),
              ..._listItems(pack, ref),
              _markAllButton(pack),
              height32,
            ]),
          ),
        ],
      ),
    );
  }

  /// Tags shared by most of the pack's tracks; nothing when unavailable.
  Widget _packTags(PackModel pack) {
    final trackIds = pack.items
        .where((item) => item.type == TypeConstants.track)
        .map((item) => item.id)
        .toList();
    if (trackIds.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: PackTagChips(
        trackIds: trackIds,
        // Right inset clears the play button on the header's lower edge.
        padding: const EdgeInsets.fromLTRB(
          20,
          0,
          20 + PackPathButton.endReserve,
          16,
        ),
      ),
    );
  }

  List<Widget> _listItems(PackModel pack, WidgetRef ref) {
    return pack.items
        .map(
          (packItem) => GestureDetector(
            onTap: () =>
                _onListItemTap(packItem.id, packItem.type, ref.context),
            child: _buildListTile(packItem, pack.items.last == packItem),
          ),
        )
        .toList();
  }

  Widget _buildListTile(PackItemsModel item, bool isLast) {
    return Column(
      children: [
        InkWell(
          onTap: () {
            _onListItemTap(item.id, item.type, context);
          },
          splashColor: ColorConstants.charcoal,
          child: item.type == TypeConstants.pack
              ? PackItemWidget(item: item)
              : PackItemWidget(
                  item: item,
                  onSetComplete: (complete) => _setComplete(item, complete),
                ),
        ),
        if (!isLast)
          const Divider(
            color: ColorConstants.charcoal,
            thickness: 0.5,
            height: 1,
          ),
      ],
    );
  }

  Future<bool> _setComplete(PackItemsModel item, bool complete) async {
    if (!complete) {
      return ref
          .read(packProvider(packId: widget.id).notifier)
          .setIsComplete(trackId: item.id, complete: false);
    }
    try {
      await _markTracks([item.id]);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _markTracks(List<String> ids) async {
    final account = ShareAccount();
    final manager = ref.read(statsManagerProvider);
    await manager.initialize();
    if (!mounted || !account.isCurrent) return;
    await manager.setTracksChecked(
      ids,
      checked: true,
      journey: _journeyOrigin(account),
      onJourneyCompleted: _queueJourney,
    );
    if (!mounted || !account.isCurrent) return;
    try {
      await ref.read(statsProvider.notifier).refreshFromLocal();
    } catch (_) {
      // El guardado ya quedó confirmado.
    }
  }

  Future<void> _markAll(bool complete, PackModel pack) async {
    if (_markingAll) return;
    setState(() => _markingAll = true);
    try {
      if (complete) {
        await _markTracks([
          for (final item in pack.items)
            if (item.type == TypeConstants.track) item.id,
        ]);
      } else {
        await ref
            .read(packProvider(packId: widget.id).notifier)
            .markAll(complete: false);
      }
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Widget _markAllButton(PackModel pack) {
    final trackItems = pack.items
        .where((item) => item.type == TypeConstants.track)
        .toList();
    if (trackItems.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final allComplete = trackItems.every((item) => item.isCompleted == true);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: SizedBox(
        width: double.infinity,
        child: TextButton.icon(
          onPressed: _markingAll ? null : () => _markAll(!allComplete, pack),
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            foregroundColor: context.brandAccent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: ColorConstants.charcoal),
            ),
          ),
          icon: _markingAll
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.brandAccent,
                  ),
                )
              : Icon(allComplete ? Icons.remove_done : Icons.done_all),
          label: Text(
            allComplete ? l10n.markAllIncomplete : l10n.markAllComplete,
          ),
        ),
      ),
    );
  }

  void _onListItemTap(String id, String type, BuildContext context) {
    if (type == TypeConstants.track) _watchJourneyTrack(id);
    unawaited(
      handleNavigation(type, [id], context, ref: ref).whenComplete(() {
        if (mounted && ModalRoute.of(this.context)?.isCurrent == true) {
          PracticeWriteResults.instance.closeJourneyTrack(_journeyOwner);
        }
      }),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
