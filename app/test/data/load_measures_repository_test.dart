// Mesures de la progression lues sur les séries stockées (E03-REQ-20 à 22 ; OKR-4, OKR-5) : charges acceptées,
// meilleure charge et séries à RPE 10 par semaine, séances terminées seulement, sans réseau (INV-5).

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/load_measures_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/workout_fixtures.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late WorkoutRepository workouts;
  late LoadMeasuresRepository measures;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
    workouts = WorkoutRepository(db, catalogue, clock: clock.now);
    measures = LoadMeasuresRepository(db);
    await seedProgram(db);
  });
  tearDown(() => db.close());

  /// Une séance [template] commencée à [at] : chaque série de [done] sur son premier exercice, puis terminée
  /// (sauf [finish] faux).
  Future<void> session(
    DateTime at,
    List<(double, int, double?)> done, {
    String template = upperId,
    bool finish = true,
  }) async {
    clock.current = at;
    okValue(await workouts.launch(template));
    final first = (await active(workouts)).entries.first;
    for (final (w, r, rpe) in done) {
      okValue(await workouts.noteSet(entryId: first.id, weightKg: w, reps: r, rpe: rpe));
    }
    if (finish) okValue(await workouts.finish());
  }

  /// Une séance importée de la PWA : pas de charge proposée.
  Future<void> imported(DateTime at, double kg, int reps) async {
    final place = await db.select(db.places).getSingleOrNull();
    if (place == null) {
      await db
          .into(db.places)
          .insert(
            PlacesCompanion.insert(id: 'gym', kind: PlaceKind.gym, equipmentFamilies: const [], extras: const []),
          );
    }
    final id = 'imported-${at.millisecondsSinceEpoch}';
    await db
        .into(db.sessions)
        .insert(
          SessionsCompanion.insert(
            id: id,
            name: 'Haut',
            placeId: place?.id ?? 'gym',
            startedAt: at.millisecondsSinceEpoch,
            endedAt: Value(at.millisecondsSinceEpoch + 3600000),
          ),
        );
    await db
        .into(db.sessionEntries)
        .insert(
          SessionEntriesCompanion.insert(
            id: '$id-e',
            sessionId: id,
            position: 0,
            exerciseId: const Value(bench),
            format: ExerciseFormat.series,
          ),
        );
    await db
        .into(db.workoutSets)
        .insert(WorkoutSetsCompanion.insert(id: '$id-s', entryId: '$id-e', position: 0, weightKg: kg, reps: reps));
  }

  test('E03-REQ-20.1, OKR-5 proposed 60 kg; done 60 then 62,5: 1 accepted out of 2', () async {
    await session(DateTime(2026, 12, 21, 18), [(60, 10, null), (62.5, 8, null)]);
    final a = okValue(await measures.weightAcceptance());
    expect((a.accepted, a.proposed), (1, 2));
    expect(a.rate, 0.5);
  });

  test('the next Séance is measured against the load the end of the last one wrote', () async {
    await session(DateTime(2026, 12, 21, 18), [(60, 10, null), (60, 10, null), (60, 10, null)]);
    await session(DateTime(2026, 12, 24, 18), [(62.5, 6, null), (62.5, 6, null), (65, 5, null)]);
    final a = okValue(await measures.weightAcceptance());
    expect((a.accepted, a.proposed), (5, 6));
  });

  test('imported Séances (no proposed load), timed formats and the running Séance stay out of the rate', () async {
    await imported(DateTime(2026, 11, 2, 18), 55, 10);
    await session(DateTime(2026, 12, 21, 18), [(0, 8, null)], template: fullBodyId, finish: false);
    final tabata = (await active(workouts)).entries[1];
    okValue(await workouts.noteSet(entryId: tabata.id, weightKg: 0, reps: 8));
    okValue(await workouts.finish());
    await session(DateTime(2026, 12, 23, 18), [(60, 10, null)], finish: false);
    final a = okValue(await measures.weightAcceptance());
    expect((a.accepted, a.proposed), (0, 1), reason: 'only the bench set of the Full body Séance (planned 50)');
  });

  test('a bodyweight item (reference 0 kg) proposes no load: its sets stay out of the rate', () async {
    clock.current = DateTime(2026, 12, 21, 18);
    okValue(await workouts.launch(upperId));
    final entries = (await active(workouts)).entries;
    okValue(await workouts.noteSet(entryId: entries[0].id, weightKg: 60, reps: 10));
    okValue(await workouts.noteSet(entryId: entries[2].id, weightKg: 0, reps: 8));
    okValue(await workouts.finish());
    final a = okValue(await measures.weightAcceptance());
    expect((a.accepted, a.proposed), (1, 1), reason: 'only the bench set; the pull-ups at 0 kg do not count');
  });

  test('without any proposed load: no rate', () async {
    await imported(DateTime(2026, 11, 2, 18), 55, 10);
    expect(okValue(await measures.weightAcceptance()).rate, isNull);
  });

  test('E03-REQ-21.1, OKR-4 best load of each week for the exercise, imported history included', () async {
    await imported(DateTime(2026, 11, 2, 18), 55, 10);
    await session(DateTime(2026, 12, 22, 18), [(40, 12, null)]);
    await session(DateTime(2026, 12, 24, 18), [(42.5, 8, null), (40, 12, null)]);
    await session(DateTime(2026, 12, 29, 18), [(45, 6, null)]);
    final best = okValue(await measures.bestByWeek(bench));
    expect(best.map((week, s) => MapEntry(week, (s.set.weightKg, s.set.reps))), {
      DateTime(2026, 11, 2): (55, 10),
      DateTime(2026, 12, 21): (42.5, 8),
      DateTime(2026, 12, 28): (45, 6),
    });
    expect(best[DateTime(2026, 12, 21)]!.performedAt, DateTime(2026, 12, 24, 18));
    expect(okValue(await measures.bestByWeek(pullUp)), isEmpty);
  });

  test(
    'E03-REQ-22.1 RPE 10 sets: Sunday 23:58 and Monday 00:01 local in two weeks, the same Thursday counts 2',
    () async {
      await session(DateTime(2026, 12, 27, 23, 58), [(60, 10, 10)]);
      await session(DateTime(2026, 12, 28, 0, 1), [(60, 10, 10)]);
      await session(DateTime(2027, 1, 7, 18), [(60, 10, 10), (60, 9, 10), (60, 8, 9)]);
      await session(DateTime(2027, 1, 12, 18), [(60, 10, 10)], finish: false);
      expect(okValue(await measures.rpe10ByWeek()), {
        DateTime(2026, 12, 21): 1,
        DateTime(2026, 12, 28): 1,
        DateTime(2027, 1, 4): 2,
      });
    },
  );
}
