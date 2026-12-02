import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/services/milestones/practice_write_result.dart';
import 'package:medito/services/milestones/practice_write_results.dart';

final practiceWriteResultsProvider =
    NotifierProvider<
      PracticeWriteResultsNotifier,
      Map<Object, PracticeWriteResult>
    >(PracticeWriteResultsNotifier.new);

class PracticeWriteResultsNotifier
    extends Notifier<Map<Object, PracticeWriteResult>> {
  @override
  Map<Object, PracticeWriteResult> build() {
    final results = PracticeWriteResults.instance;
    void update() => state = results.value;
    results.addListener(update);
    ref.onDispose(() => results.removeListener(update));
    return results.value;
  }
}
