// Progression d'un exercice (E06, stories 2, 4 et 8) : sa meilleure série de chaque semaine, sa tendance sur les 6
// dernières semaines, celle du bloc pour son bilan, et ses barres sur tout son historique. La date et les blocs sont
// reçus (AD-3, AD-5). Tout se calcule à la lecture (AD-15) : une série corrigée change la tendance à la lecture suivante.
// Ses records se lisent à part, à l'ouverture de son écran (`liftRecords`, story 11).
//
// - Une seule mesure (AD-14) : la meilleure série et la tendance se jugent par `compareLiftSets` et `liftTrend`.
// - À clé égale (AD-17) : la clé retenue est celle de la dernière série qui compte, le matériel d'aujourd'hui pour qui
//   s'entraîne encore ; les séries à une autre clé sont écartées, et comptées.
// - Seules les séries classiques comptent : ni tempo lent, ni EMOM, Tabata ou AMRAP (E06-REQ-17).
// - Un deload ne fait rien progresser (E06-REQ-05) : ses séries restent dans les barres, mais ne disent jamais que
//   l'exercice a monté ni baissé.

import 'block.dart';
import 'enums.dart';
import 'lift_score.dart';
import 'load_measures.dart';
import 'progression.dart';
import 'week.dart';

/// Semaines finies de la période d'une tendance ; la semaine en cours s'y ajoute (E06-REQ-50.1, maquette 18.3).
const liftPeriodWeeks = 6;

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
    this.sessionId,
    this.setId,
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

  /// Sa séance, à rouvrir depuis l'écran de l'exercice ; null hors base (tests du moteur).
  final String? sessionId;

  /// Sa série en base, que marque un record dans la séance passée (E06-REQ-40.6) ; null hors base.
  final String? setId;

  /// Entre dans la progression (E06-REQ-17).
  bool get isCounted => format == ExerciseFormat.series && !isTempo;

  /// Sa clé de comparaison (AD-17).
  LiftKey get key => liftKey(exerciseId, equipment, set.pulleyRatio);
}

/// La meilleure série d'une semaine selon `compareLiftSets` (E06-REQ-44.4). Dans une semaine commencée normalement puis
/// passée en deload, seules les séries d'avant le deload disent la meilleure (E06-REQ-44.5).
class LiftWeek {
  const LiftWeek({
    required this.monday,
    required this.best,
    required this.bestAt,
    this.bestSessionId,
    this.sets = 1,
    this.isDeload = false,
  });

  final DateTime monday;
  final DoneSet best;

  /// Le début de la séance de [best] : sa date affichée (E06-REQ-47.5).
  final DateTime bestAt;

  /// La séance de [best], qu'ouvre la semaine touchée.
  final String? bestSessionId;

  /// Séries qui comptent cette semaine, à la clé retenue, deload compris.
  final int sets;

  /// L'exercice n'a été fait qu'en deload cette semaine-là.
  final bool isDeload;

  @override
  String toString() => 'LiftWeek($monday, ${best.weightKg} × ${best.reps}${isDeload ? ', deload' : ''})';
}

/// Où en est un exercice sur sa période (E06-REQ-49).
enum LiftPeriodState {
  /// Deux semaines hors deload à comparer : une tendance.
  trend,

  /// Une seule semaine hors deload dans la période : « One week so far ».
  oneWeek,

  /// Rien que du deload dans la période : « Deload only ».
  deloadOnly,

  /// Pas fait dans la période : « Not in 6 weeks ».
  outside,
}

/// La progression d'un exercice, semaine après semaine, à sa clé retenue.
class LiftProgress {
  const LiftProgress({
    required this.key,
    required this.weeks,
    required this.periodStart,
    this.isMaintain = false,
    this.blockFirst,
    this.blockLatest,
    this.excludedSets = 0,
  });

  /// La clé retenue : celle de la dernière série qui compte (AD-17).
  final LiftKey key;

  /// Les semaines où il a été fait à cette clé, de la plus ancienne à la plus récente ; au moins une.
  final List<LiftWeek> weeks;

  /// Le lundi de la première semaine de la période (E06-REQ-50.1).
  final DateTime periodStart;

  /// Son muscle est à maintenir aujourd'hui : Flat se dit Holding (E06-REQ-46).
  final bool isMaintain;

  /// Sa semaine 1 du bloc en cours ; null s'il n'y a pas été fait, ou avant tout bloc.
  final LiftWeek? blockFirst;

  /// Sa dernière semaine d'entraînement du bloc en cours, deload exclu ; peut être la semaine 1.
  final LiftWeek? blockLatest;

  /// Séries qui comptent, notées à une autre clé que [key] : hors tendance et hors barres (E06-REQ-51.4, 51.5).
  final int excludedSets;

  LiftWeek get latest => weeks.last;

