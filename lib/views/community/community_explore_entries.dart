import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/providers/community/features_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/news_list_view.dart';
import 'package:medito/views/community/teachings_calendar_view.dart';
import 'package:medito/views/community/texts_list_view.dart';
import 'package:medito/views/community/widgets/open_external.dart';
import 'package:medito/views/social/social_explore_tile.dart';

/// Accesos de comunidad en Explorar. Cada uno aparece solo si la instalación
/// lo activa en `GET /features`; con todo apagado no ocupa espacio. La entrada
/// «Comunidad» aparece con cualquier sección social activa.
class CommunityExploreEntries extends ConsumerWidget {
  const CommunityExploreEntries({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final features = ref.watch(featuresProvider);
    if (!features.hasAny) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final donationUri = features.donationUri;

    void push(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

    Widget entry({
      required Key key,
      required IconData icon,
      required String title,
      String? subtitle,
      required VoidCallback onTap,
      IconData trailing = Icons.chevron_right,
    }) => ListTile(
      key: key,
      leading: Icon(icon, color: context.brandAccent),
      title: Text(title, style: theme.textTheme.titleMedium),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacityValue(0.7),
              ),
            ),
      trailing: Icon(trailing),
      onTap: onTap,
    );

    final entries = [
      // Comunidad social (muro, grupos, «Meditar juntos», preguntas,
      // intenciones): una sola entrada con punto de novedades.
      if (features.hasSocial) const SocialExploreTile(),
      if (features.events)
        entry(
          key: const ValueKey('community_entry_calendar'),
          icon: Icons.event_outlined,
          title: l10n.communityCalendarTitle,
          subtitle: l10n.communityCalendarSubtitle,
          onTap: () => push(const TeachingsCalendarView()),
        ),
      if (features.announcements)
        entry(
          key: const ValueKey('community_entry_news'),
          icon: Icons.campaign_outlined,
          title: l10n.communityNewsTitle,
          subtitle: l10n.communityNewsSubtitle,
          onTap: () => push(const NewsListView()),
        ),
      if (features.texts)
        entry(
          key: const ValueKey('community_entry_texts'),
          icon: Icons.menu_book_outlined,
          title: l10n.communityTextsTitle,
          subtitle: l10n.communityTextsSubtitle,
          onTap: () => push(const TextsListView()),
        ),
      if (donationUri != null)
        entry(
          key: const ValueKey('community_entry_donate'),
          icon: Icons.volunteer_activism_outlined,
          title: l10n.communityDonate,
          subtitle: l10n.communityDonateThanks,
          trailing: Icons.open_in_new,
          onTap: () => openExternal(
            context,
            ref.read(externalUrlLauncherProvider),
            donationUri,
          ),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        padding16,
        padding8,
        padding16,
        padding8,
      ),
      child: Material(
        color: theme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: theme.colorScheme.outline.withOpacityValue(0.2),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          key: const ValueKey('community_explore_entries'),
          mainAxisSize: MainAxisSize.min,
          children: entries,
        ),
      ),
    );
  }
}
