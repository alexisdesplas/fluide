// La séance à lancer, comparée à ce que la semaine demande (E04, story 2), puis au lieu du jour (E05, story 2) : telle
// que prévue et, s'il y a lieu, adaptée. Le lieu s'applique aux deux versions : le matériel qui manque manque aux deux.
// Le format proposé (E07, story 4) vient en dernier, sur la version suggérée seulement.

import 'package:fluide_engine/fluide_engine.dart';

import 'place_adaptation.dart';
import 'program_overview.dart';

class SessionPlan {
  const SessionPlan({
    required this.plannedAtPlace,
    this.adaptedAtPlace,
    this.changes = const [],
    required this.remainingSessions,
    this.minutesPerSession,
    this.isDeload = false,
    this.format,
    this.formatted,
  });

  /// La séance type au lieu du jour ; inchangée à la salle.
  final PlaceAdaptation plannedAtPlace;

  /// La même, adaptée à la semaine puis au lieu ; null s'il n'y a rien à adapter à la semaine.
  final PlaceAdaptation? adaptedAtPlace;

  /// La séance type, telle quelle, entière même pendant un deload.
  TemplateOverview get planned => plannedAtPlace.planned;

  /// La version « As planned » : la séance type, avec ce que le lieu change. Entière elle aussi.
  TemplateOverview get asPlanned => plannedAtPlace.adapted;

  /// La version « Suggested » : adaptée à la semaine, au lieu, puis dans le format proposé ; null sans adaptation ni
  /// format. Entière elle aussi : c'est elle que reçoit le lancement, qui la divise une seule fois pendant un deload
  /// (E06-REQ-09).
  TemplateOverview? get adapted => formatted ?? adaptedAtPlace?.adapted;

  /// Le format proposé, dans la même proposition que la semaine et le lieu, après eux (E07-REQ-22.2, 32.1) ; null sans
  /// format.
  final SessionFormat? format;

  /// La version suggérée dans le format proposé ; null sans [format].
  final TemplateOverview? formatted;

  /// Où la séance se fait.
  PlaceKind get place => plannedAtPlace.place;

  /// Ce que la semaine change dans [adapted], dans l'ordre où le montrer, avec les séries que la séance fera ; vide
  /// sans adaptation.
  final List<SessionChange> changes;

  /// Séances qui restent dans la semaine, celle-ci comprise.
  final int remainingSessions;

  /// Temps par séance de Ta semaine ; null sans Ta semaine.
  final int? minutesPerSession;

  /// Semaine de deload : la séance lancée a la moitié des séries (E06-REQ-05).
  final bool isDeload;

  /// La semaine ou le lieu change la séance : à voir avant de la lancer (E04-REQ-13.1, E05-REQ-06.2).
  bool get needsReview => adapted != null || plannedAtPlace.isChanged;

  /// Aucun exercice de la séance type ne se fait au lieu du jour (E05-REQ-13).
  bool get isNothingFeasible => plannedAtPlace.isNothingFeasible;

  /// [template] avec les séries que son lancement copiera : la version à montrer.
  TemplateOverview asLaunched(TemplateOverview template) => isDeload ? template.inDeload() : template;

  /// La dernière séance de la semaine.
  bool get isLastSession => remainingSessions == 1;

  /// Des séries partent pour tenir le temps (E04-REQ-12.2).
  bool get hasRemovedSets => changes.any((c) => c.setsDelta < 0);

  /// Exercices de la séance type que la version suggérée, ou prévue, laisse tels quels.
  int unchangedCount({required bool isSuggested}) {
    final changedIds = {
      ...(isSuggested ? adaptedAtPlace ?? plannedAtPlace : plannedAtPlace).changedIds,
      if (isSuggested)
        for (final c in changes) c.item.id,
      if (isSuggested) ...?format?.ids,
    };
    return planned.items.where((i) => !changedIds.contains(i.id)).length;
  }
}

/// Un exercice que la séance adaptée ajoute, allonge ou raccourcit.
class SessionChange {
  const SessionChange({required this.item, required this.plannedSets, required this.gap, this.originTemplateName});

  /// L'exercice avec ses séries du jour, tel que la semaine le demande, avant le lieu.
  final TemplateItemOverview item;

  /// Séries sans l'adaptation ; 0 pour un exercice ajouté.
  final int plannedSets;

  /// Son muscle face à la cible de la semaine (E04-REQ-14.1).
  final MuscleGap gap;

  /// La séance type d'où vient un exercice ajouté ; null pour un exercice déjà prévu.
  final String? originTemplateName;

  bool get isAdded => originTemplateName != null;
  int get setsDelta => item.plannedSets - plannedSets;
}

/// Le format proposé au lancement (E07-REQ-22) et les exercices qu'il transforme.
class SessionFormat {
  const SessionFormat({required this.proposal, required this.before});

  final FormatProposal proposal;

  /// Chaque exercice transformé, tel qu'avant le format, avec les séries que la séance fera.
  final Map<String, TemplateItemOverview> before;

  TrainingFormat get format => proposal.format;
  FormatReason get reason => proposal.reason;

  /// Les exercices transformés.
  Set<String> get ids => {for (final c in proposal.changed) c.id};
}