  bool get isBodyweight => key.equipment == Equipment.bodyweight;

  /// Ses semaines dans la période, deload compris.
  Iterable<LiftWeek> get periodWeeks => weeks.where((w) => !w.monday.isBefore(periodStart));

  /// Sa première semaine hors deload dans la période (AD-14) ; null sans elle.
  LiftWeek? get periodFirst => periodWeeks.where((w) => !w.isDeload).firstOrNull;

  /// Sa dernière semaine hors deload dans la période ; peut être [periodFirst].
  LiftWeek? get periodLast => periodWeeks.where((w) => !w.isDeload).lastOrNull;

  /// La tendance sur la période, de sa première à sa dernière semaine hors deload (E06-REQ-45.1, 50.1) : il suffit de
  /// deux semaines, faites ou non en semaine 1 du bloc. null avec une seule (E06-REQ-49.1).
  LiftTrend? get trend => switch ((periodFirst, periodLast)) {
    (final first?, final last?) when first.monday != last.monday => liftTrend(
      first.best,
      last.best,
      isBodyweight: isBodyweight,
      isMaintain: isMaintain,
    ),
    _ => null,
  };

  /// L'écart concret de la période (E06-REQ-47.2) ; null sans tendance.
  ({double? weight, int? reps})? get delta => switch ((periodFirst, periodLast)) {
    (final first?, final last?) when first.monday != last.monday => liftDelta(
      first.best,
      last.best,
      equipment: key.equipment,
      trend: trend,
    ),
    _ => null,
  };

  LiftPeriodState get periodState {
    if (trend != null) return LiftPeriodState.trend;
    if (periodLast != null) return LiftPeriodState.oneWeek;
    return periodWeeks.isNotEmpty ? LiftPeriodState.deloadOnly : LiftPeriodState.outside;
  }

  /// De la semaine 1 du bloc à sa dernière semaine d'entraînement : la règle du bilan de bloc (E06-REQ-21.2), qui ne
  /// change pas. null sans deux semaines hors deload à comparer (E06-REQ-45.6).
  LiftTrend? get blockTrend => switch ((blockFirst, blockLatest)) {
    (final first?, final latest?) when first.monday != latest.monday => liftTrend(
      first.best,
      latest.best,
      isBodyweight: isBodyweight,
    ),
    _ => null,
  };

  /// A monté depuis la semaine 1 du bloc : ce que compte le bilan de bloc (E06-REQ-21.2).
  bool get wentUpInBlock => blockTrend == LiftTrend.up;
}

/// La progression d'un exercice d'après ses séries [sets], à la date [day], dans le bloc [block] de cette date.
/// [sets] : dans l'ordre où elles ont été faites, tous programmes et reprise PWA compris (E06-REQ-57.2). [isMaintain] :
/// son muscle est à maintenir aujourd'hui. null si aucune série ne compte.
LiftProgress? liftProgress(
  Iterable<LiftSet> sets, {
  required DateTime day,
  BlockPosition? block,
  bool isMaintain = false,
}) {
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
  final counts = <DateTime, int>{};
  final weeks = [
    for (final MapEntry(key: monday, value: best) in _bestByWeek(
      kept,
      isBodyweight: isBodyweight,
      counts: counts,
    ).entries)
      if (training[monday] ?? best case final chosen)
        LiftWeek(
          monday: monday,
          best: chosen.set,
          bestAt: chosen.performedAt,
          bestSessionId: chosen.sessionId,
          sets: counts[monday]!,
          isDeload: !training.containsKey(monday),
        ),
  ]..sort((a, b) => a.monday.compareTo(b.monday));
  final inBlock = [
    if (block != null)
      for (final w in weeks)
        if (!w.isDeload && !w.monday.isBefore(block.start)) w,
  ];
  return LiftProgress(
    key: key,
    weeks: weeks,
    periodStart: DateTime(current.year, current.month, current.day - 7 * liftPeriodWeeks),
    isMaintain: isMaintain,
    blockFirst: inBlock.isNotEmpty && inBlock.first.monday == block!.start ? inBlock.first : null,
    blockLatest: inBlock.lastOrNull,
    excludedSets: counted.length - kept.length,
  );
}

/// Meilleure série de chaque semaine (lundi 00:00 local) selon `compareLiftSets` ; à égalité, la première notée.
/// [counts] reçoit, s'il est donné, le nombre de séries de chaque semaine.
Map<DateTime, LiftSet> _bestByWeek(Iterable<LiftSet> sets, {required bool isBodyweight, Map<DateTime, int>? counts}) {
  final best = <DateTime, LiftSet>{};
  for (final s in sets) {
    final week = weekStart(s.performedAt);
    counts?.update(week, (n) => n + 1, ifAbsent: () => 1);
    final known = best[week];
    if (known == null || compareLiftSets(s.set, known.set, isBodyweight: isBodyweight) > 0) best[week] = s;
  }
  return best;
}

