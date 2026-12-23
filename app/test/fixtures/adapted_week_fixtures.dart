// Semaine à rattraper (E04, story 2) : Upper (développé couché, rowing barre, élévations latérales, 3 séries chacun),
// Pull (rowing à la poulie, lié à des tractions) et Legs (squat) ; 4 séances par semaine. Lundi 21 décembre 2026 : une
// séance faite, 3 séries de Pecs, 6 de Dos et 3 d'Épaules ; il manque 8 séries de Dos. Samedi, 2 séances restent ;
// dimanche, une seule.

import 'package:drift/drift.dart' show Value;
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide_engine/fluide_engine.dart';

import 'block_review_fixtures.dart';
import 'week_fixtures.dart';
import 'workout_fixtures.dart';

const barbellRow = 'rowing-barre-buste-penche';
const lateralRaise = 'elevation-laterale-avec-halteres';
const upperTemplate = 'a-upper', pullTemplate = 'a-pull', legsTemplate = 'a-legs';
const benchItem = 'a-bench', rowItem = 'a-row', raiseItem = 'a-raise', cableRowItem = 'a-cable-row';

Future<void> seedWeekToCatchUp(AppDatabase db, {int minutes = 60, int backTarget = 14}) async {
  await db
      .into(db.programs)
      .insert(ProgramsCompanion.insert(id: 'catch-up', name: 'Upper / Pull / Legs', isActive: true));

  Future<void> template(String id, String name, int position) => db
      .into(db.sessionTemplates)
      .insert(SessionTemplatesCompanion.insert(id: id, programId: 'catch-up', name: name, position: position));
  Future<void> item(
    String id,
    String template,
    int position,
    String exercise, {
    required int repsMin,
    required int repsMax,
    required int rest,
    double? weight,
    String? group,
  }) => db
      .into(db.templateItems)
      .insert(
        TemplateItemsCompanion.insert(
          id: id,
          templateId: template,
          position: position,
          exerciseId: Value(exercise),
          format: ExerciseFormat.series,
          sets: const Value(3),
          repsMin: Value(repsMin),
          repsMax: Value(repsMax),
          restSeconds: Value(rest),
          referenceWeightKg: Value(weight),
          referenceReps: Value(repsMin),
          groupKey: Value(group),
        ),
      );
  await template(upperTemplate, 'Upper', 0);
  await item(benchItem, upperTemplate, 0, bench, repsMin: 6, repsMax: 10, rest: 90, weight: 40);
  await item(rowItem, upperTemplate, 1, barbellRow, repsMin: 8, repsMax: 12, rest: 90, weight: 40);
  await item(raiseItem, upperTemplate, 2, lateralRaise, repsMin: 12, repsMax: 15, rest: 90, weight: 6);
  await template(pullTemplate, 'Pull', 1);
  await item(cableRowItem, pullTemplate, 0, row, repsMin: 10, repsMax: 12, rest: 90, weight: lbsToKg(80), group: 'p');
  await item('a-pull-up', pullTemplate, 1, pullUp, repsMin: 6, repsMax: 10, rest: 90, group: 'p');
  await template(legsTemplate, 'Legs', 2);
  await item('a-squat', legsTemplate, 0, squat, repsMin: 6, repsMax: 10, rest: 90, weight: 60);

  for (final (muscle, target) in [(Muscle.chest, 6), (Muscle.back, backTarget), (Muscle.shoulders, 3)]) {
    await db
        .into(db.muscleSettings)
        .insert(
          MuscleSettingsCompanion.insert(
            muscle: muscle,
            status: MuscleStatus.progress,
            targetSets: target,
            goal: TrainingGoal.hypertrophy,
          ),
        );
  }
  await db
      .into(db.weekSettings)
      .insert(WeekSettingsCompanion.insert(id: const Value(1), sessionsPerWeek: 4, minutesPerSession: minutes));
  await insertDone(db, december(21), [
    (exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 3),
    (exercise: pullUp, circuit: null, format: ExerciseFormat.series, sets: 6),
    (exercise: lateralRaise, circuit: null, format: ExerciseFormat.series, sets: 3),
  ]);
}

/// Fait de la semaine du lundi 21 décembre un deload : cibles et séries divisées par deux. Son bilan est déjà ouvert.
Future<void> seedDeload(AppDatabase db) async {
  await db
      .into(db.blocks)
      .insert(BlocksCompanion.insert(startWeek: '2026-11-30', deloadWeek: const Value('2026-12-21')));
  await markReviewOpened(db, '2026-11-30');
}

/// Toutes les lignes des séances types, champ par champ (INV-2).
Future<List<TemplateItem>> templateRows(AppDatabase db) => db.select(db.templateItems).get();
