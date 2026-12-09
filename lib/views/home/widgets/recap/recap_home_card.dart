import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/config/brand.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/recap/recap_provider.dart';
import 'package:medito/providers/recap/recap_track_cache_provider.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';
import 'package:medito/services/recap/recap_calculator.dart';
import 'package:medito/views/recap/recap_story.dart';

class RecapHomeCard extends ConsumerWidget {
  const RecapHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El caché también se llena fuera de la temporada del resumen.
    ref.watch(recapTrackCacheProvider.select((_) => true));
    final year = homeRecapYear(ref.watch(recapDateProvider));
    if (year == null) return const SizedBox.shrink();

    final entry = ref
        .watch(recapEntriesProvider)
        .where((entry) => entry.recap.year == year)
        .firstOrNull;
    if (entry == null) return const SizedBox.shrink();
    final key = recapHiddenKey(entry.account.key, year);
    final prefs = ref.watch(sharedPreferencesProvider);
    if (ref.watch(recapHiddenProvider).contains(key) ||
        prefs.getBool(key) == true) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context)!;
    final readAccount = ref.watch(recapAccountReaderProvider);
    bool isCurrentAccount() => readAccount() == entry.account;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: Text(brandCopy(l10n.recapTitle(year))),
              onTap: () => openRecapStory(
                context,
                entry.recap,
                isCurrentAccount: isCurrentAccount,
              ),
              trailing: TextButton(
                onPressed: () {
                  if (isCurrentAccount()) {
                    ref.read(recapHiddenProvider.notifier).hide(key);
                  }
                },
                child: Text(l10n.recapHide),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
