// Aucun écran ne dit, sur iPhone, que les données ne quittent jamais le téléphone : la sauvegarde iCloud peut en
// garder une copie (E01-REQ-25.5, INV-6). Où vont les données se lit dans Mes données.

import 'dart:io';

import 'package:drift/native.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/l10n/en.dart';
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

  final promise = RegExp(
    r'(never|not|nothing|n.t)( ever)? leaves?|(stays?|kept|remains?) (only |always )?(on|in) (your|this|the) (phone|iphone|device)',
    caseSensitive: false,
  );
  void expectNoPromise(String text) => expect(text, isNot(contains(promise)));

  test('E01-REQ-25.5 no text of the app makes the promise, except the Android one', () {
    final source = File('lib/l10n/en.dart').readAsStringSync();
    // Vraie sur Android seulement ; data_screen_test vérifie qu'elle ne s'affiche pas sur iPhone.
    expect(promise.hasMatch(En.storageOnAndroid), isTrue);
    expect(source, contains(En.storageOnAndroid));
    expectNoPromise(source.replaceAll(En.storageOnAndroid, ''));
  });

  testWidgets('E01-REQ-25.5 the welcome says the app works offline, not that the data never leaves', (tester) async {
    final text = await textOf(tester, const WelcomeScreen());
    expect(text, contains(En.welcomeTitle));
    expect(text, contains('Everything works offline.'));
    expectNoPromise(text);
  });

  testWidgets('E01-REQ-25.5 the import promises a confirmation, not that nothing leaves the phone', (tester) async {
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
    expect(text, contains(En.chooseFile));
    expect(text, contains('Nothing is replaced until you confirm.'));
    expectNoPromise(text);
  });
}
