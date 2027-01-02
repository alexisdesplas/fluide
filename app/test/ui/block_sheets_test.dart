// Le bloc sur Aujourd'hui (E06, stories 1 et 17), avec les vraies polices : la pastille, sa feuille, les séries
// divisées, et le bloc mérité sans deload à avancer. Bloc commencé le lundi 7 décembre 2026, ses semaines du 7 et du 14
// faites : le mercredi 23 est en semaine 3, le deload peut commencer le 4 janvier.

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
    List<String>? doneWeeks,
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
        await markWeeksDone(db, doneWeeks ?? (start == '2026-12-07' ? const ['2026-12-07', '2026-12-14'] : const []));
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
    // Semaine faite (E06-REQ-76.1).
    await tester.runAsync(() => markWeeksDone(db, const ['2026-12-21']));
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
        'Four weeks with all their workouts done, then one deload week: half the sets, same weights. '
        'A week left unfinished starts the block again at week 1. '
        'The deload can start Monday, January 4.',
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

  blockTest('E06-REQ-76.5, 77 on the Wednesday of week 3, one workout done: week 3, and no deload to bring forward', (
    tester,
  ) async {
    await pumpHome(tester, seed: () => done(21));
    expect(badge('Week 3 / 4'), findsOneWidget);
    await tap(tester, key('block'));
    expect(key('block-sheet'), findsOneWidget);
    expect(key('deload-now'), findsNothing);
    expect(find.textContaining('Deload this week'), findsNothing);
    expect(await stored(tester), [('2026-12-07', null)]);
  });

  blockTest('E06-REQ-76.2 week 1 done, then two weeks without the gym: Week 1, not Week 3', (tester) async {
    // Semaine du 7 faite, celles du 14 et du 21 sans séance : le mercredi 30, ce serait la semaine 4 au calendrier.
    clock.current = december(30);
    await pumpHome(tester, doneWeeks: const ['2026-12-07']);
    expect(badge('Week 1 / 4'), findsOneWidget);
    expect(await stored(tester), [('2026-12-07', null), ('2026-12-21', null), ('2026-12-28', null)]);
  });

  blockTest('E06-REQ-76.3, 76.4 four weeks done: the deload back in the app on Monday, then week 1 after it', (
    tester,
  ) async {
    await pumpHome(tester, doneWeeks: const ['2026-12-07', '2026-12-14', '2026-12-21'], isReviewOpened: false);
    expect(badge('Week 3 / 4'), findsOneWidget);
    await tester.runAsync(() => markWeeksDone(db, const ['2026-12-28']));
    clock.current = DateTime(2027, 1, 4, 7);
    await resume(tester);
    // Le bilan s'ouvre au début du deload (E06-REQ-18).
    expect(display(En.blockReview), findsOneWidget);
    await tap(tester, key('close-review'));
    expect(badge('Deload'), findsOneWidget);
    expect(await stored(tester), [('2026-12-07', '2027-01-04')]);
    clock.current = DateTime(2027, 1, 11, 7);
    await resume(tester);
    expect(badge('Week 1 / 4'), findsOneWidget);
  });

  blockTest('E06-REQ-10, 77 the deload: its own sentence, nothing to bring forward', (tester) async {
    await pumpHome(tester, start: '2026-11-23', deload: '2026-12-21');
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
    await pumpHome(tester, start: '2026-11-23', deload: '2026-12-21', seed: () => done(21));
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

  blockTest('the badge stays on a finished week', (tester) async {
    clock.current = december(27, 20);
    await pumpHome(tester, seed: () => done(27));
    expect(badge('Week 3 / 4'), findsOneWidget);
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
    });
  }
}
