// Exercices du catalogue livré avec l'app, lus pour les tests du moteur (lancés depuis packages/fluide_engine).

import 'dart:convert';
import 'dart:io';

import 'package:fluide_engine/fluide_engine.dart';

List<ExerciseOption> loadCatalogueOptions() {
  final json = jsonDecode(File('../../assets/catalogue/exercises.json').readAsStringSync()) as Map<String, dynamic>;
  return [
    for (final e in (json['exercises'] as List).cast<Map<String, dynamic>>())
      ExerciseOption(
        id: e['id'] as String,
        muscle: Muscle.fromKey(e['muscle'] as String)!,
        equipment: Equipment.fromKey(e['equipment'] as String)!,
        rank: e['rank'] as int,
        isIsolation: isIsolationName(e['pwaName'] as String),
      ),
  ];
}

/// Les mêmes exercices, vus par la règle du lieu (E05), dans l'ordre de leur rang.
List<PlaceExercise> loadPlaceExercises() {
  final json = jsonDecode(File('../../assets/catalogue/exercises.json').readAsStringSync()) as Map<String, dynamic>;
  final exercises = (json['exercises'] as List).cast<Map<String, dynamic>>().toList()
    ..sort((a, b) => (a['rank'] as int).compareTo(b['rank'] as int));
  return [
    for (final e in exercises)
      PlaceExercise(
        id: e['id'] as String,
        pwaName: e['pwaName'] as String,
        muscle: Muscle.fromKey(e['muscle'] as String)!,
        equipment: Equipment.fromKey(e['equipment'] as String)!,
      ),
  ];
}

/// Réglages Fluide d'après les points forts et faibles et l'objectif global, hypertrophie sauf [goals].
Map<Muscle, MuscleTarget> musclesFor(
  GlobalGoal goal, {
  Set<Muscle> strong = const {},
  Set<Muscle> weak = const {},
  Map<Muscle, TrainingGoal> goals = const {},
}) => {
  for (final MapEntry(key: m, value: status) in statusesFromPoints(strong: strong, weak: weak).entries)
    m: MuscleTarget(status: status, targetSets: targetSets(goal, status), goal: goals[m] ?? TrainingGoal.hypertrophy),
};
