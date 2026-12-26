// Mise en forme de la progression d'un exercice : ses séries, son écart, sa ligne dans les listes, ses barres. Jamais de
// score ni de 1RM estimé (E06-REQ-44.7) : seulement des charges et des reps.

import 'package:fluide_engine/fluide_engine.dart';

import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/formatters.dart';

/// « 40 kg × 8 », ou « 8 reps » au poids du corps sans lest.
String formatLiftSet(LiftWeek week, Equipment equipment) =>
    formatSet(week.best.weightKg, week.best.reps, equipment, week.best.pulleyRatio);

/// « Dec 15 », avec l'année si ce n'est pas celle de [day] : « Dec 15, 2025 ».
String formatLiftDate(DateTime at, {required DateTime day}) =>
    at.year == day.toLocal().year ? En.shortDate(at) : '${En.shortDate(at)}, ${at.year}';

/// La ligne sous le nom d'un exercice (E06-REQ-47.5) : sa dernière meilleure série et le jour de sa séance, « 80 kg ×
/// 10 · Dec 15 ». Un mouvement choisi jamais fait : « Not logged yet ».
String formatLiftLine(LiftOverview lift, {required DateTime day}) {
  final progress = lift.progress;
  if (progress == null) return En.liftNotLogged;
  final latest = progress.latest;
  return En.liftLine(formatLiftSet(latest, lift.equipment), formatLiftDate(latest.bestAt, day: day));
}

/// L'écart d'une tendance (E06-REQ-47) : « +15 kg », « −10 kg », « +5 lbs », « +1 rep », « −2 reps ». Le moins est
/// typographique.
String formatLiftDelta(({double? weight, int? reps}) delta, Equipment equipment) {
  String signed(num n) => n < 0 ? '−${formatNumber(-n)}' : '+${formatNumber(n)}';
  if (delta.weight case final weight?) return '${signed(weight)} ${equipment.readsInLbs ? En.lbs : En.kg}';
  final reps = delta.reps ?? 0;
  return '${signed(reps)} ${En.repsUnit(reps.abs())}';
}

/// Le texte de la tendance d'un exercice (15.1, 18.1) : « Up +15 kg », « Down −10 kg », « Holding », « Flat ». L'écart
/// n'accompagne que Up et Down. null sans tendance.
String? formatTrendTag(LiftOverview lift) {
  final trend = lift.trend, delta = lift.progress?.delta;
  if (trend == null) return null;
  final hasDelta = delta != null && (trend == LiftTrend.up || trend == LiftTrend.down);
  return En.trendTag(trend, hasDelta ? formatLiftDelta(delta, lift.equipment) : null);
}

/// L'état d'un exercice sans tendance, à droite de sa ligne : « One week », « Deload only », « Not in 6 weeks ». null
/// avec une tendance, ou jamais fait.
String? formatPeriodState(LiftOverview lift) => switch (lift.progress?.periodState) {
  LiftPeriodState.oneWeek => En.liftOneWeek,
  LiftPeriodState.deloadOnly => En.liftDeloadOnly,
  LiftPeriodState.outside => En.liftNotInPeriod,
  LiftPeriodState.trend || null => null,
};

/// La valeur au-dessus d'une barre (18.3) : « 80×10 », « 125×8 » en lbs, « 15 » au poids du corps, « +5×8 » lesté.
String formatBarValue(DoneSet set, Equipment equipment) {
  if (equipment.isBodyweight) return set.weightKg == 0 ? '${set.reps}' : '+${formatNumber(set.weightKg)}×${set.reps}';
  return '${formatLoadValue(set.weightKg, equipment)}×${set.reps}';
}

/// Le bilan de bloc (E06-REQ-21.2) : la dernière série face à celle de la semaine 1 du bloc. La règle du bilan ne change
/// pas : Progress juge, lui, les 6 dernières semaines.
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

/// La valeur d'un record (18.3, 20.1) : Best set « 80 kg × 12 », Heaviest la charge seule, « 85 kg » ou « +7.5 kg »
/// lestée, Most reps « 13 reps ». Machines et poulies en lbs (AD-17).
String formatRecordValue(LiftRecordKind kind, LiftSet set) {
  final s = set.set;
  return switch (kind) {
    LiftRecordKind.heaviest => formatLoadWithPulley(s.weightKg, set.equipment, s.pulleyRatio),
    LiftRecordKind.mostReps => En.reps('${s.reps}'),
    LiftRecordKind.bestSet => formatSet(s.weightKg, s.reps, set.equipment, s.pulleyRatio),
  };
}

/// « 2026-12-14 » : la semaine dans les clés des barres et des semaines d'un exercice.
String mondayKey(DateTime monday) =>
    '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
