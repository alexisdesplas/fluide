import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/catalogue/catalogue.dart';
import 'data/database/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final catalogue = await Catalogue.load();
  runApp(FluideApp(database: AppDatabase(), catalogue: catalogue));
}
