// Racine de l'app : injection des dépendances (provider) et routes (go_router).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/catalogue/catalogue.dart';
import '../data/database/app_database.dart';
import '../data/repositories/block_repository.dart';
import '../data/repositories/block_review_repository.dart';
import '../data/repositories/explanation_repository.dart';
import '../data/repositories/focus_repository.dart';
import '../data/repositories/format_history_repository.dart';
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
import '../l10n/en.dart';
import '../utils/clock.dart';
import 'router.dart';
import 'routes.dart';
import '../ui/core/fluide_theme.dart';

class FluideApp extends StatefulWidget {
  const FluideApp({
    super.key,
    required this.database,
    required this.catalogue,
    this.filePicker = const PlatformJsonFilePicker(),
    this.fileSharer = const PlatformFileSharer(),
    this.restAlarm,
    this.haptics = const DeviceHaptics(),
    this.screenWake = const DeviceScreenWake(),
    this.now = DateTime.now,
    this.initialLocation = Routes.home,
  });

  final AppDatabase database;
  final Catalogue catalogue;
  final JsonFilePicker filePicker;
  final FileSharer fileSharer;

  /// Sons de fin des chronos ; par défaut ceux du téléphone.
  final RestAlarm? restAlarm;

  /// Vibrations de la séance et de la fin d'un repos ; par défaut celles du téléphone.
  final Haptics haptics;

  /// Écran gardé allumé pendant la séance ; par défaut le garde-écran du téléphone.
  final ScreenWake screenWake;
  final Now now;

  /// Première route : l'écran de séance quand une séance est en cours au démarrage.
  final String initialLocation;

  @override
  State<FluideApp> createState() => _FluideAppState();
}

class _FluideAppState extends State<FluideApp> {
  late final SettingsRepository _settingsRepository = SettingsRepository(widget.database);
  late final WorkoutRepository _workoutRepository = WorkoutRepository(
    widget.database,
    widget.catalogue,
    now: widget.now,
  );
  late final GoRouter _router = createRouter(
    settingsRepository: _settingsRepository,
    workoutRepository: _workoutRepository,
    initialLocation: widget.initialLocation,
  );
  late final RestAlarm _restAlarm = widget.restAlarm ?? DeviceRestAlarm(haptics: widget.haptics, now: widget.now);

  /// Dit à l'alarme qui doit sonner. Ici plutôt que sur l'écran de séance, qui peut être fermé pendant un repos.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _restAlarm.appHidden, onShow: _restAlarm.appShown);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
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
        Provider.value(value: _settingsRepository),
        Provider(create: (_) => ImportRepository(widget.database, widget.catalogue, now: widget.now)),
        Provider(create: (_) => ProgramRepository(widget.database, widget.catalogue)),
        Provider(create: (_) => PlacesRepository(widget.database, now: widget.now)),
        Provider.value(value: _workoutRepository),
        Provider(create: (_) => WeekRepository(widget.database, widget.catalogue, now: widget.now)),
        Provider(
          create: (context) => PlaceAdaptationRepository(
            widget.database,
            widget.catalogue,
            placesRepository: context.read<PlacesRepository>(),
            weekRepository: context.read<WeekRepository>(),
          ),
        ),
        Provider(
          create: (context) =>
              ProgressRepository(widget.database, widget.catalogue, context.read<WeekRepository>(), now: widget.now),
        ),
        Provider(
          create: (context) => SessionPlanRepository(
            context.read<ProgramRepository>(),
            context.read<WeekRepository>(),
            context.read<PlacesRepository>(),
            context.read<PlaceAdaptationRepository>(),
            FormatHistoryRepository(widget.database, now: widget.now),
            widget.catalogue,
          ),
        ),
        Provider(create: (_) => BlockRepository(widget.database, widget.catalogue, now: widget.now)),
        Provider(
          create: (context) => BlockReviewRepository(
            widget.database,
            widget.catalogue,
            context.read<ProgramRepository>(),
            context.read<ProgressRepository>(),
            now: widget.now,
          ),
        ),
        Provider(create: (_) => ExplanationRepository(widget.database, now: widget.now)),
        Provider(create: (_) => FocusRepository(widget.database, widget.catalogue, now: widget.now)),
        Provider<RestAlarm>.value(value: _restAlarm),
        Provider<Haptics>.value(value: widget.haptics),
        Provider<ScreenWake>.value(value: widget.screenWake),
        Provider<Now>.value(value: widget.now),
      ],
      child: MaterialApp.router(
        title: En.appTitle,
        debugShowCheckedModeBanner: false,
        theme: fluideTheme,
        routerConfig: _router,
      ),
    );
  }
}
