// L'historique que lit la variété du lancement (E07-REQ-24.1) : la première séance faite, et le dernier jour de chaque
// format.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/format_history_repository.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/adapted_week_fixtures.dart' show lateralRaise;
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  late AppDatabase db;
  late TestClock clock;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(27));
  });
  tearDown(() => db.close());

  Future<FormatHistory> load() async => okValue(await FormatHistoryRepository(db, now: clock.now).load());

  ({String? exercise, String? circuit, ExerciseFormat format, int sets}) entry(
    String exercise, {
    ExerciseFormat format = ExerciseFormat.series,
    int sets = 3,
  }) => (exercise: exercise, circuit: null, format: format, sets: sets);

  Future<void> group(DateTime at, String key, List<int> positions) async {
    final session = 'done-${at.toIso8601String()}';
    for (final p in positions) {
      await (db.update(
        db.sessionEntries,
      )..where((e) => e.id.equals('$session-$p'))).write(SessionEntriesCompanion(groupKey: Value(key)));
    }
  }

  test('no session: no history, no format', () async {
    final history = await load();
    expect((history.firstSession, history.today), (null, december(27)));
    expect(history.lastDone, isEmpty);
  });

  test('the first session done, and the last day of each format, imported sessions included', () async {
    await insertDone(db, december(1), [entry(bench), entry(lateralRaise, format: ExerciseFormat.emom)]);
    await insertDone(db, december(10), [entry(lateralRaise, format: ExerciseFormat.emom)]);
    await insertDone(db, december(12), [entry(cableCrunch, format: ExerciseFormat.tabata)]);
    await insertDone(db, december(14), [entry(bench, format: ExerciseFormat.amrap)]);
    final history = await load();
    expect(history.firstSession, december(1));
    expect(history.lastDone, {
      TrainingFormat.emom: december(10),
      TrainingFormat.tabata: december(12),
      TrainingFormat.amrap: december(14),
    });
  });

  test('a superset: two series exercises of one group in one session', () async {
    await insertDone(db, december(3), [entry(bench), entry(row), entry(curl)]);
    await group(december(3), 'g', [0, 1]);
    // Un groupe à un seul exercice ne fait pas de superset.
    await insertDone(db, december(8), [entry(bench), entry(row)]);
    await group(december(8), 'g', [0]);
    expect((await load()).lastDone, {TrainingFormat.superset: december(3)});
  });

  test('an entry without a set, the running session: not done', () async {
    await insertDone(db, december(5), [entry(bench), entry(lateralRaise, format: ExerciseFormat.emom, sets: 0)]);
    await insertDone(db, december(20), [entry(lateralRaise, format: ExerciseFormat.tabata)]);
    await db
        .into(db.activeWorkouts)
        .insert(
          ActiveWorkoutsCompanion.insert(id: const Value(1), sessionId: 'done-${december(20).toIso8601String()}'),
        );
    final history = await load();
    expect(history.firstSession, december(5));
    expect(history.lastDone, isEmpty);
  });
}
