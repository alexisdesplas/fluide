// Records (E06, story 11 : E06-REQ-40.6, 58 à 60) lus dans la base : le bilan de fin de séance, la séance passée et
// l'écran d'un exercice les jugent sur les mêmes séries, à la lecture, contre les séances d'avant (AD-15, AD-17).
// Séance type « Haut » : développé couché, crunch poulie, tractions ; lancée le lundi 21 décembre 2026 à 18 h 30.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/past_workout.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/progress_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late WorkoutRepository repository;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
    repository = WorkoutRepository(db, catalogue, now: clock.now);
    await seedProgram(db);
    // La semaine d'avant : développé couché 60 kg × 10, tractions 8 reps.
    await insertLifts(db, december(14), const [
      DoneLift(bench, [(60, 10), (60, 9)]),
      DoneLift(pullUp, [(0, 8)]),
    ]);
  });
  tearDown(() => db.close());

  /// « Haut » noté puis terminé : [benchSets] au développé couché, RPE 8 ; [pullUps] tractions sans lest, RPE 10 ;
  /// deux crunchs, faits pour la première fois. [isDeload] : la séance est un deload.
  Future<({String id, FinishedWorkout summary})> doUpper({
    List<(double, int)> benchSets = const [(62.5, 10), (62.5, 8)],
    List<int> pullUps = const [10],
    bool isDeload = false,
  }) async {
    final id = okValue(await repository.launch(upperId));
    if (isDeload) {
      await (db.update(
        db.sessions,
      )..where((s) => s.id.equals(id))).write(const SessionsCompanion(isDeload: Value(true)));
    }
    final w = await active(repository);
    for (final (kg, reps) in benchSets) {
      okValue(await repository.noteSet(entryId: w.entries[0].id, weightKg: kg, reps: reps, rpe: 8));
    }
    for (var i = 0; i < 2; i++) {
      okValue(await repository.noteSet(entryId: w.entries[1].id, weightKg: lbsToKg(75), reps: 12));
    }
    for (final reps in pullUps) {
      okValue(await repository.noteSet(entryId: w.entries[2].id, weightKg: 0, reps: reps, rpe: 10));
    }
    clock.advance(const Duration(hours: 1));
    return (id: id, summary: okValue(await repository.finish()));
  }

  List<String> namesOf(List<LiftRecord> records) => [
    for (final r in records) '${r.set.exerciseId} ${r.kind.name} ${r.set.set.weightKg} × ${r.set.set.reps}',
  ];

  Future<PastWorkout> past(String id) async {
    final PastWorkout? workout = okValue(await repository.readPastWorkout(id));
    return workout!;
  }

  Future<LiftRecords?> recordsOf(String exerciseId) async {
    final progress = ProgressRepository(db, catalogue, WeekRepository(db, catalogue, now: clock.now), now: clock.now);
    final key = (await db.transaction(() => progress.read(clock.now()))).liftOf(exerciseId)?.progress?.key;
    if (key == null) return null;
    return okValue(await progress.readRecords(exerciseId, key));
  }

  group('E06-REQ-59 the end of a workout', () {
    test(
      '59.1, 59.2 two lifts beat a record, one at RPE 10: both, in the order of the workout, with what they beat',
      () async {
        final (:id, :summary) = await doUpper();
        expect(namesOf(summary.records), [
          '$bench bestSet 62.5 × 10',
          '$bench heaviest 62.5 × 10',
          '$pullUp mostReps 0.0 × 10',
        ]);
        expect(summary.records.first.previous?.set.weightKg, 60);
        expect(summary.records.first.previous?.performedAt, december(14));
        expect(summary.records.last.set.set.rpe, 10);
        expect(summary.records.every((r) => r.set.sessionId == id), isTrue);
      },
    );

    test('58.5 a first time is none: the crunch done for the first time has no record', () async {
      final (id: _, :summary) = await doUpper();
      expect(summary.records.where((r) => r.set.exerciseId == cableCrunch), isEmpty);
    });

    test('ties and lower sets: no record, no card', () async {
      final (id: _, :summary) = await doUpper(benchSets: const [(60, 10)], pullUps: const [8]);
      expect(summary.records, isEmpty);
    });

    test('58.8 a deload workout beats a record: noted at its end too', () async {
      final (id: _, :summary) = await doUpper(benchSets: const [(65, 5)], pullUps: const [], isDeload: true);
      expect(namesOf(summary.records), ['$bench heaviest 65.0 × 5']);
    });

    test('the records can\'t be read after saving: the summary has none, the workout stays saved', () async {
      repository.beforeRecords = () async => throw StateError('lecture');
      final (:id, :summary) = await doUpper();
      expect(summary.records, isEmpty);
      expect(summary.entries, isNotEmpty);
      final session = await (db.select(db.sessions)..where((s) => s.id.equals(id))).getSingle();
      expect(session.endedAt, isNotNull);
      expect(okValue(await repository.loadActive()), isNull);
    });
  });

  group('E06-REQ-40.6 a past workout', () {
    test('the record set carries the names of its records; the others none', () async {
      final (:id, summary: _) = await doUpper();
      final workout = await past(id);
      final benchSets = workout.entries[0].sets, pullUps = workout.entries[2].sets;
      expect(workout.records, {
        benchSets[0].id: [LiftRecordKind.bestSet, LiftRecordKind.heaviest],
        pullUps[0].id: [LiftRecordKind.mostReps],
      });
    });

    test('the records can\'t be read: the past workout still opens, without tags', () async {
      final (:id, summary: _) = await doUpper();
      repository.beforeRecords = () async => throw StateError('lecture');
      final workout = await past(id);
      expect(workout.entries, hasLength(3));
      expect(workout.records, isEmpty);
    });

    test('an old workout is judged against the ones before it only', () async {
      await doUpper();
      final workout = await past('lifts-${december(14).toIso8601String()}');
      expect(workout.records, isEmpty);
    });
  });

  group('E06-REQ-60 the records of a lift', () {
    test('60.1 dated by their workout; 60.2 a lift done once has none, and its set to beat', () async {
      await doUpper();
      final benchRecords = (await recordsOf(bench))!;
      expect(benchRecords.bestSet?.set.performedAt, DateTime(2026, 12, 21, 18, 30));
      expect(benchRecords.heaviest?.set.set.weightKg, 62.5);
      final crunch = (await recordsOf(cableCrunch))!;
      expect(crunch.isEmpty, isTrue);
      expect(crunch.sessions, 1);
      expect(crunch.toBeat.set.reps, 12);
    });

    test('60.3 the record workout deleted: the record goes back to the previous one', () async {
      final (id: first, summary: _) = await doUpper(benchSets: const [(65, 10)]);
      clock.current = december(23);
      final (id: second, summary: _) = await doUpper(benchSets: const [(62.5, 10)]);
      expect((await past(second)).records, isEmpty);
      expect((await recordsOf(bench))!.bestSet?.set.sessionId, first);
      okValue(await repository.deletePastWorkout(first));
      final records = (await recordsOf(bench))!;
      expect(records.bestSet?.set.sessionId, second);
      expect(records.bestSet?.previous?.set.weightKg, 60);
      expect((await past(second)).records.values.expand((k) => k), contains(LiftRecordKind.bestSet));
    });

    test('60.3 a record set corrected below the previous one: no record any more', () async {
      final (:id, summary: _) = await doUpper();
      final benchSet = (await past(id)).entries[0].sets[0];
      okValue(await repository.correctPastSet(benchSet.id, weightKg: 55, reps: 10, rpe: 8));
      expect((await past(id)).records.containsKey(benchSet.id), isFalse);
      expect((await recordsOf(bench))!.bestSet, isNull);
    });
  });
}
