// Mise en forme des valeurs affichées : charges en kg ou en lbs (machines et poulies), nombres à la française.

import 'package:fluide_engine/fluide_engine.dart';

import '../../data/models/program_overview.dart';
import '../../l10n/fr.dart';

String formatNumber(num value) {
  final rounded = (value * 100).round() / 100;
  final text = rounded == rounded.roundToDouble() ? rounded.toInt().toString() : rounded.toString();
  return text.replaceAll('.', ',');
}

/// Charge stockée en kg, affichée comme sur le matériel : lbs pour les piles, kg pour le reste.
/// Au poids du corps, la charge notée est le lest.
String formatLoad(double kg, Equipment equipment) => switch (equipment) {
  _ when equipment.readsInLbs => '${kgToLbs(kg)} ${Fr.lbs}',
  Equipment.bodyweight => kg == 0 ? Fr.bodyweight : '+${formatNumber(kg)} ${Fr.kg}',
  _ => '${formatNumber(kg)} ${Fr.kg}',
};

String formatSeconds(int seconds) {
  if (seconds < 60) return Fr.seconds(seconds);
  final m = seconds ~/ 60, s = seconds % 60;
  return s == 0 ? Fr.minutes(m) : Fr.minutesSeconds(m, s.toString().padLeft(2, '0'));
}

/// Prescription d'un exercice de séance type : séries × reps, ou réglages du format.
String formatPrescription(TemplateItemOverview item) {
  String reps() {
    final lo = item.repsMin, hi = item.repsMax;
    if (lo == null && hi == null) return '';
    if (lo == null || hi == null || lo == hi) return Fr.reps('${lo ?? hi}');
    return Fr.reps('$lo–$hi');
  }

  final parts = switch (item.format) {
    ExerciseFormat.series => [if (item.sets != null) '${item.sets} × ${reps()}' else reps()],
    ExerciseFormat.tabata => [
      Fr.formatName(item.format),
      if (item.rounds != null) Fr.rounds(item.rounds!),
      if (item.workSeconds != null && item.offSeconds != null)
        '${formatSeconds(item.workSeconds!)} / ${formatSeconds(item.offSeconds!)}',
      reps(),
    ],
    ExerciseFormat.emom => [
      Fr.formatName(item.format),
      if (item.rounds != null) Fr.rounds(item.rounds!),
      if (item.everySeconds != null) Fr.every(formatSeconds(item.everySeconds!)),
      reps(),
    ],
    ExerciseFormat.amrap => [
      Fr.formatName(item.format),
      if (item.timeSeconds != null) formatSeconds(item.timeSeconds!),
      if (item.sets != null) '${item.sets} × ${reps()}' else reps(),
    ],
  };
  return parts.where((p) => p.isNotEmpty).join(' · ');
}

String formatItemLoad(TemplateItemOverview item) {
  final kg = item.referenceWeightKg;
  if (kg == null) return Fr.noLoad;
  final load = formatLoad(kg, item.equipment);
  final ratio = item.pulleyRatio;
  return ratio == null ? load : '$load · ${Fr.pulley(ratio == 0.5 ? '½' : formatNumber(ratio))}';
}

String formatWeekdays(List<int> days) => days.map((d) => Fr.weekdays[d]).join(', ');
