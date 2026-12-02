import 'dart:async';

import 'package:flutter/material.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/share/share_card_data.dart';
import 'package:medito/services/milestones/milestone_store.dart';
import 'package:medito/services/share/share_account.dart';

import 'share_card.dart';
import 'share_card_preview_sheet.dart';

bool showMilestoneCelebration(
  BuildContext context, {
  required Iterable<Milestone> milestones,
  required MilestoneStore store,
  required ShareAccount account,
}) {
  if (!context.mounted ||
      ModalRoute.of(context)?.isCurrent != true ||
      !account.isCurrent) {
    return false;
  }
  final celebrated = store.read(account.key);
  final milestone = milestones
      .where((item) => !celebrated.contains(item.id))
      .firstOrNull;
  if (milestone == null) return false;

  unawaited(
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            _MilestoneCelebration(data: milestone.data, account: account),
      ),
    ),
  );
  // Cada cuenta puede ver el logro una vez en este dispositivo.
  unawaited(
    store.markShown(account.key, milestone.id).catchError((Object _) {}),
  );
  return true;
}

class _MilestoneCelebration extends StatefulWidget {
  const _MilestoneCelebration({required this.data, required this.account});

  final ShareCardData data;
  final ShareAccount account;

  @override
  State<_MilestoneCelebration> createState() => _MilestoneCelebrationState();
}

class _MilestoneCelebrationState extends State<_MilestoneCelebration> {
  StreamSubscription<void>? _accountChanges;

  @override
  void initState() {
    super.initState();
    _accountChanges = widget.account.changes.listen((_) => _closeIfInvalid());
    WidgetsBinding.instance.addPostFrameCallback((_) => _closeIfInvalid());
  }

  @override
  void dispose() {
    unawaited(_accountChanges?.cancel());
    super.dispose();
  }

  void _closeIfInvalid() {
    if (!mounted || widget.account.isCurrent) return;
    final route = ModalRoute.of(context);
    if (route?.isActive == true) route!.navigator?.removeRoute(route);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.account.isCurrent) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ShareCard(data: widget.data),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => ShareCardPreviewSheet.show(
                context,
                account: widget.account,
                data: widget.data,
              ),
              icon: const Icon(Icons.share_outlined),
              label: Text(l10n.share),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.milestoneNotNow),
            ),
          ],
        ),
      ),
    );
  }
}
