// Routes de l'app (go_router). Chaque écran reçoit son ViewModel, construit avec les dépôts injectés par provider.
// Progress, Aujourd'hui et Réglages sont trois onglets (E02-REQ-52.1, E06) ; chacun garde son état quand on passe à un
// autre. Tout le reste s'ouvre en plein écran, sans barre d'onglets : la séance, « Change », « Your lifts », Mes lieux,
// Mes données, la regénération.
// Aujourd'hui redirige selon l'état de départ : bienvenue sans programme, profil à compléter après un import, la séance
// si une séance est en cours (E02-REQ-52.2). La regénération et le changement d'exercice n'ont pas de redirection.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/catalogue/catalogue.dart';
import '../data/repositories/block_repository.dart';
import '../data/repositories/block_review_repository.dart';
import '../data/repositories/explanation_repository.dart';
import '../data/repositories/focus_repository.dart';
import '../data/repositories/import_repository.dart';
import '../data/repositories/place_adaptation_repository.dart';
import '../data/repositories/places_repository.dart';
import '../data/repositories/program_repository.dart';
import '../data/repositories/progress_repository.dart';
import '../data/repositories/session_plan_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/week_repository.dart';
import '../data/repositories/workout_repository.dart';
import '../data/services/file_sharer.dart';
import '../data/services/haptics.dart';
import '../data/services/json_file_picker.dart';
import '../data/services/rest_alarm.dart';
import '../data/services/screen_wake.dart';
import '../utils/clock.dart';
import '../utils/features.dart';
import '../ui/block_review/block_adjustments_screen.dart';
import '../ui/block_review/block_review_screen.dart';
import '../ui/block_review/block_review_view_model.dart';
import '../ui/data/data_screen.dart';
import '../ui/data/data_view_model.dart';
import '../ui/data_import/pwa_import_screen.dart';
import '../ui/data_import/pwa_import_view_model.dart';
import '../ui/core/tab_bar.dart';
import '../ui/home/change_screen.dart';
import '../ui/home/change_view_model.dart';
import '../ui/home/home_screen.dart';
import '../ui/home/home_view_model.dart';
import '../ui/home/session_changes_screen.dart';
import '../ui/home/session_changes_view_model.dart';
import '../l10n/en.dart';
import '../ui/past_workout/past_set_screen.dart';
import '../ui/past_workout/past_workout_screen.dart';
import '../ui/past_workout/past_workout_view_model.dart';
import '../ui/progress/badge_screen.dart';
import '../ui/progress/badges_screen.dart';
import '../ui/progress/calendar_screen.dart';
import '../ui/progress/lift_screen.dart';
import '../ui/progress/lifts_screen.dart';
import '../ui/progress/muscle_screen.dart';
import '../ui/progress/progress_screen.dart';
import '../ui/progress/progress_view_model.dart';
import '../ui/settings/focus_pick_screen.dart';
import '../ui/settings/focus_screen.dart';
import '../ui/settings/focus_view_model.dart';
import '../ui/places/place_screen.dart';
import '../ui/places/place_view_model.dart';
import '../ui/places/places_screen.dart';
import '../ui/places/places_view_model.dart';
import '../ui/settings/settings_screen.dart';
import '../ui/settings/settings_view_model.dart';
import '../ui/onboarding/global_goal_screen.dart';
import '../ui/onboarding/muscle_goals_screen.dart';
import '../ui/onboarding/muscle_points_screen.dart';
import '../ui/onboarding/onboarding_view_model.dart';
import '../ui/onboarding/physique_screen.dart';
import '../ui/onboarding/proposed_program_screen.dart';
import '../ui/onboarding/week_screen.dart';
import '../ui/onboarding/welcome_screen.dart';
import '../ui/replace_exercise/replace_exercise_screen.dart';
import '../ui/replace_exercise/replace_exercise_view_model.dart';
import '../ui/workout/workout_screen.dart';
import '../ui/workout/workout_view_model.dart';
import '../utils/result.dart';
import 'routes.dart';

