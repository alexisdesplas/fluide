// Banc de mesure de Progress (O6.2) : deux ans d'historique en base, lus et calculés en moins de 150 ms sur Mac,
// médiane de 5 lectures après une lecture de chauffe. Tagué `perf`, sauté par défaut (O6.5) :
// `flutter test --run-skipped -t perf` le lance seul. L'iPhone a 300 ms ; il se mesure à la main (Instruments), pas ici.
@Tags(['perf'])
library;

import 'package:drift/drift.dart' show Batch, InsertMode, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/progress_overview.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart' show profileRow;
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/progress_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

/// Budget de Progress sur Mac : base et moteur.
const _budget = Duration(milliseconds: 150);

/// Un exercice d'une séance type : son format, son rapport de poulie, et s'il se charge en lbs.
typedef _Item = ({String id, ExerciseFormat format, double? pulleyRatio, bool isLbs});

_Item _series(String id, {double? pulleyRatio, bool isLbs = false}) =>
    (id: id, format: ExerciseFormat.series, pulleyRatio: pulleyRatio, isLbs: isLbs);
_Item _tabata(String id) => (id: id, format: ExerciseFormat.tabata, pulleyRatio: null, isLbs: false);

/// Trois programmes de deux séances types : des poulies démultipliées, dont une change de rapport au deuxième
/// programme, des machines chargées en lbs, un Tabata par séance de jambes.
final _programs = <List<List<_Item>>>[
  [
    [
      _series('developpe-couche-avec-barre'),
      _series('rowing-assis-a-la-poulie', pulleyRatio: 0.5),
      _series('elevation-laterale-avec-halteres'),
      _series('curl-prise-marteau'),
      _series('extension-des-triceps-a-la-corde', pulleyRatio: 0.5),
      _series('crunch-a-la-poulie-a-genoux', pulleyRatio: 0.5),
    ],
    [
      _series('squat-avec-barre'),
      _series('souleve-de-terre-roumain'),
      _series('extension-des-jambes', isLbs: true),
      _series('curl-des-ischio-jambiers-assis', isLbs: true),
      _series('elevation-des-mollets-assis', isLbs: true),
      _tabata('pont-fessier'),
    ],
  ],
  [
    [
      _series('developpe-incline-avec-halteres'),
      _series('traction'),
      _series('developpe-epaules-avec-halteres'),
      _series('curl-incline-assis-pour-biceps'),
      _series('dips-avec-poids'),
      _series('crunch-a-la-poulie-a-genoux', pulleyRatio: 0.25),
    ],
    [
      _series('squat-avec-barre'),
      _series('curl-des-ischio-jambiers-en-position-couchee', isLbs: true),
      _series('adduction-des-hanches-assis', isLbs: true),
      _series('elevation-des-mollets-debout-a-la-machine', isLbs: true),
      _series('abduction-de-la-hanche-assis', isLbs: true),
      _tabata('pont-fessier'),
    ],
  ],
  [
    [
      _series('developpe-couche-avec-barre'),
      _series('rowing-assis-a-la-poulie', pulleyRatio: 0.5),
      _series('elevation-laterale-a-un-bras-avec-cable', pulleyRatio: 1),
      _series('curl-biceps-a-la-barre-avec-cable', pulleyRatio: 0.5),
      _series('extension-des-triceps-a-la-poulie-avec-barre-droite', pulleyRatio: 0.5),
      _series('crunch-a-la-poulie-a-genoux', pulleyRatio: 0.5),
    ],
    [
      _series('squat-avec-barre'),
      _series('souleve-de-terre-roumain'),
      _series('extension-des-jambes', isLbs: true),
      _series('curl-des-ischio-jambiers-assis', isLbs: true),
      _series('elevation-des-mollets-assis', isLbs: true),
      _tabata('pont-fessier'),
    ],
  ],
];

/// Semaines de blocs : 4 d'entraînement puis le deload ; un bloc enregistré à chaque programme, et le bloc en cours.
const _blockStarts = [0, 35, 70, 100];

