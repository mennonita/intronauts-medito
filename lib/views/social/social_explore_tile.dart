import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';
import 'package:medito/providers/social/social_profile_provider.dart';
import 'package:medito/utils/utils.dart';
import 'package:medito/views/social/social_hub_view.dart';

/// Índice de la pestaña Explorar en la barra principal.
const kExploreTabIndex = 1;

/// Entrada «Comunidad» en Explorar. Muestra un punto cuando `GET /me` dice
/// que hay grupos sin leer, respuestas sin ver o una sesión con la sala
/// abierta o en curso. Se refresca al volver a Explorar (también desde
/// Comunidad) y al volver a la app, a lo más una vez por minuto. Abrir «Mis
/// preguntas» apaga al instante el punto de respuestas sin ver.
class SocialExploreTile extends ConsumerStatefulWidget {
  const SocialExploreTile({super.key});

  @override
  ConsumerState<SocialExploreTile> createState() => _SocialExploreTileState();
}

class _SocialExploreTileState extends ConsumerState<SocialExploreTile> {
  void _refresh() {
    if (!mounted) return;
    ref.read(socialProfileProvider.notifier).refreshIfStale();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(mainTabIndexProvider, (previous, next) {
      if (next == kExploreTabIndex && previous != next) _refresh();
    });
    ref.listen<int>(appResumeCountProvider, (_, _) => _refresh());

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final dot = ref.watch(socialProfileProvider).value?.hasNews ?? false;
    return ListTile(
      key: const ValueKey('community_entry_social'),
      leading: Badge(
        key: const ValueKey('community_entry_social_badge'),
        isLabelVisible: dot,
        smallSize: 8,
        child: Icon(
          Icons.diversity_3_outlined,
          color: context.brandAccent,
          semanticLabel: dot ? l10n.socialEntryNews : null,
        ),
      ),
      title: Text(l10n.socialEntryTitle, style: theme.textTheme.titleMedium),
      subtitle: Text(
        l10n.socialEntrySubtitle,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface.withOpacityValue(0.7),
        ),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const SocialHubView()));
        // Al volver de Comunidad, Explorar vuelve a estar a la vista: el
        // punto se revisa con el mismo límite de una vez por minuto (CM-75).
        _refresh();
      },
    );
  }
}
