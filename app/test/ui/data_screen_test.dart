// Mes données dit où vont les données, selon le téléphone (E01-REQ-25.4, INV-6).

import 'package:drift/native.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/l10n/fr.dart';
import 'package:fluide/ui/data/data_screen.dart';
import 'package:fluide/ui/data/data_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/pwa_export.dart';

void main() {
  /// Tout le texte de l'écran, sur un téléphone de cette plateforme.
  Future<String> textOn(WidgetTester tester, TargetPlatform platform) async {
    final catalogue = loadTestCatalogue();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final viewModel = DataViewModel(
      importRepository: ImportRepository(db, catalogue),
      fileSharer: FakeFileSharer(),
      workoutRepository: WorkoutRepository(db, catalogue),
    );
    addTearDown(viewModel.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: platform),
        home: DataScreen(viewModel: viewModel),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(Fr.exportData), findsOneWidget);
    return [for (final text in tester.widgetList<Text>(find.byType(Text))) text.data ?? ''].join('\n');
  }

  testWidgets('E01-REQ-25.4 on an iPhone: iCloud is named, and nothing claims the data never leaves', (tester) async {
    final text = await textOn(tester, TargetPlatform.iOS);
    expect(text, contains('iCloud'));
    expect(text, contains('si elle est active'));
    expect(text, isNot(contains('Rien ne quitte ton téléphone')));
    expect(text, isNot(contains('Sans export')));
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.macOS]) {
    testWidgets('E01-REQ-25.4 on ${platform.name}: without an export, the data stays on this phone', (tester) async {
      final text = await textOn(tester, platform);
      expect(text, contains('Sans export, tes données restent seulement sur ce téléphone.'));
      expect(text, isNot(contains('iCloud')));
    });
  }
}