/// 104 semaines finies le lundi de [today] (semaine 103, la 4e du bloc commencé en semaine 100) : 3 séances par
/// semaine, 4 séries par exercice en séries, 2 au deload (une semaine sur 5), 8 rounds de Tabata. Le programme change
/// aux semaines 35 et 70 ; la séance de jambes du premier programme a été supprimée : ses séances n'ont plus de séance
/// type, mais gardent leur programme. Les semaines sont mesurées en fin de séance, sauf la semaine 101, jamais mesurée,
/// et la semaine 102, mesurée avant le schéma 13 (sa part seule). Environ 7 000 séries.
Future<void> _seedTwoYears(AppDatabase db, DateTime today) async {
  final current = weekStart(today);
  final first = DateTime(current.year, current.month, current.day - 7 * 103);
  String key(DateTime monday) => monday.toIso8601String().substring(0, 10);
  DateTime mondayOf(int week) => DateTime(first.year, first.month, first.day + 7 * week);
  await db.batch((Batch b) {
    b.insert(
      db.places,
      PlacesCompanion.insert(id: 'gym', kind: PlaceKind.gym, equipmentFamilies: const [], extras: const []),
      mode: InsertMode.insertOrIgnore,
    );
    for (final (p, program) in _programs.indexed) {
      b.insert(db.programs, ProgramsCompanion.insert(id: 'p$p', name: 'P$p', isActive: false));
      for (final (t, _) in program.indexed) {
        if (p == 0 && t == 1) continue; // supprimée
        b.insert(
          db.sessionTemplates,
          SessionTemplatesCompanion.insert(id: 'p$p-t$t', programId: 'p$p', name: 'T$t', position: t),
        );
      }
    }
    for (final week in _blockStarts) {
      b.insert(db.blocks, BlocksCompanion.insert(startWeek: key(mondayOf(week))));
    }
    for (var week = 0; week < 104; week++) {
      final monday = mondayOf(week);
      final program = week < 35 ? 0 : (week < 70 ? 1 : 2);
      final isDeload = week % 5 == 4;
      for (final (slot, day) in [0, 2, 4].indexed) {
        final at = DateTime(monday.year, monday.month, monday.day + day, 18);
        if (at.isAfter(today)) continue;
        final template = slot % 2;
        final id = 's$week-$slot';
        b.insert(
          db.sessions,
          SessionsCompanion.insert(
            id: id,
            templateId: Value(program == 0 && template == 1 ? null : 'p$program-t$template'),
            programId: Value('p$program'),
            name: 'T$template',
            placeId: 'gym',
            startedAt: at.millisecondsSinceEpoch,
            endedAt: Value(at.add(const Duration(hours: 1)).millisecondsSinceEpoch),
            isDeload: Value(isDeload),
          ),
        );
        for (final (e, item) in _programs[program][template].indexed) {
          final isTabata = item.format == ExerciseFormat.tabata;
          b.insert(
            db.sessionEntries,
            SessionEntriesCompanion.insert(
              id: '$id-$e',
              sessionId: id,
              position: e,
              exerciseId: Value(item.id),
              format: item.format,
              workSeconds: Value(isTabata ? 20 : null),
            ),
          );
          // La charge monte d'un pas toutes les 3 semaines ; une machine affiche des lbs, ramenés en kg.
          final kg = 20 + 2.5 * (week ~/ 3);
          for (var s = 0; s < (isTabata ? 8 : (isDeload ? 2 : 4)); s++) {
            b.insert(
              db.workoutSets,
              WorkoutSetsCompanion.insert(
                id: '$id-$e-$s',
                entryId: '$id-$e',
                position: s,
                weightKg: isTabata ? 0 : (item.isLbs ? lbsToKg(kgToLbs(kg).roundToDouble()) : kg),
                reps: isTabata ? 10 + s % 3 : 8 + week % 3 - s ~/ 2,
                pulleyRatio: Value(item.pulleyRatio),
              ),
            );
          }
        }
      }
      if (!monday.isAfter(today) && week != 101) {
        b.insert(
          db.plannedWeeks,
          PlannedWeeksCompanion.insert(
            weekStart: key(monday),
            plannedSessions: 3,
            fluideGoal: const Value(0.7),
            goalDoneSets: Value(week == 102 ? null : 42),
            goalTargetSets: Value(week == 102 ? null : 60),
          ),
        );
      }
    }
  });
}

void main() {
  late Catalogue catalogue;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test('O6.2 two years in the base: Progress read and computed in less than 150 ms (median of 5)', () async {
    final today = DateTime(2026, 12, 23, 20);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedWeek(db);
    await _seedTwoYears(db, today);
    final sets = (await db.customSelect('SELECT COUNT(*) AS n FROM sets').getSingle()).read<int>('n');
    expect(sets, inInclusiveRange(6000, 8000));
    for (final (order, exercise) in ['developpe-couche-avec-barre', 'squat-avec-barre'].indexed) {
      await chooseFocus(db, exercise, order + 1);
    }
    // Un physique visé : sans lui, ses séries ne sont ni lues ni mesurées (E06, story 10).
    await db.into(db.profiles).insert(profileRow(GlobalGoal.muscleGain, PhysiqueTarget.boxer, today));

    final progress = ProgressRepository(
      db,
      catalogue,
      WeekRepository(db, catalogue, now: () => today),
      now: () => today,
    );
    // Ce que la lecture doit couvrir : les semaines passées du bloc, mesurées ou non, et des tendances.
    final overview = okValue(await progress.load());
    expect(
      [for (final w in overview.blockWeeks) (w.stage, w.percent != null)],
      [
        (BlockWeekStage.done, true),
        (BlockWeekStage.done, true),
        (BlockWeekStage.done, true),
        (BlockWeekStage.current, true),
        (BlockWeekStage.upcoming, false),
      ],
    );
    expect([for (final l in overview.focusLifts) l.progress?.trend], everyElement(isNotNull));
    expect([for (final l in overview.focusLifts) l.bars.length], everyElement(greaterThan(100)));
    expect(overview.lifts.length, greaterThan(20));
    // Les semaines de chaque muscle, sur tout l'historique (E06, story 9).
    expect(overview.muscleOf(Muscle.chest)!.weeks, hasLength(104));
    expect(overview.muscleOf(Muscle.chest)!.pastWeeks.where((w) => w.isDeload), isNotEmpty);
    // Dos, bras et jambes face aux pecs, sur les 8 dernières semaines (E06, story 10).
    expect(overview.physiqueRatios.map((r) => r.state), everyElement(PhysiqueState.ratio));
    final runs = <Duration>[];
    for (var i = 0; i < 5; i++) {
      final watch = Stopwatch()..start();
      final result = await progress.load();
      runs.add(watch.elapsed);
      expect(result, isA<Ok<Object?>>());
    }
    runs.sort();
    final median = runs[2];
    // ignore: avoid_print
    print('Progress, 2 ans en base ($sets séries) : médiane ${median.inMicroseconds / 1000} ms ($runs)');
    expect(median, lessThan(_budget));
  });
}
