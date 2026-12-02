import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/home/announcement/announcement_model.dart';
import 'package:medito/providers/home/announcement_provider.dart';
import 'package:medito/views/community/widgets/deadline_builder.dart';
import 'package:medito/views/home/widgets/announcement/announcement_widget.dart';

class HomeAnnouncementSection extends ConsumerWidget {
  const HomeAnnouncementSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(fetchLatestAnnouncementProvider);

    return data.when(
      loading: () => const SizedBox.shrink(),
      error: (err, stack) => const SizedBox.shrink(),
      data: (AnnouncementModel? announcement) {
        if (announcement == null ||
            announcement.text == null ||
            announcement.text == '') {
          return const SizedBox.shrink();
        }

        // La vista revisa por su cuenta el vencimiento de lo que muestra:
        // si vence mientras el proveedor recarga (datos viejos en pantalla),
        // se oculta igual, y también al regresar a la app.
        final expiry = announcementExpiry(announcement);
        return DeadlineBuilder(
          key: ValueKey('announcement_${announcement.id}_$expiry'),
          deadlines: [expiry],
          clock: ref.watch(announcementClockProvider),
          builder: (context, now) {
            if (expiry != null && !now.isBefore(expiry)) {
              return const SizedBox.shrink();
            }
            return AnnouncementWidget(
              announcement: announcement,
              onPressedDismiss: () {
                ref
                    .read(dismissedAnnouncementProvider.notifier)
                    .dismissAnnouncement(announcement.id!);
              },
            );
          },
        );
      },
    );
  }
}
