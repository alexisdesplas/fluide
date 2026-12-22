// Programme de test pour la séance (E02) : deux séances types qui partagent le développé couché,
// une poulie démultipliée à pile réglée, un Tabata.

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';

const bench = 'developpe-couche-avec-barre';
const cableCrunch = 'crunch-a-la-poulie-a-genoux';
const pullUp = 'traction';

/// Séance type « Haut » : développé couché 60 kg (3 séries), crunch poulie ½ à 75 lbs sur une pile 80/15
/// (2 séries), tractions (4 séries).
const upperId = 't-haut';

/// Séance type « Full body » : développé couché 50 kg en séries, tractions en Tabata.
const fullBodyId = 't-full';

/// Séance type sans exercice.
const emptyId = 't-vide';

/// Le catalogue livré, avec en plus une photo pour le développé couché (et pour chaque exercice de [photos]) :
/// les tests ne dépendent pas des photos téléchargées.
Catalogue loadWorkoutCatalogue({
  String benchPhoto = 'Barbell_Bench_Press_-_Medium_Grip',
  Map<String, String> photos = const {},
}) {
  final json = jsonDecode(File('assets/catalogue/exercises.json').readAsStringSync()) as Map<String, Object?>;
  final all = {bench: benchPhoto, ...photos};
  final exercises = [
    for (final e in (json['exercises'] as List).cast<Map<String, Object?>>())
      all.containsKey(e['id']) ? {...e, 'photo': all[e['id']]} : ({...e}..remove('photo')),
  ];
  return Catalogue.fromJson(jsonEncode({...json, 'exercises': exercises}));
}

Future<void> seedProgram(AppDatabase db) async {
  await db.into(db.programs).insert(ProgramsCompanion.insert(id: 'prog', name: 'Haut / Full', isActive: true));
  await db
      .into(db.sessionTemplates)
      .insert(SessionTemplatesCompanion.insert(id: upperId, programId: 'prog', name: 'Haut', position: 0));
  await db
      .into(db.sessionTemplates)
      .insert(SessionTemplatesCompanion.insert(id: fullBodyId, programId: 'prog', name: 'Full body', position: 1));
  await db
      .into(db.sessionTemplates)
      .insert(SessionTemplatesCompanion.insert(id: emptyId, programId: 'prog', name: 'Vide', position: 2));

  Future<void> item(
    String id,
    String template,
    int position,
    String exercise, {
    ExerciseFormat format = ExerciseFormat.series,
    int? sets,
    int? repsMin,
    int? repsMax,
    int? rest,
    double? weight,
  }) => db
      .into(db.templateItems)
      .insert(
        TemplateItemsCompanion.insert(
          id: id,
          templateId: template,
          position: position,
          exerciseId: Value(exercise),
          format: format,
          sets: Value(sets),
          repsMin: Value(repsMin),
          repsMax: Value(repsMax),
          restSeconds: Value(rest),
          referenceWeightKg: Value(weight),
          // Valeurs factices, toutes différentes : la copie de chaque réglage se vérifie.
          rounds: Value(format == ExerciseFormat.tabata ? 8 : null),
          everySeconds: Value(format == ExerciseFormat.tabata ? 60 : null),
          workSeconds: Value(format == ExerciseFormat.tabata ? 20 : null),
          offSeconds: Value(format == ExerciseFormat.tabata ? 10 : null),
          timeSeconds: Value(format == ExerciseFormat.tabata ? 240 : null),
        ),
      );

  await item('u1', upperId, 0, bench, sets: 3, repsMin: 6, repsMax: 10, rest: 90, weight: 60);
  await item('u2', upperId, 1, cableCrunch, sets: 2, repsMin: 10, repsMax: 15, rest: 60, weight: lbsToKg(75));
  await item('u3', upperId, 2, pullUp, sets: 4, repsMin: 6, repsMax: 10, rest: 120, weight: 0);
  await item('f1', fullBodyId, 0, bench, sets: 3, repsMin: 8, repsMax: 12, rest: 90, weight: 50);
  await item('f2', fullBodyId, 1, pullUp, format: ExerciseFormat.tabata, weight: 0);

  await db
      .into(db.exerciseSettings)
      .insert(
        ExerciseSettingsCompanion.insert(
          exerciseId: cableCrunch,
          pulleyRatio: const Value(0.5),
          stackFromLbs: const Value(80),
          stackStepLbs: const Value(15),
        ),
      );
}

const row = 'rowing-assis-a-la-poulie';
const curl = 'curl-avec-barre';

/// Séance type « Haut lié » : les exercices de [sets] liés (3 au plus attendus), repos 60 s puis 90 s pour le dernier,
/// suivis de tractions (1 série) si [followed].
const supersetId = 't-superset';

