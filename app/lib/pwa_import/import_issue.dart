// Ce que l'import ne reprend pas, avec sa raison (INV-4, E01-REQ-17). Le texte affiché vient de l10n/en.dart.

enum ImportIssueKind {
  /// Exercice sans équivalent dans le catalogue (créé dans la PWA, ou absent du catalogue v1).
  unknownExercise,

  /// Donnée illisible : charge, reps, date de séance…
  unreadable,

  /// Donnée de la PWA qui n'a pas encore de place dans la v1.
  notImported,

  /// Bloc de la PWA arrêté avant sa semaine de deload : il n'est pas un bloc passé (E06-REQ-71.2).
  stoppedBlock,
}

/// Ce qui est illisible.
enum UnreadableField {
  /// Charge d'une série de l'historique : la série est rejetée.
  setWeight,

  /// Reps d'une série de l'historique : la série est rejetée.
  setReps,

  /// RPE d'une série : la série est gardée sans RPE.
  setRpe,

  /// Charge de référence d'un exercice de séance type : l'exercice est gardé sans charge.
  itemWeight,

  /// Format d'un exercice de séance type ou de séance : l'exercice est rejeté.
  format,

  /// Date d'une séance : la séance est rejetée entière.
  sessionDate,

  /// Exercice cité par son identifiant mais absent de la liste des exercices de l'export.
  exerciseReference,

  /// Réglage d'un muscle (muscle, statut, cible ou objectif).
  muscleSetting,

  /// Réglage d'un lieu (matériel ou charges) : le défaut de la PWA est pris.
  place,

  /// Matériel d'un exercice du catalogue : celui du catalogue est pris.
  equipment,

  /// Muscle ou matériel d'un circuit : le défaut est pris (épaules, barre).
  circuitSetting,

  /// Lieu d'une séance : la salle est prise.
  sessionPlace,

  /// Ressenti d'une séance : la séance est gardée sans ressenti.
  sessionFeeling,

  /// Exercice de l'export qui n'est pas un objet lisible : rejeté.
  exercise,

  /// Séance type qui n'est pas un objet lisible : rejetée.
  template,

  /// Exercice de séance type qui n'est pas un objet lisible : rejeté.
  templateItem,

  /// Superset de séance type de plus de trois exercices : ceux au-delà du troisième en sortent (E07-REQ-17).
  supersetSize,

  /// Exercice d'une séance passée qui n'est pas un objet lisible : rejeté.
  sessionEntry,

  /// Série qui n'est pas un objet lisible : rejetée.
  workoutSet,

  /// Bloc (`cycle`, `cycles[]`) sans départ ou sans durée lisible : il n'est pas repris.
  block,
}

/// Données de la PWA hors v1 pour l'instant (décision d'Alexis, 2026-12-21), une ligne par catégorie.
enum NotImportedCategory {
  dailyHabits,
  ropePlan,
  returnAfterBreak,
  activeWorkout,
  recentExercises,
  profile,
  lastPlace,
  exerciseNotes,
  programOrigin,
  suggestedLoads,
}

class ImportIssue {
  const ImportIssue.unknownExercise({
    required this.subject,
    required this.templateItemCount,
    required this.sessionCount,
  }) : kind = ImportIssueKind.unknownExercise,
       count = templateItemCount + sessionCount,
       field = null,
       category = null,
       date = null;

  const ImportIssue.unreadable({required UnreadableField this.field, required this.subject, required this.count})
    : kind = ImportIssueKind.unreadable,
      templateItemCount = 0,
      sessionCount = 0,
      category = null,
      date = null;

  const ImportIssue.notImported({required NotImportedCategory this.category, required this.count})
    : kind = ImportIssueKind.notImported,
      subject = '',
      templateItemCount = 0,
      sessionCount = 0,
      field = null,
      date = null;

  const ImportIssue.stoppedBlock({required DateTime start})
    : kind = ImportIssueKind.stoppedBlock,
      date = start,
      subject = '',
      count = 1,
      templateItemCount = 0,
      sessionCount = 0,
      field = null,
      category = null;

  final ImportIssueKind kind;

  /// Nom de l'exercice ou de la séance concernés, tel que la PWA l'affichait. Vide pour une catégorie.
  final String subject;

  /// Nombre d'occurrences rejetées (séries, séances, jours…).
  final int count;

  /// Exercice inconnu : nombre d'exercices de séances types et de séances passées qui le citaient.
  final int templateItemCount;
  final int sessionCount;

  final UnreadableField? field;
  final NotImportedCategory? category;

  /// Bloc arrêté : le lundi de son départ.
  final DateTime? date;

  @override
  String toString() => 'ImportIssue(${kind.name}, ${field?.name ?? category?.name ?? ''} "$subject" × $count)';
}
