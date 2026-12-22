// Ce que la semaine peut encore donner (E04, story 3), lu en base : Haut (pecs 6, dos 6), Jambes (quadris 6, ischios 6),
// Vide ; 4 séances prévues, 60 min. Quadris à 40 séries : seul le squat les travaille, 2 séries de plus par séance au
// plus. Haut fait lundi ; vendredi, 3 séances restent.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/models/week_aim.dart';
import 'package:fluide/data/models/week_overview.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/adapted_week_fixtures.dart' show seedDeload;
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(25));
    await seedWeek(db);
    await (db.update(
      db.muscleSettings,
    )..where((m) => m.muscle.equalsValue(Muscle.quads))).write(const MuscleSettingsCompanion(targetSets: Value(40)));
    await insertDone(db, december(21), [
      (exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 6),
      (exercise: pullUp, circuit: null, format: ExerciseFormat.series, sets: 6),
    ]);
  });
  tearDown(() => db.close());

  Future<(ProgramOverview?, WeekOverview)> read() async => (
    okValue(await ProgramRepository(db, catalogue).loadActiveProgram()),
    okValue(await WeekRepository(db, catalogue, now: clock.now).load()),
  );

  Future<WeekAim?> aim() async {
    final (program, week) = await read();
    return aimOfWeek(program, week);
  }

  test('E04-REQ-17.2, 18.1 Friday, 1 workout done out of 4: Legs three times, Quads 24 / 40, 72 % aimed', () async {
    final a = (await aim())!;
    expect((a.donePercent, a.aimPercent, a.isComplete), (20, 72, false));
    expect(a.sessions.map((s) => s.templateId), [weekLegsId, weekLegsId, weekLegsId]);
    expect(a.sessions.map((s) => s.sets[Muscle.quads]), [8, 8, 8]);
  });

  test('E04-REQ-18.2 each simulated workout within the time per workout', () async {
    // Jambes telle quelle : 32 min ; 13 séries, 34 min ; 14 séries, 37 min. Ischios faits après la première séance :
    // leurs séries en trop font ensuite la place d'une série de squat.
    await (db.update(db.weekSettings)).write(const WeekSettingsCompanion(minutesPerSession: Value(36)));
    final a = (await aim())!;
    expect(a.sessions.map((s) => s.minutes), everyElement(lessThanOrEqualTo(36)));
    expect(a.sessions.map((s) => s.sets[Muscle.quads]), [7, 8, 8]);
    expect(a.sessions.map((s) => s.sets[Muscle.hamstrings]), [6, 5, 5]);
    expect(a.aimPercent, 70);
  });

  test('E06-REQ-08 deload: the halved workouts against the halved targets', () async {
    await seedDeload(db);
    final a = (await aim())!;
    // Quadris à 20 : 3 séries de squat, 5 avec les 2 de plus, sur 3 séances.
    expect(a.sessions.map((s) => s.sets[Muscle.quads]), [5, 5, 5]);
    expect((a.donePercent, a.aimPercent), (20, 82));
  });

  group('nothing left to play: no aim', () {
    test('without a program', () async {
      final (_, week) = await read();
      expect(aimOfWeek(null, week), isNull);
    });

    test('without Ta semaine', () async {
      await db.delete(db.weekSettings).go();
      expect(await aim(), isNull);
    });

    test('every planned workout done', () async {
      for (final day in [22, 23, 24]) {
        await insertDone(db, december(day), [(exercise: squat, circuit: null, format: ExerciseFormat.series, sets: 6)]);
      }
      final (_, week) = await read();
      expect(week.remainingSessions, 0);
      expect(await aim(), isNull);
    });

    test('Sunday, workout done: the week is over', () async {
      clock.current = december(27, 20);
      await insertDone(db, december(27), [(exercise: squat, circuit: null, format: ExerciseFormat.series, sets: 6)]);
      expect(await aim(), isNull);
    });

    test('no workout proposed: only an empty template', () async {
      await db.delete(db.templateItems).go();
      expect(await aim(), isNull);
    });
  });
}
