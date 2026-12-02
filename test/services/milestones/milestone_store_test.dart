import 'package:flutter_test/flutter_test.dart';
import 'package:medito/services/milestones/milestone_store.dart';
import 'package:medito/services/milestones/practice_write_result.dart';
import 'package:shared_preferences/shared_preferences.dart';

StatsSnapshot _snapshot(int sessions, int streak, {int longest = 100}) =>
    StatsSnapshot(
      sessions: sessions,
      currentStreak: streak,
      longestStreak: longest,
    );

List<String> _crossed(StatsSnapshot before, StatsSnapshot after) =>
    crossedSessionMilestones(
      PracticeWriteResult(before: before, after: after, accountKey: 'anon'),
    ).map((item) => item.id).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('solo cruza el umbral durante esa escritura local', () {
    expect(_crossed(_snapshot(9, 5), _snapshot(10, 5)), ['sessions-10']);
    expect(_crossed(_snapshot(10, 5), _snapshot(11, 5)), isEmpty);
    expect(_crossed(_snapshot(9, 6), _snapshot(10, 7)), [
      'streak-7',
      'sessions-10',
    ]);
    expect(_crossed(_snapshot(49, 29), _snapshot(50, 30)), [
      'streak-30',
      'sessions-50',
    ]);
    expect(_crossed(_snapshot(99, 99), _snapshot(100, 100)), [
      'streak-100',
      'sessions-100',
    ]);
  });

  test('el mismo catálogo debe verificar antes y después de una marca', () {
    const catalog = {
      'pack': ['first', 'last'],
    };
    expect(
      crossedJourney('pack', catalog, ['first'], ['first', 'last']),
      isTrue,
    );
    expect(
      crossedJourney('pack', catalog, ['first', 'last'], ['first', 'last']),
      isFalse,
    );
    expect(crossedJourney('pack', null, ['first'], ['first', 'last']), isFalse);
  });

  test('cada cuenta celebra una vez y borrar una conserva la otra', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = MilestoneStore(prefs);
    const id = 'journey-pack';

    await store.markShown('account-a', id);
    await store.markShown('account-a', id);
    expect(store.read('account-a'), {id});
    expect(store.read('account-b'), isEmpty);

    await store.markShown('account-b', id);
    await store.deleteAccount('account-a');
    expect(store.read('account-a'), isEmpty);
    expect(store.read('account-b'), {id});
    expect(prefs.getStringList('milestones_celebrated:account-b'), [id]);
  });
}
