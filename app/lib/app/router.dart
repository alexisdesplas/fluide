// Routes de l'app (go_router). Chaque écran reçoit son ViewModel, construit avec les dépôts injectés par provider.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/repositories/import_repository.dart';
import '../data/repositories/places_repository.dart';
import '../data/repositories/program_repository.dart';
import '../data/services/json_file_picker.dart';
import '../ui/data_import/pwa_import_screen.dart';
import '../ui/data_import/pwa_import_view_model.dart';
import '../ui/home/home_screen.dart';
import '../ui/home/home_view_model.dart';
import '../ui/places/place_screen.dart';
import '../ui/places/place_view_model.dart';
import '../ui/places/places_screen.dart';
import '../ui/places/places_view_model.dart';
import '../ui/settings/settings_screen.dart';
import 'routes.dart';

GoRouter createRouter() => GoRouter(
  initialLocation: Routes.home,
  routes: [
    GoRoute(
      path: Routes.home,
      builder: (context, state) => ChangeNotifierProvider(
        create: (context) => HomeViewModel(programRepository: context.read<ProgramRepository>()),
        child: Consumer<HomeViewModel>(builder: (context, vm, _) => HomeScreen(viewModel: vm)),
      ),
    ),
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
      path: Routes.settings,
      builder: (context, state) => const SettingsScreen(),
      routes: [
        GoRoute(
          path: 'places',
          builder: (context, state) => ChangeNotifierProvider(
            create: (context) => PlacesViewModel(placesRepository: context.read<PlacesRepository>()),
            child: Consumer<PlacesViewModel>(builder: (context, vm, _) => PlacesScreen(viewModel: vm)),
          ),
          routes: [
            GoRoute(
              path: ':kind',
              // La salle est complète et ne s'ouvre pas ; un lieu inconnu renvoie à la liste.
              redirect: (context, state) => _editablePlace(state) == null ? Routes.places : null,
              builder: (context, state) => ChangeNotifierProvider(
                create: (context) =>
                    PlaceViewModel(kind: _editablePlace(state)!, placesRepository: context.read<PlacesRepository>()),
                child: Consumer<PlaceViewModel>(builder: (context, vm, _) => PlaceScreen(viewModel: vm)),
              ),
            ),
          ],
        ),
      ],
    ),
  ],
);

PlaceKind? _editablePlace(GoRouterState state) => switch (PlaceKind.fromKey(state.pathParameters['kind'])) {
  PlaceKind.gym || null => null,
  final kind => kind,
};
