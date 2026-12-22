// La semaine en cours face à ses cibles (E04) : ce qui manque à chaque muscle, les séances qui restent et la séance
// type proposée. Les calculs viennent du moteur (AD-3) ; la story 4.2 y lira la part de chaque séance.

import 'package:fluide_engine/fluide_engine.dart';

class WeekOverview {
  const WeekOverview({
    required this.gaps,
    required this.plannedSessions,
    required this.doneSessions,
    required this.remainingSessions,
    required this.isDoneToday,
    this.isWeekOver = false,
    this.proposal,
    this.block,
  });

  /// Chaque muscle qui a une cible, le plus en retard d'abord ; pendant un deload, la moitié de sa cible.
  final List<MuscleGap> gaps;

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

  /// La séance type à faire ; null sans séance type à lancer.
  final SessionProposal? proposal;

  /// La semaine dans son bloc (E06) ; null avant tout bloc.
  final BlockPosition? block;

  /// Semaine de deload : une séance lancée fait la moitié des séries (E06-REQ-05).
  bool get isDeload => block?.isDeload ?? false;

  /// Séries du muscle de [gap] à faire à la prochaine séance (E04-REQ-05).
  int setsPerSessionOf(MuscleGap gap) => setsPerSession(gap.missing, remainingSessions);
}
