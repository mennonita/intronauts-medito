import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../models/home/announcement/announcement_model.dart';
import '../shared_preference/shared_preference_provider.dart';
import '../../repositories/home/home_repository.dart';
import 'app_visibility_provider.dart';

part 'announcement_provider.g.dart';

const _dismissedAnnouncementKey = 'dismissed_announcement_id';

@riverpod
Future<List<String>> getDismissedAnnouncementIds(Ref ref) async {
  final prefs = ref.watch(sharedPreferencesProvider);
  final ids = prefs.getStringList(_dismissedAnnouncementKey) ?? [];

  return ids;
}

class DismissedAnnouncement extends Notifier<void> {
  @override
  void build() {}

  Future<void> dismissAnnouncement(String id) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final ids = prefs.getStringList(_dismissedAnnouncementKey) ?? [];

    if (!ids.contains(id)) {
      ids.add(id);
      await prefs.setStringList(_dismissedAnnouncementKey, ids);
    }

    ref.invalidate(getDismissedAnnouncementIdsProvider);
  }
}

final dismissedAnnouncementProvider =
    NotifierProvider<DismissedAnnouncement, void>(() {
      return DismissedAnnouncement();
    });

/// Hora actual; las pruebas la reemplazan para simular el vencimiento.
final announcementClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Sube cada vez que vence el comunicado visible. El proveedor del comunicado
/// lo observa, así que al cambiar se recarga mostrando «cargando» (nada en
/// pantalla) en lugar de dejar visible el comunicado vencido.
final announcementExpiryTickProvider =
    NotifierProvider<AnnouncementExpiryTick, int>(AnnouncementExpiryTick.new);

class AnnouncementExpiryTick extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

/// Fecha de vencimiento del comunicado; `null` si no trae o no se entiende.
DateTime? announcementExpiry(AnnouncementModel announcement) {
  final raw = announcement.expiresAt;
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}

@riverpod
Future<AnnouncementModel?> fetchLatestAnnouncement(Ref ref) async {
  ref.keepAlive();
  ref.watch(announcementExpiryTickProvider);
  final now = ref.watch(announcementClockProvider);

  // Vencimiento del comunicado que se está mostrando, para decidir al volver
  // a la app si hay que ocultarlo de inmediato.
  DateTime? shownExpiry;
  void refreshOrHide() {
    final expiry = shownExpiry;
    if (expiry != null && !now().isBefore(expiry)) {
      ref.read(announcementExpiryTickProvider.notifier).bump();
    } else {
      ref.invalidateSelf();
    }
  }

  // Se vuelve a pedir al regresar la app al frente y cuando Inicio vuelve a
  // verse (cambio de pestaña).
  ref.listen<int>(appResumeCountProvider, (_, _) => refreshOrHide());
  ref.listen<int>(mainTabIndexProvider, (previous, next) {
    if (next == kHomeTabIndex && previous != kHomeTabIndex) refreshOrHide();
  });

  final homeRepository = ref.watch(homeRepositoryProvider);
  final List<String> dismissedIds = await ref.watch(
    getDismissedAnnouncementIdsProvider.future,
  );

  final announcement = await homeRepository.fetchLatestAnnouncement();

  if (announcement == null || dismissedIds.contains(announcement.id)) {
    return null;
  }

  final expiry = announcementExpiry(announcement);
  if (expiry != null) {
    final remaining = expiry.difference(now());
    if (remaining <= Duration.zero) return null;
    shownExpiry = expiry;
    // Oculta el comunicado justo al vencer, aunque la pantalla siga abierta.
    final timer = Timer(remaining, () {
      if (ref.mounted) {
        ref.read(announcementExpiryTickProvider.notifier).bump();
      }
    });
    ref.onDispose(timer.cancel);
  }

  return announcement;
}
