import 'package:fluide_engine/fluide_engine.dart';

abstract final class Routes {
  /// Aujourd'hui, onglet du centre ; une séance en cours s'ouvre à sa place (E02-REQ-52.2).
  static const home = '/';

  /// Progress, onglet de gauche ; ses exercices et la courbe de chacun s'ouvrent en plein écran (E06, story 2).
  static const progress = '/progress';
  static const progressLifts = '/progress/lifts';
  static String progressLift(String exerciseId) => '$progressLifts/${Uri.encodeComponent(exerciseId)}';

  /// Un muscle ouvert depuis Progress ou ses exercices : sa semaine, ses semaines passées, ses exercices (E06-REQ-52).
  static String progressMuscle(Muscle muscle) => '$progress/muscles/${muscle.key}';

  /// Les 9 badges, puis le détail de l'un d'eux (E06-REQ-63.3, 63.4).
  static const progressBadges = '/progress/badges';
  static String progressBadge(BadgeFamily family) => '$progressBadges/${family.name}';

  /// Le calendrier complet, par mois (E06-REQ-32.4).
  static const progressCalendar = '/progress/calendar';

  /// Une séance passée, rouverte depuis le calendrier (E06-REQ-40), puis l'écran qui corrige une de ses séries
  /// (E06-REQ-41.1).
  static String pastWorkout(String sessionId) => '$progressCalendar/workouts/${Uri.encodeComponent(sessionId)}';
  static String pastSet(String sessionId, String setId) =>
      '${pastWorkout(sessionId)}/sets/${Uri.encodeComponent(setId)}';

  /// Les autres séances types, en plein écran (E02-REQ-51).
  static const change = '/change';

  /// « Ce qui change » dans une séance type avant de la lancer (E04-REQ-13).
  static const sessionChangesPattern = '/templates/:templateId/changes';
  static String sessionChanges(String templateId) => '/templates/${Uri.encodeComponent(templateId)}/changes';

  /// Le bilan de bloc, puis les ajustements qu'il propose, en plein écran (E06, story 3).
  static const blockReview = '/block-review';
  static const blockReviewAdjustments = '/block-review/adjustments';
  static const pwaImport = '/import';

  /// Mes données : exporter, importer un fichier.
  static const data = '/data';

  /// L'écran de séance : toute la séance en cours s'y mène (E02-REQ-02).
  static const workout = '/workout';

  /// Réglages, puis les mouvements à faire progresser et le choix d'un mouvement (E03, story 3.3).
  static const focus = '/settings/focus';
  static const focusPick = '/settings/focus/pick';

  /// L'import, avec le sélecteur de fichiers ouvert d'entrée.
  static const pwaImportAndPick = '/import?pick=1';

  /// Réglages, onglet de droite : Mon programme, À faire progresser, Mes lieux et Mes données (E02-REQ-52.3).
  static const settings = '/settings';
  static const places = '/settings/places';

  /// Écran dédié d'un lieu (chez moi ou street : la salle ne se décrit pas).
  static String place(PlaceKind kind) => '$places/${kind.key}';

  /// Premier lancement sans données : créer son programme ou importer.
  static const welcome = '/welcome';

  // Mise en route complète (un ViewModel pour tout le parcours), sous ce préfixe.
  static const onboarding = '/onboarding/';
  static const onboardingWeek = '/onboarding/week';
  static const onboardingGoal = '/onboarding/goal';
  static const onboardingPhysique = '/onboarding/physique';
  static const onboardingPoints = '/onboarding/points';
  static const onboardingMuscleGoals = '/onboarding/muscle-goals';
  static const onboardingProgram = '/onboarding/program';

  // Regénération du programme (mêmes écrans, préremplis avec les réglages en base) : hors de la redirection
  // de la mise en route, qui ne vaut que pour une app vide.
  static const regenerateWeek = '/program/edit/week';
  static const regenerateGoal = '/program/edit/goal';
  static const regeneratePhysique = '/program/edit/physique';
  static const regeneratePoints = '/program/edit/points';
  static const regenerateMuscleGoals = '/program/edit/muscle-goals';
  static const regenerateProgram = '/program/edit/program';

  /// Changer l'exercice d'une ligne de séance type.
  static const replaceExercisePattern = '/program/items/:itemId/replace';
  static String replaceExercise(String itemId) => '/program/items/${Uri.encodeComponent(itemId)}/replace';

  // Après un import PWA : objectif global et physique visé seulement.
  static const profileGoal = '/profile/goal';
  static const profilePhysique = '/profile/physique';
}
