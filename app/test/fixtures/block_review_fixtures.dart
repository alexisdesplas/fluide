// Un bloc fini pour le bilan (E06, story 3), celui des maquettes : commencé le lundi 12 octobre 2026, son deload le
// 9 novembre, le bloc suivant le 16. Programme « Upper » et « Legs », deux séances par semaine.

import 'package:drift/drift.dart' show Value;
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/block_review_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide_engine/fluide_engine.dart';

import 'progress_fixtures.dart';
import 'workout_fixtures.dart';

const lateralRaise = 'elevation-laterale-avec-halteres';
const calfRaise = 'elevation-des-mollets-debout-a-la-machine';
const reviewUpperId = 'r-upper', reviewLegsId = 'r-legs';

/// Lignes de séance type : développé couché, élévation latérale, rowing ; mollets.
const reviewBenchItem = 'r-bench', reviewLateralItem = 'r-lateral', reviewRowItem = 'r-row', reviewCalfItem = 'r-calf';

/// Les quatre lundis du bloc.
const reviewMondays = ['2026-10-12', '2026-10-19', '2026-10-26', '2026-11-02'];
const reviewStart = '2026-10-12';

/// Le lundi du deload, au matin.
final reviewDay = DateTime(2026, 11, 9, 8);

/// Le premier lundi du bloc suivant.
final nextBlockDay = DateTime(2026, 11, 16, 8);

DateTime _on(String monday, int weekday, [int hour = 18]) {
  final day = DateTime.parse(monday);
  return DateTime(day.year, day.month, day.day + weekday, hour);
}

/// Programme, cibles et Ta semaine. Cible par muscle : épaules 8, mollets [calfTarget], pecs et dos 3.
Future<void> seedReviewProgram(AppDatabase db, {int minutes = 60, int calfTarget = 3}) async {
  await db.into(db.programs).insert(ProgramsCompanion.insert(id: 'review', name: 'Upper / Legs', isActive: true));
  for (final (i, (id, name, weekday)) in const [(reviewUpperId, 'Upper', 0), (reviewLegsId, 'Legs', 2)].indexed) {
    await db
        .into(db.sessionTemplates)
        .insert(SessionTemplatesCompanion.insert(id: id, programId: 'review', name: name, position: i));
    await db
        .into(db.programWeekDays)
        .insert(ProgramWeekDaysCompanion.insert(programId: 'review', weekday: weekday, templateId: id));
  }
  for (final (template, position, id, exercise) in const [
    (reviewUpperId, 0, reviewBenchItem, bench),
    (reviewUpperId, 1, reviewLateralItem, lateralRaise),
    (reviewUpperId, 2, reviewRowItem, row),
    (reviewLegsId, 0, reviewCalfItem, calfRaise),
  ]) {
    await db
        .into(db.templateItems)
        .insert(
          TemplateItemsCompanion.insert(
            id: id,
            templateId: template,
            position: position,
            exerciseId: Value(exercise),
            format: ExerciseFormat.series,
            sets: const Value(3),
            repsMin: const Value(8),
            repsMax: const Value(12),
            restSeconds: const Value(90),
          ),
        );
  }
  for (final (muscle, sets) in [
    (Muscle.shoulders, 8),
    (Muscle.calves, calfTarget),
    (Muscle.chest, 3),
    (Muscle.back, 3),
  ]) {
    await db
        .into(db.muscleSettings)
        .insert(
          MuscleSettingsCompanion.insert(
            muscle: muscle,
            status: MuscleStatus.progress,
            targetSets: sets,
            goal: TrainingGoal.hypertrophy,
          ),
        );
  }
  await db
      .into(db.weekSettings)
      .insert(WeekSettingsCompanion.insert(id: const Value(1), sessionsPerWeek: 2, minutesPerSession: minutes));
  await db
      .into(db.profiles)
      .insert(
        ProfilesCompanion.insert(
          id: const Value(1),
          globalGoal: GlobalGoal.muscleGain,
          physiqueTarget: PhysiqueTarget.gymnast,
          updatedAt: 0,
        ),
      );
}

