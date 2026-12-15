import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/services/reminders/reminder_launch_action.dart';
import 'package:medito/views/dream_yoga/dream_yoga_hub_screen.dart';

class RootPageView extends ConsumerStatefulWidget {
  final Widget firstChild;

  const RootPageView({super.key, required this.firstChild});

  @override
  ConsumerState<RootPageView> createState() => _RootPageViewState();
}

class _RootPageViewState extends ConsumerState<RootPageView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_consumeColdStartDreamYogaLaunch());
      unawaited(syncDreamYogaLifecycle(ref));
    });
  }

  Future<void> _consumeColdStartDreamYogaLaunch() async {
    final payload = await ReminderLaunchAction.takeDreamYogaLaunch();
    if (payload == null || !mounted) return;
    await handleDreamYogaNotificationTap(
      ref: ref,
      payload: payload,
      navigator: Navigator.maybeOf(context),
      messenger: ScaffoldMessenger.maybeOf(context),
      l10n: AppLocalizations.of(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorConstants.black,
      resizeToAvoidBottomInset: false,
      body: NotificationListener<ScrollNotification>(
        child: PageView(
          scrollDirection: Axis.vertical,
          physics: const ClampingScrollPhysics(),
          children: [
            Stack(
              alignment: Alignment.bottomCenter,
              children: [widget.firstChild],
            ),
          ],
        ),
      ),
    );
  }
}
