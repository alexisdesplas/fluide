// La bienvenue et l'import ne promettent pas que tout reste sur le téléphone : sur iPhone, la sauvegarde iCloud
// peut garder une copie des données (E01-REQ-25.4, INV-6). Où vont les données se lit dans Mes données.

import 'package:drift/native.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/l10n/fr.dart';
import 'package:fluide/ui/data_import/pwa_import_screen.dart';
import 'package:fluide/ui/data_import/pwa_import_view_model.dart';
import 'package:fluide/ui/onboarding/welcome_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/pwa_export.dart';

void main() {
  Future<String> textOf(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.iOS),
        home: screen,
      ),
    );
    await tester.pumpAndSettle();
    return [for (final text in tester.widgetList<Text>(find.byType(Text))) text.data ?? ''].join('\n');
  }

  void expectNoPromise(String text) {
    expect(text, isNot(contains(RegExp('tout reste', caseSensitive: false))));
    expect(text, isNot(contains(RegExp('rien ne quitte', caseSensitive: false))));
  }

  testWidgets('the welcome says where the data is saved, not that it never leaves', (tester) async {
    final text = await textOf(tester, const WelcomeScreen());
    expect(text, contains(Fr.welcomeTitle));
    expect(text, contains('tes données sont enregistrées sur ton téléphone'));
    expectNoPromise(text);
  });

  testWidgets('the import says it happens on the phone, not that nothing leaves it', (tester) async {
    final catalogue = loadTestCatalogue();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final viewModel = PwaImportViewModel(
      importRepository: ImportRepository(db, catalogue),
      programRepository: ProgramRepository(db, catalogue),
      filePicker: FakeJsonFilePicker(),
    );
    addTearDown(viewModel.dispose);
    final text = await textOf(tester, PwaImportScreen(viewModel: viewModel));
    expect(text, contains(Fr.chooseFile));
    expect(text, contains('Rien n\'est remplacé avant ta confirmation'));
    expect(text, contains('L\'import se fait sur ton téléphone.'));
    expectNoPromise(text);
  });
}
