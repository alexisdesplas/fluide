// Semaine de test (E04) : Haut (pecs, dos), Jambes (quadris, ischios), Vide ; 6 séries prévues et visées par muscle ;
// 4 séances par semaine. Décembre 2026 : le 21 est un lundi.

import 'package:drift/drift.dart' show Value;
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide_engine/fluide_engine.dart';

import 'workout_fixtures.dart';

const squat = 'squat-avec-barre';
const legCurl = 'curl-des-ischio-jambiers-assis';
const weekUpperId = 'w-haut';
const weekLegsId = 'w-jambes';
const weekEmptyId = 'w-vide';
const weekFormatsId = 'w-formats';

DateTime december(int day, [int hour = 18, int minute = 0]) => DateTime(2026, 12, day, hour, minute);

Future<void> _template(AppDatabase db, String id, String name, int position, List<String> exercises) async {
  await db
      .into(db.sessionTemplates)
      .insert(SessionTemplatesCompanion.insert(id: id, programId: 'week', name: name, position: position));
  for (final (i, exercise) in exercises.indexed) {
    await db
        .into(db.templateItems)
        .insert(
          TemplateItemsCompanion.insert(
            id: '$id-$i',
            templateId: id,
            position: i,
            exerciseId: Value(exercise),
            format: ExerciseFormat.series,
            sets: const Value(6),
            repsMin: const Value(8),
            repsMax: const Value(12),
            restSeconds: const Value(90),
          ),
        );
  }
}

Future<void> _target(AppDatabase db, Muscle muscle, int sets) => db
    .into(db.muscleSettings)
    .insert(
      MuscleSettingsCompanion.insert(
        muscle: muscle,
        status: MuscleStatus.progress,
        targetSets: sets,
        goal: TrainingGoal.hypertrophy,
      ),
    );

Future<void> seedWeek(AppDatabase db) async {
  await db.into(db.programs).insert(ProgramsCompanion.insert(id: 'week', name: 'Haut / Jambes', isActive: true));
  await _template(db, weekUpperId, 'Haut', 0, const [bench, pullUp]);
  await _template(db, weekLegsId, 'Jambes', 1, const [squat, legCurl]);
  await _template(db, weekEmptyId, 'Vide', 2, const []);
  for (final m in [Muscle.chest, Muscle.back, Muscle.quads, Muscle.hamstrings]) {
    await _target(db, m, 6);
  }
  await db
      .into(db.weekSettings)
      .insert(WeekSettingsCompanion.insert(id: const Value(1), sessionsPerWeek: 4, minutesPerSession: 60));
}

/// Une séance type « Formats » avec le Tabata épaules (10 × 30 s, réglé sur le circuit seulement), 8 séries visées.
Future<void> seedWeekFormats(AppDatabase db) async {
  await _template(db, weekFormatsId, 'Formats', 3, const []);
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
        ),
      );
  await db
      .into(db.templateItems)
      .insert(
        TemplateItemsCompanion.insert(
          id: '$weekFormatsId-0',
          templateId: weekFormatsId,
          position: 0,
          circuitId: const Value(shoulderCircuitId),
          format: ExerciseFormat.tabata,
        ),
      );
  await _target(db, Muscle.shoulders, 8);
}

/// Une séance déjà faite à [at], comme une séance importée de la PWA : ni séance type, ni heure de fin.
Future<void> insertDone(
  AppDatabase db,
  DateTime at,
  List<({String? exercise, String? circuit, ExerciseFormat format, int sets})> entries,
) async {
  if (await (db.select(db.places)..where((p) => p.id.equals('gym'))).getSingleOrNull() == null) {
    await db
        .into(db.places)
        .insert(PlacesCompanion.insert(id: 'gym', kind: PlaceKind.gym, equipmentFamilies: const [], extras: const []));
  }
  final id = 'done-${at.toIso8601String()}';
  await db
      .into(db.sessions)
      .insert(SessionsCompanion.insert(id: id, name: 'Importée', placeId: 'gym', startedAt: at.millisecondsSinceEpoch));
  for (final (i, e) in entries.indexed) {
    await db
        .into(db.sessionEntries)
        .insert(
          SessionEntriesCompanion.insert(
            id: '$id-$i',
            sessionId: id,
            position: i,
            exerciseId: Value(e.exercise),
            circuitId: Value(e.circuit),
            format: e.format,
          ),
        );
    for (var s = 0; s < e.sets; s++) {
      await db
          .into(db.workoutSets)
          .insert(WorkoutSetsCompanion.insert(id: '$id-$i-$s', entryId: '$id-$i', position: s, weightKg: 10, reps: 10));
    }
  }
}

/// Les semaines des lundis [mondays] (« 2026-12-07 ») faites (E06-REQ-33) : une séance prévue, une séance faite le lundi
/// à 9 h. Le bloc n'avance que sur des semaines faites (E06-REQ-76).
Future<void> markWeeksDone(AppDatabase db, Iterable<String> mondays) async {
  for (final monday in mondays) {
    await db
        .into(db.plannedWeeks)
        .insertOnConflictUpdate(PlannedWeeksCompanion.insert(weekStart: monday, plannedSessions: 1));
    await insertDone(db, DateTime.parse(monday).add(const Duration(hours: 9)), [
      (exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 3),
    ]);
  }
}
