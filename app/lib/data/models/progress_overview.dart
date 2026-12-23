// Ce que montre Progress (E06, stories 2 et 4) : la semaine face à ses cibles, l'objectif de chaque semaine du bloc, et
// la progression de chaque exercice. Les calculs viennent du moteur (AD-3).

import 'package:fluide_engine/fluide_engine.dart';

import 'week_overview.dart';

class ProgressOverview {
  const ProgressOverview({
    required this.day,
    required this.week,
    required this.blockWeeks,
    required this.focusLifts,
    required this.otherLifts,
  });

  /// La date de la lecture.
  final DateTime day;
  final WeekOverview week;

  /// Les 4 semaines du bloc puis son deload (E06-REQ-13) ; vide avant tout bloc.
  final List<BlockWeek> blockWeeks;

  /// Les mouvements à faire progresser, dans l'ordre du choix, même jamais faits (E06-REQ-15).
  final List<LiftOverview> focusLifts;

  /// Les autres exercices faits, le plus récent d'abord.
  final List<LiftOverview> otherLifts;

  /// Un exercice au moins a une progression à montrer.
  bool get hasLifts => otherLifts.isNotEmpty || focusLifts.any((l) => l.progress != null);

  /// Mouvements à faire progresser qui ont monté depuis la semaine 1 du bloc (tendance Up, AD-14).
  int get focusLiftsGoingUp => focusLifts.where((l) => l.hasProgressed).length;

  /// L'exercice [exerciseId] ; null s'il n'est ni fait ni choisi.
  LiftOverview? liftOf(String exerciseId) =>
      [...focusLifts, ...otherLifts].where((l) => l.exerciseId == exerciseId).firstOrNull;
}

/// Où en est une semaine du bloc.
enum BlockWeekStage {
  done,
  current,
  upcoming,

  /// Jamais faite : le deload a été avancé avant elle.
  skipped,
}

/// Une semaine du bloc et son objectif atteint.
class BlockWeek {
  const BlockWeek({required this.week, required this.stage, this.isDeload = false, this.goal, this.percent});

  /// Numéro dans le bloc, à partir de 1.
  final int week;
  final bool isDeload;
  final BlockWeekStage stage;

  /// Objectif atteint, de 0 à 1 ; null pour une semaine à venir ou sautée par un deload avancé, ou sans cible.
  final double? goal;

  /// Le même objectif en pour cent, arrondi vers le bas (AD-16) : celui de Today pour la semaine en cours. null avec
  /// [goal].
  final int? percent;
}

/// Un exercice et sa progression.
class LiftOverview {
  const LiftOverview({
    required this.exerciseId,
    required this.name,
    required this.muscle,
    required this.equipment,
    this.progress,
    this.curve,
  });

  final String exerciseId;
  final String name;
  final Muscle muscle;

  /// Le matériel de ses séries comparées (sa clé, AD-17) ; jamais fait : celui de l'exercice aujourd'hui.
  final Equipment equipment;

  /// null : aucune série qui compte.
  final LiftProgress? progress;
  final LiftCurve? curve;

  /// Il a monté depuis la semaine 1 du bloc : sa tendance est Up (E06-REQ-45, AD-14).
  bool get hasProgressed => progress?.hasProgressed ?? false;
}
