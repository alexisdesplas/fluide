// La semaine en cours face à ses cibles (E04) : ce qui manque à chaque muscle, les séances qui restent et la séance
// type proposée. Les calculs viennent du moteur (AD-3) ; l'adaptation au lancement (`SessionPlan`) y lit la suite.

import 'package:fluide_engine/fluide_engine.dart';

class WeekOverview {
  const WeekOverview({
    required this.gaps,
    this.goal,
    this.isPerfect = false,
    required this.plannedSessions,
    required this.doneSessions,
    required this.remainingSessions,
    required this.isDoneToday,
    this.isWeekOver = false,
    this.minutesPerSession,
    this.proposal,
    this.block,
    this.lastDoneAt = const {},
    this.goals = const {},
  });

  /// Chaque muscle qui a une cible, le plus en retard d'abord ; pendant un deload, la moitié de sa cible.
  final List<MuscleGap> gaps;

  /// L'objectif atteint de la semaine (AD-16, E06-REQ-39.3) : séries faites, chaque muscle plafonné à sa cible, et
  /// séries cibles. Today et Progress affichent ce seul champ, en pour cent par `goalPercentOf`. null sans cible.
  final ({int done, int target})? goal;

  /// Semaine parfaite jusqu'ici (E06-REQ-34.1) : son volume gardé atteint 90 % des cibles. Ne sert qu'au calendrier ;
  /// l'objectif affiché reste [goal].
  final bool isPerfect;

  /// Séances prévues de la semaine ; null sans Ta semaine.
  final int? plannedSessions;

  /// Séances faites dans la semaine, avec au moins une série notée.
  final int doneSessions;

  /// Séances qui restent, au plus une par jour restant.
  final int remainingSessions;

  /// Une séance est déjà faite aujourd'hui.
  final bool isDoneToday;

  /// Plus aucun jour d'entraînement cette semaine (dimanche, séance faite) : rien n'est proposé avant lundi
  /// (E04-REQ-06.3).
  final bool isWeekOver;

  /// Temps par séance de Ta semaine ; null sans Ta semaine.
  final int? minutesPerSession;

  /// La séance type à faire ; null sans séance type à lancer.
  final SessionProposal? proposal;

  /// La semaine dans son bloc (E06) ; null avant tout bloc.
  final BlockPosition? block;

  /// Dernière fois que chaque séance type du programme en cours a été faite ; absente : jamais.
  final Map<String, DateTime> lastDoneAt;

  /// Objectif de chaque muscle réglé dans les Réglages Fluide ; absent : hypertrophie. La maison en tire son format
  /// (E07-REQ-34.6).
  final Map<Muscle, TrainingGoal> goals;

  /// Semaine de deload : une séance lancée fait la moitié des séries (E06-REQ-05).
  bool get isDeload => block?.isDeload ?? false;

  /// Séries du muscle de [gap] à faire à la prochaine séance (E04-REQ-05).
  int setsPerSessionOf(MuscleGap gap) => setsPerSession(gap.missing, remainingSessions);
}
