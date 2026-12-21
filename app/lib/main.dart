import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/routes.dart';
import 'data/catalogue/catalogue.dart';
import 'data/database/app_database.dart';
import 'data/repositories/workout_repository.dart';
import 'utils/result.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final catalogue = await Catalogue.load();
  final database = AppDatabase();
  // Une séance restée en cours (app fermée en salle) rouvre directement sur l'écran de séance (E02-REQ-25, INV-3).
  // Lecture en échec : l'accueil, qui dira lui-même ce qui ne se lit pas.
  final running = switch (await WorkoutRepository(database, catalogue).hasActive()) {
    Ok(value: true) => true,
    _ => false,
  };
  runApp(FluideApp(database: database, catalogue: catalogue, initialLocation: running ? Routes.workout : Routes.home));
}
