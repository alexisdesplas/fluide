// Progression d'un exercice (E06, story 2) : sa meilleure série de chaque semaine, ce qui a monté depuis la semaine 1 du
// bloc, et sa courbe sur 6 semaines. La date et le bloc sont reçus (AD-3, AD-5).
//
// - Seules les séries classiques comptent : ni tempo lent, ni EMOM, Tabata ou AMRAP (E06-REQ-17).
// - Un deload ne fait rien progresser (E06-REQ-05) : ses séries restent sur la courbe, mais ne disent jamais que
//   l'exercice a monté ni baissé.

import 'block.dart';
import 'enums.dart';
import 'load_measures.dart';
import 'progression.dart';
import 'week.dart';

/// Semaines montrées sur la courbe d'un exercice, celle en cours comprise (E06-REQ-31).
const liftCurveWeeks = 6;

/// Une série d'un exercice et ce qui dit si elle compte dans sa progression.
class LiftSet extends DatedSet {
  const LiftSet({
    required super.performedAt,
    required super.set,
    this.format = ExerciseFormat.series,
    this.isTempo = false,
    this.isDeload = false,
  });

  final ExerciseFormat format;

  /// Faite en tempo lent.
  final bool isTempo;

  /// Faite pendant une séance de deload.
  final bool isDeload;

  /// Entre dans la progression (E06-REQ-17).
  bool get isCounted => format == ExerciseFormat.series && !isTempo;
}

/// La meilleure série d'une semaine : la charge réelle la plus lourde, puis le plus de reps. Dans une semaine commencée
/// normalement puis passée en deload, seules les séries d'avant le deload disent la meilleure.
class LiftWeek {
  const LiftWeek({required this.monday, required this.best, this.isDeload = false});

  final DateTime monday;
  final DoneSet best;

  /// L'exercice n'a été fait qu'en deload cette semaine-là.
  final bool isDeload;

  @override
  String toString() => 'LiftWeek($monday, ${best.weightKg} × ${best.reps}${isDeload ? ', deload' : ''})';
}

/// La progression d'un exercice, semaine après semaine.
class LiftProgress {
  const LiftProgress({required this.weeks, this.blockFirst, this.blockLatest});

  /// Les semaines où il a été fait, de la plus ancienne à la plus récente ; au moins une.
  final List<LiftWeek> weeks;

  /// Sa semaine 1 du bloc en cours ; null s'il n'y a pas été fait, ou avant tout bloc.
  final LiftWeek? blockFirst;

  /// Sa dernière semaine d'entraînement du bloc en cours, deload exclu ; peut être la semaine 1.
  final LiftWeek? blockLatest;

  LiftWeek get latest => weeks.last;

  /// La charge ou les reps ont monté depuis la semaine 1 du bloc (E06-REQ-16) : une charge réelle plus lourde, ou la
  /// même et plus de reps. Sans semaine 1, rien à comparer : faux.
  bool get hasProgressed => switch ((blockFirst, blockLatest)) {
    (final first?, final latest?) => isBetterSet(latest.best, first.best),
    _ => false,
  };
}

/// La progression d'un exercice d'après ses séries [sets], à la date [day], dans le bloc [block] de cette date.
/// null si aucune série ne compte.
LiftProgress? liftProgress(Iterable<LiftSet> sets, {required DateTime day, BlockPosition? block}) {
  final current = weekStart(day);
  final counted = [
    for (final s in sets)
      if (s.isCounted && !weekStart(s.performedAt).isAfter(current)) s,
  ];
  if (counted.isEmpty) return null;
  final training = bestSetByWeek(counted.where((s) => !s.isDeload));
  final weeks = [
    for (final MapEntry(key: monday, value: best) in bestSetByWeek(counted).entries)
      LiftWeek(monday: monday, best: (training[monday] ?? best).set, isDeload: !training.containsKey(monday)),
  ]..sort((a, b) => a.monday.compareTo(b.monday));
  final inBlock = [
    if (block != null)
      for (final w in weeks)
        if (!w.isDeload && !w.monday.isBefore(block.start)) w,
  ];
  return LiftProgress(
    weeks: weeks,
    blockFirst: inBlock.isNotEmpty && inBlock.first.monday == block!.start ? inBlock.first : null,
    blockLatest: inBlock.lastOrNull,
  );
}

/// La courbe d'un exercice sur les [liftCurveWeeks] dernières semaines (E06-REQ-31).
class LiftCurve {
  const LiftCurve({required this.mondays, required this.points, required this.isInReps, this.blockStart});

  /// Les semaines de la courbe, de la plus ancienne à celle en cours ; un lundi chacune.
  final List<DateTime> mondays;

  /// Le rang de chaque semaine faite dans [mondays] et sa valeur : la charge à afficher en kg, ou les reps.
  final List<({int week, double value})> points;

  /// En reps : aucune charge sur ces semaines (E06-REQ-31.2).
  final bool isInReps;

  /// Rang de la semaine où le bloc commence ; null s'il a commencé avant la courbe, ou sans bloc.
  final int? blockStart;
}

/// La courbe de [progress] à la date [day]. Une semaine sans l'exercice n'a pas de point. Les charges réelles sont
/// ramenées au rapport de poulie de la dernière semaine : la courbe se lit comme la charge affichée aujourd'hui.
LiftCurve liftCurve(LiftProgress progress, {required DateTime day, BlockPosition? block}) {
  final current = weekStart(day);
  final mondays = [
    for (var back = liftCurveWeeks - 1; back >= 0; back--)
      DateTime(current.year, current.month, current.day - 7 * back),
  ];
  final shown = [
    for (final w in progress.weeks)
      if (mondays.contains(w.monday)) w,
  ];
  final isInReps = shown.every((w) => w.best.realWeightKg <= 0);
  final ratio = progress.latest.best.pulleyRatio ?? 1;
  final blockStart = block == null ? -1 : mondays.indexOf(block.start);
  return LiftCurve(
    mondays: mondays,
    points: [
      for (final w in shown)
        (week: mondays.indexOf(w.monday), value: isInReps ? w.best.reps.toDouble() : w.best.realWeightKg / ratio),
    ],
    isInReps: isInReps,
    blockStart: blockStart < 0 ? null : blockStart,
  );
}