Future<void> seedSuperset(
  AppDatabase db, {
  Map<String, int> sets = const {bench: 3, row: 3},
  bool followed = true,
}) async {
  await db
      .into(db.sessionTemplates)
      .insert(SessionTemplatesCompanion.insert(id: supersetId, programId: 'prog', name: 'Haut lié', position: 3));
  Future<void> item(int position, String exercise, int sets, {String? group, required int rest, double? weight}) => db
      .into(db.templateItems)
      .insert(
        TemplateItemsCompanion.insert(
          id: 's$position',
          templateId: supersetId,
          position: position,
          exerciseId: Value(exercise),
          format: ExerciseFormat.series,
          sets: Value(sets),
          repsMin: const Value(8),
          repsMax: const Value(12),
          restSeconds: Value(rest),
          referenceWeightKg: Value(weight),
          groupKey: Value(group),
        ),
      );
  for (final (i, MapEntry(key: exercise, value: count)) in sets.entries.indexed) {
    await item(
      i,
      exercise,
      count,
      group: 'g',
      rest: i == sets.length - 1 ? 90 : 60,
      weight: exercise == bench ? 60 : 40,
    );
  }
  if (followed) await item(sets.length, pullUp, 1, rest: 120, weight: 0);
}

/// Horloge de test qu'on avance à la main.
class TestClock {
  TestClock([DateTime? start]) : current = start ?? DateTime(2026, 12, 21, 18, 30);
  DateTime current;
  DateTime now() => current;
  void advance(Duration d) => current = current.add(d);
}

T okValue<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Error(:final error) => throw StateError('Résultat en échec : $error'),
};

Future<CurrentWorkout> active(WorkoutRepository repository) async {
  final CurrentWorkout? workout = okValue<CurrentWorkout?>(await repository.loadActive());
  return workout!;
}

/// Séance type « Formats » (E07) : développé couché en EMOM 10 × 60 s, 5 reps à 20 kg ; Tabata épaules (circuit de
/// 10 mouvements, 10 × 30 s / 30 s, 12 reps à 5 kg) ; tractions en AMRAP ; le circuit en AMRAP.
const formatsId = 't-formats';
const shoulderCircuitId = 'c-epaules';
const shoulderMoves = [
  'Élévations latérales',
  'Développé militaire',
  'Oiseau',
  'Élévations frontales',
  'Rowing menton',
  'Arnold press',
  'Y raises',
  'Rotations externes',
  'Face pull',
  'Shrugs',
];

Future<void> seedFormats(AppDatabase db) async {
  await db
      .into(db.sessionTemplates)
      .insert(SessionTemplatesCompanion.insert(id: formatsId, programId: 'prog', name: 'Formats', position: 3));
  await db
      .into(db.circuits)
      .insert(
        CircuitsCompanion.insert(
          id: shoulderCircuitId,
          name: 'Tabata épaules',
          muscle: Muscle.shoulders,
          equipment: Equipment.dumbbell,
          moves: shoulderMoves,
          rounds: const Value(10),
          workSeconds: const Value(30),
          restSeconds: const Value(30),
          reps: const Value(12),
          weightKg: const Value(5),
        ),
      );
  await db
      .into(db.templateItems)
      .insert(
        TemplateItemsCompanion.insert(
          id: 'x1',
          templateId: formatsId,
          position: 0,
          exerciseId: const Value(bench),
          format: ExerciseFormat.emom,
          repsMin: const Value(5),
          repsMax: const Value(5),
          referenceWeightKg: const Value(20),
          rounds: const Value(10),
          everySeconds: const Value(60),
        ),
      );
  await db
      .into(db.templateItems)
      .insert(
        TemplateItemsCompanion.insert(
          id: 'x2',
          templateId: formatsId,
          position: 1,
          circuitId: const Value(shoulderCircuitId),
          format: ExerciseFormat.tabata,
          repsMin: const Value(12),
          repsMax: const Value(12),
          referenceWeightKg: const Value(5),
          rounds: const Value(10),
          workSeconds: const Value(30),
          offSeconds: const Value(30),
        ),
      );
  await db
      .into(db.templateItems)
      .insert(
        TemplateItemsCompanion.insert(
          id: 'x3',
          templateId: formatsId,
          position: 2,
          exerciseId: const Value(pullUp),
          format: ExerciseFormat.amrap,
          sets: const Value(3),
          repsMin: const Value(8),
          timeSeconds: const Value(600),
        ),
      );
  await db
      .into(db.templateItems)
      .insert(
        TemplateItemsCompanion.insert(
          id: 'x4',
          templateId: formatsId,
          position: 3,
          circuitId: const Value(shoulderCircuitId),
          format: ExerciseFormat.amrap,
          timeSeconds: const Value(600),
        ),
      );
}

