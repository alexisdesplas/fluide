import 'package:fluide_engine/fluide_engine.dart';

abstract final class Routes {
  static const home = '/';
  static const pwaImport = '/import';

  /// Mes données : exporter, importer un fichier.
  static const data = '/data';

  /// L'écran de séance : toute la séance en cours s'y mène (E02-REQ-02).
  static const workout = '/workout';

  /// L'import, avec le sélecteur de fichiers ouvert d'entrée.
  static const pwaImportAndPick = '/import?pick=1';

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

  // Après un import PWA : objectif global et physique visé seulement.
  static const profileGoal = '/profile/goal';
  static const profilePhysique = '/profile/physique';
}
