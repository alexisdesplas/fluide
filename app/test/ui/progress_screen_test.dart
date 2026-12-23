// Progress et ses écrans d'exercice (E06, story 2), avec les vraies polices : l'onglet, la semaine, les muscles, le bloc,
// « Your lifts », la courbe, les cas limites et le texte agrandi. Bloc commencé le lundi 7 décembre 2026 : le mercredi 23
// est en semaine 3.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/progress_overview.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_theme.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide/ui/core/tab_bar.dart';
import 'package:fluide/ui/progress/lift_chart.dart';
import 'package:fluide/ui/progress/lift_screen.dart';
import 'package:fluide/ui/progress/lifts_screen.dart';
import 'package:fluide/ui/progress/progress_screen.dart';
import 'package:fluide/ui/progress/progress_view_model.dart';
import 'package:fluide/ui/progress/progress_widgets.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
import '../fixtures/progress_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

/// Démonte l'app à la fin : la base relâche ses lectures avant d'être fermée.
void progressTest(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}

/// Compte les lectures.
class _CountingRepository extends ProgressRepository {
  _CountingRepository(AppDatabase db, Catalogue catalogue, TestClock clock)
    : super(db, catalogue, WeekRepository(db, catalogue, now: clock.now), now: clock.now);
  int reads = 0;

  @override
  Future<Result<ProgressOverview>> load() {
    reads++;
    return super.load();
  }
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

