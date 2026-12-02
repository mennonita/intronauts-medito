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

/// Vigila el vencimiento del comunicado que está a la vista.
///
/// Vive fuera de la construcción del proveedor del comunicado: una recarga
/// (al volver a la app o a Inicio) no cancela el temporizador, así que si la
/// respuesta tarda y mientras tanto llega `expiresAt`, el comunicado se
/// oculta igual. Solo una respuesta nueva reemplaza lo que se vigila.
class AnnouncementExpiryWatch {
  AnnouncementExpiryWatch({required this.now, required this.onExpired});

  final DateTime Function() now;
  final void Function() onExpired;

  Timer? _timer;
  DateTime? _expiry;

  /// Vencimiento del comunicado visible; `null` si no hay o no vence.
  DateTime? get expiry => _expiry;

  bool get isExpired {
    final expiry = _expiry;
    return expiry != null && !now().isBefore(expiry);
  }

  /// Empieza a vigilar [expiry] (o deja de vigilar si es `null`).
  void watch(DateTime? expiry) {
    _timer?.cancel();
    _timer = null;
    _expiry = expiry;
    if (expiry == null) return;
    final remaining = expiry.difference(now());
    _timer = Timer(remaining.isNegative ? Duration.zero : remaining, _fire);
  }

  void _fire() {
    _timer = null;
    _expiry = null;
    onExpired();
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}

final announcementExpiryWatchProvider = Provider<AnnouncementExpiryWatch>((
  ref,
) {
  final watch = AnnouncementExpiryWatch(
    now: ref.watch(announcementClockProvider),
    onExpired: () => ref.read(announcementExpiryTickProvider.notifier).bump(),
  );
  ref.onDispose(watch.dispose);
  return watch;
});

@riverpod
Future<AnnouncementModel?> fetchLatestAnnouncement(Ref ref) async {
  ref.keepAlive();
  ref.watch(announcementExpiryTickProvider);
  final now = ref.watch(announcementClockProvider);
  final expiryWatch = ref.watch(announcementExpiryWatchProvider);

  // Al volver a la app o a Inicio se vuelve a pedir. Si el comunicado visible
  // ya venció (en segundo plano el temporizador puede no correr), se oculta
  // de inmediato en lugar de esperar la respuesta.
  void refreshOrHide() {
    if (expiryWatch.isExpired) {
      expiryWatch.watch(null);
      ref.read(announcementExpiryTickProvider.notifier).bump();
    } else {
      ref.invalidateSelf();
    }
  }

  ref.listen<int>(appResumeCountProvider, (_, _) => refreshOrHide());
  ref.listen<int>(mainTabIndexProvider, (previous, next) {
    if (next == kHomeTabIndex && previous != kHomeTabIndex) refreshOrHide();
  });

  final homeRepository = ref.watch(homeRepositoryProvider);
  final List<String> dismissedIds = await ref.watch(
    getDismissedAnnouncementIdsProvider.future,
  );

  final announcement = await homeRepository.fetchLatestAnnouncement();
  // Una recarga más nueva ya reemplazó a esta: no tocar lo que se vigila.
  if (!ref.mounted) return null;

  if (announcement == null || dismissedIds.contains(announcement.id)) {
    expiryWatch.watch(null);
    return null;
  }

  final expiry = announcementExpiry(announcement);
  if (expiry != null && !now().isBefore(expiry)) {
    expiryWatch.watch(null);
    return null;
  }
  expiryWatch.watch(expiry);
  return announcement;
}
