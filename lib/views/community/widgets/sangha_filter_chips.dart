import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/constants.dart';
import 'package:medito/l10n/app_localizations.dart';
import 'package:medito/models/community/sangha.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/providers/community/features_provider.dart';

/// Fila de filtros: «Todas» y una ficha por sangha. Si las sanghas no
/// cargan muestra solo «Todas»; si la instalación no las usa, nada.
class SanghaFilterChips extends ConsumerWidget {
  const SanghaFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final SanghaFilter selected;
  final ValueChanged<SanghaFilter> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sin sanghas activas en la instalación no hay nada que filtrar.
    if (!ref.watch(featuresProvider).sanghas) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final sanghas = ref.watch(sanghasProvider).value ?? const <Sangha>[];

    Widget chip(Key key, String label, SanghaFilter value) => ChoiceChip(
      key: key,
      label: Text(label),
      selected: selected == value,
      onSelected: (_) => onSelected(value),
    );

    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: padding16,
          vertical: padding8,
        ),
        children: [
          chip(
            const ValueKey('sangha_filter_all'),
            l10n.communityFilterAll,
            null,
          ),
          for (final sangha in sanghas) ...[
            const SizedBox(width: padding8),
            chip(
              ValueKey('sangha_filter_${sangha.id}'),
              sangha.name,
              sangha.id,
            ),
          ],
        ],
      ),
    );
  }
}

/// Nombre de la sangha o «General».
String sanghaLabel(BuildContext context, SanghaRef? sangha) =>
    sangha?.name ?? AppLocalizations.of(context)!.communityGeneral;
