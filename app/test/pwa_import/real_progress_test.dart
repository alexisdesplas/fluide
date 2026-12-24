// Progress sur l'export PWA réel (E06, story 4) : Today et Progress affichent le même pourcentage chaque semaine, et
// changer le matériel d'un exercice ne change rien à ses séances passées. Le fichier n'est jamais dans le dépôt : il est
// lu par la variable FLUIDE_PWA_EXPORT. Sans elle, le test est ignoré. Story 8 : les tendances du jour de l'export.
// Story 10 : le physique visé, absent de l'export, puis Boxeur.
//
//   FLUIDE_PWA_EXPORT=/chemin/vers/fluide-export.json flutter test test/pwa_import/real_progress_test.dart

import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/physique_reader.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart' show profileRow;
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/search.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';
import '../fixtures/workout_fixtures.dart' show okValue;

void main() {
  final path = Platform.environment['FLUIDE_PWA_EXPORT'];
  final skip = path == null || path.isEmpty ? 'FLUIDE_PWA_EXPORT non défini : export réel absent' : null;

  late Catalogue catalogue;
  late AppDatabase db;
  late DateTime now;
  late List<DateTime> mondays;

  setUp(() async {
    if (skip != null) return;
    catalogue = loadTestCatalogue();
    db = AppDatabase(NativeDatabase.memory());
    okValue(
      await ImportRepository(
        db,
        catalogue,
      ).replaceAll(translatePwaExport(File(path!).readAsStringSync(), catalogue).data),
    );
    mondays = {
      for (final s in await db.select(db.sessions).get()) weekStart(DateTime.fromMillisecondsSinceEpoch(s.startedAt)),
    }.toList()..sort();
  });
  tearDown(() async {
    if (skip == null) await db.close();
  });

  ProgressRepository progressAt() =>
      ProgressRepository(db, catalogue, WeekRepository(db, catalogue, now: () => now), now: () => now);

  test('E06-REQ-39.3 every week: Today and Progress show the same percentage', () async {
    expect(mondays, isNotEmpty);
    for (final monday in mondays) {
      now = DateTime(monday.year, monday.month, monday.day + 3, 20);
      final today = okValue(await WeekRepository(db, catalogue, now: () => now).load()).goal;
      final progress = okValue(await progressAt().load());
      expect(progress.week.goal, today, reason: '$monday');
      final current = [
        for (final w in progress.blockWeeks)
          if (w.stage.name == 'current') w,
      ];
      if (today != null && current.isNotEmpty) {
        expect(current.single.percent, goalPercentOf(today.done, today.target), reason: '$monday');
      }
    }
  }, skip: skip);

  test('AD-16 every measured week: its sets and its share give the same percentage', () async {
    final measured = [
      for (final w in await db.select(db.plannedWeeks).get())
        if (w.goalDoneSets != null) w,
    ];
    expect(measured, isNotEmpty, reason: 'l\'import mesure les semaines de la PWA');
    for (final w in measured) {
      expect(goalPercentOf(w.goalDoneSets!, w.goalTargetSets!), goalPercent(w.fluideGoal!), reason: w.weekStart);
    }
  }, skip: skip);

  test('E06-REQ-51.3 the equipment of every lift changed: its past sessions keep theirs', () async {
    now = DateTime(mondays.last.year, mondays.last.month, mondays.last.day + 6, 20);
    final before = okValue(await progressAt().load());
    final lifts = before.lifts.where((l) => l.progress != null).toList();
    expect(lifts, isNotEmpty);
    for (final l in lifts) {
      final other = l.equipment == Equipment.machine ? Equipment.dumbbell : Equipment.machine;
      await db
          .into(db.exerciseSettings)
          .insertOnConflictUpdate(ExerciseSettingsCompanion.insert(exerciseId: l.exerciseId, equipment: Value(other)));
    }
    final after = okValue(await progressAt().load());
    for (final l in lifts) {
      final again = after.liftOf(l.exerciseId)!;
      expect(again.equipment, l.equipment, reason: l.exerciseId);
      expect(
        [for (final w in again.progress!.weeks) (w.monday, w.best.weightKg, w.best.reps)],
        [for (final w in l.progress!.weeks) (w.monday, w.best.weightKg, w.best.reps)],
        reason: l.exerciseId,
      );
    }
  }, skip: skip);

  test('E06 story 8 the trends of the real history, its last logged week (as the mockups)', () async {
    // La semaine du 14 décembre, dernière notée : la période part du 2 novembre.
    now = DateTime(mondays.last.year, mondays.last.month, mondays.last.day + 6, 20);
    final overview = okValue(await progressAt().load());
    String? trendOf(String name) {
      final lift = overview.lifts.firstWhere((l) => l.name == name);
      return lift.progress?.periodState == LiftPeriodState.trend ? lift.trend?.name : lift.progress?.periodState.name;
    }

    expect([
      for (final l in overview.lifts)
        if (matchesSearch(l.name, 'row')) l.name,
    ], isNotEmpty);
    expect(trendOf('Barbell bench press'), 'up');
    expect(overview.lifts.firstWhere((l) => l.name == 'Barbell bench press').progress!.delta?.weight, isNotNull);
    expect(trendOf('Romanian deadlift'), 'down');
    expect(trendOf('Wide-grip lat pulldown'), 'oneWeek');
  }, skip: skip);

  test('E06 story 8 the bench press at the real date, Wednesday Dec 23: Up +15 kg, as 18.3', () async {
    now = DateTime(mondays.last.year, mondays.last.month, mondays.last.day + 9, 20);
    // 6 semaines finies plus la semaine en cours (E06-REQ-50.1) : la période part du 9 novembre et garde le 65 kg × 12.
    final bench = okValue(await progressAt().load()).lifts.firstWhere((l) => l.name == 'Barbell bench press').progress!;
    expect(bench.periodStart, DateTime(2026, 11, 9));
    expect(
      (bench.periodState, bench.trend, bench.delta),
      (LiftPeriodState.trend, LiftTrend.up, (weight: 15.0, reps: null)),
    );
  }, skip: skip);

  test('E06 story 9 the muscles at the real date, Wednesday Dec 23: shoulders and abs first, back holding', () async {
    now = DateTime(mondays.last.year, mondays.last.month, mondays.last.day + 9, 20);
    final overview = okValue(await progressAt().load());
    final withTarget = [
      for (final m in overview.muscles)
        if (m.gap != null) m,
    ];
    expect({for (final m in withTarget.take(2)) m.muscle}, {Muscle.shoulders, Muscle.abs});
    expect({for (final m in withTarget.take(2)) m.status}, {MuscleStatus.weakPoint});
    final back = overview.muscleOf(Muscle.back)!;
    expect(back.status, MuscleStatus.maintain);
    final row = overview
        .liftGroupOf(Muscle.back)!
        .lifts
        .firstWhere((l) => l.name == 'Bent-over supinated-grip barbell row');
    expect(row.trend, LiftTrend.holding);
    // E06-REQ-53.3 : chaque semaine de l'historique, celle du deload marquée, aucune cible.
    final shoulders = overview.muscleOf(Muscle.shoulders)!;
    expect(shoulders.pastWeeks, isNotEmpty);
    expect(shoulders.pastWeeks.first.monday, mondays.first);
    expect(shoulders.weeks.last.isCurrent, isTrue);
    expect(shoulders.weeks.where((w) => w.isDeload), isNotEmpty);
    // E06-REQ-57.4 : chaque série d'épaules de l'historique compte dans sa semaine, avec le compteur de la semaine.
    for (final w in shoulders.pastWeeks) {
      final measured = await readWeekProgress(db, catalogue, w.monday);
      final done = measured.gaps.where((g) => g.muscle == Muscle.shoulders).firstOrNull?.done;
      if (done != null) expect(w.sets, done, reason: '${w.monday}');
    }
  }, skip: skip);

  test('E06-REQ-54.4 the muscles of the last logged week, Dec 14: by status, the lowest share done first, an equal '
      'share in the order of the muscles', () async {
    // La semaine du 21 décembre est vide dans l'export : les chiffres de 15.1 au 23/12 sont illustratifs. Celle du 14,
    // la dernière notée, fixe l'ordre réel.
    now = DateTime(mondays.last.year, mondays.last.month, mondays.last.day + 6, 20);
    final overview = okValue(await progressAt().load());
    expect(
      [
        for (final m in overview.muscles)
          if (m.gap case final gap?) '${m.muscle.key} ${gap.done}/${gap.target}',
      ],
      [
        // Points faibles : 5/16 (31 %) avant 8/18 (44 %).
        'abs 5/16',
        'shoulders 8/18',
        // À maintenir : 1/4, 2/6, puis 3/6 et 2/4 à égalité dans l'ordre des muscles, 4/6 et 4/6, puis la cible
        // atteinte, 8/8 avant 9/8.
        'calves 1/4',
        'triceps 2/6',
        'biceps 3/6',
        'glutes 2/4',
        'quads 4/6',
        'hamstrings 4/6',
        'back 8/8',
        'chest 9/8',
      ],
    );
    expect({for (final m in overview.muscles.take(2)) m.status}, {MuscleStatus.weakPoint});
  }, skip: skip);

  test('E06 story 10 the target physique of the real history: none after the import, then Boxer', () async {
    now = DateTime(mondays.last.year, mondays.last.month, mondays.last.day + 9, 20);
    // E06-REQ-67.6 : l'export n'a pas de physique visé, le profil est absent après l'import.
    final imported = okValue(await progressAt().load());
    expect(imported.physique, isNull);
    expect(imported.physiqueRatios.map((r) => r.state), everyElement(PhysiqueState.noPhysique));

    await db.into(db.profiles).insert(profileRow(GlobalGoal.muscleGain, PhysiqueTarget.boxer, now));
    final overview = okValue(await progressAt().load());
    // E06-REQ-67.3, INV-8 : les charges que lit la fin d'une séance à la même date.
    final refusal = await readPhysiqueAt(db, catalogue, now);
    expect(overview.physiqueLoads, refusal.loads);
    final ratios = {for (final r in overview.physiqueRatios) r.group: r};
    for (final r in overview.physiqueRatios) {
      // ignore: avoid_print
      print(
        'Physique, Boxeur : ${r.group.name} ${r.state.name} ${r.ratio?.toStringAsFixed(3)} '
        '(cible ${r.target}, ${r.band?.name})',
      );
    }
    // ignore: avoid_print
    print('Charges : ${{for (final e in overview.physiqueLoads.entries) e.key.name: e.value.toStringAsFixed(1)}}');
    // Comme l'a lu Winston (pecs 112) : dos 0,85 dans sa cible, bras 0,36 et jambes 0,74 en dessous.
    expect(
      [for (final g in physiqueGroups) (g, ratios[g]!.state, ratios[g]!.band)],
      [
        (MuscleGroup.back, PhysiqueState.ratio, RatioBand.within),
        (MuscleGroup.arms, PhysiqueState.ratio, RatioBand.below),
        (MuscleGroup.legs, PhysiqueState.ratio, RatioBand.below),
      ],
    );
  }, skip: skip);

  test('O6.2 Progress on the real history: read and computed in less than 150 ms (median of 5)', () async {
    now = DateTime(mondays.last.year, mondays.last.month, mondays.last.day + 6, 20);
    final progress = progressAt();
    okValue(await progress.load());
    final runs = <Duration>[];
    for (var i = 0; i < 5; i++) {
      final watch = Stopwatch()..start();
      okValue(await progress.load());
      runs.add(watch.elapsed);
    }
    runs.sort();
    // ignore: avoid_print
    print('Progress, export réel : médiane ${runs[2].inMicroseconds / 1000} ms');
    expect(runs[2], lessThan(const Duration(milliseconds: 150)));
  }, skip: skip);
}