  Finder key(String value) => find.byKey(ValueKey(value));
  Finder display(String text) => find.text(text.toUpperCase());
  Finder inside(String parent, Finder finder) => find.descendant(of: key(parent), matching: finder);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// L'app ouverte sur Progress.
  Future<void> pumpProgress(
    WidgetTester tester, {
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
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now));
    await tester.pumpAndSettle();
    await tap(tester, key('tab-progress'));
  }

  Future<void> openLift(WidgetTester tester, String id) async {
    await tap(tester, key('your-lifts'));
    await tester.scrollUntilVisible(key('lift-$id'), 200, scrollable: find.byType(Scrollable).last);
    await tap(tester, key('lift-$id'));
  }

  group('Progress', () {
    progressTest('the left tab opens it, with the dot under it; Today and Settings keep theirs', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      expect(display(En.progressTitle), findsOneWidget);
      SemanticsData tab(String name) => tester.getSemantics(key(name)).getSemanticsData();
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(tab('tab-progress').flagsCollection.isSelected.toBoolOrNull(), isTrue);
      expect(tab('tab-today').flagsCollection.isSelected.toBoolOrNull(), isFalse);
      handle.dispose();
      expect(tester.getCenter(key('tab-progress')).dx, lessThan(tester.getCenter(key('tab-today')).dx));
      expect(tester.getCenter(key('tab-today')).dx, lessThan(tester.getCenter(key('tab-settings')).dx));
    });

    progressTest('E06-REQ-11.1, 12.1 chest 8 / 6, back 3 / 6: 9 of 24 sets, chest capped and last', (tester) async {
      await pumpProgress(
        tester,
        seed: () => insertLifts(db, december(22), [
          DoneLift(bench, List.filled(8, (40, 8))),
          DoneLift(pullUp, List.filled(3, (0, 8))),
        ]),
      );
      // 9 sur 24 : 37,5 %, arrondi vers le bas, le même que Today (AD-16).
      expect(inside('week-goal', find.text('37%')), findsOneWidget);
      expect(find.text('9 of 24 sets'), findsOneWidget);
      double top(Muscle m) => tester.getTopLeft(key('muscle-${m.key}')).dy;
      expect(top(Muscle.quads), lessThan(top(Muscle.back)));
      expect(top(Muscle.back), lessThan(top(Muscle.chest)));
      expect(inside('muscle-${Muscle.chest.key}', find.text('8 / 6')), findsOneWidget);
    });

    progressTest('E06-REQ-13.1 three weeks logged: three percentages, W4 and the deload without', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await tester.ensureVisible(key('this-block'));
      Finder percent(int week) => inside('block-week-$week', find.textContaining('%'));
      for (final week in [1, 2, 3]) {
        expect(percent(week), findsOneWidget, reason: 'semaine $week');
      }
      for (final week in [4, 5]) {
        expect(percent(week), findsNothing, reason: 'semaine $week');
      }
    });

    progressTest('the badge opens the block sheet; the deload brought forward shows at once', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      final badge = find.descendant(of: find.byType(ProgressReader), matching: key('block'));
      expect(find.descendant(of: badge, matching: display('Week 3 / 4')), findsOneWidget);
      await tap(tester, badge);
      await tap(tester, key('deload-now'));
      await tap(tester, key('start-deload'));
      // Le bilan des semaines finies s'ouvre par-dessus (E06-REQ-18) ; fermé, Progress est derrière.
      await tap(tester, key('close-review'));
      await tester.ensureVisible(key('this-block'));
      await tester.pumpAndSettle();
      final handle = tester.ensureSemantics();
      await tester.pump();
      String status(int week) => tester.getSemantics(key('block-week-$week')).label;
      expect(status(1), matches(r'^Week 1, \d+%, done$'));
      expect(status(3), 'Week 3, skipped');
      expect(status(5), matches(r'^Deload, \d+%, this week$'));
      handle.dispose();
      expect(find.descendant(of: badge, matching: display(En.deload)), findsOneWidget);
    });

    progressTest('13.7 nothing logged: 0 %, Your lifts does not open', (tester) async {
      await pumpProgress(tester);
      expect(inside('week-goal', find.text('0%')), findsOneWidget);
      expect(find.text(En.liftsNotYet), findsOneWidget);
      await tap(tester, key('your-lifts'));
      expect(find.byType(FluideTabBar), findsOneWidget);
    });

    progressTest('E06-REQ-13.1 before any block: neither badge nor block card', (tester) async {
      await tester.runAsync(() => seedWeek(db));
      final viewModel = ProgressViewModel(
        progressRepository: _CountingRepository(db, catalogue, clock),
        blockRepository: BlockRepository(db, catalogue, now: clock.now),
      );
      addTearDown(viewModel.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: fluideTheme,
          home: ProgressScreen(viewModel: viewModel),
        ),
      );
      await tester.pumpAndSettle();
      expect(key('week-goal'), findsOneWidget);
      expect(key('block'), findsNothing);
      expect(key('this-block'), findsNothing);
    });

    progressTest('hidden, it reads nothing; shown again, it is up to date', (tester) async {
      await tester.runAsync(() => seedWeek(db));
      final repository = _CountingRepository(db, catalogue, clock);
      final viewModel = ProgressViewModel(
        progressRepository: repository,
        blockRepository: BlockRepository(db, catalogue, now: clock.now),
      );
      addTearDown(viewModel.dispose);
      Future<void> show(bool isVisible) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: fluideTheme,
            home: TickerMode(
              enabled: isVisible,
              child: ProgressScreen(viewModel: viewModel),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(true);
      await show(false);
      final reads = repository.reads;
      await tester.runAsync(() => insertLifts(db, december(22), [DoneLift(bench, List.filled(6, (40, 8)))]));
      await tester.pumpAndSettle();
      expect(repository.reads, reads);
      await show(true);
      expect(repository.reads, reads + 1);
      expect(find.text('25%'), findsOneWidget);
    });

    progressTest('13.8 unreadable: the message, then Try again shows it', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await tester.runAsync(() => db.customStatement('ALTER TABLE exercise_settings RENAME TO hidden'));
      // L'app revient au premier plan : tout est relu.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text(En.progressReadError), findsOneWidget);
      expect(display(En.progressTitle), findsOneWidget);
      expect(key('week-goal'), findsNothing);
      await tester.runAsync(() => db.customStatement('ALTER TABLE hidden RENAME TO exercise_settings'));
      await tap(tester, key('progress-retry'));
      expect(find.text(En.progressReadError), findsNothing);
      expect(key('week-goal'), findsOneWidget);
    });

    progressTest('back in the app on Monday: the new week, from zero', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      expect(inside('week-goal', find.text('0%')), findsNothing);
      clock.current = december(28, 7);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(inside('week-goal', find.text('0%')), findsOneWidget);
    });
  });

  group('Your lifts', () {
    progressTest('E06-REQ-14.1, 15.1 the two focus lifts first, ten lifts in all, each opens its screen', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      expect(find.text(En.focusLiftsGoingUp(2)), findsOneWidget);
      await tap(tester, key('your-lifts'));
      expect(find.byType(FluideTabBar), findsNothing);
      double top(String id) => tester.getTopLeft(key('lift-$id')).dy;
      expect(top(bench), lessThan(top(pullUp)));
      expect(top(pullUp), lessThan(top(otherLifts.first)));
      expect(inside('lift-$bench', find.text('40 kg × 8 · week 1: 37.5 kg × 8')), findsOneWidget);
      expect(inside('lift-$bench', display(En.liftUp)), findsOneWidget);
      expect(inside('lift-$pullUp', find.text('8 reps · week 1: 6 reps')), findsOneWidget);
      expect(inside('lift-${otherLifts.first}', display(En.liftUp)), findsNothing);
      for (final id in [bench, pullUp, ...otherLifts]) {
        await tester.scrollUntilVisible(key('lift-$id'), 100, scrollable: find.byType(Scrollable).last);
        await tap(tester, key('lift-$id'));
        expect(display(catalogue.byId(id)!.name), findsOneWidget);
        expect(key('lift-card'), findsOneWidget);
        await tester.tap(find.byType(IconButton).last);
        await tester.pumpAndSettle();
      }
    });

    progressTest('a focus lift never logged says so and does not open', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await seedSixWeeks(db);
          await chooseFocus(db, 'souleve-de-terre-roumain', 3);
        },
      );
      await tap(tester, key('your-lifts'));
      expect(inside('lift-souleve-de-terre-roumain', find.text(En.liftNotLogged)), findsOneWidget);
      await tap(tester, key('lift-souleve-de-terre-roumain'));
      expect(find.byType(LiftsScreen), findsOneWidget);
      expect(find.byType(LiftScreen), findsNothing);
    });
  });

  group('a lift', () {
    LiftCurve curveOf(WidgetTester tester) => tester.widget<LiftChart>(find.byType(LiftChart)).curve;

    progressTest('E06-REQ-31.1, 17.1 six weeks of bench press, the block start marked, no tempo nor Tabata', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLift(tester, bench);
      expect(display('40 kg × 8'), findsOneWidget);
      expect(find.text(En.thisWeek), findsOneWidget);
      expect(display(En.liftGoingUp), findsOneWidget);
      final curve = curveOf(tester);
      expect([for (final p in curve.points) p.value], [35, 35, 37.5, 37.5, 40, 40]);
      expect(curve.mondays[curve.blockStart!], december(7, 0));
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(
        tester.getSemantics(key('lift-chart')).label,
        'Weight from November 16 to December 21, block started December 7',
      );
      handle.dispose();
      final date = find.text('November 16'), value = find.text('35 kg × 8').last;
      expect(date, findsOneWidget);
      expect(tester.getRect(date).left, 20);
      expect(tester.getRect(value).right, 370, reason: 'la valeur est à droite');
      expect(find.textContaining('80 kg'), findsNothing);
      expect(find.textContaining('90 kg'), findsNothing);
    });

    progressTest('E06-REQ-31.2 pull-ups without added load: the curve is in reps', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLift(tester, pullUp);
      expect(display('8 reps'), findsOneWidget);
      expect(find.text('${En.thisWeek}, ${En.bodyweight}'), findsOneWidget);
      final curve = curveOf(tester);
      expect(curve.isInReps, isTrue);
      expect([for (final p in curve.points) p.value], [5, 5, 6, 6, 7, 8]);
    });

    progressTest('13.6 only one week logged: its value, and no curve yet', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLift(tester, squat);
      expect(display('20 kg × 10'), findsOneWidget);
      expect(find.text(En.lastWeek), findsOneWidget);
      expect(find.text(En.curveStartsLater), findsOneWidget);
      expect(find.byType(LiftChart), findsNothing);
    });

    progressTest('not done for six weeks: its last weeks, without a curve', (tester) async {
      clock.current = DateTime(2027, 3, 10, 18);
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLift(tester, bench);
      expect(find.text(En.notDoneInSixWeeks), findsOneWidget);
      expect(find.text('week of December 21, 2026'), findsOneWidget);
      expect(find.text('December 21, 2026'), findsOneWidget);
    });

    progressTest('a deload week is named in the list', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await seedSixWeeks(db);
          await insertLifts(db, december(23, 7), const [
            DoneLift(squat, [(12.5, 10)]),
          ], isDeload: true);
        },
      );
      await openLift(tester, squat);
      expect(find.text('December 21 · deload'), findsOneWidget);
      expect(find.text('${En.thisWeek}, deload'), findsOneWidget);
    });
  });

  test('the marks of the chart: a round step around the values, never below zero', () {
    expect(chartScale(35, 40, minStep: 5), (bottom: 30, middle: 35, top: 40));
    expect(chartScale(5, 8, minStep: 1), (bottom: 4, middle: 6, top: 8));
    expect(chartScale(0, 2.5, minStep: 5), (bottom: 0, middle: 5, top: 10));
    expect(chartScale(1, 1, minStep: 1), (bottom: 0, middle: 1, top: 2));
    expect(chartScale(60, 142.5, minStep: 5), (bottom: 50, middle: 100, top: 150));
    expect(chartScale(80, 80.0001, minStep: 5), (bottom: 70, middle: 75, top: 80));
  });

  for (final (size, text) in [(const Size(320, 568), 1.0), (const Size(320, 568), 1.6), (const Size(390, 844), 2.0)]) {
    progressTest('text × $text at ${size.width.toInt()} px: the three screens fit, down to their end', (tester) async {
      // Le nom le plus long du catalogue, une poulie et des centaines de livres.
      final longest = catalogue.exercises.reduce((a, b) => a.name.length >= b.name.length ? a : b).id;
      await pumpProgress(
        tester,
        size: size,
        text: text,
        seed: () async {
          await seedSixWeeks(db);
          await chooseFocus(db, longest, 0);
          for (final (day, lbs) in [(8, 180), (22, 220)]) {
            await insertLifts(db, december(day, 9), [
              DoneLift(longest, [(lbsToKg(lbs), 12)], pulleyRatio: 0.5),
            ]);
          }
        },
      );
      Future<void> scrollToEnd() async {
        await tester.fling(find.byType(Scrollable).last, const Offset(0, -4000), 4000);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await scrollToEnd();
      expect(find.text(En.cappedByMuscle), findsOneWidget);
      await tester.fling(find.byType(Scrollable).last, const Offset(0, 4000), 4000);
      await tester.pumpAndSettle();
      await openLift(tester, longest);
      expect(tester.takeException(), isNull);
      expect(find.byType(LiftChart), findsOneWidget);
      await scrollToEnd();
      expect(find.text(En.bestSetNote), findsOneWidget);
    });
  }
}
