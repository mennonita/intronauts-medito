import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/teaching_event.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/views/community/widgets/community_formatting.dart';
import 'package:medito/views/community/widgets/open_external.dart';
import 'package:medito/views/community/widgets/sangha_filter_chips.dart';
import 'package:medito/widgets/adaptive/adaptive_page_body.dart';

/// Detalle de un evento: fecha y hora locales, lugar, descripción y
/// «Unirse en línea».
class EventDetailView extends ConsumerWidget {
  const EventDetailView({super.key, required this.event});

  final TeachingEvent event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final onlineUri = event.onlineUri;

    Widget row(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: padding12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: padding12),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.communityCalendarTitle)),
      body: AdaptivePageBody(
        maxWidth: 760,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            padding16,
            padding16,
            padding16,
            MediaQuery.paddingOf(context).bottom + padding24,
          ),
          children: [
            Text(
              event.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                decoration: event.cancelled ? TextDecoration.lineThrough : null,
              ),
            ),
            if (event.cancelled)
              Padding(
                padding: const EdgeInsets.only(top: padding8),
                child: Text(
                  l10n.communityCancelled,
                  key: const ValueKey('event_cancelled_label'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: padding16),
            row(Icons.groups_outlined, sanghaLabel(context, event.sangha)),
            row(
              Icons.calendar_today_outlined,
              formatLongDate(context, event.startsAt),
            ),
            row(Icons.schedule, formatEventTime(context, event)),
            if (event.location != null)
              row(Icons.place_outlined, event.location!),
            if (event.description != null) ...[
              const SizedBox(height: padding8),
              SelectableText(
                event.description!,
                style: theme.textTheme.bodyLarge,
              ),
            ],
            if (onlineUri != null && !event.cancelled) ...[
              const SizedBox(height: padding24),
              FilledButton.icon(
                key: const ValueKey('event_join_online'),
                onPressed: () => openExternal(
                  context,
                  ref.read(externalUrlLauncherProvider),
                  onlineUri,
                ),
                icon: const Icon(Icons.videocam_outlined),
                label: Text(l10n.communityJoinOnline),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
