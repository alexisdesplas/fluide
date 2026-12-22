// Mise en forme des valeurs affichées : charges en kg ou en lbs (machines et poulies), nombres avec un point décimal.

import 'package:fluide_engine/fluide_engine.dart';

import '../../data/models/program_overview.dart';
import '../../data/models/workout.dart';
import '../../l10n/en.dart';

String formatNumber(num value) {
  final rounded = (value * 100).round() / 100;
  final text = rounded == rounded.roundToDouble() ? rounded.toInt().toString() : rounded.toString();
  return text;
}

/// Charge stockée en kg, affichée comme sur le matériel : lbs pour les piles, kg pour le reste.
/// Au poids du corps, la charge notée est le lest.
String formatLoad(double kg, Equipment equipment) => switch (equipment) {
  _ when equipment.readsInLbs => '${kgToLbs(kg)} ${En.lbs}',
  Equipment.bodyweight => kg == 0 ? En.bodyweight : '+${formatNumber(kg)} ${En.kg}',
  _ => '${formatNumber(kg)} ${En.kg}',
};

String formatSeconds(int seconds) {
  if (seconds < 60) return En.seconds(seconds);
  final m = seconds ~/ 60, s = seconds % 60;
  return s == 0 ? En.minutes(m) : En.minutesSeconds(m, s.toString().padLeft(2, '0'));
}

/// Prescription d'un exercice de séance type : séries × reps, ou réglages du format.
String formatPrescription(TemplateItemOverview item) {
  String reps() {
    final lo = item.repsMin, hi = item.repsMax;
    if (lo == null && hi == null) return '';
    if (lo == null || hi == null || lo == hi) return En.reps('${lo ?? hi}');
    return En.reps('$lo–$hi');
  }

  // EMOM et Tabata : les reps visées par round la prochaine fois, si elles ont monté.
  String roundReps() => item.referenceReps == null ? reps() : En.reps('${item.referenceReps}');

  final parts = switch (item.format) {
    ExerciseFormat.series => [if (item.sets != null) '${item.sets} × ${reps()}' else reps()],
    ExerciseFormat.tabata => [
      En.formatName(item.format),
      if (item.rounds != null) En.rounds(item.rounds!),
      if (item.workSeconds != null && item.offSeconds != null)
        '${formatSeconds(item.workSeconds!)} / ${formatSeconds(item.offSeconds!)}',
      roundReps(),
    ],
    ExerciseFormat.emom => [
      En.formatName(item.format),
      if (item.rounds != null) En.rounds(item.rounds!),
      if (item.everySeconds != null) En.every(formatSeconds(item.everySeconds!)),
      roundReps(),
    ],
    ExerciseFormat.amrap => [
      En.formatName(item.format),
      if (item.timeSeconds != null) formatSeconds(item.timeSeconds!),
      // Déjà fait : les tours visés (E07-REQ-20) ; sinon les séries prévues, qui fixent la durée.
      if (item.rounds case final rounds?) ...[
        En.amrapTarget(rounds),
        reps(),
      ] else if (item.sets != null)
        '${item.sets} × ${reps()}'
      else
        reps(),
    ],
  };
  return parts.where((p) => p.isNotEmpty).join(' · ');
}

/// Charge de référence d'une ligne de séance type. Dans l'aperçu d'un programme proposé (ligne pas encore en base), rien
/// sur un exercice chargé : « Valider » lui donne sa charge (E01-REQ-14.10, E08-REQ-02).
String formatItemLoad(TemplateItemOverview item) {
  final kg = item.referenceWeightKg;
  if (kg == null) return item.id == null && item.equipment != Equipment.bodyweight ? '' : En.noLoad;
  return formatLoadWithPulley(kg, item.equipment, item.pulleyRatio);
}

/// Charge affichée, suivie du rapport de la poulie s'il y en a un (« 80 lbs · poulie ½ »).
String formatLoadWithPulley(double kg, Equipment equipment, double? pulleyRatio) {
  final load = formatLoad(kg, equipment);
  return pulleyRatio == null ? load : '$load · ${En.pulley(pulleyRatio == 0.5 ? '½' : formatNumber(pulleyRatio))}';
}

/// Temps d'un chrono : « 1:30 », « 0:05 ».
String formatClock(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Une série notée : « 40 kg × 10 · RPE 8 ».
String formatNotedSet(NotedSet set, Equipment equipment) =>
    En.setLine(formatLoadWithPulley(set.weightKg, equipment, set.pulleyRatio), set.reps, set.rpe);

/// Ce que prévoit la séance type pour un exercice de séance : « 3 × 8–12 reps ».
String formatEntryPrescription(WorkoutEntry entry) {
  final lo = entry.repsMin, hi = entry.repsMax;
  final reps = lo == null && hi == null
      ? null
      : (lo == null || hi == null || lo == hi)
      ? En.reps('${lo ?? hi}')
      : En.reps('$lo–$hi');
  return reps == null ? En.summarySets(entry.targetSets) : '${entry.targetSets} × $reps';
}

String formatWeekdays(List<int> days) => days.map((d) => En.weekdays[d]).join(', ');
