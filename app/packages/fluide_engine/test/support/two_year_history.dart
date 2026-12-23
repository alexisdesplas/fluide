// Deux ans d'historique générés, toujours les mêmes (O6) : 3 séances par semaine, le programme changé deux fois, un
// deload toutes les 5 semaines, des Tabata, des poulies dont une changée de rapport, des machines en lbs. Environ
// 6 500 séries, comme Winston l'a chiffré. Le moteur ne voit pas les séances types : leur suppression se mesure dans
// le banc du dépôt.

import 'dart:math' as math;

import 'package:fluide_engine/fluide_engine.dart';

/// Un exercice de l'historique généré.
class GeneratedExercise {
  const GeneratedExercise(this.id, this.muscle, this.equipment, {this.startKg = 40, this.pulleyRatio});
  final String id;
  final Muscle muscle;
  final Equipment equipment;
  final double startKg;
  final double? pulleyRatio;
}

/// Une séance générée : son instant, ses exercices et leurs séries.
class GeneratedSession {
  GeneratedSession(this.startedAt, {required this.isDeload, required this.program, required this.template});
  final DateTime startedAt;
  final bool isDeload;

  /// 0, 1 ou 2 : le programme change deux fois.
  final int program;

  /// Rang de la séance type dans son programme.
  final int template;
  final entries = <({GeneratedExercise exercise, ExerciseFormat format, List<DoneSet> sets})>[];
}

const _programs = <List<List<GeneratedExercise>>>[
  [
    [
      GeneratedExercise('developpe-couche', Muscle.chest, Equipment.barbell, startKg: 60),
      GeneratedExercise('rowing-barre', Muscle.back, Equipment.barbell, startKg: 50),
      GeneratedExercise('developpe-militaire', Muscle.shoulders, Equipment.barbell, startKg: 35),
      GeneratedExercise('curl-poulie', Muscle.biceps, Equipment.cable, startKg: 30, pulleyRatio: 0.5),
      GeneratedExercise('extension-triceps-poulie', Muscle.triceps, Equipment.cable, startKg: 25, pulleyRatio: 0.5),
      GeneratedExercise('crunch-poulie', Muscle.abs, Equipment.cable, startKg: 40),
    ],
    [
      GeneratedExercise('squat', Muscle.quads, Equipment.barbell, startKg: 70),
      GeneratedExercise('souleve-de-terre-roumain', Muscle.hamstrings, Equipment.barbell, startKg: 60),
      GeneratedExercise('presse-a-cuisses', Muscle.quads, Equipment.machine, startKg: 120),
      GeneratedExercise('leg-curl', Muscle.hamstrings, Equipment.machine, startKg: 35),
      GeneratedExercise('mollets-debout', Muscle.calves, Equipment.machine, startKg: 50),
      GeneratedExercise('tabata-burpees', Muscle.quads, Equipment.bodyweight, startKg: 0),
    ],
  ],
  [
    [
      GeneratedExercise('developpe-incline-halteres', Muscle.chest, Equipment.dumbbell, startKg: 22),
      GeneratedExercise('tractions', Muscle.back, Equipment.bodyweight, startKg: 0),
      GeneratedExercise('elevations-laterales', Muscle.shoulders, Equipment.dumbbell, startKg: 8),
      GeneratedExercise('curl-poulie', Muscle.biceps, Equipment.cable, startKg: 30, pulleyRatio: 0.25),
      GeneratedExercise('dips', Muscle.triceps, Equipment.bodyweight, startKg: 0),
      GeneratedExercise('crunch-poulie', Muscle.abs, Equipment.cable, startKg: 45),
    ],
    [
      GeneratedExercise('squat', Muscle.quads, Equipment.barbell, startKg: 80),
      GeneratedExercise('leg-curl', Muscle.hamstrings, Equipment.machine, startKg: 40),
      GeneratedExercise('fentes-halteres', Muscle.quads, Equipment.dumbbell, startKg: 16),
      GeneratedExercise('mollets-debout', Muscle.calves, Equipment.machine, startKg: 60),
      GeneratedExercise('tabata-burpees', Muscle.quads, Equipment.bodyweight, startKg: 0),
      GeneratedExercise('gainage', Muscle.abs, Equipment.bodyweight, startKg: 0),
    ],
  ],
  [
    [
      GeneratedExercise('developpe-couche', Muscle.chest, Equipment.barbell, startKg: 75),
      GeneratedExercise('tirage-vertical', Muscle.back, Equipment.cable, startKg: 60),
      GeneratedExercise('developpe-militaire', Muscle.shoulders, Equipment.barbell, startKg: 42.5),
      GeneratedExercise('curl-halteres', Muscle.biceps, Equipment.dumbbell, startKg: 14),
      GeneratedExercise('extension-triceps-poulie', Muscle.triceps, Equipment.cable, startKg: 30, pulleyRatio: 0.5),
      GeneratedExercise('crunch-poulie', Muscle.abs, Equipment.cable, startKg: 50),
      GeneratedExercise('rowing-barre', Muscle.back, Equipment.barbell, startKg: 60),
    ],
    [
      GeneratedExercise('squat', Muscle.quads, Equipment.barbell, startKg: 90),
      GeneratedExercise('souleve-de-terre-roumain', Muscle.hamstrings, Equipment.barbell, startKg: 80),
      GeneratedExercise('presse-a-cuisses', Muscle.quads, Equipment.machine, startKg: 160),
      GeneratedExercise('leg-curl', Muscle.hamstrings, Equipment.machine, startKg: 45),
      GeneratedExercise('mollets-debout', Muscle.calves, Equipment.machine, startKg: 70),
      GeneratedExercise('tabata-burpees', Muscle.quads, Equipment.bodyweight, startKg: 0),
    ],
  ],
];

