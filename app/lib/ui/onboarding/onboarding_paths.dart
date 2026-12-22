// Chemins des écrans du parcours selon le mode : mise en route, profil après un import, regénération.

import '../../app/routes.dart';
import 'onboarding_view_model.dart';

typedef OnboardingPaths = ({
  String week,
  String goal,
  String physique,
  String points,
  String muscleGoals,
  String program,
});

const _full = (
  week: Routes.onboardingWeek,
  goal: Routes.onboardingGoal,
  physique: Routes.onboardingPhysique,
  points: Routes.onboardingPoints,
  muscleGoals: Routes.onboardingMuscleGoals,
  program: Routes.onboardingProgram,
);

extension OnboardingModePaths on OnboardingMode {
  OnboardingPaths get paths => switch (this) {
    OnboardingMode.full => _full,
    // Seuls l'objectif et le physique existent dans ce mode ; « Enregistrer » ramène à l'accueil.
    OnboardingMode.profileOnly => (
      week: _full.week,
      goal: Routes.profileGoal,
      physique: Routes.profilePhysique,
      points: _full.points,
      muscleGoals: _full.muscleGoals,
      program: _full.program,
    ),
    OnboardingMode.regenerate => (
      week: Routes.regenerateWeek,
      goal: Routes.regenerateGoal,
      physique: Routes.regeneratePhysique,
      points: Routes.regeneratePoints,
      muscleGoals: Routes.regenerateMuscleGoals,
      program: Routes.regenerateProgram,
    ),
  };
}
