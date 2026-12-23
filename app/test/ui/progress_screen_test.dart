// Progress et ses écrans d'exercice (E06, stories 2 et 6), avec les vraies polices : l'onglet, la série, le calendrier,
// le bandeau de l'import, l'état vide, les muscles, le bloc, « Your lifts », la courbe, les cas limites et le texte
// agrandi. Bloc commencé le lundi 7 décembre 2026 : le mercredi 23
// est en semaine 3.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/progress_overview.dart';
import 'package:fluide/data/models/week_overview.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_theme.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide/ui/core/tab_bar.dart';
import 'package:fluide/ui/past_workout/past_workout_screen.dart';
import 'package:fluide/ui/progress/calendar_screen.dart';
import 'package:fluide/ui/progress/calendar_widgets.dart';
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

  ProgressViewModel viewModelOf(ProgressRepository repository) => ProgressViewModel(
    progressRepository: repository,
    blockRepository: BlockRepository(db, catalogue, now: clock.now),
    explanationRepository: ExplanationRepository(db, now: clock.now),
  );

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

  /// « Your lifts », en bas de Progress, après les muscles.
  Future<void> scrollToLifts(WidgetTester tester) =>
      tester.scrollUntilVisible(key('your-lifts'), 300, scrollable: find.byType(Scrollable).last);

  Future<void> openLift(WidgetTester tester, String id) async {
    await scrollToLifts(tester);
    await tap(tester, key('your-lifts'));
    await tester.scrollUntilVisible(key('lift-$id'), 200, scrollable: find.byType(Scrollable).last);
    await tap(tester, key('lift-$id'));
  }

  group('Progress', () {
    progressTest('E06-REQ-75 the left tab opens it; the three tabs are buttons named, Progress selected', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      expect(display(En.progressTitle), findsOneWidget);
      final handle = tester.ensureSemantics();
      await tester.pump();
      SemanticsData tab(String name) => tester.getSemantics(key(name)).getSemanticsData();
      for (final (name, label, isSelected) in [
        ('tab-progress', En.progressTitle, true),
        ('tab-today', En.today, false),
        ('tab-settings', En.settingsTitle, false),
      ]) {
        expect(tab(name).label, label);
        expect(tab(name).flagsCollection.isButton, isTrue, reason: name);
        expect(tab(name).flagsCollection.isSelected.toBoolOrNull(), isSelected, reason: name);
      }
      handle.dispose();
      expect(find.descendant(of: find.byType(FluideTabBar), matching: find.text(En.progressTitle)), findsOneWidget);
      expect(find.descendant(of: key('tab-progress'), matching: key('tab-active-background')), findsOneWidget);
      expect(find.descendant(of: key('tab-settings'), matching: key('tab-active-background')), findsNothing);
      // E06-REQ-74.9 : le fond de l'onglet actif en `outline`, à 3:1 sur la barre (testé dans fluide_theme_test).
      final active = tester.widget<Container>(key('tab-active-background')).decoration! as BoxDecoration;
      expect(active.color, fluideTheme.colorScheme.outline);
      expect(tester.getCenter(key('tab-progress')).dx, lessThan(tester.getCenter(key('tab-today')).dx));
      expect(tester.getCenter(key('tab-today')).dx, lessThan(tester.getCenter(key('tab-settings')).dx));
    });

    progressTest('E06-REQ-11.2 chest 8 / 6, back 3 / 6: the same sets done as Today, chest capped and last', (
      tester,
    ) async {
      await pumpProgress(
        tester,
        seed: () => insertLifts(db, december(22), [
          DoneLift(bench, List.filled(8, (40, 8))),
          DoneLift(pullUp, List.filled(3, (0, 8))),
        ]),
      );
      expect(inside('week-goal', find.text(En.setsDone(9, 24))), findsOneWidget);
      double top(Muscle m) => tester.getTopLeft(key('muscle-${m.key}')).dy;
      expect(top(Muscle.quads), lessThan(top(Muscle.back)));
      expect(top(Muscle.back), lessThan(top(Muscle.chest)));
      expect(inside('muscle-${Muscle.chest.key}', find.text('8 / 6')), findsOneWidget);
      // Today lit le même fait de la semaine (AD-16).
      final today = await tester.runAsync(() => WeekRepository(db, catalogue, now: clock.now).load());
      expect((today! as Ok<WeekOverview>).value.goal, (done: 9, target: 24));
    });

    progressTest('E06-REQ-32, 35 a deload, a perfect week, a week done: 3 in a row, the badge numbers block 2', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedRegularity(db));
      final badge = find.descendant(of: find.byType(ProgressReader), matching: key('block'));
      expect(find.descendant(of: badge, matching: display('Block 2 · Week 3/4')), findsOneWidget);
      expect(inside('streak', display('3')), findsOneWidget);
      expect(inside('streak', find.text(En.weeksInARow(3))), findsOneWidget);
      expect(inside('streak', find.text(En.bestStreak(3))), findsOneWidget);
      expect(inside('week-goal', find.text('This week: 1 of 3 workouts')), findsOneWidget);
      Finder week(String monday) => key('calendar-week-$monday');
      Finder mark(String monday, CalendarMark mark) =>
          find.descendant(of: week(monday), matching: key('mark-${mark.name}'));
      expect(mark('2026-11-23', CalendarMark.notDone), findsOneWidget);
      expect(find.descendant(of: week('2026-11-23'), matching: find.text('1/3')), findsOneWidget);
      expect(mark('2026-11-30', CalendarMark.deloadDone), findsOneWidget);
      expect(find.descendant(of: week('2026-11-30'), matching: find.text(En.deload)), findsOneWidget);
      expect(mark('2026-12-07', CalendarMark.perfect), findsOneWidget);
      expect(mark('2026-12-14', CalendarMark.done), findsOneWidget);
      // La semaine en cours : pointillés, « 1/3 » et « Now » (E06-REQ-37.1).
      expect(mark('2026-12-21', CalendarMark.current), findsOneWidget);
      expect(find.descendant(of: week('2026-12-21'), matching: find.text('1/3')), findsOneWidget);
      expect(find.descendant(of: week('2026-12-21'), matching: find.text(En.now)), findsOneWidget);
      // E06-REQ-74.8, un mercredi : seuls les jours après l'anneau d'aujourd'hui, dans la semaine en cours, sont « à
      // venir », dans leur teinte lisible (4,68:1, testée dans fluide_theme_test).
      final accents = fluideTheme.extension<FluideAccents>()!;
      final upcoming = <String>[];
      for (final monday in ['2026-11-23', '2026-11-30', '2026-12-07', '2026-12-14', '2026-12-21']) {
        for (final text in tester.widgetList<Text>(find.descendant(of: week(monday), matching: find.byType(Text)))) {
          if (int.tryParse(text.data ?? '') == null || text.data!.contains('/')) continue;
          if (text.style?.color == accents.textUpcoming) upcoming.add('$monday:${text.data}');
        }
      }
      expect(upcoming, ['2026-12-21:24', '2026-12-21:25', '2026-12-21:26', '2026-12-21:27']);
      final todayRing = find.descendant(of: week('2026-12-21'), matching: find.text('23'));
      expect(
        tester.getCenter(find.descendant(of: week('2026-12-21'), matching: find.text('24'))).dx,
        greaterThan(tester.getCenter(todayRing).dx),
      );
      // Une seule mention sous la date : 44 de haut, même la semaine en cours qui n'est pas un deload.
      for (final monday in ['2026-11-23', '2026-11-30', '2026-12-07', '2026-12-14', '2026-12-21']) {
        expect(tester.getSize(week(monday)).height, 44, reason: monday);
      }
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(tester.getSemantics(week('2026-11-30')).label, 'Week of Nov 30, deload, done, 3 of 3 workouts');
      expect(tester.getSemantics(week('2026-12-07')).label, 'Week of Dec 7, perfect, 3 of 3 workouts');
      expect(tester.getSemantics(week('2026-12-21')).label, 'Week of Dec 21, this week, 1 of 3 workouts');
      handle.dispose();
      // Chaque statut a la même place, quelle que soit sa marque (E06-REQ-74.3).
      final sizes = {
        for (final m in ['2026-11-23', '2026-11-30', '2026-12-07', '2026-12-21'])
          tester.getSize(find.descendant(of: week(m), matching: find.byType(WeekMark))),
      };
      expect(sizes, {const Size(32, 32)});
    });

    progressTest('E06-REQ-32.4 Full calendar opens the months, the most recent first, back to Progress', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedRegularity(db));
      expect(find.text(En.fullCalendarSince(DateTime(2026, 11, 23))), findsOneWidget);
      await tap(tester, key('full-calendar'));
      expect(find.byType(CalendarScreen), findsOneWidget);
      expect(find.byType(FluideTabBar), findsNothing);
      expect(display(En.calendarTitle), findsOneWidget);
      expect(find.text('Since Nov 23 · 11 workouts · tap a week to open it'), findsOneWidget);
      // La semaine du 30 novembre a son jeudi en décembre.
      expect(tester.getTopLeft(display('December 2026')).dy, lessThan(tester.getTopLeft(display('November 2026')).dy));
      expect(
        find.descendant(of: key('calendar-month-2026-12'), matching: key('calendar-week-2026-11-30')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: key('calendar-month-2026-11'), matching: key('calendar-week-2026-11-23')),
        findsOneWidget,
      );
      await tester.ensureVisible(key('calendar-legend'));
      final back = find.byType(IconButton).first;
      expect(tester.getSize(back), const Size(48, 48));
      await tap(tester, back);
      expect(find.byType(CalendarScreen), findsNothing);
      expect(key('full-calendar'), findsOneWidget);
    });

    progressTest('E06-REQ-32.7, 32.11 after the import, the banner; Got it hides it for good', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await seedRegularity(db);
          await (db.update(db.plannedWeeks)..where((w) => w.weekStart.isNotValue('2026-12-21'))).write(
            const PlannedWeeksCompanion(isAssumed: Value(true)),
          );
        },
      );
      expect(inside('history-in', find.text(En.historyInTitle)), findsOneWidget);
      expect(
        inside('history-in', find.text(En.historyInBody(10, DateTime(2026, 11, 24, 18), DateTime(2026, 12, 17, 18)))),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(key('history-in')).dy,
        lessThan(tester.getTopLeft(key('streak')).dy),
        reason: 'le bandeau est au-dessus de la série',
      );
      await tester.tap(key('history-in-got-it'));
      await tester.pump();
      expect(key('history-in'), findsNothing, reason: 'il disparaît aussitôt');
      await tester.pumpAndSettle();
      final seen = await tester.runAsync(
        () => (db.select(db.seenExplanations)..where((e) => e.key.equals('history_in'))).get(),
      );
      expect(seen, hasLength(1));
      await tap(tester, key('tab-today'));
      await tap(tester, key('tab-progress'));
      expect(key('history-in'), findsNothing);
    });

    progressTest('E06-REQ-35.3 the first week done: Your first week is done', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await startBlock(db, '2026-12-14');
          await planWeek(db, '2026-12-14', 1);
          await insertLifts(db, december(15), [
            DoneLift(bench, [(40, 8)]),
          ]);
        },
      );
      expect(inside('streak', display('1')), findsOneWidget);
      expect(inside('streak', find.text(En.weeksInARow(1))), findsOneWidget);
      expect(inside('streak', find.text(En.firstWeekDone)), findsOneWidget);
    });

    progressTest('E06-REQ-38.2 a week missed: the streak starts again, without a word against it', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await startBlock(db, '2026-12-07');
          await planWeek(db, '2026-12-14', 3);
          await insertLifts(db, december(15), [
            DoneLift(bench, [(40, 8)]),
          ]);
          await insertLifts(db, december(22), [
            DoneLift(bench, [(40, 8)]),
          ]);
        },
      );
      expect(inside('streak', display('0')), findsOneWidget);
      expect(inside('streak', find.text(En.startStreak)), findsOneWidget);
      expect(find.textContaining('lost'), findsNothing);
      expect(find.textContaining('broke'), findsNothing);
    });

    progressTest('E06-REQ-36 a deload week: the yellow label and the line that it keeps the streak', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await startBlock(db, '2026-11-23', deload: '2026-12-21');
          // Le bilan du bloc déjà ouvert : Today s'ouvre sans lui.
          await db.into(db.blockReviews).insert(BlockReviewsCompanion.insert(startWeek: '2026-11-23', openedAt: 0));
          await insertLifts(db, december(22), [
            DoneLift(bench, [(30, 8)]),
          ], isDeload: true);
        },
      );
      expect(inside('week-goal', find.textContaining('· deload')), findsOneWidget);
      expect(inside('week-goal', find.text(En.deloadKeepsStreak)), findsOneWidget);
      expect(find.descendant(of: key('calendar-week-2026-12-21'), matching: find.text(En.deload)), findsOneWidget);
      // Le deload en cours (15.3) : « Now » puis « Deload », sur une rangée de 52.
      final now = find.descendant(of: key('calendar-week-2026-12-21'), matching: find.text(En.now));
      expect(now, findsOneWidget);
      final deload = find.descendant(of: key('calendar-week-2026-12-21'), matching: find.text(En.deload));
      expect(tester.getTopLeft(now).dy, lessThan(tester.getTopLeft(deload).dy));
      // E06-REQ-37.3 : seule cette rangée passe de 44 à 52.
      expect(tester.getSize(key('calendar-week-2026-12-21')).height, 52);
    });

    progressTest('E06-REQ-32.8 nothing logged: the empty card, Go to Today, the current week alone', (tester) async {
      await pumpProgress(tester);
      expect(inside('progress-empty', display(En.nothingYetTitle)), findsOneWidget);
      expect(find.text(En.nothingYetBody), findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-week-2026-12-21')), findsOneWidget);
      for (final absent in ['streak', 'your-lifts', 'full-calendar', 'calendar-legend']) {
        expect(key(absent), findsNothing, reason: absent);
      }
      expect(find.text(En.byMuscle.toUpperCase()), findsNothing);
      await tap(tester, key('go-to-today'));
      expect(find.byType(ProgressScreen), findsNothing);
      expect(find.byType(FluideTabBar), findsOneWidget);
    });

    progressTest('E06-REQ-32.9 text × 2: the calendar becomes a list of weeks, the most recent first', (tester) async {
      await pumpProgress(tester, text: 2, seed: () => seedRegularity(db));
      expect(find.byType(CalendarWeekRow), findsNothing);
      await tester.scrollUntilVisible(key('calendar-week-2026-11-23'), 300, scrollable: find.byType(Scrollable).last);
      Finder detail(String monday, String text) =>
          find.descendant(of: key('calendar-week-$monday'), matching: find.text(text));
      expect(detail('2026-11-23', '1 of 3 workouts'), findsOneWidget);
      expect(detail('2026-11-30', 'Deload · done'), findsOneWidget);
      expect(detail('2026-12-07', 'Perfect week'), findsOneWidget);
      expect(detail('2026-12-14', 'Done'), findsOneWidget);
      expect(
        tester.getTopLeft(key('calendar-week-2026-12-07')).dy,
        lessThan(tester.getTopLeft(key('calendar-week-2026-11-23')).dy),
      );
      expect(tester.takeException(), isNull);
      await tap(tester, key('full-calendar'));
      await tester.fling(find.byType(Scrollable).last, const Offset(0, -4000), 4000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CalendarWeekItem), findsWidgets);
    });

    progressTest('the badge opens the block sheet; the deload brought forward shows at once', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      final badge = find.descendant(of: find.byType(ProgressReader), matching: key('block'));
      expect(find.descendant(of: badge, matching: display('Block 1 · Week 3/4')), findsOneWidget);
      await tap(tester, badge);
      await tap(tester, key('deload-now'));
      await tap(tester, key('start-deload'));
      // Le bilan des semaines finies s'ouvre par-dessus (E06-REQ-18) ; fermé, Progress est derrière.
      await tap(tester, key('close-review'));
      expect(find.descendant(of: badge, matching: display('Block 1 · Deload')), findsOneWidget);
    });

    progressTest('E06-REQ-13.1 before any block: no badge', (tester) async {
      await tester.runAsync(() async {
        await seedWeek(db);
        await insertLifts(db, december(22), [
          DoneLift(bench, [(40, 8)]),
        ]);
      });
      final viewModel = viewModelOf(_CountingRepository(db, catalogue, clock));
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
      expect(find.descendant(of: key('calendar-week-2026-12-21'), matching: find.text(En.now)), findsOneWidget);
    });

    progressTest('hidden, it reads nothing; shown again, it is up to date', (tester) async {
      await tester.runAsync(() => seedWeek(db));
      final repository = _CountingRepository(db, catalogue, clock);
      final viewModel = viewModelOf(repository);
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
      expect(find.text(En.setsDone(6, 24)), findsOneWidget);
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
      await tester.tap(key('progress-retry'));
      await tester.pumpAndSettle();
      expect(find.text(En.progressReadError), findsNothing);
      expect(key('week-goal'), findsOneWidget);
    });

    progressTest('back in the app on Monday: the new week, from zero', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      expect(inside('week-goal', find.textContaining('This week: 0 of')), findsNothing);
      clock.current = december(28, 7);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(inside('week-goal', find.textContaining('This week: 0 of')), findsOneWidget);
      expect(key('calendar-week-2026-12-28'), findsOneWidget);
    });
  });

  group('Your lifts', () {
    progressTest('E06-REQ-14.1, 15.1 the two focus lifts first, ten lifts in all, each opens its screen', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await scrollToLifts(tester);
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
      await scrollToLifts(tester);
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
      await tester.scrollUntilVisible(key('full-calendar'), -300, scrollable: find.byType(Scrollable).last);
      await tap(tester, key('full-calendar'));
      await scrollToEnd();
      expect(find.byType(CalendarScreen), findsOneWidget);
      await tap(tester, find.byType(IconButton).first);
      await tester.fling(find.byType(Scrollable).last, const Offset(0, 4000), 4000);
      await tester.pumpAndSettle();
      await openLift(tester, longest);
      expect(tester.takeException(), isNull);
      expect(find.byType(LiftChart), findsOneWidget);
      await scrollToEnd();
      expect(find.text(En.bestSetNote), findsOneWidget);
    });
  }

  group('E06 story 7 a week of the calendar opens its workouts', () {
    Finder open(String monday) => key('calendar-open-$monday');

    progressTest('E06-REQ-40.1, 40.3 full calendar: one workout opens it; three open the sheet of the week', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedRegularity(db));
      await tap(tester, key('full-calendar'));
      await tap(tester, open('2026-11-23'));
      expect(find.byType(PastWorkoutScreen), findsOneWidget);
      expect(find.textContaining('Tue, Nov 24 · Gym · 1 set'), findsOneWidget);
      expect(find.text(En.calendarTitle), findsOneWidget, reason: 'back label');
      await tap(tester, key('past-back'));
      expect(find.byType(CalendarScreen), findsOneWidget);

      await tap(tester, open('2026-12-14'));
      expect(display('Week of Dec 14 · 3 workouts'), findsOneWidget);
      final rows = find.descendant(of: key('week-workouts'), matching: find.byType(CalendarWorkoutTile));
      expect(rows, findsNWidgets(3));
      expect(find.text('Tue, Dec 15 · Gym · 1 set'), findsOneWidget);
      // Dans l'ordre des jours.
      expect(
        tester.getTopLeft(find.text('Mon, Dec 14 · Gym · 1 set')).dy,
        lessThan(tester.getTopLeft(find.text('Thu, Dec 17 · Gym · 1 set')).dy),
      );
      for (var i = 0; i < 3; i++) {
        expect(tester.getSize(rows.at(i)).height, greaterThanOrEqualTo(64));
      }
      await tap(tester, find.text('Tue, Dec 15 · Gym · 1 set'));
      expect(find.byType(PastWorkoutScreen), findsOneWidget);
      expect(find.textContaining('Tue, Dec 15'), findsOneWidget);
    });

    progressTest('E06-REQ-40.1 the Progress mini-calendar opens a week the same way', (tester) async {
      await pumpProgress(tester, seed: () => seedRegularity(db));
      await tap(tester, open('2026-12-21'));
      expect(find.byType(PastWorkoutScreen), findsOneWidget);
      expect(find.textContaining('Tue, Dec 22'), findsOneWidget);
      // La flèche revient à Progress, et le dit.
      expect(
        find.descendant(of: find.byType(PastWorkoutScreen), matching: find.text(En.progressTitle)),
        findsOneWidget,
      );
      expect(find.text(En.calendarTitle), findsNothing);
      await tap(tester, key('past-back'));
      expect(find.byType(PastWorkoutScreen), findsNothing);
      expect(find.byType(ProgressScreen), findsOneWidget);
      expect(find.byType(CalendarScreen), findsNothing);
    });

    progressTest('E06-REQ-40.5 a week without a workout does not open; the screen reader reads one button per week', (
      tester,
    ) async {
      await pumpProgress(
        tester,
        seed: () async {
          await planWeek(db, '2026-12-14', 3);
          await planWeek(db, '2026-12-21', 3);
          await insertLifts(db, december(8), [
            DoneLift(bench, [(40, 8)]),
          ]);
          await insertLifts(db, december(22), [
            DoneLift(bench, [(40, 8)]),
          ]);
        },
      );
      expect(open('2026-12-14'), findsNothing);
      expect(open('2026-12-21'), findsOneWidget);
      final handle = tester.ensureSemantics();
      await tester.pump();
      SemanticsData week(String monday) => tester.getSemantics(key('calendar-week-$monday')).getSemanticsData();
      expect(week('2026-12-21').flagsCollection.isButton, isTrue);
      expect(week('2026-12-21').label, 'Week of Dec 21, this week, 1 of 3 workouts');
      expect(week('2026-12-21').hasAction(SemanticsAction.tap), isTrue);
      expect(week('2026-12-14').flagsCollection.isButton, isFalse);
      expect(week('2026-12-14').hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
    });

    for (final (name, size) in [
      ('390', const Size(390, 844)),
      ('375', const Size(375, 812)),
      ('320', const Size(320, 640)),
    ]) {
      progressTest('E06-REQ-40.7 at $name: each week that opens is at least 44 tall, from the date to the status', (
        tester,
      ) async {
        await pumpProgress(tester, seed: () => seedRegularity(db), size: size);
        Future<void> check() async {
          final rows = find.byWidgetPredicate(
            (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('calendar-open-'),
          );
          expect(rows, findsWidgets);
          Rect? previous;
          for (var i = 0; i < rows.evaluate().length; i++) {
            final row = rows.at(i);
            final rect = tester.getRect(row);
            expect(rect.height, greaterThanOrEqualTo(44), reason: '$row');
            final date = find.descendant(of: row, matching: find.byType(Text)).first;
            final mark = find.descendant(of: row, matching: find.byType(WeekMark));
            expect(rect.left, lessThanOrEqualTo(tester.getRect(date).left + 0.5));
            expect(rect.right, greaterThanOrEqualTo(tester.getRect(mark).right - 0.5));
            // Aucun chevauchement avec la rangée d'avant.
            if (previous != null && previous.left == rect.left) {
              expect(rect.top, greaterThanOrEqualTo(previous.bottom - 0.5));
            }
            previous = rect;
          }
        }

        await check();
        await tap(tester, key('full-calendar'));
        await check();
      });
    }

    progressTest('E06-REQ-32.9, 40.1 text × 2: each week of the list opens too', (tester) async {
      await pumpProgress(tester, seed: () => seedRegularity(db), text: 2);
      await tap(tester, key('full-calendar'));
      await tester.scrollUntilVisible(open('2026-11-23'), 300, scrollable: find.byType(Scrollable).last);
      expect(tester.getSize(open('2026-11-23')).height, greaterThanOrEqualTo(44));
      await tap(tester, open('2026-11-23'));
      expect(find.byType(PastWorkoutScreen), findsOneWidget);
    });
  });
}

