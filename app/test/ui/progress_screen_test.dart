// Progress et ses écrans d'exercice (E06, stories 2, 6 et 8), avec les vraies polices : l'onglet, la série, le
// calendrier, le bandeau de l'import, l'état vide, les muscles, le bloc, les exercices et leur recherche, les barres, les
// cas limites et le texte agrandi. Bloc commencé le lundi 7 décembre 2026 : le mercredi 23
// est en semaine 3.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/progress_overview.dart';
import 'package:fluide/data/models/week_overview.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart' show profileRow;
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_components.dart';
import 'package:fluide/ui/core/fluide_icon.dart';
import 'package:fluide/ui/core/fluide_theme.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide/ui/core/tab_bar.dart';
import 'package:fluide/ui/past_workout/past_workout_screen.dart';
import 'package:fluide/ui/progress/calendar_screen.dart';
import 'package:fluide/ui/progress/calendar_widgets.dart';
import 'package:fluide/ui/progress/lift_bars.dart';
import 'package:fluide/ui/progress/lift_screen.dart';
import 'package:fluide/ui/progress/lifts_screen.dart';
import 'package:fluide/ui/progress/muscle_screen.dart';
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

  /// [seedSixWeeks], les semaines du 7 et du 14 décembre faites : le bloc du 7 est en semaine 3 (E06-REQ-76.1).
  Future<void> seedSixWeeksDone() async {
    await seedSixWeeks(db);
    for (final monday in ['2026-12-07', '2026-12-14']) {
      await db.into(db.plannedWeeks).insert(PlannedWeeksCompanion.insert(weekStart: monday, plannedSessions: 1));
    }
  }

  /// La liste de l'écran en cours : ni le champ de recherche, ni les barres d'un exercice, qui défilent aussi.
  Finder list() => find.descendant(of: key('progress-list'), matching: find.byType(Scrollable)).first;

  /// « Lifts », en bas de Progress, après les muscles.
  Future<void> scrollToLifts(WidgetTester tester) =>
      tester.scrollUntilVisible(key('all-lifts'), 300, scrollable: list());

  /// La liste des exercices, ouverte par « All N ».
  Future<void> openLifts(WidgetTester tester) async {
    await scrollToLifts(tester);
    await tap(tester, key('all-lifts'));
  }

  Future<void> openLift(WidgetTester tester, String id) async {
    await openLifts(tester);
    await tester.scrollUntilVisible(key('lift-$id'), 200, scrollable: list());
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
      // Les muscles viennent après les badges : la liste les montre en entier.
      await tester.scrollUntilVisible(key('muscle-${Muscle.chest.key}'), 100, scrollable: list());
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
      for (final absent in ['streak', 'lifts-section', 'full-calendar', 'calendar-legend']) {
        expect(key(absent), findsNothing, reason: absent);
      }
      expect(find.text(En.musclesTitle.toUpperCase()), findsNothing);
      await tap(tester, key('go-to-today'));
      expect(find.byType(ProgressScreen), findsNothing);
      expect(find.byType(FluideTabBar), findsOneWidget);
    });

    progressTest('E06-REQ-32.9 text × 2: the calendar becomes a list of weeks, the most recent first', (tester) async {
      await pumpProgress(tester, text: 2, seed: () => seedRegularity(db));
      expect(find.byType(CalendarWeekRow), findsNothing);
      await tester.scrollUntilVisible(key('calendar-week-2026-11-23'), 300, scrollable: list());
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
      await tester.fling(list(), const Offset(0, -4000), 4000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CalendarWeekItem), findsWidgets);
    });

    progressTest('E06-REQ-77 the badge opens the block sheet, with no deload to bring forward', (tester) async {
      await pumpProgress(tester, seed: seedSixWeeksDone);
      final badge = find.descendant(of: find.byType(ProgressReader), matching: key('block'));
      expect(find.descendant(of: badge, matching: display('Block 1 · Week 3/4')), findsOneWidget);
      await tap(tester, badge);
      expect(key('block-sheet'), findsOneWidget);
      expect(key('deload-now'), findsNothing);
      expect(find.textContaining('Deload this week'), findsNothing);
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

  group('E06 story 8 lifts', () {
    progressTest('15.1 the Lifts section: the trends, the weeks alone, the first lifts with a trend, All 10', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await scrollToLifts(tester);
      expect(inside('lifts-section', find.text(En.liftsPeriod)), findsOneWidget);
      expect(inside('lifts-section', find.text(En.allLifts(10))), findsOneWidget);
      expect(inside('trend-count-up', display(En.trendCount(LiftTrend.up, 2))), findsOneWidget);
      expect(key('trend-count-down'), findsNothing, reason: 'une tendance sans exercice n\'est pas montrée');
      expect(inside('lifts-section', find.text('8 lifts have only one week so far.')), findsOneWidget);
      // Les deux seuls exercices avec une tendance, dans l'ordre de la liste.
      expect(inside('lifts-section', key('lift-$bench')), findsOneWidget);
      expect(inside('lifts-section', key('lift-$pullUp')), findsOneWidget);
      expect(inside('lifts-section', key('lift-$squat')), findsNothing);
      expect(inside('lift-$bench', display('Up +5 kg')), findsOneWidget);
      expect(inside('lift-$bench', find.text('40 kg × 8 · Dec 22')), findsOneWidget);
      expect(inside('lift-$pullUp', display('Up +3 reps')), findsOneWidget);
      await tap(tester, key('lift-$bench'));
      expect(find.byType(LiftScreen), findsOneWidget);
    });

    progressTest('E06-REQ-55.1, 15.2, 18.1 grouped by muscle, each focus lift first in its muscle; each one opens', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLifts(tester);
      expect(find.byType(FluideTabBar), findsNothing);
      expect(find.text(En.liftsSubtitle(10)), findsOneWidget);
      double top(String k) => tester.getTopLeft(key(k)).dy;
      expect(top('lift-group-chest'), lessThan(top('lift-group-back')));
      expect(top('lift-$pullUp'), lessThan(top('lift-$row')), reason: 'le mouvement choisi en tête de son muscle');
      expect(inside('lift-group-back', find.text(En.liftCount(2))), findsOneWidget);
      expect(inside('lift-group-back', find.text(En.statusName(MuscleStatus.progress))), findsOneWidget);
      expect(inside('lift-$row', find.text(En.liftOneWeek)), findsOneWidget);
      expect(inside('lift-$row', find.text('44 lbs × 10 · Dec 14')), findsOneWidget);
      for (final id in [bench, pullUp, ...otherLifts]) {
        // Chaque fois depuis le haut : la liste ne construit que ce qui est près de l'écran.
        await tester.fling(list(), const Offset(0, 4000), 4000);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(key('lift-$id'), 100, scrollable: list());
        await tap(tester, key('lift-$id'));
        expect(display(catalogue.byId(id)!.name), findsOneWidget);
        expect(key('lift-card'), findsOneWidget);
        await tester.tap(find.byType(IconButton).last);
        await tester.pumpAndSettle();
      }
    });

    progressTest('E06-REQ-56.1, 56.2 the search from Progress: the field active; « row », then « zzz »', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await scrollToLifts(tester);
      await tap(tester, key('lift-search-entry'));
      expect(find.byType(LiftsScreen), findsOneWidget);
      final editable = tester.widget<EditableText>(
        find.descendant(of: key('lift-search'), matching: find.byType(EditableText)),
      );
      expect(editable.focusNode.hasFocus, isTrue, reason: 'le champ prend la main');
      await tester.enterText(key('lift-search'), 'row');
      await tester.pumpAndSettle();
      expect(find.text(En.liftsFound(1, [Muscle.back])), findsOneWidget);
      expect(key('lift-$row'), findsOneWidget);
      expect(key('lift-$bench'), findsNothing);
      expect(key('trend-counts'), findsNothing);
      await tester.enterText(key('lift-search'), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text(En.noLiftCalled('zzz')), findsOneWidget);
      expect(find.text(En.noLiftBody), findsOneWidget);
      await tap(tester, key('lift-search-clear'));
      expect(key('lift-$bench'), findsOneWidget);
    });

    progressTest('E06-REQ-15.2 a focus lift never logged: on top of its muscle, Not logged yet, nothing to open', (
      tester,
    ) async {
      await pumpProgress(
        tester,
        seed: () async {
          await seedSixWeeks(db);
          await chooseFocus(db, 'souleve-de-terre-roumain', 3);
        },
      );
      await openLifts(tester);
      await tester.scrollUntilVisible(key('lift-souleve-de-terre-roumain'), 200, scrollable: list());
      expect(inside('lift-souleve-de-terre-roumain', find.text(En.liftNotLogged)), findsOneWidget);
      expect(
        tester.getTopLeft(key('lift-souleve-de-terre-roumain')).dy,
        lessThan(tester.getTopLeft(key('lift-$legCurl')).dy),
      );
      await tap(tester, key('lift-souleve-de-terre-roumain'));
      expect(find.byType(LiftsScreen), findsOneWidget);
      expect(find.byType(LiftScreen), findsNothing);
    });
  });

  group('a lift', () {
    progressTest(
      '18.3 bench press: Up +5 kg, from where, the bars, every week opens its workout; no tempo nor Tabata',
      (tester) async {
        await pumpProgress(tester, seed: seedSixWeeksDone);
        await openLift(tester, bench);
        expect(find.text(En.liftSubtitle(Muscle.chest, MuscleStatus.progress, Equipment.barbell)), findsOneWidget);
        expect(inside('lift-card', display('Up +5 kg')), findsOneWidget);
        expect(inside('lift-card', find.text('40 kg × 8 on Dec 22')), findsOneWidget);
        expect(inside('lift-card', find.text('From 35 kg × 8 on Nov 17')), findsOneWidget);
        expect(find.descendant(of: find.byType(LiftBars), matching: find.text('40×8')), findsWidgets);
        final handle = tester.ensureSemantics();
        await tester.pump();
        expect(tester.getSemantics(key('lift-bar-2026-12-21')).label, 'This week: 40 kg × 8');
        // 40 kg × 8 dès la semaine du 14 : la première à égalité est la meilleure.
        expect(tester.getSemantics(key('lift-bar-2026-12-14')).label, 'Week of Dec 14: 40 kg × 8, best');
        expect(tester.getSemantics(key('lift-bar-2026-11-16')).label, 'Week of Nov 16: 35 kg × 8');
        handle.dispose();
        expect(find.textContaining('80 kg'), findsNothing);
        expect(find.textContaining('90 kg'), findsNothing);
        await tester.scrollUntilVisible(key('lift-week-2026-11-16'), 200, scrollable: list());
        expect(inside('lift-week-2026-11-16', find.text(En.setsCount(3))), findsOneWidget);
        await tap(tester, key('lift-week-2026-11-16'));
        expect(find.byType(PastWorkoutScreen), findsOneWidget);
        expect(find.textContaining('Tue, Nov 17'), findsOneWidget);
        expect(tester.widget<PastWorkoutScreen>(find.byType(PastWorkoutScreen)).backLabel, catalogue.byId(bench)!.name);
      },
    );

    progressTest('18.3, E06-REQ-60.1 bench press records: between the bars and the weeks, dated, one node each', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLift(tester, bench);
      await tester.scrollUntilVisible(key('lift-records'), 200, scrollable: list());
      expect(display(En.recordsTitle), findsOneWidget);
      expect(find.text(En.sameEquipmentOnly), findsOneWidget);
      final records = tester.getTopLeft(key('lift-records')).dy;
      expect(records, greaterThan(tester.getBottomLeft(key('lift-bars-card')).dy));
      expect(records, lessThan(tester.getTopLeft(display(En.weeksTitle)).dy));
      expect(inside('lift-record-bestSet', find.text(En.recordKindName(LiftRecordKind.bestSet))), findsOneWidget);
      expect(inside('lift-record-bestSet', find.text('40 kg × 8')), findsOneWidget);
      expect(inside('lift-record-bestSet', find.text('Dec 15')), findsOneWidget);
      expect(inside('lift-record-heaviest', find.text('40 kg')), findsOneWidget);
      expect(key('lift-record-mostReps'), findsNothing);
      // Le tempo lent à 80 kg et le Tabata à 90 kg ne battent rien (E06-REQ-58.9).
      expect(find.textContaining('80 kg'), findsNothing);
      final trophy = find.descendant(of: key('lift-record-bestSet'), matching: find.byType(FluideIcon));
      expect(tester.widget<FluideIcon>(trophy).icon, FluideIcons.trophy);
      expect(tester.widget<FluideIcon>(trophy).color, fluideTheme.colorScheme.tertiary);
      // La date à droite de la valeur.
      final date = inside('lift-record-bestSet', find.text('Dec 15'));
      expect(
        tester.getTopLeft(date).dx,
        greaterThan(tester.getTopRight(inside('lift-record-bestSet', find.text('40 kg × 8'))).dx),
      );
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(tester.getSemantics(key('lift-record-bestSet')).label, 'Best set: 40 kg × 8, Dec 15');
      expect(tester.getSemantics(key('lift-record-heaviest')).label, 'Heaviest: 40 kg, Dec 15');
      handle.dispose();
    });

    progressTest('E06-REQ-58.3 pull-ups without added load: most reps, 8 reps on Dec 22', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLift(tester, pullUp);
      await tester.scrollUntilVisible(key('lift-records'), 200, scrollable: list());
      expect(inside('lift-record-mostReps', find.text('8 reps')), findsOneWidget);
      expect(inside('lift-record-mostReps', find.text('Dec 22')), findsOneWidget);
      expect(key('lift-record-bestSet'), findsNothing);
      expect(key('lift-record-heaviest'), findsNothing);
    });

    progressTest('18.5, E06-REQ-60.2 a lift done once: No record yet, its first time to beat, a muted trophy', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLift(tester, squat);
      await tester.scrollUntilVisible(key('lift-records'), 200, scrollable: list());
      expect(inside('lift-records', find.text(En.noRecordYet)), findsOneWidget);
      expect(inside('lift-records', find.text(En.firstTimeToBeat('20 kg × 10', 'Dec 16'))), findsOneWidget);
      expect(
        find.text('First time: 20 kg × 10 on Dec 16. A first time is never a record: beat it next time.'),
        findsOneWidget,
      );
      final trophy = find.descendant(of: key('lift-records'), matching: find.byType(FluideIcon));
      expect(tester.widget<FluideIcon>(trophy).color, FluideAccents.of(tester.element(trophy)).textMuted);
    });

    progressTest('18.6 pull-ups the same twice: the best so far, and the reps that set the first record', (
      tester,
    ) async {
      await pumpProgress(
        tester,
        seed: () async {
          for (final day in [8, 15]) {
            await insertLifts(db, december(day), [
              DoneLift(pullUp, [(0, 15)]),
            ]);
          }
        },
      );
      await openLift(tester, pullUp);
      await tester.scrollUntilVisible(key('lift-records'), 200, scrollable: list());
      expect(inside('lift-records', find.text(En.noRecordYet)), findsOneWidget);
      expect(
        find.text('Best so far: 15 reps on Dec 8, your first time. 16 reps sets your first record.'),
        findsOneWidget,
      );
    });

    progressTest('E06-REQ-58.1, 58.2 partial records: Heaviest 85 kg, and the best set 80 × 10 still to beat', (
      tester,
    ) async {
      await pumpProgress(
        tester,
        seed: () async {
          await insertLifts(db, december(8), const [
            DoneLift(bench, [(80, 10)]),
          ]);
          await insertLifts(db, december(15), const [
            DoneLift(bench, [(85, 5)]),
          ]);
        },
      );
      await openLift(tester, bench);
      await tester.scrollUntilVisible(key('lift-record-to-beat'), 200, scrollable: list());
      expect(inside('lift-record-heaviest', find.text('85 kg')), findsOneWidget);
      expect(key('lift-record-bestSet'), findsNothing);
      expect(find.text(En.noRecordYet), findsNothing);
      expect(inside('lift-record-to-beat', find.text('Best set to beat')), findsOneWidget);
      expect(inside('lift-record-to-beat', find.text('80 kg × 10')), findsOneWidget);
      expect(inside('lift-record-to-beat', find.text('Dec 8')), findsOneWidget);
      // La série à battre vient après les records battus, trophée éteint.
      expect(
        tester.getTopLeft(key('lift-record-to-beat')).dy,
        greaterThan(tester.getBottomLeft(key('lift-record-heaviest')).dy),
      );
      final trophy = find.descendant(of: key('lift-record-to-beat'), matching: find.byType(FluideIcon));
      expect(tester.widget<FluideIcon>(trophy).color, FluideAccents.of(tester.element(trophy)).textMuted);
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(tester.getSemantics(key('lift-record-to-beat')).label, 'Best set to beat: 80 kg × 10, Dec 8');
      handle.dispose();
    });

    progressTest('text × 2: a record row puts its date under its value', (tester) async {
      await pumpProgress(tester, text: 2, seed: () => seedSixWeeks(db));
      await openLift(tester, bench);
      await tester.scrollUntilVisible(key('lift-record-bestSet'), 200, scrollable: list());
      final value = inside('lift-record-bestSet', find.text('40 kg × 8'));
      final date = inside('lift-record-bestSet', find.text('Dec 15'));
      expect(tester.getTopLeft(date).dy, greaterThanOrEqualTo(tester.getBottomLeft(value).dy));
      expect(tester.takeException(), isNull);
    });

    progressTest('E06-REQ-47.4 pull-ups without added load: in reps, Up +3 reps', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLift(tester, pullUp);
      expect(inside('lift-card', display('Up +3 reps')), findsOneWidget);
      expect(inside('lift-card', find.text('8 reps on Dec 22')), findsOneWidget);
      expect(find.descendant(of: find.byType(LiftBars), matching: find.text('8')), findsOneWidget);
    });

    progressTest('18.6 pull-ups stable without added load: the same, and bodyweight lifts follow reps', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          for (final day in [8, 15]) {
            await insertLifts(db, december(day), [
              DoneLift(pullUp, [(0, 15)]),
            ]);
          }
        },
      );
      await openLift(tester, pullUp);
      expect(inside('lift-card', display(En.trendName(LiftTrend.flat))), findsOneWidget);
      expect(inside('lift-card', find.text('Same as on Dec 8. Bodyweight lifts follow reps.')), findsOneWidget);
    });

    progressTest('18.1 a Tabata done: its own line in its muscle, counts as sets, no trend; the search finds it', (
      tester,
    ) async {
      await pumpProgress(
        tester,
        seed: () async {
          await seedSixWeeks(db);
          await insertLifts(db, december(16), [
            const DoneLift(squat, [(20, 10)], format: ExerciseFormat.tabata),
          ]);
        },
      );
      await openLifts(tester);
      final muscle = catalogue.byId(squat)!.muscle;
      final row = 'lift-format-${muscle.key}-${ExerciseFormat.tabata.key}';
      await tester.scrollUntilVisible(key(row), 100, scrollable: list());
      expect(inside('lift-group-${muscle.key}', key(row)), findsOneWidget);
      expect(inside(row, find.text(En.formatRowName(muscle, ExerciseFormat.tabata))), findsOneWidget);
      expect(inside(row, find.text(En.formatRowNote)), findsOneWidget);
      expect(find.descendant(of: key(row), matching: find.byType(TrendTag)), findsNothing);
      expect(tester.getTopLeft(key('lift-$squat')).dy, lessThan(tester.getTopLeft(key(row)).dy));
      await tester.scrollUntilVisible(key('lift-search'), -300, scrollable: list());
      await tester.enterText(key('lift-search'), 'tabata');
      await tester.pumpAndSettle();
      expect(key(row), findsOneWidget);
      expect(key('lift-$squat'), findsNothing);
    });

    progressTest('18.5 only one week logged: One week so far, and what to do', (tester) async {
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLift(tester, squat);
      expect(inside('lift-card', display(En.oneWeekSoFar)), findsOneWidget);
      expect(inside('lift-card', find.text('20 kg × 10 on Dec 16')), findsOneWidget);
      expect(inside('lift-card', find.text(En.doItAgain)), findsOneWidget);
      expect(find.byType(LiftBars), findsOneWidget);
    });

    progressTest('not done for six weeks: Not in 6 weeks, its last week with the year', (tester) async {
      clock.current = DateTime(2027, 3, 10, 18);
      await pumpProgress(tester, seed: () => seedSixWeeks(db));
      await openLift(tester, bench);
      expect(inside('lift-card', display(En.liftNotInPeriod)), findsOneWidget);
      expect(inside('lift-card', find.text('40 kg × 8 on Dec 22, 2026')), findsOneWidget);
      expect(inside('lift-card', find.text(En.notInPeriodBody)), findsOneWidget);
    });

    progressTest('E06-REQ-49.1 done only in a deload: Deload only, the week named Deload', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await seedSixWeeks(db);
          await insertLifts(db, december(23, 7), const [
            DoneLift('souleve-de-terre-roumain', [(40, 10)]),
          ], isDeload: true);
        },
      );
      await openLifts(tester);
      await tester.scrollUntilVisible(key('lift-souleve-de-terre-roumain'), 200, scrollable: list());
      expect(inside('lift-souleve-de-terre-roumain', find.text(En.liftDeloadOnly)), findsOneWidget);
      await tap(tester, key('lift-souleve-de-terre-roumain'));
      expect(inside('lift-card', display(En.liftDeloadOnly)), findsOneWidget);
      // Les records passent entre les barres et les semaines (story 11) : la semaine se voit plus bas.
      await tester.scrollUntilVisible(key('lift-week-2026-12-21'), 200, scrollable: list());
      expect(inside('lift-week-2026-12-21', find.text(En.deload)), findsOneWidget);
    });

    progressTest('18.4, E06-REQ-46.2 down on a muscle to maintain: Down −10 kg, and a neutral note', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await seedSixWeeks(db);
          await (db.update(db.muscleSettings)..where((m) => m.muscle.equals(Muscle.hamstrings.key))).write(
            const MuscleSettingsCompanion(status: Value(MuscleStatus.maintain)),
          );
          for (final (day, kg, reps) in [(DateTime(2026, 11, 17, 9), 60.0, 10), (december(15, 9), 50.0, 16)]) {
            await insertLifts(db, day, [
              DoneLift('souleve-de-terre-roumain', [(kg, reps)]),
            ]);
          }
        },
      );
      await openLift(tester, 'souleve-de-terre-roumain');
      expect(inside('lift-card', display('Down −10 kg')), findsOneWidget);
      await tester.scrollUntilVisible(key('lift-maintain-note'), 200, scrollable: list());
      expect(inside('lift-maintain-note', find.text('Lighter, with more reps')), findsOneWidget);
      expect(inside('lift-maintain-note', find.text(En.downOnMaintainBody(Muscle.hamstrings))), findsOneWidget);
    });

    progressTest('E06-REQ-51.5, 48.4 sets left out for other equipment; a deleted program is the previous one', (
      tester,
    ) async {
      await pumpProgress(
        tester,
        seed: () async {
          await insertLifts(db, DateTime(2026, 11, 30, 18), const [
            DoneLift(row, [(25, 10)], pulleyRatio: 1),
          ], programId: 'week');
          await insertLifts(db, december(7), const [
            DoneLift(row, [(40, 10), (40, 10), (40, 10)], pulleyRatio: 0.5),
          ], programId: 'week');
          await insertLifts(db, december(14), const [
            DoneLift(row, [(30, 10)], pulleyRatio: 1),
          ], programId: 'gone');
          await insertLifts(db, december(21), const [
            DoneLift(row, [(35, 10)], pulleyRatio: 1),
          ], programId: 'gone');
        },
      );
      await openLift(tester, row);
      expect(find.text(En.setsLeftOut(3)), findsOneWidget);
      expect(find.descendant(of: find.byType(LiftBars), matching: find.text(En.previousProgram)), findsOneWidget);
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(tester.getSemantics(key('lift-bar-2026-12-14')).label, contains('new program: ${En.previousProgram}'));
      handle.dispose();
    });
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
        await tester.fling(list(), const Offset(0, -4000), 4000);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await scrollToEnd();
      // Le physique visé ferme Progress (story 10), Lifts juste au-dessus.
      expect(key('physique-section'), findsOneWidget);
      await tester.scrollUntilVisible(key('lifts-section'), -300, scrollable: list());
      expect(key('lifts-section'), findsOneWidget);
      await tester.scrollUntilVisible(find.text(En.musclesNote), -300, scrollable: list());
      expect(find.text(En.musclesNote), findsOneWidget);
      await tester.scrollUntilVisible(key('full-calendar'), -300, scrollable: list());
      await tap(tester, key('full-calendar'));
      await scrollToEnd();
      expect(find.byType(CalendarScreen), findsOneWidget);
      await tap(tester, find.byType(IconButton).first);
      await tester.fling(list(), const Offset(0, 4000), 4000);
      await tester.pumpAndSettle();
      await openLifts(tester);
      await tester.enterText(key('lift-search'), 'zzz');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.enterText(key('lift-search'), '');
      await tester.pumpAndSettle();
      await scrollToEnd();
      await tester.scrollUntilVisible(key('lift-$longest'), -200, scrollable: list());
      await tap(tester, key('lift-$longest'));
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byType(LiftBars), 200, scrollable: list());
      expect(tester.takeException(), isNull);
      await scrollToEnd();
      expect(find.text(En.bestSetNote), findsOneWidget);
    });
  }

  group('E06 story 9 a muscle opens on its weeks', () {
    const raise = 'elevation-laterale-avec-halteres', crunch = 'crunchs-abdominaux';
    Future<void> setMuscle(Muscle m, MuscleStatus status, int target) => db
        .into(db.muscleSettings)
        .insertOnConflictUpdate(
          MuscleSettingsCompanion.insert(muscle: m, status: status, targetSets: target, goal: TrainingGoal.hypertrophy),
        );
    List<DoneLift> lifts(String id, int sets, {double kg = 10, int reps = 12}) => [
      DoneLift(id, List.filled(sets, (kg, reps))),
    ];

    /// Épaules et abdos en points faibles, le dos à maintenir (17.1, 17.2) : bloc du 9 novembre, deload du 7 décembre.
    /// Les épaules : 6, 10, rien, 10, 15 en deload, 20, puis 7 cette semaine ; le rowing tenu, 3 séries cette semaine.
    Future<void> seedMuscles({int shouldersThisWeek = 7}) async {
      await setMuscle(Muscle.shoulders, MuscleStatus.weakPoint, 18);
      await setMuscle(Muscle.abs, MuscleStatus.weakPoint, 16);
      await setMuscle(Muscle.back, MuscleStatus.maintain, 8);
      // Un bloc arrivé à son deload : sa ligne est acquise (E06-REQ-76.3).
      await startBlock(db, '2026-11-09', deload: '2026-12-07');
      await insertLifts(db, DateTime(2026, 11, 10, 18), lifts(raise, 6));
      await insertLifts(db, DateTime(2026, 11, 17, 18), [...lifts(raise, 10), ...lifts(row, 3, kg: 40, reps: 10)]);
      await insertLifts(db, DateTime(2026, 12, 1, 18), lifts(raise, 10));
      await insertLifts(db, december(8), lifts(raise, 15), isDeload: true);
      await insertLifts(db, december(15), lifts(raise, 20));
      await insertLifts(db, december(22), [
        ...lifts(raise, shouldersThisWeek),
        ...lifts(crunch, 4),
        ...lifts(row, 3, kg: 40, reps: 10),
      ]);
    }

    Future<void> openMuscle(WidgetTester tester, Muscle muscle) async {
      await tester.scrollUntilVisible(key('muscle-${muscle.key}'), 200, scrollable: list());
      await tap(tester, key('muscle-${muscle.key}'));
    }

    progressTest('15.1, E06-REQ-12.2, 54.3 Muscles: weak points first, the status under the name, x / target, each '
        'row a button', (tester) async {
      await pumpProgress(tester, seed: seedMuscles);
      await tester.scrollUntilVisible(key('muscle-${Muscle.back.key}'), 200, scrollable: list());
      expect(display(En.musclesTitle), findsOneWidget);
      expect(find.text(En.musclesNote), findsOneWidget);
      double top(Muscle m) => tester.getTopLeft(key('muscle-${m.key}')).dy;
      // 4 sur 16, puis 7 sur 18 : le plus en retard d'abord ; le dos à maintenir, en dernier.
      expect(top(Muscle.abs), lessThan(top(Muscle.shoulders)));
      expect(top(Muscle.shoulders), lessThan(top(Muscle.chest)));
      expect(top(Muscle.chest), lessThan(top(Muscle.back)));
      expect(inside('muscle-${Muscle.shoulders.key}', find.text('7 / 18')), findsOneWidget);
      expect(
        inside('muscle-${Muscle.shoulders.key}', find.text(En.statusName(MuscleStatus.weakPoint))),
        findsOneWidget,
      );
      expect(inside('muscle-${Muscle.back.key}', find.text(En.statusName(MuscleStatus.maintain))), findsOneWidget);
      expect(key('muscle-${Muscle.biceps.key}'), findsNothing, reason: 'sans cible, pas dans la liste');
      final handle = tester.ensureSemantics();
      await tester.pump();
      // Le lecteur d'écran construit le bas de la liste, physique visé compris : la liste se recale, on y revient.
      await tester.scrollUntilVisible(key('muscle-${Muscle.shoulders.key}'), -200, scrollable: list());
      final data = tester.getSemantics(key('muscle-${Muscle.shoulders.key}')).getSemanticsData();
      expect(data.label, 'Shoulders, weak point, 7 of 18 sets');
      expect(data.flagsCollection.isButton, isTrue);
      handle.dispose();
    });

    progressTest('17.1, E06-REQ-52.1, 53.1, 53.3, 48.6 shoulders: 7 of 18, 11 to go; the past weeks in raw sets, the '
        'deload and the empty week marked; its lifts open at two taps from the tab (O3)', (tester) async {
      await pumpProgress(tester, seed: seedMuscles);
      await openMuscle(tester, Muscle.shoulders);
      expect(find.byType(MuscleScreen), findsOneWidget);
      expect(find.byType(FluideTabBar), findsNothing);
      expect(find.text(En.progressTitle), findsOneWidget, reason: 'le retour nomme Progress');
      expect(display('Shoulders'), findsOneWidget);
      expect(inside('muscle-aim', display('Weak point · aims for 18 sets a week')), findsOneWidget);
      expect(inside('muscle-this-week', find.text(En.thisWeek)), findsOneWidget);
      expect(inside('muscle-this-week', display('7')), findsOneWidget);
      expect(inside('muscle-this-week', find.text('of 18 sets')), findsOneWidget);
      expect(inside('muscle-this-week', find.text('11 to go · 3 workouts left this week')), findsOneWidget);
      expect(inside('muscle-this-week', find.byType(MuscleGauge)), findsOneWidget);
      // Les semaines finies, la plus ancienne d'abord, sans cible (D19).
      final weeks = ['2026-11-09', '2026-11-16', '2026-11-23', '2026-11-30', '2026-12-07', '2026-12-14'];
      for (final (i, monday) in weeks.indexed.skip(1)) {
        expect(
          tester.getTopLeft(key('muscle-week-${weeks[i - 1]}')).dy,
          lessThan(tester.getTopLeft(key('muscle-week-$monday')).dy),
        );
      }
      expect(key('muscle-week-2026-12-21'), findsNothing, reason: 'la semaine en cours est dans sa carte');
      expect(inside('muscle-week-2026-11-16', find.text('10 sets')), findsOneWidget);
      expect(inside('muscle-week-2026-11-23', find.text('0 sets')), findsOneWidget);
      expect(tester.getSize(key('muscle-week-bar-2026-11-23')).width, 0, reason: 'une semaine vide : la piste seule');
      expect(inside('muscle-week-2026-12-07', find.text(En.deload)), findsOneWidget);
      expect(inside('muscle-week-2026-11-30', find.text(En.deload)), findsNothing);
      final deload = tester.widget<DecoratedBox>(key('muscle-week-bar-2026-12-07')).decoration as BoxDecoration;
      expect(deload.color, fluideTheme.colorScheme.tertiary);
      expect(
        tester.getSize(key('muscle-week-bar-2026-12-14')).width,
        greaterThan(tester.getSize(key('muscle-week-bar-2026-12-07')).width),
        reason: '20 est la semaine la plus chargée',
      );
      expect(find.textContaining('of 18'), findsOneWidget, reason: 'aucune cible sur une semaine passée');
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(tester.getSemantics(key('muscle-week-2026-12-07')).label, 'Week of Dec 7: 15 sets, deload');
      handle.dispose();
      // E06-REQ-52.2, 52.3 : ses exercices, avec leur tendance ; un tap ouvre l'exercice, qui revient au muscle.
      await tester.scrollUntilVisible(key('lift-$raise'), 200, scrollable: list());
      expect(find.descendant(of: find.byType(MuscleScreen), matching: key('lift-$raise')), findsOneWidget);
      expect(inside('lift-$raise', display(En.trendName(LiftTrend.flat))), findsOneWidget);
      expect(find.descendant(of: find.byType(MuscleScreen), matching: key('lift-$bench')), findsNothing);
      await tap(tester, key('lift-$raise'));
      expect(find.byType(LiftScreen), findsOneWidget);
      expect(tester.widget<LiftScreen>(find.byType(LiftScreen)).backLabel, 'Shoulders');
      expect(find.text('Shoulders'), findsOneWidget);
      await tester.tap(find.byType(IconButton).last);
      await tester.pumpAndSettle();
      expect(find.byType(LiftScreen), findsNothing);
      expect(find.byType(MuscleScreen), findsOneWidget);
    });

    progressTest('17.3, E06-REQ-53.2 18 of 18: the gauge green, the check and Target reached this week', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedMuscles(shouldersThisWeek: 18));
      await tester.scrollUntilVisible(key('muscle-${Muscle.shoulders.key}'), 200, scrollable: list());
      expect(
        inside('muscle-${Muscle.shoulders.key}', find.byType(FluideIcon)),
        findsNWidgets(2),
        reason: 'coche, chevron',
      );
      await openMuscle(tester, Muscle.shoulders);
      expect(inside('muscle-this-week', display('18')), findsOneWidget);
      expect(inside('muscle-target-reached', find.text(En.targetReachedThisWeek)), findsOneWidget);
      expect(find.descendant(of: key('muscle-target-reached'), matching: find.byType(FluideIcon)), findsOneWidget);
      expect(find.textContaining('to go'), findsNothing);
      final accents = fluideTheme.extension<FluideAccents>()!;
      final fill = tester.widget<DecoratedBox>(
        find.descendant(of: find.byType(MuscleGauge), matching: find.byType(DecoratedBox)),
      );
      expect((fill.decoration as BoxDecoration).color, accents.done);
    });

    progressTest('E06-REQ-53.2 a deload week: This week · Deload, the target halved', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await setMuscle(Muscle.shoulders, MuscleStatus.weakPoint, 18);
          await startBlock(db, '2026-11-23', deload: '2026-12-21');
          await db.into(db.blockReviews).insert(BlockReviewsCompanion.insert(startWeek: '2026-11-23', openedAt: 0));
          await insertLifts(db, december(22), lifts(raise, 4), isDeload: true);
        },
      );
      await openMuscle(tester, Muscle.shoulders);
      expect(inside('muscle-this-week', find.text(En.thisWeekDeload)), findsOneWidget);
      expect(inside('muscle-this-week', find.text('of 9 sets')), findsOneWidget);
      // E06-REQ-53.3 : aucune semaine finie, une phrase.
      expect(key('muscle-no-past-weeks'), findsOneWidget);
      expect(find.text(En.noPastWeeks), findsOneWidget);
    });

    progressTest('17.2, E06-REQ-46.3 back on maintain: 5 to go, enough to hold; the row Holding, and the note', (
      tester,
    ) async {
      await pumpProgress(tester, seed: seedMuscles);
      await openMuscle(tester, Muscle.back);
      expect(inside('muscle-aim', display('Maintain · 8 sets a week')), findsOneWidget);
      expect(inside('muscle-this-week', find.text('5 to go · enough to hold your level')), findsOneWidget);
      await tester.scrollUntilVisible(key('muscle-holding-note'), 200, scrollable: list());
      expect(inside('lift-$row', display(En.trendName(LiftTrend.holding))), findsOneWidget);
      expect(inside('muscle-holding-note', find.text(En.holdingNote)), findsOneWidget);
    });

    progressTest('E06-REQ-52.1 a muscle without a target, from the Lifts list: N sets without a gauge, its formats, '
        'back to Lifts', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await seedSixWeeks(db);
          await insertLifts(db, december(22, 9), [
            ...lifts(barbellCurl, 3),
            const DoneLift(barbellCurl, [(10, 10)], format: ExerciseFormat.tabata),
          ]);
        },
      );
      await openLifts(tester);
      await tester.scrollUntilVisible(key('lift-group-open-${Muscle.biceps.key}'), 200, scrollable: list());
      await tap(tester, key('lift-group-open-${Muscle.biceps.key}'));
      expect(find.byType(MuscleScreen), findsOneWidget);
      expect(find.text(En.liftsTitle), findsOneWidget, reason: 'le retour nomme Lifts');
      expect(key('muscle-aim'), findsNothing);
      // 3 séries et un Tabata d'une ronde (au moins 1 série).
      expect(inside('muscle-this-week', display('4')), findsOneWidget);
      expect(inside('muscle-this-week', find.text('sets')), findsOneWidget);
      expect(inside('muscle-this-week', find.byType(MuscleGauge)), findsNothing);
      expect(inside('muscle-this-week', find.text(En.noTargetThisWeek)), findsOneWidget);
      await tester.scrollUntilVisible(
        key('lift-format-${Muscle.biceps.key}-${ExerciseFormat.tabata.key}'),
        200,
        scrollable: list(),
      );
      expect(find.text(En.formatRowNote), findsOneWidget);
      expect(
        tester.getTopLeft(key('lift-$barbellCurl')).dy,
        lessThan(tester.getTopLeft(key('lift-format-${Muscle.biceps.key}-${ExerciseFormat.tabata.key}')).dy),
      );
      await tester.tap(find.byType(IconButton).last);
      await tester.pumpAndSettle();
      expect(find.byType(LiftsScreen), findsOneWidget);
    });

    progressTest('E06-REQ-52.2 a muscle with no lift: a sentence', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await setMuscle(Muscle.calves, MuscleStatus.maintain, 4);
          await insertLifts(db, december(22), lifts(bench, 3));
        },
      );
      await openMuscle(tester, Muscle.calves);
      await tester.scrollUntilVisible(key('muscle-no-lift'), 200, scrollable: list());
      expect(find.text(En.noMuscleLift(Muscle.calves)), findsOneWidget);
      expect(inside('muscle-this-week', find.text('of 4 sets')), findsOneWidget);
      // Jamais travaillé : pas de « once this one is over », qui promettrait des semaines.
      expect(find.text(En.noMuscleSets), findsOneWidget);
      expect(find.text(En.noPastWeeks), findsNothing);
    });

    progressTest('E06-REQ-53.1 a target set to 0: no aim tag, no target this week', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await setMuscle(Muscle.biceps, MuscleStatus.maintain, 0);
          await insertLifts(db, december(22), lifts(barbellCurl, 3));
        },
      );
      // Sans cible, le muscle n'est pas dans la section Muscles : il s'ouvre depuis ses exercices.
      await openLifts(tester);
      await tester.scrollUntilVisible(key('lift-group-open-${Muscle.biceps.key}'), 200, scrollable: list());
      await tap(tester, key('lift-group-open-${Muscle.biceps.key}'));
      expect(find.byType(MuscleScreen), findsOneWidget);
      expect(key('muscle-aim'), findsNothing);
      expect(find.text(En.noTargetThisWeek), findsOneWidget);
    });

    for (final (size, text) in [
      (const Size(320, 568), 1.0),
      (const Size(320, 568), 1.6),
      (const Size(390, 844), 2.0),
    ]) {
      progressTest('text × $text at ${size.width.toInt()} px: the muscle row and screen fit, down to their end', (
        tester,
      ) async {
        await pumpProgress(tester, size: size, text: text, seed: seedMuscles);
        await openMuscle(tester, Muscle.shoulders);
        expect(tester.takeException(), isNull);
        await tester.fling(list(), const Offset(0, -4000), 4000);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(key('lift-$raise'), findsOneWidget);
      });
    }
  });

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

  group('E06 story 10 the target physique', () {
    const barbellRow = 'rowing-barre-buste-penche';

    Future<void> setPhysique(PhysiqueTarget? physique) async {
      await db.delete(db.profiles).go();
      if (physique != null) {
        await db.into(db.profiles).insert(profileRow(GlobalGoal.muscleGain, physique, clock.current));
      }
    }

    /// Boxeur : développé 60 × 10 (pecs 80), rowing 51 × 10 (dos 0,85), curl 20 × 10 (bras 0,33), squat 75 × 10
    /// (jambes 1,25), le 22 décembre.
    Future<void> seedPhysique({PhysiqueTarget? physique = PhysiqueTarget.boxer, bool withBench = true}) async {
      await setPhysique(physique);
      await insertLifts(db, december(22), [
        if (withBench) const DoneLift(bench, [(60, 10)]),
        const DoneLift(barbellRow, [(51, 10)]),
        const DoneLift(barbellCurl, [(20, 10)]),
        const DoneLift(squat, [(75, 10)]),
      ]);
    }

    Future<void> scrollToPhysique(WidgetTester tester) async {
      await tester.scrollUntilVisible(key('physique-section'), 300, scrollable: list());
      await tester.fling(list(), const Offset(0, -4000), 4000);
      await tester.pumpAndSettle();
    }

    progressTest(
      'E06-REQ-67.1, 67.2, 74 Boxer: each group with its ratio, its target and its band in words, after Lifts',
      (tester) async {
        await pumpProgress(tester, seed: seedPhysique);
        await scrollToPhysique(tester);
        expect(
          tester.getTopLeft(key('physique-section')).dy,
          greaterThan(tester.getBottomLeft(key('lifts-section')).dy),
        );
        expect(inside('physique-section', display(En.physiqueSectionTitle)), findsOneWidget);
        expect(inside('physique-section', find.text('Boxer · each group compared with your chest')), findsOneWidget);
        for (final (group, name, value, band) in [
          (MuscleGroup.back, 'Back', '85% of chest · target 85%', 'On target'),
          (MuscleGroup.arms, 'Arms', '33% of chest · target 45%', 'Below target'),
          (MuscleGroup.legs, 'Legs', '125% of chest · target 110%', 'Above target'),
        ]) {
          final row = 'physique-${group.name}';
          expect(inside(row, find.text(name)), findsOneWidget, reason: row);
          expect(inside(row, find.text(value)), findsOneWidget, reason: row);
          expect(inside(row, find.text(band)), findsOneWidget, reason: row);
          expect(inside(row, find.byType(AimBar)), findsOneWidget, reason: row);
        }
        double top(MuscleGroup g) => tester.getTopLeft(key('physique-${g.name}')).dy;
        expect(top(MuscleGroup.back), lessThan(top(MuscleGroup.arms)));
        expect(top(MuscleGroup.arms), lessThan(top(MuscleGroup.legs)));
        // Une seule échelle, 1,6 de pleine largeur : le repère du dos à 0,85 / 1,6, le fait des jambes à 1,25 / 1,6.
        final track = tester.getRect(
          find.descendant(of: key('physique-back'), matching: find.byType(FractionallySizedBox)).first,
        );
        expect(
          tester.getRect(key('physique-back-aim')).center.dx,
          moreOrLessEquals(track.left + track.width * 0.85 / 1.6),
        );
        final legs = tester.widgetList<FractionallySizedBox>(
          find.descendant(of: key('physique-legs'), matching: find.byType(FractionallySizedBox)),
        );
        expect([for (final f in legs) f.widthFactor], [1, moreOrLessEquals(1.25 / 1.6)]);
        final accents = fluideTheme.extension<FluideAccents>()!;
        Color? colorOf(String band) => tester.widget<Text>(key(band)).style?.color;
        expect(
          (colorOf('physique-back-band'), colorOf('physique-arms-band'), colorOf('physique-legs-band')),
          (accents.done, accents.textMuted, accents.textMuted),
        );
        final handle = tester.ensureSemantics();
        await tester.pump();
        expect(
          tester.getSemantics(key('physique-back')),
          matchesSemantics(label: 'Back: 85% of chest, target 85%, on target'),
        );
        expect(
          tester.getSemantics(key('physique-legs')),
          matchesSemantics(label: 'Legs: 125% of chest, target 110%, above target'),
        );
        handle.dispose();
      },
    );

    progressTest('E06-REQ-67.4 no bench press in the last 8 weeks: one sentence that names the three groups', (
      tester,
    ) async {
      await pumpProgress(tester, seed: () => seedPhysique(withBench: false));
      await scrollToPhysique(tester);
      expect(inside('physique-section', find.text(En.physiqueNoChest)), findsOneWidget);
      expect(inside('physique-section', find.byType(AimBar)), findsNothing);
      expect(key('physique-back'), findsNothing);
    });

    progressTest('E06-REQ-67.5 no squat, leg press or hack squat: the legs row names the move, the others keep their '
        'gauge', (tester) async {
      await pumpProgress(
        tester,
        seed: () async {
          await setPhysique(PhysiqueTarget.boxer);
          await insertLifts(db, december(22), const [
            DoneLift(bench, [(60, 10)]),
            DoneLift(barbellRow, [(51, 10)]),
            DoneLift(barbellCurl, [(27, 10)]),
          ]);
        },
      );
      await scrollToPhysique(tester);
      expect(inside('physique-legs', find.text('Legs')), findsOneWidget);
      expect(inside('physique-legs', find.text('target 110%')), findsOneWidget);
      expect(inside('physique-legs', find.text(En.physiqueNoGroup(MuscleGroup.legs))), findsOneWidget);
      expect(
        find.text('No squat in the last 8 weeks. A squat, leg press or hack squat shows this ratio.'),
        findsOneWidget,
      );
      expect(inside('physique-legs', find.byType(AimBar)), findsNothing);
      expect(inside('physique-back', find.byType(AimBar)), findsOneWidget);
      expect(inside('physique-arms', find.text('On target')), findsOneWidget);
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(
        tester.getSemantics(key('physique-legs')),
        matchesSemantics(
          label: 'Legs: target 110%. No squat in the last 8 weeks. A squat, leg press or hack squat shows this ratio.',
        ),
      );
      handle.dispose();
    });

    progressTest('E06-REQ-67.6 no target physique (a program taken from an import): one sentence, no subtitle, no '
        'gauge', (tester) async {
      // Sans profil, l'app ouvre la mise en route : Progress est montré seul.
      await tester.runAsync(() async {
        await seedWeek(db);
        await seedPhysique(physique: null);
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
      await scrollToPhysique(tester);
      expect(inside('physique-section', find.text(En.physiqueNoPhysique)), findsOneWidget);
      expect(inside('physique-section', find.textContaining('each group compared')), findsNothing);
      expect(inside('physique-section', find.byType(AimBar)), findsNothing);
    });

    for (final (size, text) in [
      (const Size(320, 568), 1.0),
      (const Size(320, 568), 1.6),
      (const Size(390, 844), 2.0),
    ]) {
      progressTest('text × $text at ${size.width.toInt()} px: the physique rows fit', (tester) async {
        await pumpProgress(tester, size: size, text: text, seed: seedPhysique);
        await scrollToPhysique(tester);
        expect(tester.takeException(), isNull);
        expect(inside('physique-legs', find.text('125% of chest · target 110%')), findsOneWidget);
        expect(inside('physique-legs', find.text('Above target')), findsOneWidget);
      });
    }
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
