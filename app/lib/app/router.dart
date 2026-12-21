// Routes de l'app (go_router). Chaque écran reçoit son ViewModel, construit avec les dépôts injectés par provider.

import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/repositories/import_repository.dart';
import '../data/repositories/program_repository.dart';
import '../data/services/file_sharer.dart';
import '../data/services/json_file_picker.dart';
import '../ui/data/data_screen.dart';
import '../ui/data/data_view_model.dart';
import '../ui/data_import/pwa_import_screen.dart';
import '../ui/data_import/pwa_import_view_model.dart';
import '../ui/home/home_screen.dart';
import '../ui/home/home_view_model.dart';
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
      path: Routes.data,
      builder: (context, state) => ChangeNotifierProvider(
        create: (context) =>
            DataViewModel(importRepository: context.read<ImportRepository>(), fileSharer: context.read<FileSharer>()),
        child: Consumer<DataViewModel>(builder: (context, vm, _) => DataScreen(viewModel: vm)),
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
  ],
);
