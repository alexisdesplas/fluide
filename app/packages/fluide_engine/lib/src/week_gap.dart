// Semaine qui s'adapte (E04, story 1) : ce qui manque à chaque muscle pour atteindre sa cible, les séances qui restent
// dans la semaine et la séance type qui comble le plus de retard ; et la mesure de la semaine (OKR-2).
// Les séries faites viennent du compteur de volume (`weeklyVolume`, AD-4) et la date est reçue (AD-5).

import 'dart:math' as math;

import 'enums.dart';
import 'week.dart';

/// Un muscle face à sa cible de la semaine : séries comptées et séries qui manquent (E04-REQ-01).
class MuscleGap {
  const MuscleGap({required this.muscle, required this.target, required this.done});

  final Muscle muscle;

  /// Cible de séries de la semaine, au moins 1.
  final int target;

  /// Séries comptées dans la semaine, formats compris.
  final int done;

  /// Séries qui manquent pour atteindre la cible ; 0 si elle est atteinte ou dépassée.
  int get missing => math.max(0, target - done);
  bool get isLate => missing > 0;

  /// Retard sur la cible, de 0 (atteinte) à 1 (rien de fait).
  double get lag => missing / target;

  @override
  String toString() => 'MuscleGap(${muscle.key} $done/$target)';
}

/// Chaque muscle suivi qui a une cible, le plus en retard d'abord, en part de sa cible (E04-REQ-01, 04).
/// À retard égal : le plus de séries manquantes, puis l'ordre de la matrice. Les muscles qui ont atteint leur cible
/// finissent par celui qui l'a le plus dépassée, en part de sa cible (E06-REQ-12). [done] : les séries comptées de la
/// semaine.
List<MuscleGap> muscleGaps({required Map<Muscle, int> targets, required Map<Muscle, int> done}) {
  final gaps = [
    for (final m in Muscle.tracked)
      if ((targets[m] ?? 0) > 0) MuscleGap(muscle: m, target: targets[m]!, done: done[m] ?? 0),
  ];
  return gaps..sort((a, b) {
    // Comparaison des fractions en entiers : 6/12 et 4/8 sont vraiment à égalité.
    final byLag = (b.missing * a.target).compareTo(a.missing * b.target);
    if (byLag != 0) return byLag;
    final byMissing = b.missing.compareTo(a.missing);
    if (byMissing != 0) return byMissing;
    final byExtra = a.isLate ? 0 : (a.done * b.target).compareTo(b.done * a.target);
    return byExtra != 0 ? byExtra : a.muscle.index.compareTo(b.muscle.index);
  });
}

/// Séances qui restent dans la semaine de [day] : prévues moins faites, au plus une par jour restant (E04-REQ-03).
/// [day] compte comme un jour restant, sauf si une séance y a déjà été faite. [sessions] : l'heure de chaque séance
/// faite ; celles des autres semaines sont ignorées.
int remainingSessions({required int planned, required Iterable<DateTime> sessions, required DateTime day}) {
  final done = sessions.where((s) => isSameWeek(s, day)).length;
  return math.max(0, math.min(planned - done, trainingDaysLeft(sessions: sessions, day: day)));
}

/// Jours de la semaine de [day] où une séance peut encore se faire, [day] compris s'il n'en a pas déjà une.
/// 0 : dimanche, séance faite ; la prochaine est pour la semaine suivante.
int trainingDaysLeft({required Iterable<DateTime> sessions, required DateTime day}) =>
    DateTime.sunday - day.toLocal().weekday + (sessions.any((s) => isSameDay(s, day)) ? 0 : 1);

/// Séries d'un muscle à faire à la prochaine séance : [missing] réparti à parts égales sur les [remaining] séances qui
/// restent, arrondi au-dessus (E04-REQ-05). Recalculée à chaque séance, la part ne laisse pas de reste à la dernière.
/// Aucune séance ne reste : 0.
int setsPerSession(int missing, int remaining) => remaining <= 0 || missing <= 0 ? 0 : (missing / remaining).ceil();

