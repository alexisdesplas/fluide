// Racine de l'app : injection des dépendances (provider) et routes (go_router).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/catalogue/catalogue.dart';
import '../data/database/app_database.dart';
import '../data/repositories/import_repository.dart';
import '../data/repositories/program_repository.dart';
import '../data/services/file_sharer.dart';
import '../data/services/json_file_picker.dart';
import '../l10n/fr.dart';
import 'router.dart';

class FluideApp extends StatefulWidget {
  const FluideApp({
    super.key,
    required this.database,
    required this.catalogue,
    this.filePicker = const PlatformJsonFilePicker(),
    this.fileSharer = const PlatformFileSharer(),
  });

  final AppDatabase database;
  final Catalogue catalogue;
  final JsonFilePicker filePicker;
  final FileSharer fileSharer;

  @override
  State<FluideApp> createState() => _FluideAppState();
}

class _FluideAppState extends State<FluideApp> {
  late final GoRouter _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: widget.catalogue),
        Provider.value(value: widget.filePicker),
        Provider.value(value: widget.fileSharer),
        Provider(create: (_) => ImportRepository(widget.database, widget.catalogue)),
        Provider(create: (_) => ProgramRepository(widget.database, widget.catalogue)),
      ],
      child: MaterialApp.router(
        title: Fr.appTitle,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5B4BDB))),
        routerConfig: _router,
      ),
    );
  }
}
