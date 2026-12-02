import 'package:flutter/material.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/teaching_event.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/community/event_detail_view.dart';
import 'package:medito/views/community/widgets/community_formatting.dart';
import 'package:medito/views/community/widgets/sangha_filter_chips.dart';

/// Un evento en una lista: título (tachado si se canceló), fecha, horario y
/// sangha. Abre el detalle.
class EventTile extends StatelessWidget {
  const EventTile({super.key, required this.event, this.showDate = false});

  final TeachingEvent event;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final muted = theme.colorScheme.onSurface.withOpacityValue(0.7);
    final when = [
      if (showDate) formatShortDate(context, event.startsAt),
      formatEventTime(context, event),
    ].join(' · ');

    return ListTile(
      key: ValueKey('event_tile_${event.id}'),
      title: Text(
        event.title,
        style: theme.textTheme.titleMedium?.copyWith(
          decoration: event.cancelled ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Text(
        [
          when,
          sanghaLabel(context, event.sangha),
          if (event.cancelled) l10n.communityCancelled,
        ].join(' · '),
        style: theme.textTheme.bodySmall?.copyWith(color: muted),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => EventDetailView(event: event))),
    );
  }
}