/// Une barre de l'écran d'un exercice (E06-REQ-14.2, 48) : une semaine, faite ou non, et ses repères.
class LiftBar {
  const LiftBar({
    required this.monday,
    this.week,
    this.height = 0,
    this.isCurrent = false,
    this.isBest = false,
    this.isBlockStart = false,
    this.programId,
  });

  final DateTime monday;

  /// Sa meilleure série ; null : un trou, aucune série de l'exercice cette semaine (E06-REQ-48.2).
  final LiftWeek? week;

  /// Hauteur, de 0 à 1 : son score sur le plus haut de ses semaines (AD-14). 0 pour un trou.
  final double height;

  /// La semaine en cours : « Now ».
  final bool isCurrent;

  /// La meilleure semaine de tout l'historique hors deload, la première à égalité : « Best ».
  final bool isBest;

  /// Un nouveau bloc commence cette semaine : un trait plein avant la barre (E06-REQ-48.1).
  final bool isBlockStart;

  /// Un nouveau programme commence cette semaine : un trait pointillé et son nom (E06-REQ-48.3) ; null sinon.
  final String? programId;

  bool get isGap => week == null;
  bool get isDeload => week?.isDeload ?? false;
}

/// Les barres de [progress] : une par lundi, de sa première semaine à celle de [day] (E06-REQ-14.2, 50.2). Un bloc de
/// [blocks] ou un programme de [programStarts] (voir [programBoundaries]) qui commence à la première barre n'a pas de
/// trait : rien n'est avant elle.
List<LiftBar> liftBars(
  LiftProgress progress, {
  required DateTime day,
  Iterable<TrainingBlock> blocks = const [],
  Map<DateTime, String> programStarts = const {},
}) {
  final isBodyweight = progress.isBodyweight;
  // « Best » : la meilleure semaine hors deload ; toutes seulement si l'exercice n'a que des deloads.
  final candidates = progress.weeks.where((w) => !w.isDeload).toList();
  LiftWeek? best;
  for (final w in candidates.isEmpty ? progress.weeks : candidates) {
    if (best == null || compareLiftSets(w.best, best.best, isBodyweight: isBodyweight) > 0) best = w;
  }
  // Les hauteurs se mesurent au plus haut score de toutes les semaines, deloads compris : aucune ne dépasse 1.
  var top = 0.0;
  for (final w in progress.weeks) {
    final score = liftScore(w.best, isBodyweight: isBodyweight);
    if (score > top) top = score;
  }
  final byMonday = {for (final w in progress.weeks) w.monday: w};
  final current = weekStart(day), first = progress.weeks.first.monday;
  // Le bloc de chaque semaine, relu seulement quand il peut changer : à la fin du bloc en cours, ou quand un bloc
  // enregistré commence (O6.2 : une centaine de semaines par exercice).
  final recorded = {for (final b in blocks) weekStart(b.startWeek)};
  BlockPosition? position;
  final bars = <LiftBar>[];
  for (var monday = first; !monday.isAfter(current); monday = DateTime(monday.year, monday.month, monday.day + 7)) {
    if (position == null || !monday.isBefore(position.nextStart) || recorded.contains(monday)) {
      position = blockAt(blocks, monday);
    }
    final week = byMonday[monday];
    bars.add(
      LiftBar(
        monday: monday,
        week: week,
        height: week == null ? 0 : (top <= 0 ? 1 : liftScore(week.best, isBodyweight: isBodyweight) / top),
        isCurrent: monday == current,
        isBest: identical(week, best),
        isBlockStart: monday != first && position?.start == monday,
        programId: monday == first ? null : programStarts[monday],
      ),
    );
  }
  return bars;
}

/// Le lundi où chaque nouveau programme commence (E06-REQ-48.3, 48.4) : les séances faites dans l'ordre, une séance au
/// programme non nul différent du dernier connu ouvre une frontière à son lundi. Une séance sans programme (libre, ou
/// d'avant la copie) ne crée ni ne casse rien ; le tout premier programme n'est pas une frontière. Deux changements dans
/// une semaine : le dernier, et aucune frontière s'il ramène le programme en place avant la semaine (A → B → A).
Map<DateTime, String> programBoundaries(Iterable<({DateTime startedAt, String? programId})> sessions) {
  final ordered = [...sessions]..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  final starts = <DateTime, String>{};
  String? known, beforeWeek;
  DateTime? week;
  for (final s in ordered) {
    final monday = weekStart(s.startedAt);
    if (monday != week) (week, beforeWeek) = (monday, known);
    final program = s.programId;
    if (program == null || program == known) continue;
    if (known != null) {
      if (program == beforeWeek) {
        starts.remove(monday);
      } else {
        starts[monday] = program;
      }
    }
    known = program;
  }
  return starts;
}