/// Le bloc fait : 85 % de l'objectif en moyenne ; épaules à 3 séries de leur cible en semaine 2 et à 2 en semaine 3 ;
/// rowing monté, développé stable, les deux choisis pour progresser ; 7 charges proposées sur 10 faites telles quelles ;
/// 2 séries à RPE 10 en semaine 3. Une séance par semaine avant le bloc et pendant le deload, hors de la fenêtre du
/// bilan. [complete] : les semaines où toutes les séances sont faites. [calves] : séries de mollets par semaine.
Future<void> seedReviewedBlock(
  AppDatabase db, {
  Set<int> complete = const {1, 2, 3, 4},
  List<int> shoulders = const [8, 5, 6, 8],
  int calves = 3,
  String? deload,
}) async {
  await startBlock(db, reviewStart, deload: deload);
  await chooseFocus(db, row, 1);
  await chooseFocus(db, bench, 2);
  for (final (i, monday) in reviewMondays.indexed) {
    if (deload != null && monday.compareTo(deload) >= 0) break;
    final isLast = i == reviewMondays.length - 1;
    await insertLifts(db, _on(monday, 0), [
      const DoneLift(bench, [(60, 8), (60, 8), (60, 8)]),
      DoneLift(lateralRaise, List.filled(shoulders[i] - 2, (8, 12))),
      if (i == 0) DoneLift(row, List.filled(5, (40, 10)), plannedKg: 40),
      if (i == 1 || i == 2) DoneLift(row, List.filled(3, (40, 10))),
      if (isLast) const DoneLift(row, [(42.5, 10), (42.5, 10), (42.5, 10), (40, 10), (40, 10)], plannedKg: 40),
    ]);
    await insertLifts(db, _on(monday, 2), [
      DoneLift(calfRaise, List.filled(calves, (60, 12))),
      DoneLift(lateralRaise, const [(8, 12), (8, 12)], rpe: i == 2 ? 10 : 8),
    ]);
    await db
        .into(db.plannedWeeks)
        .insert(
          PlannedWeeksCompanion.insert(
            weekStart: monday,
            plannedSessions: 2,
            fluideGoal: Value(const [0.9, 0.8, 0.8, 0.9][i]),
            isComplete: Value(complete.contains(i + 1)),
          ),
        );
  }
  // La veille du bloc et le lundi du deload : ni leurs charges ni leurs RPE n'entrent dans le bilan.
  await insertLifts(db, DateTime(2026, 10, 11, 23), const [
    DoneLift(lateralRaise, [(9, 12)], plannedKg: 8, rpe: 10),
  ]);
  await insertLifts(db, DateTime.parse(deload ?? '2026-11-09').add(const Duration(hours: 6)), const [
    DoneLift(lateralRaise, [(9, 12)], plannedKg: 8, rpe: 10),
  ], isDeload: true);
}

/// Quatre semaines reprises de la PWA, du 14 septembre au 5 octobre : pecs à 20, 19, 20 et 19 séries sur une cible
/// d'origine de 25, soit 78 % ; le développé couché y monte de 50 à 55 kg.
Future<void> seedPwaHistory(AppDatabase db, {bool hasOriginalTargets = true}) async {
  for (final (i, monday) in const ['2026-09-14', '2026-09-21', '2026-09-28', '2026-10-05'].indexed) {
    await insertLifts(db, _on(monday, 1), [DoneLift(bench, List.filled(i.isEven ? 20 : 19, (i == 0 ? 50 : 55, 8)))]);
    await db
        .into(db.plannedWeeks)
        .insert(
          PlannedWeeksCompanion.insert(
            weekStart: monday,
            plannedSessions: 2,
            // Mesuré aux cibles du moment : ce n'est pas le point de départ.
            fluideGoal: const Value(0.33),
            isComplete: const Value(false),
            isAssumed: const Value(true),
          ),
        );
  }
  if (!hasOriginalTargets) return;
  await db
      .into(db.originalMuscleTargets)
      .insert(OriginalMuscleTargetsCompanion.insert(muscle: Muscle.chest, targetSets: 25));
}

/// Le bilan de ce bloc est déjà ouvert : Aujourd'hui ne l'ouvre plus de lui-même.
Future<void> markReviewOpened(AppDatabase db, String startWeek) =>
    db.into(db.blockReviews).insertOnConflictUpdate(BlockReviewsCompanion.insert(startWeek: startWeek, openedAt: 0));

/// Le dépôt du bilan, avec ceux qu'il lit.
BlockReviewRepository reviewRepository(AppDatabase db, Catalogue catalogue, {DateTime Function()? now}) =>
    BlockReviewRepository(
      db,
      catalogue,
      ProgramRepository(db, catalogue),
      ProgressRepository(db, catalogue, WeekRepository(db, catalogue, now: now), now: now),
      now: now,
    );
