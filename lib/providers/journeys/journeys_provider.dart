import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/models/journeys/journey_models.dart';
import 'package:medito/providers/me/me_provider.dart';
import 'package:medito/repositories/journeys/journeys_repository.dart';

/// List of available guided journeys with pull-to-refresh and local sync.
final journeysListProvider =
    AsyncNotifierProvider<JourneysListNotifier, List<JourneySummary>>(
      JourneysListNotifier.new,
      retry: (_, _) => null,
    );

class JourneysListNotifier extends AsyncNotifier<List<JourneySummary>> {
  @override
  Future<List<JourneySummary>> build() async {
    ref.watch(meProvider.select((state) => state.value?.id));
    final repository = ref.watch(journeysRepositoryProvider);
    return repository.fetchJourneys();
  }

  Future<void> refresh() async {
    final repository = ref.read(journeysRepositoryProvider);
    final journeys = await repository.fetchJourneys();
    if (!ref.mounted) return;
    state = AsyncData(journeys);
  }

  /// Reflects enrollment or step completion updates from [JourneyDetailNotifier]
  /// without forcing a full network reload of the list.
  void syncJourneyProgress(
    String journeyId, {
    bool? enrolled,
    int? completedStepsCount,
    String? status,
  }) {
    final current = state.value;
    if (current == null) return;
    final updated = current.map((item) {
      if (item.id != journeyId) return item;
      return item.copyWith(
        enrolled: enrolled ?? item.enrolled,
        completedStepsCount: completedStepsCount ?? item.completedStepsCount,
        status: status ?? item.status,
      );
    }).toList();
    state = AsyncData(updated);
  }
}

/// Detail state for a single guided journey, supporting enrollment and step completion.
final journeyDetailProvider = AsyncNotifierProvider.autoDispose
    .family<JourneyDetailNotifier, JourneyDetail, String>(
      JourneyDetailNotifier.new,
      retry: (_, _) => null,
    );

class JourneyDetailNotifier extends AsyncNotifier<JourneyDetail> {
  JourneyDetailNotifier(this.journeyId);

  final String journeyId;
  bool _enrolling = false;
  final Set<String> _completingStepIds = <String>{};

  @override
  Future<JourneyDetail> build() async {
    ref.watch(meProvider.select((state) => state.value?.id));
    final repository = ref.watch(journeysRepositoryProvider);
    return repository.fetchJourneyDetail(journeyId);
  }

  Future<void> refresh() async {
    final repository = ref.read(journeysRepositoryProvider);
    final detail = await repository.fetchJourneyDetail(journeyId);
    if (!ref.mounted) return;
    state = AsyncData(detail);
  }

  Future<JourneyEnrollmentResult?> enroll() async {
    if (_enrolling) return null;
    _enrolling = true;
    try {
      final result = await ref
          .read(journeysRepositoryProvider)
          .enroll(journeyId);
      if (!ref.mounted) return result;

      final current = state.value;
      if (current != null) {
        final next = current.copyWith(
          enrolled: result.enrolled,
          status: result.status,
        );
        state = AsyncData(next);
        ref
            .read(journeysListProvider.notifier)
            .syncJourneyProgress(
              journeyId,
              enrolled: next.enrolled,
              completedStepsCount: next.completedStepsCount,
              status: next.status,
            );
      }
      return result;
    } finally {
      _enrolling = false;
    }
  }

  Future<JourneyStepCompletionResult?> completeStep(String stepId) async {
    if (_completingStepIds.contains(stepId)) return null;
    _completingStepIds.add(stepId);
    try {
      final result = await ref
          .read(journeysRepositoryProvider)
          .completeStep(journeyId: journeyId, stepId: stepId);
      if (!ref.mounted) return result;

      final current = state.value;
      if (current != null) {
        final mergedIds = <String>{
          ...current.completedStepIds,
          ...?result.completedStepIds,
          if (result.completed) stepId,
        }.toList();
        final updatedSteps = current.steps
            .map(
              (step) => step.id == stepId || mergedIds.contains(step.id)
                  ? step.copyWith(completed: true)
                  : step,
            )
            .toList();
        final allCompleted =
            result.journeyCompleted == true ||
            (updatedSteps.isNotEmpty &&
                updatedSteps.every((step) => step.completed));
        final nextStatus =
            result.journeyStatus ??
            (allCompleted ? 'completed' : current.status);
        final nextCompletedCount =
            result.completedStepsCount ??
            updatedSteps.where((step) => step.completed).length;

        final next = current.copyWith(
          enrolled: true,
          status: nextStatus,
          completedStepIds: mergedIds,
          steps: updatedSteps,
        );
        state = AsyncData(next);
        ref
            .read(journeysListProvider.notifier)
            .syncJourneyProgress(
              journeyId,
              enrolled: true,
              completedStepsCount: nextCompletedCount,
              status: next.status,
            );
      }
      return result;
    } finally {
      _completingStepIds.remove(stepId);
    }
  }
}
