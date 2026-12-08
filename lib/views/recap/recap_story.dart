import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/constants/styles/widget_styles.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/stats_provider.dart';
import 'package:medito/services/recap/recap_calculator.dart';
import 'package:medito/views/share/share_card.dart';

import 'recap_share_adapter.dart';

Future<void> openRecapStory(
  BuildContext context,
  YearlyRecap recap, {
  required bool Function() isCurrentAccount,
}) async {
  if (!isCurrentAccount()) return;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) =>
          RecapStory(recap: recap, isCurrentAccount: isCurrentAccount),
    ),
  );
}

class RecapStory extends ConsumerStatefulWidget {
  const RecapStory({
    super.key,
    required this.recap,
    required this.isCurrentAccount,
  });

  final YearlyRecap recap;
  final bool Function() isCurrentAccount;

  @override
  ConsumerState<RecapStory> createState() => _RecapStoryState();
}

enum _Slide { cover, minutes, streak, favorite, month, summary }

class _RecapStoryState extends ConsumerState<RecapStory>
    with SingleTickerProviderStateMixin {
  final _pages = PageController();
  final _accountActive = ValueNotifier(true);
  late final List<_Slide> _slides;
  late final AnimationController _progress;
  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<void> _accountChanges;
  var _index = 0;
  var _holding = false;
  var _dragging = false;
  var _foreground = true;
  var _automatic = true;
  var _sharing = false;

  bool get _atSummary => _index == _slides.length - 1;

  @override
  void initState() {
    super.initState();
    _slides = [
      _Slide.cover,
      _Slide.minutes,
      _Slide.streak,
      if (widget.recap.topTrackTitle != null) _Slide.favorite,
      _Slide.month,
      _Slide.summary,
    ];
    _progress = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..addStatusListener(_advanceWhenComplete);
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _foreground = state == AppLifecycleState.resumed;
        _updateProgress();
      },
    );
    _accountChanges = ref
        .read(statsManagerProvider)
        .shareAccountChanges
        .listen((_) => _verifyAccount());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _verifyAccount();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _automatic =
        (ModalRoute.isCurrentOf(context) ?? true) &&
        !MediaQuery.accessibleNavigationOf(context) &&
        !MediaQuery.disableAnimationsOf(context);
    _updateProgress();
  }

  void _advanceWhenComplete(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_atSummary) _goTo(_index + 1);
  }

  void _updateProgress() {
    if (_automatic &&
        _foreground &&
        _accountActive.value &&
        !_holding &&
        !_dragging &&
        !_atSummary) {
      _progress.forward();
    } else {
      _progress.stop();
    }
  }

  bool _verifyAccount() {
    if (widget.isCurrentAccount()) return _accountActive.value;
    if (_accountActive.value) {
      _accountActive.value = false;
      _progress.stop();
      final route = ModalRoute.of(context);
      if (route != null && route.isActive) route.navigator?.removeRoute(route);
    }
    return false;
  }

  void _goTo(int index) {
    if (!_verifyAccount() || index < 0 || index >= _slides.length) return;
    _pages.jumpToPage(index);
  }

  void _onPageChanged(int index) {
    setState(() => _index = index);
    _progress.reset();
    _updateProgress();
  }

  void _setHolding(bool holding) {
    _holding = holding;
    _updateProgress();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _dragging = true;
      _updateProgress();
    } else if (notification is ScrollEndNotification && _dragging) {
      _dragging = false;
      _updateProgress();
    }
    return false;
  }

  Future<void> _share() async {
    if (_sharing || !_verifyAccount()) return;
    setState(() => _sharing = true);
    try {
      await showRecapSharePreview(
        context,
        widget.recap,
        isCurrentAccount: () =>
            _accountActive.value && widget.isCurrentAccount(),
        accountActive: _accountActive,
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  void dispose() {
    unawaited(_accountChanges.cancel());
    _lifecycle.dispose();
    _progress.dispose();
    _accountActive.dispose();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: const Color(0xFF17162B),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF372451), Color(0xFF17162B), Color(0xFF142C3B)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 16, right: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        label: l10n.recapProgress(_index + 1, _slides.length),
                        excludeSemantics: true,
                        child: AnimatedBuilder(
                          animation: _progress,
                          builder: (_, _) => Row(
                            children: [
                              for (var i = 0; i < _slides.length; i++)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: LinearProgressIndicator(
                                      minHeight: 4,
                                      borderRadius: BorderRadius.circular(4),
                                      backgroundColor: Colors.white24,
                                      color: Colors.white,
                                      value: i < _index || _atSummary
                                          ? 1
                                          : i == _index
                                          ? _progress.value
                                          : 0,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: l10n.close,
                      color: Colors.white,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, constraints) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTapUp: (details) => _goTo(
                      _index +
                          (details.localPosition.dx < constraints.maxWidth / 2
                              ? -1
                              : 1),
                    ),
                    onLongPressStart: (_) => _setHolding(true),
                    onLongPressEnd: (_) => _setHolding(false),
                    child: NotificationListener<ScrollNotification>(
                      onNotification: _onScroll,
                      child: PageView.builder(
                        controller: _pages,
                        itemCount: _slides.length,
                        onPageChanged: _onPageChanged,
                        itemBuilder: (_, index) => _RecapSlide(
                          slide: _slides[index],
                          recap: widget.recap,
                          onShare: _sharing ? null : _share,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                      tooltip: l10n.recapPrevious,
                      color: Colors.white,
                      disabledColor: Colors.white38,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    IconButton(
                      onPressed: _atSummary ? null : () => _goTo(_index + 1),
                      tooltip: l10n.next,
                      color: Colors.white,
                      disabledColor: Colors.white38,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecapSlide extends StatelessWidget {
  const _RecapSlide({required this.slide, required this.recap, this.onShare});

  final _Slide slide;
  final YearlyRecap recap;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final month = DateFormat.MMMM(
      l10n.localeName,
    ).format(DateTime(recap.year, recap.activeMonth));
    final proportions = l10n.recapProportions(
      recap.guidedPercent,
      recap.timerPercent,
      recap.otherPercent,
    );
    final (heading, title, details) = switch (slide) {
      _Slide.cover => (
        null,
        brandCopy(l10n.recapTitle(recap.year)),
        const <String>[],
      ),
      _Slide.minutes => switch (recap.minutesQuality) {
        RecapMinutesQuality.exact => (
          null,
          l10n.recapMinutes(recap.minutes),
          [proportions],
        ),
        RecapMinutesQuality.approx => (
          null,
          l10n.recapApproxMinutes(recap.minutes),
          [proportions],
        ),
        RecapMinutesQuality.unknown => (
          null,
          l10n.recapSessions(recap.sessions),
          [l10n.recapActiveDays(recap.activeDays), proportions],
        ),
      },
      _Slide.streak => (
        null,
        l10n.recapActiveDays(recap.activeDays),
        [l10n.recapLongestStreak(recap.longestStreak)],
      ),
      _Slide.favorite => (
        l10n.recapFavorite,
        recap.topTrackTitle ?? '',
        const <String>[],
      ),
      _Slide.month => (l10n.recapActiveMonth, month, const <String>[]),
      _Slide.summary => (null, '', const <String>[]),
    };
    const titleStyle = TextStyle(
      fontFamily: googleSans,
      color: Colors.white,
      fontSize: 42,
      fontWeight: FontWeight.w700,
      height: 1.12,
    );
    const detailStyle = TextStyle(
      fontFamily: googleSans,
      color: Color(0xFFE8DFF3),
      fontSize: 19,
      height: 1.4,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (slide == _Slide.summary) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: ShareCard(data: recapShareCardData(recap)),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onShare,
                  icon: const Icon(Icons.ios_share),
                  label: Text(l10n.share),
                ),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (heading != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            heading,
                            textAlign: TextAlign.center,
                            style: detailStyle,
                          ),
                        ),
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: titleStyle,
                        ),
                      ),
                      for (final detail in details)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Text(
                            detail,
                            textAlign: TextAlign.center,
                            style: detailStyle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