/// [initialLocation] : l'écran de séance quand une séance est en cours au démarrage (E02-REQ-25).
GoRouter createRouter({
  required SettingsRepository settingsRepository,
  required WorkoutRepository workoutRepository,
  String initialLocation = Routes.home,
}) {
  final root = GlobalKey<NavigatorState>(debugLabel: 'root');
  return GoRouter(
    navigatorKey: root,
    initialLocation: initialLocation,
    redirect: (context, state) async {
      final path = state.uri.path;
      final creating = path == Routes.welcome || path.startsWith(Routes.onboarding);
      if (path != Routes.home && !creating) return null;
      final start = await settingsRepository.startState();
      // Bienvenue et mise en route complète seulement sans programme : après un import, elles écraseraient
      // le programme repris (INV-1, E01-REQ-03.2). L'accueil redirige ensuite vers le profil s'il manque.
      if (creating) return start is Ok<StartState> && start.value == StartState.empty ? null : Routes.home;
      final target = switch (start) {
        Ok(value: StartState.empty) => Routes.welcome,
        Ok(value: StartState.needsProfile) => Routes.profileGoal,
        // Lecture en échec : l'accueil affiche l'erreur, sans proposer de repartir de zéro.
        Ok(value: StartState.ready) || Error() => Routes.home,
      };
      // Une séance en cours s'ouvre avant Aujourd'hui, d'où qu'on y vienne (E02-REQ-52.2). Séance illisible ou
      // disparue : Aujourd'hui, sinon l'écran de séance y renverrait sans fin.
      if (target == Routes.home) {
        if (await workoutRepository.loadActive() case Ok(value: _?)) return Routes.workout;
      }
      return target == path ? null : target;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => TabShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.progress,
                builder: (context, state) => _progress((vm) => ProgressScreen(viewModel: vm)),
                routes: [
                  GoRoute(
                    path: 'calendar',
                    parentNavigatorKey: root,
                    builder: (context, state) => _progress((vm) => CalendarScreen(viewModel: vm)),
                    routes: [
                      GoRoute(
                        path: 'workouts/:sessionId',
                        parentNavigatorKey: root,
                        // Le libellé du retour : l'écran d'où la séance a été ouverte, le calendrier par défaut.
                        builder: (context, state) => _pastWorkout(
                          state.pathParameters['sessionId']!,
                          (vm) =>
                              PastWorkoutScreen(viewModel: vm, backLabel: state.extra as String? ?? En.calendarTitle),
                        ),
                        routes: [
                          GoRoute(
                            path: 'sets/:setId',
                            parentNavigatorKey: root,
                            builder: (context, state) => _pastWorkout(
                              state.pathParameters['sessionId']!,
                              setId: state.pathParameters['setId'],
                              (vm) => PastSetScreen(viewModel: vm),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'badges',
                    parentNavigatorKey: root,
                    builder: (context, state) => _progress((vm) => BadgesScreen(viewModel: vm)),
                    routes: [
                      GoRoute(
                        path: ':family',
                        parentNavigatorKey: root,
                        builder: (context, state) => _progress(
                          (vm) => BadgeScreen(
                            viewModel: vm,
                            // Une famille inconnue, ou Variety quand les lieux sont éteints (E05-REQ-30) : Streak.
                            family: switch (BadgeFamily.values.asNameMap()[state.pathParameters['family']]) {
                              final family? when placesEnabled || family != BadgeFamily.variety => family,
                              _ => BadgeFamily.streak,
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'lifts',
                    parentNavigatorKey: root,
                    builder: (context, state) =>
                        _progress((vm) => LiftsScreen(viewModel: vm, autofocus: state.extra == true)),
                    routes: [
                      GoRoute(
                        path: ':exerciseId',
                        parentNavigatorKey: root,
                        // Le libellé du retour : le muscle d'où l'exercice a été ouvert, la liste par défaut.
                        builder: (context, state) => _progress(
                          (vm) => LiftScreen(
                            viewModel: vm,
                            exerciseId: state.pathParameters['exerciseId']!,
                            backLabel: state.extra as String? ?? En.liftsTitle,
                          ),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'muscles/:muscle',
                    parentNavigatorKey: root,
                    // Le libellé du retour : l'écran d'où le muscle a été ouvert, Progress par défaut.
                    builder: (context, state) => _progress(
                      (vm) => MuscleScreen(
                        viewModel: vm,
                        muscle: Muscle.fromKey(state.pathParameters['muscle']),
                        backLabel: state.extra as String? ?? En.progressTitle,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => ChangeNotifierProvider(
                  create: (context) => HomeViewModel(
                    programRepository: context.read<ProgramRepository>(),
                    settingsRepository: context.read<SettingsRepository>(),
                    workoutRepository: context.read<WorkoutRepository>(),
                    weekRepository: context.read<WeekRepository>(),
                    blockRepository: context.read<BlockRepository>(),
                    blockReviewRepository: context.read<BlockReviewRepository>(),
                    explanationRepository: context.read<ExplanationRepository>(),
                    placesRepository: context.read<PlacesRepository>(),
                    adaptationRepository: context.read<PlaceAdaptationRepository>(),
                    sessionPlanRepository: context.read<SessionPlanRepository>(),
                    restAlarm: context.read<RestAlarm>(),
                    now: context.read<Now>(),
                  ),
                  child: Consumer<HomeViewModel>(builder: (context, vm, _) => HomeScreen(viewModel: vm)),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (context, state) => ChangeNotifierProvider(
                  create: (context) => SettingsViewModel(
                    programRepository: context.read<ProgramRepository>(),
                    focusRepository: context.read<FocusRepository>(),
                    placesRepository: context.read<PlacesRepository>(),
                  ),
                  child: Consumer<SettingsViewModel>(builder: (context, vm, _) => SettingsScreen(viewModel: vm)),
                ),
                routes: [
                  GoRoute(
                    path: 'places',
                    parentNavigatorKey: root,
                    builder: (context, state) => ChangeNotifierProvider(
                      create: (context) => PlacesViewModel(placesRepository: context.read<PlacesRepository>()),
                      child: Consumer<PlacesViewModel>(builder: (context, vm, _) => PlacesScreen(viewModel: vm)),
                    ),
                    routes: [
                      GoRoute(
                        path: ':kind',
                        parentNavigatorKey: root,
                        // La salle est complète et ne s'ouvre pas ; un lieu inconnu renvoie à la liste.
                        redirect: (context, state) => _editablePlace(state) == null ? Routes.places : null,
                        builder: (context, state) => ChangeNotifierProvider(
                          create: (context) => PlaceViewModel(
                            kind: _editablePlace(state)!,
                            placesRepository: context.read<PlacesRepository>(),
                          ),
                          child: Consumer<PlaceViewModel>(builder: (context, vm, _) => PlaceScreen(viewModel: vm)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.change,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => ChangeViewModel(
            programRepository: context.read<ProgramRepository>(),
            weekRepository: context.read<WeekRepository>(),
            workoutRepository: context.read<WorkoutRepository>(),
            sessionPlanRepository: context.read<SessionPlanRepository>(),
            restAlarm: context.read<RestAlarm>(),
          ),
          child: Consumer<ChangeViewModel>(builder: (context, vm, _) => ChangeScreen(viewModel: vm)),
        ),
      ),
      GoRoute(
        path: Routes.sessionChangesPattern,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => SessionChangesViewModel(
            templateId: state.pathParameters['templateId']!,
            sessionPlanRepository: context.read<SessionPlanRepository>(),
            workoutRepository: context.read<WorkoutRepository>(),
            explanationRepository: context.read<ExplanationRepository>(),
            restAlarm: context.read<RestAlarm>(),
          ),
          child: Consumer<SessionChangesViewModel>(builder: (context, vm, _) => SessionChangesScreen(viewModel: vm)),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) => ChangeNotifierProvider(
          create: (context) => BlockReviewViewModel(
            blockReviewRepository: context.read<BlockReviewRepository>(),
            explanationRepository: context.read<ExplanationRepository>(),
          ),
          child: Builder(
            builder: (context) => BlockReviewFlow(viewModel: context.read<BlockReviewViewModel>(), child: child),
          ),
        ),
        routes: [
          GoRoute(
            path: Routes.blockReview,
            builder: (context, state) => BlockReviewScreen(viewModel: context.read<BlockReviewViewModel>()),
          ),
          GoRoute(
            path: Routes.blockReviewAdjustments,
            builder: (context, state) => BlockAdjustmentsScreen(viewModel: context.read<BlockReviewViewModel>()),
          ),
        ],
      ),
      GoRoute(
        path: Routes.data,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => DataViewModel(
            importRepository: context.read<ImportRepository>(),
            fileSharer: context.read<FileSharer>(),
            workoutRepository: context.read<WorkoutRepository>(),
          ),
          child: Consumer<DataViewModel>(builder: (context, vm, _) => DataScreen(viewModel: vm)),
        ),
      ),
      GoRoute(path: Routes.welcome, builder: (context, state) => const WelcomeScreen()),
      GoRoute(
        path: Routes.pwaImport,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => PwaImportViewModel(
            importRepository: context.read<ImportRepository>(),
            programRepository: context.read<ProgramRepository>(),
            filePicker: context.read<JsonFilePicker>(),
          ),
          child: Consumer<PwaImportViewModel>(
            builder: (context, vm, _) =>
                PwaImportScreen(viewModel: vm, openPickerOnStart: state.uri.queryParameters['pick'] == '1'),
          ),
        ),
      ),
      GoRoute(
        path: Routes.workout,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => WorkoutViewModel(
            workoutRepository: context.read<WorkoutRepository>(),
            restAlarm: context.read<RestAlarm>(),
            haptics: context.read<Haptics>(),
            screenWake: context.read<ScreenWake>(),
            now: context.read<Now>(),
          ),
          child: Consumer<WorkoutViewModel>(builder: (context, vm, _) => WorkoutScreen(viewModel: vm)),
        ),
      ),
      GoRoute(
        path: Routes.focus,
        builder: (context, state) => _focus((vm) => FocusScreen(viewModel: vm)),
      ),
      GoRoute(
        path: Routes.focusPick,
        builder: (context, state) => _focus((vm) => FocusPickScreen(viewModel: vm)),
      ),
      _onboardingShell(OnboardingMode.full, {
        Routes.onboardingWeek: (vm) => WeekScreen(viewModel: vm),
        Routes.onboardingGoal: (vm) => GlobalGoalScreen(viewModel: vm),
        Routes.onboardingPhysique: (vm) => PhysiqueScreen(viewModel: vm),
        Routes.onboardingPoints: (vm) => MusclePointsScreen(viewModel: vm),
        Routes.onboardingMuscleGoals: (vm) => MuscleGoalsScreen(viewModel: vm),
        Routes.onboardingProgram: (vm) => ProposedProgramScreen(viewModel: vm),
      }),
      _onboardingShell(OnboardingMode.profileOnly, {
        Routes.profileGoal: (vm) => GlobalGoalScreen(viewModel: vm),
        Routes.profilePhysique: (vm) => PhysiqueScreen(viewModel: vm),
      }),
      _onboardingShell(OnboardingMode.regenerate, {
        Routes.regenerateWeek: (vm) => WeekScreen(viewModel: vm),
        Routes.regenerateGoal: (vm) => GlobalGoalScreen(viewModel: vm),
        Routes.regeneratePhysique: (vm) => PhysiqueScreen(viewModel: vm),
        Routes.regeneratePoints: (vm) => MusclePointsScreen(viewModel: vm),
        Routes.regenerateMuscleGoals: (vm) => MuscleGoalsScreen(viewModel: vm),
        Routes.regenerateProgram: (vm) => ProposedProgramScreen(viewModel: vm),
      }),
      GoRoute(
        path: Routes.replaceExercisePattern,
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => ReplaceExerciseViewModel(
            itemId: state.pathParameters['itemId']!,
            catalogue: context.read<Catalogue>(),
            programRepository: context.read<ProgramRepository>(),
            settingsRepository: context.read<SettingsRepository>(),
          ),
          child: Consumer<ReplaceExerciseViewModel>(builder: (context, vm, _) => ReplaceExerciseScreen(viewModel: vm)),
        ),
      ),
    ],
  );
}

/// Un seul ViewModel pour tout le parcours : il vit tant qu'on reste sur ses écrans (réglages gardés au refus).
ShellRoute _onboardingShell(OnboardingMode mode, Map<String, Widget Function(OnboardingViewModel)> screens) =>
    ShellRoute(
      builder: (context, state, child) => ChangeNotifierProvider(
        create: (context) => OnboardingViewModel(
          mode: mode,
          catalogue: context.read<Catalogue>(),
          settingsRepository: context.read<SettingsRepository>(),
          programRepository: context.read<ProgramRepository>(),
          now: context.read<Now>(),
        ),
        child: child,
      ),
      routes: [
        for (final MapEntry(key: path, value: screen) in screens.entries)
          GoRoute(path: path, builder: (context, state) => screen(context.read<OnboardingViewModel>())),
      ],
    );

/// Un écran de Progress avec son ViewModel.
Widget _progress(Widget Function(ProgressViewModel vm) screen) => ChangeNotifierProvider(
  create: (context) => ProgressViewModel(
    progressRepository: context.read<ProgressRepository>(),
    blockRepository: context.read<BlockRepository>(),
    explanationRepository: context.read<ExplanationRepository>(),
  ),
  child: Consumer<ProgressViewModel>(builder: (context, vm, _) => screen(vm)),
);

/// Une séance passée, ou la série [setId] à corriger, avec son ViewModel : chaque écran relit la séance (AD-1).
Widget _pastWorkout(String sessionId, Widget Function(PastWorkoutViewModel vm) screen, {String? setId}) =>
    ChangeNotifierProvider(
      create: (context) => PastWorkoutViewModel(
        sessionId: sessionId,
        setId: setId,
        workoutRepository: context.read<WorkoutRepository>(),
      ),
      child: Consumer<PastWorkoutViewModel>(builder: (context, vm, _) => screen(vm)),
    );

/// Un écran des Réglages avec son ViewModel des mouvements à faire progresser.
Widget _focus(Widget Function(FocusViewModel vm) screen) => ChangeNotifierProvider(
  create: (context) =>
      FocusViewModel(focusRepository: context.read<FocusRepository>(), catalogue: context.read<Catalogue>()),
  child: Consumer<FocusViewModel>(builder: (context, vm, _) => screen(vm)),
);

PlaceKind? _editablePlace(GoRouterState state) => switch (PlaceKind.fromKey(state.pathParameters['kind'])) {
  PlaceKind.gym || null => null,
  final kind => kind,
};
