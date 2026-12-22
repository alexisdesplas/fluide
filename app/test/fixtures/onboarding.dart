// Réglages d'onboarding et programme généré, prêts à valider ; instantané de la base pour vérifier INV-1.

import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/program_adoption.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide_engine/fluide_engine.dart';

List<ExerciseOption> catalogueOptions(Catalogue catalogue) => [
  for (final e in catalogue.exercises)
    if (e.muscle.isTracked)
      ExerciseOption(
        id: e.id,
        muscle: e.muscle,
        equipment: e.equipment,
        rank: e.rank,
        isIsolation: isIsolationName(e.pwaName),
      ),
];

Map<Muscle, MuscleTarget> musclesFor(GlobalGoal goal, {Set<Muscle> strong = const {}, Set<Muscle> weak = const {}}) => {
  for (final MapEntry(key: m, value: status) in statusesFromPoints(strong: strong, weak: weak).entries)
    m: MuscleTarget(status: status, targetSets: targetSets(goal, status)),
};

ProgramAdoption adoptionFor(
  Catalogue catalogue, {
  int sessions = 3,
  int minutes = 60,
  GlobalGoal goal = GlobalGoal.muscleGain,
  PhysiqueTarget physique = PhysiqueTarget.swimmer,
  DateTime? now,
}) {
  final muscles = musclesFor(goal, strong: {Muscle.calves}, weak: {Muscle.shoulders});
  final program = generateProgram(
    ProgramInput(
      sessionsPerWeek: sessions,
      minutesPerSession: minutes,
      muscles: muscles,
      exercises: catalogueOptions(catalogue),
    ),
  );
  return ProgramAdoption(
    sessionsPerWeek: sessions,
    minutesPerSession: minutes,
    muscles: muscles,
    goal: goal,
    physique: physique,
    programName: En.programName(program.split),
    templateNames: [for (final s in program.sessions) En.sessionName(s.kind, s.letter)],
    program: program,
    now: now ?? DateTime(2026, 12, 23, 18),
  );
}

/// Toutes les lignes de toutes les tables de l'utilisateur, pour comparer la base avant et après.
Future<Map<String, List<Map<String, Object?>>>> snapshot(AppDatabase db) async => {
  for (final table in db.userTablesLeavesFirst)
    table.actualTableName: [
      for (final row in await db.customSelect('SELECT * FROM ${table.actualTableName} ORDER BY rowid').get()) row.data,
    ],
};
