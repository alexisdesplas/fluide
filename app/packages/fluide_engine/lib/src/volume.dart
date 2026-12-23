// Compteur de volume (AD-4) : la seule conversion d'un format en séries comptées, et le volume par muscle.
// E08 compte les séries classiques ; E07 ajoute les équivalences de l'EMOM, du Tabata et de l'AMRAP, reprises de la
// PWA (`roundsToSets` de js/store.js, OQ-9 du PRD).

import 'dart:math' as math;

import 'enums.dart';
import 'week.dart';

/// Temps d'effort d'un round de Tabata quand rien ne le dit, en secondes (8 × 20 s, comme la PWA).
const defaultTabataWorkSeconds = 20;

/// Séries comptées pour l'objectif de la semaine. Seule fonction qui convertit un format en séries (AD-4).
/// [sets] : les séries, ou pour un format ses rounds. Tabata compté au temps d'effort, 80 s = 1 série, au moins 1
/// (8 × 20 s = 2 séries, 10 × 30 s = 4) ; EMOM, une série par tranche de 3 rounds (10 rounds = 4 séries) ; AMRAP, une
/// série par tour, pour chaque exercice du circuit (E07-REQ-04).
/// [workSeconds] : effort d'un round de Tabata ; absent ou invalide, 20 s. Aucun round : 0.
int countedSets(ExerciseFormat format, int sets, {int? workSeconds}) {
  if (sets <= 0) return 0;
  return switch (format) {
    ExerciseFormat.series || ExerciseFormat.amrap => sets,
    ExerciseFormat.tabata => math.max(
      1,
      (sets * (workSeconds == null || workSeconds <= 0 ? defaultTabataWorkSeconds : workSeconds) / 80).round(),
    ),
    ExerciseFormat.emom => (sets / 3).ceil(),
  };
}

/// Le burpee du catalogue (muscle : échauffement).
const burpeeExerciseId = 'burpee';

/// Le muscle pour lequel comptent les séries de l'exercice [exerciseId] de muscle [muscle] fait en [format], s'il est
/// un burpee du format de la maison (E07-REQ-36.1) : en Tabata ou en AMRAP, il compte pour les quadriceps ; en séries,
/// il reste un exercice d'échauffement, qui ne compte pour aucun muscle suivi. Les autres exercices gardent leur
/// muscle. À n'appeler que pour un exercice remplacé pour le lieu : un burpee d'une séance type (INV-1) garde son
/// muscle du catalogue, quel que soit son format.
Muscle? countedMuscle(String? exerciseId, Muscle? muscle, ExerciseFormat format) =>
    exerciseId == burpeeExerciseId && (format == ExerciseFormat.tabata || format == ExerciseFormat.amrap)
    ? Muscle.quads
    : muscle;

/// Séries d'un muscle : notées dans une séance ([at] : l'heure de la séance) ou prévues dans une séance type.
class VolumeItem {
  const VolumeItem({required this.muscle, required this.format, required this.sets, this.at, this.workSeconds});

  final Muscle muscle;
  final ExerciseFormat format;

  /// Séries notées, ou séries prévues ; pour un format, ses rounds.
  final int sets;

  /// Heure de la séance, pour les séries notées.
  final DateTime? at;

  /// Effort d'un round de Tabata, en secondes ; null : 20 s.
  final int? workSeconds;
}

/// Séries comptées par muscle suivi (les dix de la matrice, à 0 s'ils n'ont rien).
/// Sert aussi au volume prévu d'un programme proposé (E08-REQ-01.3).
Map<Muscle, int> volumeOf(Iterable<VolumeItem> items) {
  final out = {for (final m in Muscle.tracked) m: 0};
  for (final item in items) {
    if (!item.muscle.isTracked) continue;
    out[item.muscle] = out[item.muscle]! + countedSets(item.format, item.sets, workSeconds: item.workSeconds);
  }
  return out;
}

/// Séries comptées par muscle dans la semaine de [day], du lundi 00:00 au dimanche 23:59, heure locale (AD-5).
/// Les éléments sans heure sont ignorés. Le moteur reçoit [day], il ne lit jamais l'horloge.
Map<Muscle, int> weeklyVolume(Iterable<VolumeItem> items, DateTime day) =>
    volumeOf(items.where((i) => i.at != null && isSameWeek(i.at!, day)));
