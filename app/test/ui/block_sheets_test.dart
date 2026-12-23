// Le bloc sur Aujourd'hui (E06, story 1), avec les vraies polices : la pastille, sa feuille, le deload avancé sur
// confirmation, son échec, et les séries divisées. Bloc commencé le lundi 7 décembre 2026 : le mercredi 23 est en
// semaine 3, le deload commence le 4 janvier.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/app/routes.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_components.dart';
import 'package:fluide/ui/core/fluide_theme.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/block_review_fixtures.dart';
import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

/// Démonte l'app à la fin : les requêtes suivies (drift) se ferment sur un minuteur nul, qu'il faut laisser passer
/// avant la fin du test.
void blockTest(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFonts();
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(23));
  });
  tearDown(() => db.close());

  Future<void> pumpHome(
    WidgetTester tester, {
    String? start = '2026-12-07',
    String? deload,
    bool isReviewOpened = true,
    Future<void> Function()? seed,
    Size size = const Size(390, 844),
    double text = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = size * 3
      ..padding = const FakeViewPadding(top: 20 * 3)
      ..viewPadding = const FakeViewPadding(top: 20 * 3);
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await seedWeek(db);
      if (start != null) {
        await db.into(db.blocks).insert(BlocksCompanion.insert(startWeek: start, deloadWeek: Value(deload)));
        if (isReviewOpened) await markReviewOpened(db, start);
      }
      await db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              id: const Value(1),
              globalGoal: GlobalGoal.muscleGain,
              physiqueTarget: PhysiqueTarget.gymnast,
              updatedAt: 0,
            ),
          );
      await seed?.call();
    });
    await tester.pumpWidget(
      FluideApp(
        database: db,
        catalogue: catalogue,
        restAlarm: FakeRestAlarm(),
        now: clock.now,
        initialLocation: Routes.home,
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder key(String value) => find.byKey(ValueKey(value));
  Finder display(String text) => find.text(text.toUpperCase());
  Finder badge(String text) => find.descendant(of: key('block'), matching: display(text));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  /// Un deload avancé ouvre aussitôt le bilan (E06-REQ-18) : le fermer ramène à l'écran d'où il est parti.
  Future<void> closeReview(WidgetTester tester) async {
    expect(display(En.blockReview), findsOneWidget);
    await tap(tester, key('close-review'));
    expect(display(En.blockReview), findsNothing);
  }

  Future<List<(String, String?)>> stored(WidgetTester tester) async => [
    for (final b in (await tester.runAsync(() => db.select(db.blocks).get()))!) (b.startWeek, b.deloadWeek),
  ];

  Future<void> done(int day) => insertDone(db, december(day), [
    for (final e in [bench, pullUp]) (exercise: e, circuit: null, format: ExerciseFormat.series, sets: 3),
  ]);

  blockTest('E06-REQ-02.1, 03.1 a program without a block: week 1 on Wednesday, week 2 back in the app on Monday', (
    tester,
  ) async {
    await pumpHome(tester, start: null);
    expect(badge('Week 1 / 4'), findsOneWidget);
    clock.current = december(28, 7);
    await resume(tester);
    expect(badge('Week 2 / 4'), findsOneWidget);
    expect(await stored(tester), [('2026-12-21', null)]);
  });

  blockTest('E06-REQ-04.1 the badge opens the block: its dates, its weeks, its next deload', (tester) async {
    await pumpHome(tester);
    expect(tester.getSize(key('block')).height, 48, reason: 'zone tactile');
    expect(tester.getCenter(find.text(En.todayDate(december(23)))).dy, tester.getCenter(key('block')).dy);
    await tap(tester, badge('Week 3 / 4'));
    final sheet = find.byType(FluideSheet);
    Finder inSheet(Finder finder) => find.descendant(of: sheet, matching: finder);
    expect(inSheet(display('Week 3 / 4')), findsOneWidget);
    expect(find.text('December 21 to December 27'), findsOneWidget);
    expect(
      find.text(
        'Four weeks of training, then one deload week: half the sets, same weights. '
        'The next deload starts Monday, January 4.',
      ),
      findsOneWidget,
    );
    final accents = FluideAccents.of(tester.element(sheet));
    Color? color(String label) => tester.widget<Text>(inSheet(display(label))).style?.color;
    expect([color('1'), color('2'), color('3')], [accents.done, accents.done, accents.block]);
    expect([color('4'), color('Deload')], everyElement(isNot(anyOf(accents.done, accents.block))));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  blockTest('E06-REQ-30.2 Cancel: nothing written, still week 3', (tester) async {
    await pumpHome(tester);
    await tap(tester, key('block'));
    await tap(tester, key('deload-now'));
    expect(display(En.advanceDeloadTitle), findsOneWidget);
    expect(find.text(En.advanceDeloadBody), findsOneWidget);
    expect(find.text('A new block starts Monday, December 28.'), findsOneWidget, reason: 'aucune séance faite');
    await tap(tester, key('cancel-deload'));
    expect(find.byType(FluideSheet), findsNothing);
    expect(badge('Week 3 / 4'), findsOneWidget);
    expect(await stored(tester), [('2026-12-07', null)]);
  });

  blockTest('E06-REQ-30.1, 10.1 Start the deload: half the sets on Today, then week 1 on Monday', (tester) async {
    await pumpHome(tester, seed: () => done(21));
    // Jambes : 2 exercices de 6 séries.
    expect(find.descendant(of: key('today-list'), matching: display('12')), findsOneWidget);
    await tap(tester, key('block'));
    await tap(tester, key('deload-now'));
    expect(
      find.text('Your workout of the week stays as it is. A new block starts Monday, December 28.'),
      findsOneWidget,
    );
    await tap(tester, key('start-deload'));
    expect(find.byType(FluideSheet), findsNothing);
    await closeReview(tester);
    expect(await stored(tester), [('2026-12-07', '2026-12-21')]);
    expect(badge('Deload'), findsOneWidget);
    expect(find.text(En.deloadNote), findsOneWidget);
    expect(find.descendant(of: key('today-list'), matching: display('6')), findsOneWidget);
    expect(find.descendant(of: key('today-list'), matching: display('12')), findsNothing);

    // La feuille du deload avancé : semaines 3 et 4 sautées, plus rien à avancer.
    await tap(tester, key('block'));
    expect(display(En.deloadWeek), findsOneWidget);
    expect(
      find.text(
        'Half the sets and rounds, same weights: you recover, then you push again. '
        'You started it early: a new block starts Monday, December 28.',
      ),
      findsOneWidget,
    );
    expect(key('deload-now'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    clock.current = december(28, 7);
    await resume(tester);
    expect(badge('Week 1 / 4'), findsOneWidget);
    expect(find.text(En.deloadNote), findsNothing);
  });

  blockTest('E06-REQ-30.1 the usual deload: its own sentence, nothing to bring forward', (tester) async {
    await pumpHome(tester, start: '2026-11-23');
    await tap(tester, badge('Deload'));
    expect(
      find.text(
        'Half the sets and rounds, same weights: you recover, then you push again. '
        'A new block starts Monday, December 28.',
      ),
      findsOneWidget,
    );
    expect(key('deload-now'), findsNothing);
  });

  blockTest('E06-REQ-04.1 Change, in a deload: the sets the launch copies', (tester) async {
    await pumpHome(tester, start: '2026-11-23', seed: () => done(21));
    await tap(tester, key('change'));
    final upper = key('template:$weekUpperId');
    expect(find.descendant(of: upper, matching: find.textContaining('3 × 8–12')), findsNWidgets(2));
    expect(find.descendant(of: upper, matching: find.textContaining('6 × 8–12')), findsNothing);
    await tap(tester, key('start:$weekUpperId'));
    final entries = (await tester.runAsync(() => db.select(db.sessionEntries).get()))!;
    expect(
      {
        for (final e in entries)
          if (!e.id.startsWith('done')) e.plannedSets,
      },
      {3},
    );
  });

  blockTest('E06-REQ-30.1 the write fails: the sheet stays, says so, and « Try again » works', (tester) async {
    await pumpHome(tester, seed: () => done(21));
    await tester.runAsync(
      () => db.customStatement("CREATE TRIGGER cut BEFORE INSERT ON blocks BEGIN SELECT RAISE(ABORT, 'x'); END"),
    );
    await tap(tester, key('block'));
    await tap(tester, key('deload-now'));
    await tap(tester, key('start-deload'));
    expect(find.text(En.advanceDeloadError(3)), findsOneWidget);
    expect(find.textContaining('A new block starts'), findsNothing);
    expect(display('Try again'), findsOneWidget);
    expect(await stored(tester), [('2026-12-07', null)]);

    await tester.runAsync(() => db.customStatement('DROP TRIGGER cut'));
    await tap(tester, key('start-deload'));
    expect(find.byType(FluideSheet), findsNothing);
    await closeReview(tester);
    expect(badge('Deload'), findsOneWidget);
  });

  blockTest('the badge stays on a finished week', (tester) async {
    clock.current = december(27, 20);
    await pumpHome(tester, seed: () => done(27));
    expect(badge('Week 3 / 4'), findsOneWidget);
  });

  blockTest('E06-REQ-30.1 Sunday, workout done: nothing left to lighten, the deload can\'t be brought forward', (
    tester,
  ) async {
    clock.current = december(27, 20);
    await pumpHome(tester, seed: () => done(27));
    await tap(tester, key('block'));
    expect(key('block-sheet'), findsOneWidget);
    expect(key('deload-now'), findsNothing);
  });

  blockTest('E06-REQ-30.1 the sheet closed while the deload is written: Today stays', (tester) async {
    await pumpHome(tester);
    await tap(tester, key('block'));
    await tap(tester, key('deload-now'));
    await tester.tap(key('start-deload'));
    await tester.tap(key('cancel-deload'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(FluideSheet), findsNothing);
    expect(key('today-list'), findsOneWidget);
  });

  blockTest('the week can\'t be read: the date alone', (tester) async {
    await pumpHome(tester, seed: () => db.customStatement('DROP TABLE planned_weeks'));
    expect(find.text(En.todayDate(december(23))), findsOneWidget);
    expect(key('block'), findsNothing);
  });

  for (final deload in [null, '2026-12-21']) {
    blockTest('text × 1.6 at 320 px, ${deload == null ? 'week 3' : 'deload'}: nothing overflows', (tester) async {
      await pumpHome(tester, deload: deload, seed: () => done(21), size: const Size(320, 568), text: 1.6);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(key('block')).right, lessThanOrEqualTo(320));
      await tap(tester, key('block'));
      expect(tester.takeException(), isNull);
      final lines = find.descendant(
        of: key('block-sheet'),
        matching: find.byWidgetPredicate((w) => w is Container && w.decoration is BoxDecoration),
      );
      expect(lines, findsNWidgets(5));
      expect(
        {for (var i = 0; i < 5; i++) tester.getCenter(lines.at(i)).dy},
        hasLength(1),
        reason: '« Deload », réduit, ne décale pas son trait',
      );
      if (deload != null) return;
      await tester.runAsync(
        () => db.customStatement("CREATE TRIGGER cut BEFORE INSERT ON blocks BEGIN SELECT RAISE(ABORT, 'x'); END"),
      );
      await tap(tester, key('deload-now'));
      expect(tester.takeException(), isNull);
      await tap(tester, key('start-deload'));
      expect(tester.takeException(), isNull);
      expect(find.text(En.advanceDeloadError(3)), findsOneWidget);
    });
  }
}