/// Les 104 semaines qui finissent à celle de [today], 3 séances chacune (lundi, mercredi, vendredi à 18 h), sauf la
/// semaine en cours, faite jusqu'à [today]. Le programme change aux semaines 35 et 70 ; une semaine sur 5 est un deload,
/// à la moitié des séries. Les machines notent des charges en lbs, ramenées en kg (`lbsToKg`).
List<GeneratedSession> twoYearHistory(DateTime today) {
  final random = math.Random(42);
  final current = weekStart(today);
  final first = DateTime(current.year, current.month, current.day - 7 * 103);
  final sessions = <GeneratedSession>[];
  for (var week = 0; week < 104; week++) {
    final program = week < 35 ? 0 : (week < 70 ? 1 : 2);
    final isDeload = week % 5 == 4;
    for (final (slot, day) in [(0, 0), (1, 2), (2, 4)].indexed.map((e) => (e.$1, e.$2.$2))) {
      final at = DateTime(first.year, first.month, first.day + 7 * week + day, 18);
      if (at.isAfter(today)) continue;
      final templates = _programs[program];
      final template = slot % templates.length;
      final session = GeneratedSession(at, isDeload: isDeload, program: program, template: template);
      for (final exercise in templates[template]) {
        final isTabata = exercise.id.startsWith('tabata');
        final format = isTabata ? ExerciseFormat.tabata : ExerciseFormat.series;
        final count = isTabata ? 8 : (isDeload ? 2 : 4);
        // La charge monte d'un pas toutes les 3 semaines ; les reps, de 8 à 12.
        final step = exercise.equipment == Equipment.dumbbell ? 2.0 : 2.5;
        final base = exercise.startKg == 0 ? 0.0 : exercise.startKg + step * (week ~/ 3) * (isDeload ? 0.5 : 1);
        final kg = exercise.equipment.readsInLbs ? lbsToKg(kgToLbs(base)) : base;
        session.entries.add((
          exercise: exercise,
          format: format,
          sets: [
            for (var s = 0; s < count; s++)
              DoneSet(
                weightKg: kg,
                reps: isTabata ? 10 + random.nextInt(4) : 8 + (week % 3) * 2 - s ~/ 2 + random.nextInt(2),
                pulleyRatio: exercise.pulleyRatio,
                rpe: random.nextInt(4) == 0 ? 7.0 + random.nextInt(4) : null,
              ),
          ],
        ));
      }
      sessions.add(session);
    }
  }
  return sessions;
}

/// Les séries d'un exercice, dans l'ordre où elles ont été faites.
Map<String, List<LiftSet>> liftSetsOf(List<GeneratedSession> sessions) {
  final sets = <String, List<LiftSet>>{};
  for (final session in sessions) {
    for (final entry in session.entries) {
      for (final set in entry.sets) {
        sets
            .putIfAbsent(entry.exercise.id, () => [])
            .add(
              LiftSet(
                performedAt: session.startedAt,
                set: set,
                exerciseId: entry.exercise.id,
                equipment: entry.exercise.equipment,
                format: entry.format,
                isDeload: session.isDeload,
              ),
            );
      }
    }
  }
  return sets;
}
