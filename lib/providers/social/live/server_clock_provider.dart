import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/social/live/server_clock.dart';
import '../../home/app_visibility_provider.dart';

/// Reloj del servidor de toda la app. Vive mientras viva el contenedor, para
/// que el reproductor y la sala usen las mismas muestras.
final serverClockProvider = Provider<ServerClock>((ref) {
  final clock = ServerClock();
  ref.listen(appResumeCountProvider, (_, _) => clock.discardSamples());
  return clock;
});
