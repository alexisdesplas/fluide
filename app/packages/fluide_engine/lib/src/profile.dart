// Profil et Réglages Fluide d'un muscle : objectif global, physique visé, statut, cible, reps et repos.
// Règles reprises de la PWA (`STATUS`, `GOALS`, `prescription` dans js/store.js).

import 'enums.dart';

T? _fromKey<T extends KeyedEnum>(List<T> values, String? key) {
  for (final value in values) {
    if (value.key == key) return value;
  }
  return null;
}

/// Objectif global, choisi à la mise en route (E01-REQ-02.1) : il place les cibles dans leur fourchette.
enum GlobalGoal implements KeyedEnum {
  weightLoss('weight_loss'),
  muscleGain('muscle_gain');

  const GlobalGoal(this.key);
  @override
  final String key;

  static GlobalGoal? fromKey(String? key) => _fromKey(values, key);
}

/// Physique visé (E01-REQ-03.1, liste fixée par Alexis le 2026-12-21). Ses rapports viennent avec E03.
enum PhysiqueTarget implements KeyedEnum {
  sprinter('sprinter'),
  gymnast('gymnast'),
  swimmer('swimmer'),
  climber('climber'),
  boxer('boxer'),
  classicBodybuilder('classic_bodybuilder'),
  rugbyPlayer('rugby_player'),
  weightlifter('weightlifter');

  const PhysiqueTarget(this.key);
  @override
  final String key;

  static PhysiqueTarget? fromKey(String? key) => _fromKey(values, key);
}

/// Fourchette de séries par semaine d'un statut, bornes comprises (E01-REQ-06.1).
typedef SetRange = ({int min, int max});

SetRange statusRange(MuscleStatus status) => switch (status) {
  MuscleStatus.maintain => (min: 4, max: 8),
  MuscleStatus.progress => (min: 10, max: 16),
  MuscleStatus.weakPoint => (min: 16, max: 22),
};

/// Cible de séries par semaine : milieu de la fourchette en perte de poids, haut en prise de volume
/// (E01-REQ-07.1, 07.2).
int targetSets(GlobalGoal goal, MuscleStatus status) => switch ((goal, status)) {
  (GlobalGoal.weightLoss, MuscleStatus.maintain) => 6,
  (GlobalGoal.weightLoss, MuscleStatus.progress) => 13,
  (GlobalGoal.weightLoss, MuscleStatus.weakPoint) => 19,
  (GlobalGoal.muscleGain, MuscleStatus.maintain) => 8,
  (GlobalGoal.muscleGain, MuscleStatus.progress) => 16,
  (GlobalGoal.muscleGain, MuscleStatus.weakPoint) => 22,
};

/// Statut de chaque muscle suivi d'après les points forts et faibles (E01-REQ-04) :
/// point fort → maintenir, point faible → point faible, les autres → progresser.
/// Un muscle à la fois fort et faible, ou hors de la matrice Fluide, est refusé ([ArgumentError]).
Map<Muscle, MuscleStatus> statusesFromPoints({Set<Muscle> strong = const {}, Set<Muscle> weak = const {}}) {
  final both = strong.intersection(weak);
  if (both.isNotEmpty) throw ArgumentError.value(both, 'weak', 'un muscle ne peut pas être à la fois fort et faible');
  final untracked = {...strong, ...weak}.where((m) => !m.isTracked);
  if (untracked.isNotEmpty) throw ArgumentError.value(untracked.toSet(), 'strong/weak', 'muscle hors de la matrice');
  return {
    for (final m in Muscle.tracked)
      m: strong.contains(m)
          ? MuscleStatus.maintain
          : weak.contains(m)
          ? MuscleStatus.weakPoint
          : MuscleStatus.progress,
  };
}

/// Muscles dont le premier exercice d'une séance se fait lourd.
const bigMuscles = {Muscle.chest, Muscle.back, Muscle.quads, Muscle.hamstrings, Muscle.glutes};

/// Reps et repos d'un exercice.
class Prescription {
  const Prescription({required this.repsMin, required this.repsMax, required this.restSeconds});

  final int repsMin;
  final int repsMax;
  final int restSeconds;

  @override
  bool operator ==(Object other) =>
      other is Prescription && other.repsMin == repsMin && other.repsMax == repsMax && other.restSeconds == restSeconds;

  @override
  int get hashCode => Object.hash(repsMin, repsMax, restSeconds);

  @override
  String toString() => 'Prescription($repsMin-$repsMax, ${restSeconds}s)';
}

/// Reps et repos selon l'objectif du muscle (E01-REQ-05.3). [heavy] : premier exercice d'un gros muscle dans la séance.
/// Hypertrophie : comme un bloc de volume de la PWA (les blocs viennent avec E06).
Prescription prescription(Muscle muscle, TrainingGoal goal, {required bool heavy}) => switch (goal) {
  TrainingGoal.strength =>
    heavy
        ? const Prescription(repsMin: 4, repsMax: 6, restSeconds: 180)
        : const Prescription(repsMin: 5, repsMax: 8, restSeconds: 150),
  TrainingGoal.endurance => const Prescription(repsMin: 15, repsMax: 20, restSeconds: 45),
  TrainingGoal.hypertrophy =>
    heavy
        ? const Prescription(repsMin: 6, repsMax: 10, restSeconds: 150)
        : bigMuscles.contains(muscle)
        ? const Prescription(repsMin: 8, repsMax: 12, restSeconds: 120)
        : const Prescription(repsMin: 10, repsMax: 15, restSeconds: 75),
};
