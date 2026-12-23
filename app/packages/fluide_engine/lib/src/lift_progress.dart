// Progression d'un exercice (E06, stories 2 et 4) : sa meilleure série de chaque semaine, sa tendance depuis la
// semaine 1 du bloc, et sa courbe sur 6 semaines. La date et le bloc sont reçus (AD-3, AD-5).
//
// - Une seule mesure (AD-14) : la meilleure série et la tendance se jugent par `compareLiftSets` et `liftTrend`.
// - À clé égale (AD-17) : la clé retenue est celle de la dernière série qui compte, le matériel d'aujourd'hui pour qui
//   s'entraîne encore ; les séries à une autre clé sont écartées, et comptées.
// - Seules les séries classiques comptent : ni tempo lent, ni EMOM, Tabata ou AMRAP (E06-REQ-17).
// - Un deload ne fait rien progresser (E06-REQ-05) : ses séries restent sur la courbe, mais ne disent jamais que
//   l'exercice a monté ni baissé.

import 'block.dart';
import 'enums.dart';
import 'lift_score.dart';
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
    required this.exerciseId,
    required this.equipment,
    this.format = ExerciseFormat.series,
    this.isTempo = false,
    this.isDeload = false,
  });

  final String exerciseId;

  /// Le matériel copié dans la séance à son lancement (E06-REQ-51.2) : changer celui de l'exercice ensuite ne
  /// réinterprète pas le passé.
  final Equipment equipment;

  final ExerciseFormat format;

  /// Faite en tempo lent.
  final bool isTempo;

  /// Faite pendant une séance de deload.
  final bool isDeload;

  /// Entre dans la progression (E06-REQ-17).
  bool get isCounted => format == ExerciseFormat.series && !isTempo;

  /// Sa clé de comparaison (AD-17).
  LiftKey get key => liftKey(exerciseId, equipment, set.pulleyRatio);
}

/// La meilleure série d'une semaine selon `compareLiftSets` (E06-REQ-44.4). Dans une semaine commencée normalement puis
/// passée en deload, seules les séries d'avant le deload disent la meilleure (E06-REQ-44.5).
class LiftWeek {
  const LiftWeek({required this.monday, required this.best, this.isDeload = false});

  final DateTime monday;
  final DoneSet best;

  /// L'exercice n'a été fait qu'en deload cette semaine-là.
  final bool isDeload;

  @override
  String toString() => 'LiftWeek($monday, ${best.weightKg} × ${best.reps}${isDeload ? ', deload' : ''})';
}

/// La progression d'un exercice, semaine après semaine, à sa clé retenue.
class LiftProgress {
  const LiftProgress({
    required this.key,
    required this.weeks,
    this.blockFirst,
    this.blockLatest,
    this.excludedSets = 0,
  });

  /// La clé retenue : celle de la dernière série qui compte (AD-17).
  final LiftKey key;

  /// Les semaines où il a été fait à cette clé, de la plus ancienne à la plus récente ; au moins une.
  final List<LiftWeek> weeks;

  /// Sa semaine 1 du bloc en cours ; null s'il n'y a pas été fait, ou avant tout bloc.
  final LiftWeek? blockFirst;

  /// Sa dernière semaine d'entraînement du bloc en cours, deload exclu ; peut être la semaine 1.
  final LiftWeek? blockLatest;

  /// Séries qui comptent, notées à une autre clé que [key] : hors tendance et hors courbe (E06-REQ-51.4).
  final int excludedSets;

  LiftWeek get latest => weeks.last;

  bool get isBodyweight => key.equipment == Equipment.bodyweight;

  /// De la semaine 1 du bloc à sa dernière semaine d'entraînement (E06-REQ-45.1, 21.2) ; null sans deux semaines hors
  /// deload à comparer (E06-REQ-45.6).
  LiftTrend? get trend => switch ((blockFirst, blockLatest)) {
    (final first?, final latest?) when first.monday != latest.monday => liftTrend(
      first.best,
      latest.best,
      isBodyweight: isBodyweight,
    ),
    _ => null,
  };

  /// A monté depuis la semaine 1 du bloc : le tag « Up » et le bilan de bloc lisent la même tendance (E06-REQ-21.2).
  bool get hasProgressed => trend == LiftTrend.up;
}

/// La progression d'un exercice d'après ses séries [sets], à la date [day], dans le bloc [block] de cette date.
/// [sets] : dans l'ordre où elles ont été faites, tous programmes et reprise PWA compris (E06-REQ-57.2). null si aucune
/// série ne compte.
LiftProgress? liftProgress(Iterable<LiftSet> sets, {required DateTime day, BlockPosition? block}) {
  final current = weekStart(day);
  final counted = [
    for (final s in sets)
      if (s.isCounted && !weekStart(s.performedAt).isAfter(current)) s,
  ];
  if (counted.isEmpty) return null;
  // La dernière série qui compte : la plus récente, et à même heure la dernière notée.
  var last = counted.first;
  for (final s in counted) {
    if (!s.performedAt.isBefore(last.performedAt)) last = s;
  }
  final key = last.key;
  final kept = [
    for (final s in counted)
      if (s.key == key) s,
  ];
  final isBodyweight = key.equipment == Equipment.bodyweight;
  final training = _bestByWeek(kept.where((s) => !s.isDeload), isBodyweight: isBodyweight);
  final weeks = [
    for (final MapEntry(key: monday, value: best) in _bestByWeek(kept, isBodyweight: isBodyweight).entries)
      LiftWeek(monday: monday, best: training[monday] ?? best, isDeload: !training.containsKey(monday)),
  ]..sort((a, b) => a.monday.compareTo(b.monday));
  final inBlock = [
    if (block != null)
      for (final w in weeks)
        if (!w.isDeload && !w.monday.isBefore(block.start)) w,
  ];
  return LiftProgress(
    key: key,
    weeks: weeks,
    blockFirst: inBlock.isNotEmpty && inBlock.first.monday == block!.start ? inBlock.first : null,
    blockLatest: inBlock.lastOrNull,
    excludedSets: counted.length - kept.length,
  );
}

/// Meilleure série de chaque semaine (lundi 00:00 local) selon `compareLiftSets` ; à égalité, la première notée.
Map<DateTime, DoneSet> _bestByWeek(Iterable<LiftSet> sets, {required bool isBodyweight}) {
  final best = <DateTime, DoneSet>{};
  for (final s in sets) {
    final week = weekStart(s.performedAt);
    final known = best[week];
    if (known == null || compareLiftSets(s.set, known, isBodyweight: isBodyweight) > 0) best[week] = s.set;
  }
  return best;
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

/// La courbe de [progress] à la date [day] : la charge de la meilleure série de chaque semaine, à la clé retenue. Une
/// semaine sans l'exercice n'a pas de point. Les charges sont celles affichées, au rapport de poulie de la clé.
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
