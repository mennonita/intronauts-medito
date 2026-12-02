import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/recap/recap_provider.dart';

import 'recap_story.dart';

class RecapEntryTile extends ConsumerWidget {
  const RecapEntryTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(recapEntriesProvider);
    if (entries.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final readAccount = ref.watch(recapAccountReaderProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final entry in entries)
          ListTile(
            leading: const Icon(Icons.auto_awesome_outlined),
            title: Text(l10n.recapStatsTitle(entry.recap.year)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openRecapStory(
              context,
              entry.recap,
              isCurrentAccount: () => readAccount() == entry.account,
            ),
          ),
      ],
    );
  }
}