/// Une semaine prévue de [sessions] séances ; avec [isPerfect], déjà mesurée : parfaite ou non, elle n'est plus
/// remesurée à l'ouverture.
Future<void> planWeek(AppDatabase db, String monday, int sessions, {bool? isPerfect}) => db
    .into(db.plannedWeeks)
    .insertOnConflictUpdate(
      PlannedWeeksCompanion.insert(
        weekStart: monday,
        plannedSessions: sessions,
        isComplete: Value(isPerfect == null ? null : true),
        isPerfect: Value(isPerfect),
      ),
    );

/// Le bloc 1 du 9 novembre, son deload la semaine du 30, puis le bloc 2 du 7 décembre. Le 23 novembre, 1 séance sur
/// 3 ; le deload, 3 sur 3 ; le 7 décembre, 3 sur 3 et parfaite ; le 14, 3 sur 3 ; la semaine en cours, 1 sur 3.
Future<void> seedRegularity(AppDatabase db) async {
  await startBlock(db, '2026-11-09', deload: '2026-11-30');
  await startBlock(db, '2026-12-07');
  for (final (monday, perfect) in [
    ('2026-11-23', false),
    ('2026-11-30', false),
    ('2026-12-07', true),
    ('2026-12-14', false),
    ('2026-12-21', null),
  ]) {
    await planWeek(db, monday, 3, isPerfect: perfect);
  }
  for (final at in [
    DateTime(2026, 11, 24, 18),
    DateTime(2026, 12, 1, 18),
    DateTime(2026, 12, 2, 18),
    DateTime(2026, 12, 4, 18),
    december(8),
    december(10),
    december(12),
    december(14),
    december(15),
    december(17),
    december(22),
  ]) {
    await insertLifts(db, at, [
      DoneLift(bench, [(40, 8)]),
    ], isDeload: at.month == 12 && at.day <= 6);
  }
}
