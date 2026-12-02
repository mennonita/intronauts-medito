import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/providers/community/community_providers.dart';
import 'package:medito/providers/home/app_visibility_provider.dart';

/// Vuelve a construir [builder] justo al llegar la próxima fecha de
/// [deadlines] y cada vez que la app regresa al frente (en segundo plano los
/// temporizadores pueden no correr). Sirve para ocultar lo que vence.
class DeadlineBuilder extends ConsumerStatefulWidget {
  const DeadlineBuilder({
    super.key,
    required this.deadlines,
    required this.builder,
  });

  final Iterable<DateTime?> deadlines;
  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  ConsumerState<DeadlineBuilder> createState() => _DeadlineBuilderState();
}

class _DeadlineBuilderState extends ConsumerState<DeadlineBuilder> {
  Timer? _timer;

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _schedule(DateTime now) {
    _timer?.cancel();
    _timer = null;
    DateTime? next;
    for (final deadline in widget.deadlines) {
      if (deadline == null || !deadline.isAfter(now)) continue;
      if (next == null || deadline.isBefore(next)) next = deadline;
    }
    if (next != null) _timer = Timer(next.difference(now), _rebuild);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(appResumeCountProvider, (_, _) => _rebuild());
    final now = ref.watch(communityClockProvider)();
    _schedule(now);
    return widget.builder(context, now);
  }
}
