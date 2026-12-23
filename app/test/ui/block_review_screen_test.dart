// Le bilan de bloc à l'écran (E06, story 3, maquettes 14.1 à 14.7), avec les vraies polices : ouvert une fois au début du
// deload, ses mesures, les choix et leur enregistrement. Bloc du 12 octobre 2026, deload le 9 novembre.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/app/routes.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/block_review.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/block_review/block_adjustments_screen.dart';
import 'package:fluide/ui/block_review/block_review_screen.dart';
import 'package:fluide/ui/core/fluide_components.dart';
import 'package:fluide/ui/core/fluide_theme.dart';
import 'package:fluide/ui/core/tab_bar.dart';
import 'package:fluide/ui/home/home_screen.dart';
import 'package:fluide/ui/progress/progress_screen.dart';
import 'package:fluide/ui/workout/workout_screen.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/semantics.dart' show SemanticsAction, SemanticsActionEvent;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/block_review_fixtures.dart';
import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
import '../fixtures/progress_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

/// Démonte l'app à la fin : les requêtes suivies (drift) se ferment sur un minuteur nul, qu'il faut laisser passer
/// avant la fin du test.
void reviewTest(String description, Future<void> Function(WidgetTester tester) body) {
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
    clock = TestClock(reviewDay);
  });
  tearDown(() => db.close());

  Finder key(String value) => find.byKey(ValueKey(value));
  Finder display(String text) => find.text(text.toUpperCase());
  Finder inside(String parent, Finder matching) => find.descendant(of: key(parent), matching: matching);
  Finder card(Muscle muscle, Finder matching) => inside('adjustment:${muscle.key}', matching);
  final review = find.byType(BlockReviewScreen), adjustments = find.byType(BlockAdjustmentsScreen);
  final today = find.byType(HomeScreen);

  Future<T> read<T>(WidgetTester tester, Future<T> Function() query) async => (await tester.runAsync(query)) as T;

  Future<void> pumpApp(
    WidgetTester tester, {
    Future<void> Function()? seed,
    int calfTarget = 4,
    bool hasPwaHistory = true,
    Size size = const Size(390, 844),
    double text = 1,
    String location = Routes.home,
  }) async {
    const padding = FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = size * 3
      ..padding = padding
      ..viewPadding = padding;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await seedReviewProgram(db, calfTarget: calfTarget);
      if (hasPwaHistory) await seedPwaHistory(db);
      await (seed ?? () => seedReviewedBlock(db))();
    });
    await tester.pumpWidget(
      FluideApp(
        database: db,
        catalogue: catalogue,
        restAlarm: FakeRestAlarm(),
        now: clock.now,
        initialLocation: location,
      ),
    );
    await tester.pumpAndSettle();
  }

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

  Future<Map<String, bool>> stored(WidgetTester tester) async => {
    for (final a in await read(tester, () => db.select(db.blockAdjustments).get())) a.templateItemId: a.isAccepted,
  };
  Future<Map<String, int?>> templateSets(WidgetTester tester) async => {
    for (final i in await read(tester, () => db.select(db.templateItems).get())) i.id: i.sets,
  };
  Future<int> openedCount(WidgetTester tester) async =>
      (await read(tester, () => db.select(db.blockReviews).get())).length;

  /// Le bas du bilan : la liste ne construit que ce qui est proche de l'écran.
  Future<void> scrollToEnd(WidgetTester tester) async {
    await tester.drag(key('review-list'), const Offset(0, -2000));
    await tester.pumpAndSettle();
  }

  Color? colorOf(WidgetTester tester, Finder finder) => tester.widget<Text>(finder).style?.color;

  group('E06-REQ-18.1, 29.1 it opens once', () {
    reviewTest('14.1 the first Monday of the deload: the review, with what it is for; closed, Today', (tester) async {
      await pumpApp(tester);
      expect(review, findsOneWidget);
      expect(find.text('Monday, November 9 · deload week'), findsOneWidget);
      expect(
        find.text('After four weeks, Fluide looks at your block and suggests what to change in the next one.'),
        findsOneWidget,
      );
      expect(find.byType(FluideTabBar), findsNothing);
      await tap(tester, key('close-review'));
      expect(review, findsNothing);
      expect(today, findsOneWidget);
      expect(await openedCount(tester), 1);

      // Même jour, puis deux jours plus tard : Aujourd'hui.
      await resume(tester);
      expect(review, findsNothing);
      clock.current = reviewDay.add(const Duration(days: 2));
      await resume(tester);
      expect(review, findsNothing);
    });

    reviewTest('a second launch in the same deload shows Today', (tester) async {
      await pumpApp(
        tester,
        seed: () async {
          await seedReviewedBlock(db);
          await markReviewOpened(db, reviewStart);
        },
      );
      expect(review, findsNothing);
      expect(today, findsOneWidget);
    });

    reviewTest('the app left open from Sunday to Monday: the review opens on the way back', (tester) async {
      clock.current = DateTime(2026, 11, 8, 20);
      await pumpApp(tester);
      expect(review, findsNothing);
      clock.current = reviewDay;
      await resume(tester);
      expect(review, findsOneWidget);
    });

    reviewTest('left open until the next block: it closes by itself', (tester) async {
      await pumpApp(tester);
      await tap(tester, key('review-next'));
      expect(adjustments, findsOneWidget);
      clock.current = nextBlockDay;
      await resume(tester);
      expect(adjustments, findsNothing);
      expect(review, findsNothing);
      expect(today, findsOneWidget);
    });

    reviewTest('a workout in progress stays in front; the review waits for Today', (tester) async {
      await pumpApp(
        tester,
        seed: () async {
          await seedReviewedBlock(db);
          okValue(await WorkoutRepository(db, catalogue, now: clock.now).launch(reviewUpperId));
        },
      );
      expect(find.byType(WorkoutScreen), findsOneWidget);
      expect(review, findsNothing);
      expect(await openedCount(tester), 0);

      // Séance arrêtée sans série : Aujourd'hui, et le bilan s'ouvre, une fois.
      await tap(tester, key('finish'));
      await tap(tester, display(En.abandon));
      expect(find.byType(WorkoutScreen), findsNothing);
      expect(review, findsOneWidget);
      expect(await openedCount(tester), 1);
      await tap(tester, key('close-review'));
      expect(today, findsOneWidget);
      expect(review, findsNothing);
      await resume(tester);
      expect(review, findsNothing);
    });

    reviewTest('back on the deload Monday, the past weeks can\'t be measured: no review until they are', (
      tester,
    ) async {
      clock.current = DateTime(2026, 11, 8, 20);
      await pumpApp(tester);
      await tester.runAsync(
        () =>
            db.customStatement("CREATE TRIGGER cut BEFORE UPDATE ON planned_weeks BEGIN SELECT RAISE(ABORT, 'x'); END"),
      );
      clock.current = reviewDay;
      await resume(tester);
      expect(
        (await read(tester, () => db.select(db.plannedWeeks).get())).map((w) => w.weekStart),
        contains('2026-11-09'),
        reason: 'la semaine a changé en base : Aujourd\'hui a été relu',
      );
      expect(review, findsNothing);
      expect(today, findsOneWidget);
      await tester.runAsync(() => db.customStatement('DROP TRIGGER cut'));
      await resume(tester);
      expect(review, findsOneWidget);
    });

    reviewTest('the weeks not recorded: no review with wrong figures', (tester) async {
      await pumpApp(
        tester,
        seed: () async {
          await seedReviewedBlock(db);
          await db.customStatement(
            "CREATE TRIGGER cut BEFORE UPDATE ON planned_weeks BEGIN SELECT RAISE(ABORT, 'x'); END",
          );
          await db.customStatement(
            "CREATE TRIGGER cut2 BEFORE INSERT ON planned_weeks BEGIN SELECT RAISE(ABORT, 'x'); END",
          );
        },
      );
      expect(review, findsNothing);
      expect(today, findsOneWidget);
    });

    reviewTest('it can\'t be read: the message, no figure, not opened again in a loop, then Try again', (tester) async {
      await pumpApp(
        tester,
        seed: () async {
          await seedReviewedBlock(db);
          await db.customStatement('ALTER TABLE original_muscle_targets RENAME TO hidden');
        },
      );
      expect(find.text(En.reviewReadError), findsOneWidget);
      expect(key('review-weeks'), findsNothing);
      expect(key('review-next'), findsNothing);
      expect(await openedCount(tester), 0);
      await tester.runAsync(() => db.customStatement('ALTER TABLE hidden RENAME TO original_muscle_targets'));
      await tap(tester, key('review-retry'));
      expect(find.text(En.reviewReadError), findsNothing);
      expect(inside('review-weeks', find.text('4 / 4')), findsOneWidget);
      expect(await openedCount(tester), 1);
    });

    reviewTest('unreadable and closed: Today, without opening again the same day', (tester) async {
      await pumpApp(
        tester,
        seed: () async {
          await seedReviewedBlock(db);
          await db.customStatement('ALTER TABLE original_muscle_targets RENAME TO hidden');
        },
      );
      await tap(tester, key('close-review'));
      expect(today, findsOneWidget);
      await resume(tester);
      expect(review, findsNothing);
    });
  });

  group('E06-REQ-28.1 accepted sets that no longer fit on Monday', () {
    const all = "Your extra sets no longer fit your program, so they weren't added.";
    const some = "Some of your extra sets no longer fit your program, so they weren't added.";
    final line = key('dropped-adjustments');

    /// Bilan rempli pendant le deload, puis l'élévation latérale remplacée.
    Future<void> decide({bool shoulders = true, bool calves = true, bool isReplaced = true}) async {
      await seedReviewedBlock(db);
      final reviews = reviewRepository(db, catalogue, now: () => reviewDay);
      final review = okValue<BlockReview?>(await reviews.load())!;
      okValue(await reviews.markOpened(review));
      okValue(await reviews.saveDecisions(review, {Muscle.shoulders: shoulders, Muscle.calves: calves}));
      if (isReplaced) {
        okValue(
          await ProgramRepository(
            db,
            catalogue,
          ).replaceTemplateExercise(reviewLateralItem, 'elevation-laterale-a-la-machine'),
        );
      }
    }

    reviewTest('all of them: said on Today, until it is left; a new launch says nothing', (tester) async {
      clock.current = nextBlockDay;
      await pumpApp(tester, seed: () => decide(calves: false));
      expect(inside('dropped-adjustments', find.text(all)), findsOneWidget);
      await tap(tester, key('tab-progress'));
      await tap(tester, key('tab-today'));
      expect(today, findsOneWidget);
      expect(line, findsNothing);
      expect(await stored(tester), {reviewCalfItem: false}, reason: 'seul le refus reste noté');

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now),
      );
      await tester.pumpAndSettle();
      expect(today, findsOneWidget);
      expect(line, findsNothing);
    });

    reviewTest('only some of them: the line says so', (tester) async {
      clock.current = nextBlockDay;
      await pumpApp(tester, seed: decide);
      expect(inside('dropped-adjustments', find.text(some)), findsOneWidget);
      expect(find.text(all), findsNothing);
    });

    reviewTest('the app opened days after Monday still says it', (tester) async {
      clock.current = DateTime(2026, 11, 20, 8);
      await pumpApp(tester, seed: decide);
      expect(line, findsOneWidget);
    });

    reviewTest('everything added, or refused: nothing', (tester) async {
      clock.current = nextBlockDay;
      await pumpApp(tester, seed: () => decide(isReplaced: false, calves: false));
      expect((await templateSets(tester))[reviewLateralItem], 5);
      expect(line, findsNothing);
    });

    reviewTest('refused, then the program changed: nothing', (tester) async {
      clock.current = nextBlockDay;
      await pumpApp(tester, seed: () => decide(shoulders: false, calves: false));
      expect(line, findsNothing);
    });

    reviewTest('the app left open from Sunday to Monday says it; the next day, no more', (tester) async {
      clock.current = DateTime(2026, 11, 15, 20);
      await pumpApp(tester, seed: decide);
      expect(line, findsNothing);
      clock.current = nextBlockDay;
      await resume(tester);
      expect(line, findsOneWidget);
      await resume(tester);
      expect(line, findsOneWidget, reason: 'le même jour, sans quitter Aujourd\'hui');
      clock.current = nextBlockDay.add(const Duration(days: 1));
      await resume(tester);
      expect(line, findsNothing);
    });

    reviewTest('back on Monday with Today scrolled down: not seen yet, it waits', (tester) async {
      clock.current = DateTime(2026, 11, 15, 20);
      await pumpApp(tester, seed: decide, size: const Size(390, 500));
      await tester.drag(key('today-list'), const Offset(0, -400));
      await tester.pumpAndSettle();
      clock.current = nextBlockDay;
      await resume(tester);
      Future<int> waiting() async =>
          (await read(tester, () => db.select(db.blockAdjustments).get())).where((a) => a.droppedAt != null).length;
      expect(await waiting(), 1);
      await tester.drag(key('today-list'), const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(line, findsOneWidget);
      expect(await waiting(), 0);
    });

    reviewTest('a workout in progress first: the line waits for Today', (tester) async {
      clock.current = nextBlockDay;
      await pumpApp(
        tester,
        seed: () async {
          await decide();
          okValue(await WorkoutRepository(db, catalogue, now: clock.now).launch(reviewLegsId));
        },
      );
      expect(find.byType(WorkoutScreen), findsOneWidget);
      await tap(tester, key('finish'));
      await tap(tester, display(En.abandon));
      expect(line, findsOneWidget);
    });

    for (final (width, text) in [(320.0, 1.6), (390.0, 1.0)]) {
      reviewTest('it fits at $width px, text × $text', (tester) async {
        clock.current = nextBlockDay;
        await pumpApp(tester, seed: decide, size: Size(width, 844), text: text);
        expect(line, findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('measures', () {
    reviewTest('14.1 the five measures, and the focus lifts by name', (tester) async {
      await pumpApp(tester);
      final accents = FluideAccents.of(tester.element(review));
      final weeks = inside('review-weeks', find.text('4 / 4'));
      expect(weeks, findsOneWidget);
      expect(colorOf(tester, weeks), accents.done);
      expect(inside('review-goal', find.text('85%')), findsOneWidget);
      expect(find.text('of your weekly goal on average (78% at the start)'), findsOneWidget);
      expect(inside('review-lifts', find.text('1 / 2')), findsOneWidget);
      expect(inside('review-weights', find.text('70%')), findsOneWidget);

      expect(inside('review-lift:$row', display(En.liftUp)), findsOneWidget);
      expect(inside('review-lift:$row', find.text('94 lbs × 10 · week 1: 88 lbs × 10')), findsOneWidget);
      expect(inside('review-lift:$bench', display(En.liftUp)), findsNothing);
      expect(inside('review-lift:$bench', find.text('60 kg × 8 · same as week 1')), findsOneWidget);
      expect(inside('review-focus', find.byWidgetPredicate((w) => w is ButtonStyleButton)), findsNothing);

      final counts = inside('review-rpe10', find.byType(DisplayText));
      expect(
        [for (final t in tester.widgetList<DisplayText>(counts)) (t.text, t.color)],
        [('0', null), ('0', null), ('2', accents.effort), ('0', null)],
      );
      expect(
        [for (var w = 1; w <= 5; w++) inside('review-rpe10', find.text('W$w')).evaluate().length],
        [1, 1, 1, 1, 0],
      );
      expect(display('See 2 adjustments'), findsOneWidget);
      expect(find.text(En.nothingToAdjust), findsNothing);
    });

    reviewTest('E06-REQ-21.1 the row is up here and in Progress; the bench, flat in the block, is up over 6 weeks', (
      tester,
    ) async {
      await pumpApp(tester);
      await tap(tester, key('close-review'));
      await tap(tester, key('tab-progress'));
      await tester.scrollUntilVisible(key('all-lifts'), 300, scrollable: find.byType(Scrollable).last);
      await tap(tester, key('all-lifts'));
      // Le rowing est monté dans le bilan comme dans Progress. Le développé reste à 60 kg dans le bloc (21.2), mais les
      // six semaines de Progress partent des 55 kg de la PWA, avant le bloc : il y est en hausse (story 8).
      expect(find.descendant(of: key('lift-$row'), matching: find.textContaining('UP')), findsOneWidget);
      expect(find.descendant(of: key('lift-$bench'), matching: find.textContaining('UP +5 KG')), findsOneWidget);
    });

    reviewTest('14.4 nothing to adjust: said, and Done closes', (tester) async {
      await pumpApp(tester, calfTarget: 3, seed: () => seedReviewedBlock(db, shoulders: [8, 8, 8, 8]));
      await scrollToEnd(tester);
      expect(find.text('Nothing to adjust: your next block keeps the same program.'), findsOneWidget);
      expect(display('See 1 adjustment'), findsNothing);
      await tap(tester, display(En.done));
      expect(today, findsOneWidget);
      expect(await stored(tester), isEmpty);
    });

    reviewTest('14.5 workouts missed, no starting point: no set added, and why', (tester) async {
      await pumpApp(
        tester,
        calfTarget: 3,
        hasPwaHistory: false,
        seed: () => seedReviewedBlock(db, complete: const {1, 4}),
      );
      final weeks = inside('review-weeks', find.text('2 / 4'));
      expect(colorOf(tester, weeks), Theme.of(tester.element(review)).colorScheme.onSurface);
      expect(find.text('of your weekly goal on average. No starting point yet'), findsOneWidget);
      expect(inside('review-goal', find.text('85%')), findsOneWidget, reason: 'les 4 semaines comptent');
      await scrollToEnd(tester);
      expect(
        find.text('Shoulders stayed under target, but workouts were missed. Fluide doesn\'t add sets for that.'),
        findsOneWidget,
      );
      expect(find.text(En.nothingToAdjust), findsNothing);
      expect(display(En.done), findsOneWidget);
    });

    reviewTest('E06-REQ-26.1 no room in the workouts: said, next to the other adjustment', (tester) async {
      await pumpApp(
        tester,
        seed: () async {
          await seedReviewedBlock(db);
          await db.update(db.weekSettings).write(const WeekSettingsCompanion(minutesPerSession: Value(25)));
        },
      );
      await scrollToEnd(tester);
      expect(
        find.text('Shoulders stayed under target, but no exercise in your workouts can take more sets.'),
        findsOneWidget,
      );
      expect(display('See 1 adjustment'), findsOneWidget);
      expect(find.text(En.nothingToAdjust), findsNothing);
    });

    reviewTest('nothing to measure: dashes, no focus card', (tester) async {
      await pumpApp(
        tester,
        hasPwaHistory: false,
        seed: () async {
          await startBlock(db, reviewStart);
          await db.delete(db.muscleSettings).go();
        },
      );
      for (final measure in ['review-goal', 'review-lifts', 'review-weights']) {
        expect(inside(measure, find.text('–')), findsOneWidget, reason: measure);
      }
      expect(inside('review-weeks', find.text('0 / 4')), findsOneWidget);
      expect(key('review-focus'), findsNothing);
    });

    reviewTest('screen reader: each measure and each week in one go', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      expect(tester.getSemantics(key('review-weeks')).label, '4 of 4 weeks fully logged');
      expect(tester.getSemantics(key('review-goal')).label, '85% of your weekly goal on average (78% at the start)');
      expect(find.bySemanticsLabel('Week 3: 2 sets'), findsOneWidget);
      handle.dispose();
    });
  });

  group('E06-REQ-27.1, 28.1 choices', () {
    const whole = {reviewBenchItem: 3, reviewLateralItem: 3, reviewRowItem: 3, reviewCalfItem: 3};

    reviewTest('14.2, 14.3 one accepted, one declined, Done: saved, the program is whole until Monday', (tester) async {
      await pumpApp(tester);
      await tap(tester, key('review-next'));
      expect(display(En.forNextBlock), findsOneWidget);
      expect(
        find.text('Accepted sets join your program on Monday, November 16. Nothing changes without your OK.'),
        findsOneWidget,
      );
      expect(card(Muscle.shoulders, display('Shoulders: +2 sets')), findsOneWidget);
      expect(find.text('Under target in weeks 2 and 3, with every workout done.'), findsOneWidget);
      expect(find.text('Upper · Dumbbell lateral raise, 3 to 5 sets · about 30 min instead of 25'), findsOneWidget);
      expect(card(Muscle.calves, display('Calves: +1 set')), findsOneWidget);
      expect(find.text('Under target in weeks 1, 2, 3 and 4, with every workout done.'), findsOneWidget);

      PrimaryButton button() => tester.widget<PrimaryButton>(key('save-choices'));
      expect((button().label, button().onPressed), ('2 left to decide', null));
      for (final finder in [key('accept').first, key('decline').first]) {
        expect(tester.getSize(finder).height, 44);
      }
      await tap(tester, card(Muscle.shoulders, key('accept')));
      expect(card(Muscle.shoulders, display(En.accepted)), findsOneWidget);
      expect(button().label, '1 left to decide');
      await tap(tester, card(Muscle.calves, key('decline')));
      expect(card(Muscle.calves, display(En.declined)), findsOneWidget);
      expect(await stored(tester), isEmpty);
      await tap(tester, display(En.done));
      expect(adjustments, findsNothing);
      expect(review, findsNothing);
      expect(today, findsOneWidget);
      expect(await stored(tester), {reviewLateralItem: true, reviewCalfItem: false});
      expect(await templateSets(tester), whole);

      clock.current = nextBlockDay;
      await resume(tester);
      expect(await templateSets(tester), {...whole, reviewLateralItem: 5});
    });

    reviewTest('14.7 opened again from the block sheet: Change, and only the last choice counts', (tester) async {
      await pumpApp(tester);
      await tap(tester, key('review-next'));
      await tap(tester, card(Muscle.shoulders, key('accept')));
      await tap(tester, card(Muscle.calves, key('accept')));
      await tap(tester, key('save-choices'));
      clock.current = DateTime(2026, 11, 15, 12);
      await resume(tester);
      await tap(tester, key('block'));
      await tap(tester, display(En.seeBlockReview));
      expect(review, findsOneWidget);
      expect(key('review-explained'), findsNothing, reason: 'déjà lue');
      await tap(tester, key('review-next'));
      expect(display(En.accepted), findsNWidgets(2));
      await tap(tester, key('change:shoulders'));
      expect(tester.widget<PrimaryButton>(key('save-choices')).label, '1 left to decide');
      await tap(tester, card(Muscle.shoulders, key('decline')));
      await tap(tester, key('save-choices'));
      expect(today, findsOneWidget);
      expect(await stored(tester), {reviewLateralItem: false, reviewCalfItem: true});
    });

    reviewTest('the proposal changes while the review is open again: its old choice doesn\'t wait for Monday', (
      tester,
    ) async {
      await pumpApp(tester);
      await tap(tester, key('review-next'));
      await tap(tester, card(Muscle.shoulders, key('accept')));
      await tap(tester, card(Muscle.calves, key('accept')));
      await tap(tester, key('save-choices'));
      await tap(tester, key('block'));
      await tap(tester, display(En.seeBlockReview));
      await tap(tester, key('review-next'));
      expect(await stored(tester), {reviewLateralItem: true, reviewCalfItem: true});
      await tester.runAsync(
        () => (db.update(db.muscleSettings)..where((m) => m.muscle.equalsValue(Muscle.shoulders))).write(
          const MuscleSettingsCompanion(targetSets: Value(7)),
        ),
      );
      await resume(tester);
      expect(card(Muscle.shoulders, display('Shoulders: +1 set')), findsOneWidget);
      expect(tester.widget<PrimaryButton>(key('save-choices')).label, '1 left to decide');
      expect(card(Muscle.calves, display(En.accepted)), findsOneWidget);
      expect(await stored(tester), {reviewCalfItem: true});
    });

    reviewTest('back from the choices, then on again: they are still there; nothing is saved', (tester) async {
      await pumpApp(tester);
      await tap(tester, key('review-next'));
      await tap(tester, card(Muscle.shoulders, key('accept')));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(adjustments, findsNothing);
      expect(review, findsOneWidget);
      await resume(tester);
      await tap(tester, key('review-next'));
      expect(card(Muscle.shoulders, display(En.accepted)), findsOneWidget);
      expect(await stored(tester), isEmpty);
    });

    reviewTest('14.6 the choices can\'t be saved: the message, the choices kept, then Try again', (tester) async {
      await pumpApp(tester);
      await tester.runAsync(
        () => db.customStatement(
          "CREATE TRIGGER cut BEFORE INSERT ON block_adjustments BEGIN SELECT RAISE(ABORT, 'x'); END",
        ),
      );
      await tap(tester, key('review-next'));
      await tap(tester, card(Muscle.shoulders, key('accept')));
      await tap(tester, card(Muscle.calves, key('decline')));
      await tap(tester, key('save-choices'));
      expect(adjustments, findsOneWidget);
      expect(find.text('Your choices couldn\'t be saved. Your program hasn\'t changed, try again.'), findsOneWidget);
      expect(card(Muscle.shoulders, display(En.accepted)), findsOneWidget);
      expect(card(Muscle.calves, display(En.declined)), findsOneWidget);
      expect(tester.widget<PrimaryButton>(key('save-choices')).label, En.tryAgain);
      expect(await stored(tester), isEmpty);
      expect(await templateSets(tester), whole);

      await tester.runAsync(() => db.customStatement('DROP TRIGGER cut'));
      await tap(tester, key('save-choices'));
      expect(today, findsOneWidget);
      expect(await stored(tester), {reviewLateralItem: true, reviewCalfItem: false});
    });

    reviewTest('Done tapped twice: written once, Today stays', (tester) async {
      await pumpApp(tester);
      await tester.runAsync(() async {
        await db.customStatement('CREATE TABLE writes (id TEXT)');
        await db.customStatement(
          "CREATE TRIGGER counted AFTER INSERT ON block_adjustments BEGIN INSERT INTO writes VALUES ('x'); END",
        );
      });
      await tap(tester, key('review-next'));
      await tap(tester, card(Muscle.shoulders, key('accept')));
      await tap(tester, card(Muscle.calves, key('accept')));
      final done = tester.getCenter(key('save-choices'));
      await tester.tapAt(done);
      await tester.tapAt(done);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(today, findsOneWidget);
      final writes = await read(tester, () => db.customSelect('SELECT count(*) AS n FROM writes').getSingle());
      expect(writes.read<int>('n'), 2, reason: 'une ligne par ajustement');
    });

    reviewTest('screen reader: each button names its adjustment, the choice is announced', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      await tap(tester, key('review-next'));
      final accept = find.bySemanticsLabel('Accept Shoulders: +2 sets');
      expect(find.bySemanticsLabel('Decline Calves: +1 set'), findsOneWidget);
      final node = tester.getSemantics(accept);
      tester.binding.performSemanticsAction(
        SemanticsActionEvent(type: SemanticsAction.tap, nodeId: node.id, viewId: tester.view.viewId),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(card(Muscle.shoulders, find.bySemanticsLabel(En.accepted))),
        isSemantics(label: En.accepted, isLiveRegion: true),
      );
      handle.dispose();
    });
  });

  group('E06-REQ-30 a deload brought forward', () {
    Future<void> advance(WidgetTester tester) async {
      await tap(tester, key('block').hitTestable());
      await tap(tester, key('deload-now'));
      await tap(tester, key('start-deload'));
    }

    /// Bloc commencé le 12 octobre, semaines 1 et 2 faites : le mercredi de la semaine 3.
    Future<void> twoWeeks() async {
      await seedReviewedBlock(db, deload: '2026-10-26');
      await db.update(db.blocks).write(const BlocksCompanion(deloadWeek: Value(null)));
    }

    for (final (name, location) in [('Today', Routes.home), ('Progress', Routes.progress)]) {
      reviewTest('in week 3 from $name: the review opens at once, on weeks 1 and 2, only once', (tester) async {
        clock.current = DateTime(2026, 10, 28, 8);
        await pumpApp(tester, seed: twoWeeks, location: location);
        expect(review, findsNothing);
        await advance(tester);
        expect(review, findsOneWidget);
        expect(inside('review-weeks', find.text('2 / 2')), findsOneWidget);
        expect(find.textContaining('After two weeks, Fluide looks'), findsOneWidget);
        expect(find.text('Monday, October 26 · deload week'), findsOneWidget);
        expect(find.text('W2'), findsOneWidget);
        expect(find.text('W3'), findsNothing);
        await tap(tester, key('close-review'));
        expect(review, findsNothing);
        expect(location == Routes.home ? today : find.byType(ProgressScreen), findsOneWidget);
        await tap(tester, key('tab-today'));
        expect(today, findsOneWidget);
        expect(review, findsNothing);
      });
    }

    reviewTest('the sheet closed while it was written: Today opens the review by itself', (tester) async {
      clock.current = DateTime(2026, 10, 28, 8);
      await pumpApp(tester, seed: twoWeeks);
      await tap(tester, key('block'));
      await tap(tester, key('deload-now'));
      await tester.tap(key('start-deload'));
      await tester.tap(key('cancel-deload'));
      await tester.pumpAndSettle();
      expect(review, findsOneWidget);
      await tap(tester, key('close-review'));
      expect(today, findsOneWidget);
      expect(review, findsNothing);
    });

    reviewTest('in week 1: no finished week, neither review nor button', (tester) async {
      clock.current = DateTime(2026, 10, 14, 8);
      await pumpApp(tester, seed: () => startBlock(db, reviewStart));
      await advance(tester);
      expect(review, findsNothing);
      expect(today, findsOneWidget);
      await tap(tester, key('block'));
      expect(display(En.deloadWeek), findsOneWidget);
      expect(key('see-review'), findsNothing);
    });
  });

  reviewTest('text × 1.6 at 320 px: both screens hold', (tester) async {
    await pumpApp(tester, size: const Size(320, 568), text: 1.6);
    Future<void> scrollThrough(String list) async {
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 12; i++) {
        await tester.drag(key(list), const Offset(0, -200));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }

    await scrollThrough('review-list');
    await tap(tester, key('review-next'));
    await scrollThrough('adjustments-list');
    await tester.drag(key('adjustments-list'), const Offset(0, 4000));
    await tester.pumpAndSettle();
    await tap(tester, card(Muscle.shoulders, key('accept')));
    await scrollThrough('adjustments-list');
    await tap(tester, card(Muscle.calves, key('decline')));
    await scrollThrough('adjustments-list');
    expect(tester.widget<PrimaryButton>(key('save-choices')).label, En.done);
  });

  test('a review opened leaves the other explanations alone', () async {
    okValue(await ExplanationRepository(db).markSeen(Explanation.blockReview));
    expect(okValue(await ExplanationRepository(db).isSeen(Explanation.sessionProposal)), isFalse);
  });
}
