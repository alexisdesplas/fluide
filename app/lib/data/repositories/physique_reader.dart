// La lecture du physique visé (E03-REQ-10, E06-REQ-67, INV-8) : le profil, puis les séries des mouvements de référence
// et les charges de leurs groupes. Une seule lecture pour le refus de charge en fin de séance (`WorkoutRepository`) et
// pour Progress : l'écran montre ce qui refuse une charge.

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../catalogue/catalogue.dart';
import '../database/app_database.dart';

/// Le physique visé, ses séries de référence et les charges de ses groupes à [at].
typedef PhysiqueAt = ({PhysiqueTarget? target, List<ReferenceSet> sets, Map<MuscleGroup, double> loads, DateTime at});

/// Le physique visé et les charges de ses groupes à [at] (E03-REQ-10, INV-8), séances terminées seulement, celle de
/// [at] comprise. Sans physique visé, aucune série n'est lue.
Future<PhysiqueAt> readPhysiqueAt(AppDatabase db, Catalogue catalogue, DateTime at) async {
  final target = (await db.select(db.profiles).getSingleOrNull())?.physiqueTarget;
  final sets = target == null ? const <ReferenceSet>[] : await _referenceSets(db, catalogue, at);
  return (target: target, sets: sets, loads: groupLoads(sets, at: at), at: at);
}

/// Les séries qui font la charge des groupes à [at] (moteur, E03-REQ-10) : mouvements de référence faits en séries,
/// hors tempo lent (E05-REQ-21), dans les séances terminées des [ratioWindow] avant [at], datées par leur séance.
/// Matériel : celui choisi sur l'entrée, sinon celui réglé sur l'exercice, sinon celui du catalogue (comme
/// `_readEntries` de `WorkoutRepository`).
Future<List<ReferenceSet>> _referenceSets(AppDatabase db, Catalogue catalogue, DateTime at) async {
  final rows =
      await (db.select(db.workoutSets).join([
            innerJoin(db.sessionEntries, db.sessionEntries.id.equalsExp(db.workoutSets.entryId)),
            innerJoin(db.sessions, db.sessions.id.equalsExp(db.sessionEntries.sessionId)),
          ])..where(
            db.sessions.endedAt.isNotNull() &
                db.sessions.startedAt.isBiggerOrEqualValue(at.subtract(ratioWindow).millisecondsSinceEpoch) &
                db.sessions.startedAt.isSmallerOrEqualValue(at.millisecondsSinceEpoch) &
                db.sessionEntries.format.equalsValue(ExerciseFormat.series) &
                db.sessionEntries.isTempo.equals(false) &
                db.sessionEntries.circuitId.isNull() &
                db.sessionEntries.exerciseId.isNotNull(),
          ))
          .get();
  final settings = {for (final s in await db.select(db.exerciseSettings).get()) s.exerciseId: s};
  final sets = <ReferenceSet>[];
  for (final row in rows) {
    final entry = row.readTable(db.sessionEntries);
    final exerciseId = entry.exerciseId!;
    final exercise = catalogue.byId(exerciseId);
    if (exercise == null) continue;
    final equipment = entry.equipmentOverride ?? settings[exerciseId]?.equipment ?? exercise.equipment;
    final movement = referenceMovement(exerciseId, exercise.muscle, equipment);
    if (movement == null) continue;
    final set = row.readTable(db.workoutSets);
    sets.add(
      ReferenceSet(
        movement: movement,
        set: DoneSet(weightKg: set.weightKg, reps: set.reps, pulleyRatio: set.pulleyRatio),
        doneAt: DateTime.fromMillisecondsSinceEpoch(row.readTable(db.sessions).startedAt),
      ),
    );
  }
  return sets;
}
