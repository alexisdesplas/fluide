// Le Tabata de la maison en séance (E07, story 5, app 1.9.1) : seul le Tabata de la maison, à sa clé réservée, se mène
// en groupe et en blocs ; un Tabata groupé d'un import reste un Tabata seul.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/workout_fixtures.dart';

const _templateId = 't-tabata';
const _pushUp = 'pompe', _row = 'rowing-unilateral-avec-haltere', _raise = 'elevation-laterale-avec-halteres';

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
  });
  tearDown(() => db.close());

  /// Une séance type de Tabatas qui se suivent sous [groupKey], 20 s / 10 s, 12 reps par round : [members] donne
  /// l'exercice, sa charge et ses rounds. Puis la séance est lancée.
  Future<void> launchTabata(String? groupKey, List<(String, double?, int)> members, {bool withEmom = false}) async {
    await db
        .into(db.sessionTemplates)
        .insert(SessionTemplatesCompanion.insert(id: _templateId, programId: 'prog', name: 'Upper', position: 9));
    for (final (i, (exercise, weight, rounds)) in members.indexed) {
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: 'm$i',
              templateId: _templateId,
              position: i,
              exerciseId: Value(exercise),
              format: ExerciseFormat.tabata,
              repsMin: const Value(12),
              repsMax: const Value(12),
              referenceWeightKg: Value(weight),
              rounds: Value(rounds),
              workSeconds: const Value(20),
              offSeconds: const Value(10),
              groupKey: Value(groupKey),
            ),
          );
    }
    if (withEmom) {
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: 'emom',
              templateId: _templateId,
              position: members.length,
              exerciseId: const Value(bench),
              format: ExerciseFormat.emom,
              repsMin: const Value(5),
              repsMax: const Value(5),
              referenceWeightKg: const Value(20),
              rounds: const Value(10),
              everySeconds: const Value(60),
            ),
          );
    }
    okValue(await repository.launch(_templateId));
  }

  group('1.9.1 only the home Tabata is run as a group', () {
    test('two Tabatas of an imported template sharing a group: two separate Tabatas, without blocks', () async {
      await launchTabata('pwa-group', [(_pushUp, null, 12), (_row, 5, 12)]);
      final entries = (await active(repository)).entries;
      expect(
        [for (final e in entries) (e.isTabataGroup, e.rounds, e.intervalPlan!.blockRounds)],
        [(false, 12, 0), (false, 12, 0)],
      );
    });

    test('the home Tabata, at its reserved key: one entry of 24 rounds in blocks of 8', () async {
      await launchTabata(homeTabataKey(1), [(_pushUp, null, 12), (_row, 5, 12)]);
      final entries = (await active(repository)).entries;
      expect([for (final e in entries) (e.isTabataGroup, e.rounds, e.intervalPlan!.blockRounds)], [(true, 24, 8)]);
    });

    test('INV-1 Keep never writes the home Tabata, nor its key, into the template', () async {
      final before = await db.select(db.templateItems).get();
      final ids = [for (final i in before.where((i) => i.templateId == upperId)) i.id];
      final home = FormatProposal(
        format: TrainingFormat.tabata,
        reason: FormatReason.home,
        order: ids,
        changed: [
          for (final id in ids.take(2))
            FormattedItem(
              id: id,
              format: ExerciseFormat.tabata,
              groupKey: homeTabataKey(1),
              rounds: 12,
              workSeconds: 20,
              offSeconds: 10,
            ),
        ],
        minutesBefore: 40,
        minutesAfter: 30,
      );
      okValue(await repository.launch(upperId, keep: home));
      expect(await db.select(db.templateItems).get(), before);
    });
  });

  group('1.9.1 the rounds of the home Tabata, by round', () {
    // Pompes (pecs), rowing (dos) et élévations (épaules), 4 rounds chacun : A B C A B C…
    final members = [(_pushUp, null, 4), (_row, 5.0, 4), (_raise, 4.0, 4)];
    const exercises = [_pushUp, _row, _raise];
    const loads = [0.0, 5.0, 4.0];

    Future<WorkoutEntry> group() async => (await active(repository)).entries.first;

    /// Les rounds notés du Tabata, dans l'ordre : leur numéro, leur exercice, leur charge et leurs reps.
    Future<List<(int, String?, double, int)>> rounds() async {
      final g = await group();
      final entries = {for (final e in await db.select(db.sessionEntries).get()) e.id: e.exerciseId};
      final sets = {for (final s in await db.select(db.workoutSets).get()) s.id: s.entryId};
      return [for (final (i, set) in g.sets.indexed) (g.roundOfSet(i), entries[sets[set.id]], set.weightKg, set.reps)];
    }

    /// Ce que le round [r] doit être, A B C A B C…, à 12 reps.
    (int, String?, double, int) expected(int r) => (r, exercises[(r - 1) % 3], loads[(r - 1) % 3], 12);

    Future<int> setsOf(String exercise) async {
      final entry = (await db.select(db.sessionEntries).get()).firstWhere((e) => e.exerciseId == exercise);
      return (await db.select(db.workoutSets).get()).where((s) => s.entryId == entry.id).length;
    }

    Future<String> setOfRound(int round) async {
      final g = await group();
      return g.setOfRound(round)!.id;
    }

    Future<void> startAndNote(int upTo) async {
      final g = await group();
      okValue(await repository.startClock(g.id, weightKg: 0, reps: 12));
      expect(okValue(await repository.noteRounds(g.id, upTo: upTo, weightKg: 0, reps: 12)), upTo);
    }

    test('a round deleted in the middle: the others keep their exercise, load and reps; the clock goes on, never '
        'writing it back', () async {
      await launchTabata(homeTabataKey(1), members);
      await startAndNote(6);
      expect(await rounds(), [for (var r = 1; r <= 6; r++) expected(r)]);
      okValue(await repository.removeSet(await setOfRound(3)));
      expect(await rounds(), [
        for (final r in [1, 2, 4, 5, 6]) expected(r),
      ]);
      expect([for (final e in exercises) await setsOf(e)], [2, 2, 1]);
      final g = await group();
      expect(g.lastNotedRound, 6);
      expect(g.setOfRound(3), isNull, reason: 'pas noté');
      expect(okValue(await repository.noteRounds(g.id, upTo: 8, weightKg: 0, reps: 12)), 8);
      expect(await rounds(), [
        for (final r in [1, 2, 4, 5, 6, 7, 8]) expected(r),
      ]);
      expect([for (final e in exercises) await setsOf(e)], [3, 3, 1]);
    });

    test('the time at its end, the last round removed while the clock runs: the clock clears', () async {
      await launchTabata(homeTabataKey(1), members);
      await startAndNote(11);
      final g = await group();
      okValue(await repository.removeSet(await setOfRound(11)));
      // Le round 11, après le dernier noté (10), se note de nouveau avec le 12 ; le chrono s'efface.
      expect(okValue(await repository.noteRounds(g.id, upTo: 12, weightKg: 0, reps: 12)), 12);
      expect((await active(repository)).clockEntryId, isNull);
      expect(await rounds(), [for (var r = 1; r <= 12; r++) expected(r)]);
    });

    test('a corrected round changes that round only', () async {
      await launchTabata(homeTabataKey(1), members);
      await startAndNote(6);
      okValue(await repository.removeSet(await setOfRound(3)));
      okValue(await repository.updateSet(await setOfRound(4), weightKg: 0, reps: 9));
      expect(await rounds(), [
        for (final r in [1, 2, 4, 5, 6]) r == 4 ? (4, _pushUp, 0.0, 9) : expected(r),
      ]);
    });

    test('the first round deleted: the others stay, the clock goes on at round 7', () async {
      await launchTabata(homeTabataKey(1), members);
      await startAndNote(6);
      okValue(await repository.removeSet(await setOfRound(1)));
      expect(await rounds(), [
        for (final r in [2, 3, 4, 5, 6]) expected(r),
      ]);
      final g = await group();
      okValue(await repository.noteRounds(g.id, upTo: 7, weightKg: 0, reps: 12));
      expect(await rounds(), [
        for (final r in [2, 3, 4, 5, 6, 7]) expected(r),
      ]);
    });

    test('the last round deleted after the clock ended: it stays deleted', () async {
      await launchTabata(homeTabataKey(1), members);
      await startAndNote(12);
      expect((await active(repository)).clockEntryId, isNull, reason: 'tous les rounds notés');
      okValue(await repository.removeSet(await setOfRound(12)));
      final g = await group();
      expect(okValue(await repository.noteRounds(g.id, upTo: 12, weightKg: 0, reps: 12)), 11);
      expect(await rounds(), [for (var r = 1; r <= 11; r++) expected(r)]);
    });

    test('resumed after the app was closed, the clock over: the missing rounds on the right exercises', () async {
      await launchTabata(homeTabataKey(1), members);
      await startAndNote(6);
      okValue(await repository.removeSet(await setOfRound(3)));
      clock.advance(const Duration(minutes: 10));
      final g = await group();
      expect(okValue(await repository.noteRounds(g.id, upTo: 12, weightKg: 0, reps: 12)), 12);
      expect(await rounds(), [
        for (var r = 1; r <= 12; r++)
          if (r != 3) expected(r),
      ]);
      expect((await active(repository)).clockEntryId, isNull, reason: 'le dernier round prévu est noté');
    });

    test('the clock over, another clock started: the rounds left are written on the right exercises', () async {
      await launchTabata(homeTabataKey(1), members, withEmom: true);
      await startAndNote(6);
      okValue(await repository.removeSet(await setOfRound(3)));
      clock.advance(const Duration(minutes: 10));
      final emom = (await active(repository)).entries.last;
      okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
      expect(await rounds(), [
        for (var r = 1; r <= 12; r++)
          if (r != 3) expected(r),
      ]);
    });

    /// Un Tabata de la maison commencé en 1.9.0 (clé « format-1 »), 8 rounds par exercice, A B C A B C… : les rounds
    /// 1 à 4 notés à la suite, aux positions 0, 1, 2… par exercice, et son chrono de 24 rounds en blocs de 8, à la fin
    /// du round 4.
    Future<IntervalPlan> launchLegacy({bool withEmom = false}) async {
      await launchTabata('format-1', [(_pushUp, null, 8), (_row, 5.0, 8), (_raise, 4.0, 8)], withEmom: withEmom);
      final entries = (await db.select(db.sessionEntries).get())..sort((a, b) => a.position.compareTo(b.position));
      for (final (i, (member, position)) in [(0, 0), (1, 0), (2, 0), (0, 1)].indexed) {
        await db
            .into(db.workoutSets)
            .insert(
              WorkoutSetsCompanion.insert(
                id: 'legacy-$i',
                entryId: entries[member].id,
                position: position,
                weightKg: loads[member],
                reps: 12,
              ),
            );
      }
      final plan = IntervalPlan.tabata(rounds: 24, workSeconds: 20, offSeconds: 10, blockRounds: 8);
      final endsAt = clock.now().add(Duration(seconds: plan.totalSeconds - 4 * 30));
      await (db.update(db.activeWorkouts)).write(
        ActiveWorkoutsCompanion(
          clockEntryId: Value(entries.first.id),
          clockEndsAt: Value(endsAt.millisecondsSinceEpoch),
          clockWeightKg: const Value(0),
          clockReps: const Value(12),
        ),
      );
      return plan;
    }

    test('a home Tabata of 1.9.0 in progress, its clock running: still one group, each round on its exercise up to '
        'the end', () async {
      final plan = await launchLegacy();
      final g = await group();
      expect((g.isTabataGroup, g.rounds, g.intervalPlan!.blockRounds), (true, 24, 8));
      expect(await rounds(), [for (var r = 1; r <= 4; r++) expected(r)]);
      // Le rattrapage de l'écran, à la fin du round 6.
      clock.advance(const Duration(seconds: 60));
      final endsAt = (await active(repository)).clockEndsAt!;
      final upTo = intervalStateAt(plan, endsAt, clock.now()).roundsDone;
      expect(upTo, 6);
      expect(okValue(await repository.noteRounds(g.id, upTo: upTo, weightKg: 0, reps: 12)), 6);
      expect(await rounds(), [for (var r = 1; r <= 6; r++) expected(r)]);
      expect([for (final e in exercises) await setsOf(e)], [2, 2, 2]);
      clock.advance(const Duration(minutes: 20));
      expect(okValue(await repository.noteRounds(g.id, upTo: 24, weightKg: 0, reps: 12)), 24);
      expect((await active(repository)).clockEntryId, isNull);
      expect(await rounds(), [for (var r = 1; r <= 24; r++) expected(r)]);
      okValue(await repository.finish());
      expect([for (final e in exercises) await setsOf(e)], [8, 8, 8]);
    });

    test('a home Tabata of 1.9.0, its clock over while the app was closed, another clock started: the rounds left on '
        'the right exercises', () async {
      await launchLegacy(withEmom: true);
      clock.advance(const Duration(minutes: 20));
      final emom = (await active(repository)).entries.last;
      okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
      expect(await rounds(), [for (var r = 1; r <= 24; r++) expected(r)]);
      expect([for (final e in exercises) await setsOf(e)], [8, 8, 8]);
    });

    test('a single home Tabata and a separate Tabata keep counting their sets in sequence', () async {
      await launchTabata(homeTabataKey(1), [(_pushUp, null, 4)]);
      final g = await group();
      okValue(await repository.startClock(g.id, weightKg: 0, reps: 12));
      expect(okValue(await repository.noteRounds(g.id, upTo: 3, weightKg: 0, reps: 12)), 3);
      okValue(await repository.removeSet((await group()).sets[1].id));
      expect((await group()).lastNotedRound, 2);
    });
  });
}
