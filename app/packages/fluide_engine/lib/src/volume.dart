// Compteur de volume (AD-4) : la seule conversion d'un format en séries comptées, et le volume par muscle.
// E08 compte les séries classiques ; EMOM, Tabata et AMRAP comptent 0 jusqu'à E07, qui étendra [countedSets].

import 'enums.dart';
import 'week.dart';

/// Séries comptées pour l'objectif de la semaine. Seule fonction qui convertit un format en séries (AD-4).
int countedSets(ExerciseFormat format, int sets) => switch (format) {
  ExerciseFormat.series => sets < 0 ? 0 : sets,
  // E07 : équivalences des formats (OQ-9 du PRD).
  ExerciseFormat.emom || ExerciseFormat.tabata || ExerciseFormat.amrap => 0,
};

/// Séries d'un muscle : notées dans une séance ([at] : l'heure de la séance) ou prévues dans une séance type.
class VolumeItem {
  const VolumeItem({required this.muscle, required this.format, required this.sets, this.at});

  final Muscle muscle;
  final ExerciseFormat format;

  /// Séries notées, ou séries prévues ; pour un format, ses rounds.
  final int sets;

  /// Heure de la séance, pour les séries notées.
  final DateTime? at;
}

/// Séries comptées par muscle suivi (les dix de la matrice, à 0 s'ils n'ont rien).
/// Sert aussi au volume prévu d'un programme proposé (E08-REQ-01.3).
Map<Muscle, int> volumeOf(Iterable<VolumeItem> items) {
  final out = {for (final m in Muscle.tracked) m: 0};
  for (final item in items) {
    if (!item.muscle.isTracked) continue;
    out[item.muscle] = out[item.muscle]! + countedSets(item.format, item.sets);
  }
  return out;
}

/// Séries comptées par muscle dans la semaine de [day], du lundi 00:00 au dimanche 23:59, heure locale (AD-5).
/// Les éléments sans heure sont ignorés. Le moteur reçoit [day], il ne lit jamais l'horloge.
Map<Muscle, int> weeklyVolume(Iterable<VolumeItem> items, DateTime day) =>
    volumeOf(items.where((i) => i.at != null && isSameWeek(i.at!, day)));