/// Séance type « Kettlebell » (E07) : développé au sol, rowing et fente en AMRAP dans un même circuit, [sets] séries
/// prévues chacun, 10 reps à 16 kg, suivis de tractions en séries. Sans [timeSeconds], la durée vient des séries.
const amrapId = 't-amrap';
const kettlebellPress = 'developpe-couche-au-sol-a-un-bras-avec-kettlebell';
const kettlebellRow = 'rowing-penche-avec-kettlebell';
const kettlebellLunge = 'fente-arriere-avec-kettlebell';
const amrapCircuit = [kettlebellPress, kettlebellRow, kettlebellLunge];

Future<void> seedAmrap(AppDatabase db, {int sets = 3, int? timeSeconds}) async {
  await db
      .into(db.sessionTemplates)
      .insert(SessionTemplatesCompanion.insert(id: amrapId, programId: 'prog', name: 'Kettlebell', position: 4));
  for (final (i, exercise) in amrapCircuit.indexed) {
    await db
        .into(db.templateItems)
        .insert(
          TemplateItemsCompanion.insert(
            id: 'k$i',
            templateId: amrapId,
            position: i,
            exerciseId: Value(exercise),
            format: ExerciseFormat.amrap,
            sets: Value(sets),
            repsMin: const Value(10),
            repsMax: const Value(10),
            referenceWeightKg: const Value(16),
            groupKey: const Value('kb'),
            timeSeconds: Value(timeSeconds),
          ),
        );
  }
  await db
      .into(db.templateItems)
      .insert(
        TemplateItemsCompanion.insert(
          id: 'k3',
          templateId: amrapId,
          position: 3,
          exerciseId: const Value(pullUp),
          format: ExerciseFormat.series,
          sets: const Value(1),
          repsMin: const Value(6),
          repsMax: const Value(10),
          restSeconds: const Value(120),
          referenceWeightKg: const Value(0),
        ),
      );
}

/// Séance type « Legs » des tests de mise en page (E02-REQ-36 à 44) : un exercice d'une série, un nom sur deux lignes à
/// 62,5 kg (3 séries, repos 2:00), un exercice au poids du corps, puis le nom le plus long du catalogue.
const layoutId = 't-layout';
const layoutSupersetId = 't-layout-superset';
const layoutTrisetId = 't-layout-triset';
const romanianDeadlift = 'souleve-de-terre-roumain';
const longestName = 'rowing-avec-haltere-sur-banc-jambe-opposee-tendue';

typedef LayoutItem = ({String exercise, int sets, double weight, String? group, ExerciseFormat format});

LayoutItem _layoutItem(
  String exercise, {
  int sets = 3,
  double weight = 0,
  String? group,
  ExerciseFormat format = ExerciseFormat.series,
}) => (exercise: exercise, sets: sets, weight: weight, group: group, format: format);

Future<void> seedLayout(AppDatabase db) async {
  final templates = <String, List<LayoutItem>>{
    layoutId: [
      _layoutItem(bench, sets: 1, weight: 80),
      _layoutItem(romanianDeadlift, weight: 62.5),
      _layoutItem(pullUp),
      _layoutItem(longestName, weight: 24),
      _layoutItem(pullUp, format: ExerciseFormat.tabata),
    ],
    layoutSupersetId: [
      _layoutItem(bench, sets: 1, weight: 80),
      _layoutItem(romanianDeadlift, weight: 62.5, group: 'g'),
      _layoutItem(row, weight: 40, group: 'g'),
      _layoutItem(pullUp),
    ],
    layoutTrisetId: [
      _layoutItem(romanianDeadlift, weight: 62.5, group: 'g'),
      _layoutItem(cableCrunch, weight: lbsToKg(75), group: 'g'),
      _layoutItem(longestName, weight: 24, group: 'g'),
      _layoutItem(pullUp),
    ],
  };
  for (final (t, MapEntry(key: template, value: items)) in templates.entries.indexed) {
    await db
        .into(db.sessionTemplates)
        .insert(SessionTemplatesCompanion.insert(id: template, programId: 'prog', name: 'Legs', position: 10 + t));
    for (final (i, item) in items.indexed) {
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: '$template-$i',
              templateId: template,
              position: i,
              exerciseId: Value(item.exercise),
              format: item.format,
              sets: Value(item.sets),
              repsMin: const Value(8),
              repsMax: const Value(12),
              restSeconds: const Value(120),
              referenceWeightKg: Value(item.weight),
              groupKey: Value(item.group),
            ),
          );
    }
  }
}
