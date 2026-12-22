// La séance à lancer, comparée à ce que la semaine demande (E04, story 2) : telle que prévue et, s'il y a lieu, adaptée.

import 'package:fluide_engine/fluide_engine.dart';

import 'program_overview.dart';

class SessionPlan {
  const SessionPlan({
    required this.planned,
    this.adapted,
    this.changes = const [],
    required this.remainingSessions,
    this.minutesPerSession,
    this.isDeload = false,
  });

  /// La séance type, telle quelle, entière même pendant un deload.
  final TemplateOverview planned;

  /// La même, adaptée à la semaine ; null s'il n'y a rien à adapter. Entière elle aussi : c'est elle que reçoit le
  /// lancement, qui la divise une seule fois pendant un deload (E06-REQ-09).
  final TemplateOverview? adapted;

  /// Ce que [adapted] change, dans l'ordre où le montrer, avec les séries que la séance fera ; vide sans adaptation.
  final List<SessionChange> changes;

  /// Séances qui restent dans la semaine, celle-ci comprise.
  final int remainingSessions;

  /// Temps par séance de Ta semaine ; null sans Ta semaine.
  final int? minutesPerSession;

  /// Semaine de deload : la séance lancée a la moitié des séries (E06-REQ-05).
  final bool isDeload;

  /// [template], [planned] ou [adapted], avec les séries que son lancement copiera : la version à montrer.
  TemplateOverview asLaunched(TemplateOverview template) => isDeload ? template.inDeload() : template;

  /// La dernière séance de la semaine.
  bool get isLastSession => remainingSessions == 1;

  /// Des séries partent pour tenir le temps (E04-REQ-12.2).
  bool get hasRemovedSets => changes.any((c) => c.setsDelta < 0);

  /// Exercices de la séance type que l'adaptation laisse tels quels.
  int get unchangedCount => planned.items.length - changes.where((c) => !c.isAdded).length;
}

/// Un exercice que la séance adaptée ajoute, allonge ou raccourcit.
class SessionChange {
  const SessionChange({
    required this.item,
    required this.plannedSets,
    required this.gap,
    required this.isLeastLate,
    this.originTemplateName,
  });

  /// L'exercice avec ses séries du jour.
  final TemplateItemOverview item;

  /// Séries sans l'adaptation ; 0 pour un exercice ajouté.
  final int plannedSets;

  /// Son muscle face à la cible de la semaine (E04-REQ-14.1).
  final MuscleGap gap;

  /// Aucun muscle de la séance n'est moins en retard que le sien.
  final bool isLeastLate;

  /// La séance type d'où vient un exercice ajouté ; null pour un exercice déjà prévu.
  final String? originTemplateName;

  bool get isAdded => originTemplateName != null;
  int get setsDelta => item.plannedSets - plannedSets;
}