/// Ce qu'une séance type ferait : ses séries comptées par muscle, et la dernière fois qu'elle a été faite.
class TemplateVolume {
  const TemplateVolume({required this.id, required this.sets, this.lastDoneAt});

  final String id;

  /// Séries comptées par muscle (`volumeOf`).
  final Map<Muscle, int> sets;

  /// null : jamais faite.
  final DateTime? lastDoneAt;
}

/// La séance type du jour et pourquoi.
class SessionProposal {
  const SessionProposal({required this.templateId, required this.coveredSets, required this.lateMuscles});

  final String templateId;

  /// Séries manquantes que la séance couvre.
  final int coveredSets;

  /// Les muscles en retard qu'elle travaille, le plus en retard d'abord ; vide si elle n'en rattrape aucun.
  final List<MuscleGap> lateMuscles;
}

/// La séance type qui couvre le plus de volume manquant (E04-REQ-06.1) : pour chaque muscle, ses séries, sans dépasser
/// ce qui manque. À égalité, la moins récemment faite, une séance jamais faite d'abord (E04-REQ-06.2), puis l'ordre de
/// [templates]. [gaps] : ceux de [muscleGaps], dans leur ordre. null sans séance type.
SessionProposal? proposeSession(List<TemplateVolume> templates, List<MuscleGap> gaps) {
  int covered(TemplateVolume t) => gaps.fold(0, (sum, g) => sum + math.min(t.sets[g.muscle] ?? 0, g.missing));
  bool olderThan(TemplateVolume a, TemplateVolume b) => switch ((a.lastDoneAt, b.lastDoneAt)) {
    (_, null) => false,
    (null, _) => true,
    (final a?, final b?) => a.isBefore(b),
  };

  TemplateVolume? best;
  var bestCovered = -1;
  for (final t in templates) {
    final sets = covered(t);
    if (best == null || sets > bestCovered || (sets == bestCovered && olderThan(t, best))) {
      best = t;
      bestCovered = sets;
    }
  }
  if (best == null) return null;
  return SessionProposal(
    templateId: best.id,
    coveredSets: bestCovered,
    lateMuscles: [
      for (final g in gaps)
        if (g.isLate && (best.sets[g.muscle] ?? 0) > 0) g,
    ],
  );
}

/// Objectif Fluide de la semaine, de 0 à 1 : séries faites sur séries cibles, chaque muscle plafonné à sa cible, pour
/// qu'un muscle en trop ne compense pas un muscle en retard (E04-REQ-19, `weeklyGoal` de js/store.js).
/// null sans aucune cible.
double? fluideGoal(Iterable<MuscleGap> gaps) {
  final sets = fluideGoalSets(gaps);
  return sets.target == 0 ? null : sets.done / sets.target;
}

/// Séries de l'objectif Fluide (E06-REQ-11) : faites, chaque muscle plafonné à sa cible, et cibles.
({int done, int target}) fluideGoalSets(Iterable<MuscleGap> gaps) {
  var done = 0, target = 0;
  for (final g in gaps) {
    done += g.target - g.missing;
    target += g.target;
  }
  return (done: done, target: target);
}

/// Le seul pourcentage de l'objectif atteint (AD-16, E06-REQ-39.1, 39.2) : [done] séries faites sur [target] séries
/// cibles, arrondi vers le bas. 100 seulement si tout est fait : une série qui manque se voit. null sans cible.
int? goalPercentOf(int done, int target) => target <= 0 ? null : math.min(done, target) * 100 ~/ target;

/// Une part de 0 à 1 en pour cent entier, arrondie vers le bas comme [goalPercentOf] : la mesure d'une semaine d'avant
/// le schéma 13, qui n'a gardé que la part, et les moyennes du bilan. 100 seulement si elle est atteinte.
int goalPercent(double goal) => goal >= 1 ? 100 : math.min(99, (goal * 100 + 1e-9).floor());

/// Toutes les séances prévues de la semaine sont-elles faites ? (E04-REQ-19, OKR-2)
bool isWeekComplete({required int planned, required int done}) => done >= planned;
