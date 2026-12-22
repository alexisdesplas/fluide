// Mise en forme de la progression d'un exercice : ses séries, ses semaines, sa ligne dans « Your lifts ».

import 'package:fluide_engine/fluide_engine.dart';

import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/formatters.dart';

/// « 40 kg × 8 », ou « 8 reps » au poids du corps sans lest.
String formatLiftSet(LiftWeek week, Equipment equipment) =>
    formatSet(week.best.weightKg, week.best.reps, equipment, week.best.pulleyRatio);

/// La ligne sous le nom d'un exercice : sa dernière série face à celle de la semaine 1 du bloc (E06-REQ-16).
String formatLiftSummary(LiftOverview lift, {required bool hasBlock}) {
  final progress = lift.progress;
  if (progress == null) return En.liftNotLogged;
  final latest = progress.blockLatest, first = progress.blockFirst;
  final set = formatLiftSet(latest ?? progress.latest, lift.equipment);
  if (!hasBlock) return set;
  if (latest == null) return progress.latest.isDeload ? En.withDeload(set) : En.notDoneThisBlock(set);
  if (first == null) {
    return progress.weeks.any((w) => w.monday.isBefore(latest.monday) && !w.isDeload)
        ? En.notDoneInWeek1(set)
        : En.firstTimeThisBlock(set);
  }
  if (first.monday == latest.monday) return En.firstWeek1(set);
  final week1 = formatLiftSet(first, lift.equipment);
  return week1 == set ? En.sameAsWeek1(set) : En.sinceWeek1(set, week1);
}

/// Quand la dernière série a été faite, et comment : « this week », « week of October 5, bodyweight ».
String formatLiftWhen(LiftWeek week, {required DateTime day, required Equipment equipment}) {
  final current = weekStart(day), previous = DateTime(current.year, current.month, current.day - 7);
  return [
    if (week.monday == current)
      En.thisWeek
    else if (week.monday == previous)
      En.lastWeek
    else
      En.weekOf(_dated(week.monday, day)),
    if (equipment.isBodyweight && week.best.weightKg == 0) En.bodyweight,
    if (week.isDeload) En.deload.toLowerCase(),
  ].join(', ');
}

/// Le lundi d'une semaine, avec l'année si ce n'est pas celle de [day].
String _dated(DateTime monday, DateTime day) =>
    monday.year == day.toLocal().year ? En.dayOfMonth(monday) : '${En.dayOfMonth(monday)}, ${monday.year}';

/// « October 5 », avec l'année si ce n'est pas celle de [day], et « deload » s'il y a lieu.
String formatLiftWeek(LiftWeek week, {required DateTime day}) {
  final dated = _dated(week.monday, day);
  return week.isDeload ? En.withDeload(dated) : dated;
}
