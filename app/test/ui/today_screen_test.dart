// Aujourd'hui (E02 story 5, E04 story 1), avec les vraies polices : la séance du jour en très grand, son retard sur une
// ligne et son détail au tap, ses chiffres, ses exercices, « Start » fixé sous le pouce ; « Change », le mode « Edit »,
// la barre d'onglets et les Réglages en tuiles. Les règles de la proposition restent celles d'E04.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/app/routes.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_theme.dart';
import 'package:fluide/ui/core/formatters.dart';
import 'package:fluide/ui/core/tab_bar.dart';
import 'package:fluide/ui/data/data_screen.dart';
import 'package:fluide/ui/home/change_screen.dart';
import 'package:fluide/ui/home/home_screen.dart';
import 'package:fluide/ui/home/session_changes_screen.dart';
import 'package:fluide/ui/onboarding/week_screen.dart';
import 'package:fluide/ui/places/places_screen.dart';
import 'package:fluide/ui/replace_exercise/replace_exercise_screen.dart';
import 'package:fluide/ui/settings/focus_screen.dart';
import 'package:fluide/ui/settings/settings_screen.dart';
import 'package:fluide/ui/workout/workout_screen.dart';
import 'package:fluide/utils/features.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

const _pushUp = 'pompe';
const _lateralRaise = 'elevation-laterale-avec-halteres';

/// Démonte l'app à la fin : les requêtes suivies (drift) se ferment sur un minuteur nul, qu'il faut laisser passer
/// avant la fin du test.
void todayTest(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}

void main() {
  // Écrit avant la salle seule : les lieux rallumés, comme en 1.19.0 (E05-REQ-28).
  setUp(() => placesEnabled = true);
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

  /// Une séance faite le [day] de décembre, [sets] séries par exercice.
  Future<void> done(int day, List<String> exercises, {Map<String, int> sets = const {}}) => insertDone(
    db,
    december(day),
    [for (final e in exercises) (exercise: e, circuit: null, format: ExerciseFormat.series, sets: sets[e] ?? 6)],
  );

  Future<void> target(Muscle muscle, int sets) => db
      .into(db.muscleSettings)
      .insertOnConflictUpdate(
        MuscleSettingsCompanion.insert(
          muscle: muscle,
          status: MuscleStatus.progress,
          targetSets: sets,
          goal: TrainingGoal.hypertrophy,
        ),
      );

  Future<void> template(String id, String name, int position, {String program = 'week'}) => db
      .into(db.sessionTemplates)
      .insert(SessionTemplatesCompanion.insert(id: id, programId: program, name: name, position: position));

  Future<void> item(
    String templateId,
    int position,
    String exercise, {
    ExerciseFormat format = ExerciseFormat.series,
    int? sets = 3,
    int? repsMin = 8,
    int? repsMax = 12,
    int? rest = 90,
    double? weight,
    String? group,
    int? rounds,
    int? every,
  }) => db
      .into(db.templateItems)
      .insert(
        TemplateItemsCompanion.insert(
          id: '$templateId-$position',
          templateId: templateId,
          position: position,
          exerciseId: Value(exercise),
          format: format,
          sets: Value(sets),
          repsMin: Value(repsMin),
          repsMax: Value(repsMax),
          restSeconds: Value(rest),
          referenceWeightKg: Value(weight),
          groupKey: Value(group),
          rounds: Value(rounds),
          everySeconds: Value(every),
        ),
      );

  Future<void> pumpHome(
    WidgetTester tester, {
    Future<void> Function()? seed,
    Size size = const Size(390, 844),
    FakeViewPadding padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3),
    double text = 1,
    String initialLocation = Routes.home,
    bool week = true,
  }) async {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = size * 3
      ..padding = padding
      ..viewPadding = padding;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      if (week) await seedWeek(db);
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
        initialLocation: initialLocation,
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

  Finder key(String value) => find.byKey(ValueKey(value));

  /// Le retour du téléphone : ferme l'écran posé dessus.
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// La séance type de la séance en cours.
  Future<String?> runningTemplate(WidgetTester tester) => tester
      .runAsync(() async {
        final active = await db.select(db.activeWorkouts).getSingle();
        return (await (db.select(db.sessions)..where((s) => s.id.equals(active.sessionId))).getSingle()).templateId;
      })
      .then((id) => id);

  /// Le texte affiché en capitales par DisplayText.
  Finder display(String text) => find.text(text.toUpperCase());

  /// Jambes en retard : quadris 6 / 12, ischios 3 / 6 ; Haut à jour.
  Future<void> legsLate() async {
    await target(Muscle.quads, 12);
    await done(21, [bench, pullUp, squat, legCurl], sets: {legCurl: 3});
  }

  // ——— La séance du jour en grand (E02-REQ-47, 75)

  todayTest('E02-REQ-47.1, 75.1, 47.2 legs late: the name very large, « Legs behind » in pink on one line, the '
      'detail on tap', (tester) async {
    await pumpHome(tester, seed: legsLate);
    expect(display(En.todaySession), findsOneWidget);
    expect(tester.getSize(display('Jambes')).height, greaterThanOrEqualTo(72));
    final late = display('Legs behind');
    expect(tester.getSize(late).height, 20, reason: 'une ligne de 20');
    expect(tester.widget<Text>(late).style?.color, FluideColors.pink);
    expect(find.text('Quads 6 / 12 · Hamstrings 3 / 6'), findsNothing);
    await tap(tester, key('late-line'));
    expect(find.text('Quads 6 / 12 · Hamstrings 3 / 6'), findsOneWidget);
    await tap(tester, key('late-line'));
    expect(find.text('Quads 6 / 12 · Hamstrings 3 / 6'), findsNothing);
  });

  todayTest('E02-REQ-47.1 a long name at 320 px, text × 1.6: readable, nothing overflows', (tester) async {
    await pumpHome(
      tester,
      size: const Size(320, 568),
      padding: const FakeViewPadding(top: 20 * 3),
      text: 1.6,
      seed: () async {
        await legsLate();
        await (db.update(db.sessionTemplates)..where((t) => t.id.equals(weekLegsId))).write(
          const SessionTemplatesCompanion(name: Value('Chest, abs and the longest name')),
        );
      },
    );
    expect(tester.takeException(), isNull);
    expect(display('Chest, abs and the longest name'), findsOneWidget);
    expect(key('start-today').hitTestable(), findsOneWidget);
    final list = find.descendant(of: key('today-list'), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(key('late-line'), 100, scrollable: list);
    await tap(tester, key('late-line'));
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(key('change'), -100, scrollable: list);
    await tap(tester, key('change'));
    expect(tester.takeException(), isNull);
    await back(tester);
    await tap(tester, key('tab-settings'));
    expect(tester.takeException(), isNull);
  });

  // ——— Chiffres et exercices (E02-REQ-48, 49)

  /// « Pecs et abdos » (maquette 1.10) : un superset développé couché 80 kg et pompes, un EMOM de pompes (8 rounds),
  /// un crunch à la poulie ; abdos en retard. Seule séance type avec Jambes, faite hier.
  Future<void> chestAndAbs() async {
    await db.into(db.programs).insert(ProgramsCompanion.insert(id: 'week', name: 'Pecs / Jambes', isActive: true));
    await template('t-pecs', 'Pecs et abdos', 0);
    await item('t-pecs', 0, bench, sets: 3, repsMin: 6, repsMax: 10, weight: 80, group: 'a', rest: 120);
    await item('t-pecs', 1, pullUp, sets: 3, repsMin: 10, repsMax: 10, rest: 60, group: 'a');
    await item(
      't-pecs',
      2,
      _pushUp,
      format: ExerciseFormat.emom,
      sets: null,
      repsMin: 12,
      repsMax: null,
      rest: 60,
      rounds: 8,
      every: 60,
    );
    await item('t-pecs', 3, cableCrunch, sets: 3, repsMin: 10, repsMax: 15, rest: 75, weight: 30);
    await template('t-jambes', 'Jambes', 1);
    await item('t-jambes', 0, squat);
    await target(Muscle.abs, 12);
    await target(Muscle.quads, 3);
    await db
        .into(db.weekSettings)
        .insert(WeekSettingsCompanion.insert(id: const Value(1), sessionsPerWeek: 4, minutesPerSession: 60));
    await done(22, [squat], sets: {squat: 3});
  }

  todayTest('E02-REQ-48.1, 49.1 figures and rows: EMOM rounds count as sets, superset marked, a chained row '
      'says so', (tester) async {
    await pumpHome(tester, week: false, seed: chestAndAbs);
    expect(display('Pecs et abdos'), findsOneWidget);
    String fact(String key) =>
        tester.widget<Text>(find.descendant(of: find.byKey(ValueKey(key)), matching: find.byType(Text)).first).data!;
    // Telle que « Start » la lance (version « Suggested ») : les abdos en retard prennent une série de crunch.
    expect(fact('fact-sets'), '18', reason: '3 + 3 + 8 + 4');
    expect(fact('fact-exercises'), '4');
    // 300 + superset 6 × 45 + 3 × 60 + EMOM 8 × 60 + 60 + crunch 4 × (45 + 75) = 1770 s ≈ 30 min.
    expect(fact('fact-minutes'), '30');
    await tester.drag(find.byKey(const ValueKey('today-list')), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(find.text(En.supersetLine(2)), findsOneWidget);
    expect(find.text('3 × 6–10 reps · 80 kg · ${En.chained}'), findsOneWidget);
    expect(find.text('3 × 10 reps · bodyweight · rest 1:00'), findsOneWidget);
    expect(find.text('EMOM · 8 rounds · every 1 min · 12 reps'), findsOneWidget);
    expect(find.text('4 × 10–15 reps · ${formatLoad(30, Equipment.cable)} · rest 1:15'), findsOneWidget);
  });

  // ——— « Start » (E02-REQ-50)

  todayTest('E02-REQ-50.1 seven exercises, scrolled: Start always visible, it launches the template shown', (
    tester,
  ) async {
    await pumpHome(
      tester,
      seed: () async {
        await legsLate();
        for (final (i, e) in [bench, pullUp, cableCrunch, _lateralRaise, _pushUp].indexed) {
          await item(weekLegsId, 2 + i, e);
        }
      },
    );
    expect(find.text('Seated leg curl'), findsOneWidget);
    await tester.drag(key('today-list'), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(key('start-today').hitTestable(), findsOneWidget);
    await tester.tap(key('start-today'));
    await tester.pumpAndSettle();
    // 66 min pour les 60 de la semaine : Fluide propose un superset (E07-REQ-22.1), « Start » le lance.
    expect(find.byType(SessionChangesScreen), findsOneWidget);
    await tester.tap(key('start-version'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(find.byType(FluideTabBar), findsNothing, reason: 'pas de barre pendant la séance');
    expect(await runningTemplate(tester), weekLegsId);
  });

  todayTest('E02-REQ-50.1 the launch fails: an error line, no navigation', (tester) async {
    await pumpHome(tester, seed: legsLate);
    await tester.runAsync(
      () =>
          db.customStatement("CREATE TRIGGER no_session BEFORE INSERT ON sessions BEGIN SELECT RAISE(ABORT, 'x'); END"),
    );
    // La liste défilée, l'échec reste en vue, juste au-dessus de « Start ».
    await tester.drag(key('today-list'), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(key('start-today'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(En.launchError).hitTestable(), findsOneWidget);
    expect(key('start-today').hitTestable(), findsOneWidget);
    expect(tester.getRect(key('launch-error')).bottom, lessThanOrEqualTo(tester.getRect(key('start-today')).top));

    // Sur « Change » aussi : entre l'en-tête et la liste, même défilée.
    await tester.tap(find.descendant(of: key('launch-error'), matching: find.byType(IconButton)));
    await tester.pumpAndSettle();
    expect(key('launch-error'), findsNothing);
    await tester.drag(key('today-list'), const Offset(0, 600));
    await tester.pumpAndSettle();
    await tap(tester, key('change'));
    await tester.drag(key('change-list'), const Offset(0, -400));
    await tester.pumpAndSettle();
    final start = find.byKey(const ValueKey('start:$weekUpperId'));
    await tester.ensureVisible(start);
    await tester.pumpAndSettle();
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.byType(ChangeScreen), findsOneWidget);
    expect(find.text(En.launchError).hitTestable(), findsOneWidget);
    expect(tester.getRect(key('launch-error')).bottom, lessThanOrEqualTo(tester.getRect(key('change-list')).top));
  });

  todayTest('E02-REQ-52.2 an active row whose workout is gone: the app settles on Today, no loop', (tester) async {
    await pumpHome(
      tester,
      seed: () async {
        await legsLate();
        okValue(await WorkoutRepository(db, catalogue, now: clock.now).launch(weekUpperId));
        await db.customStatement('PRAGMA foreign_keys = OFF');
        await db.customStatement('DELETE FROM session_entries');
        await db.customStatement('DELETE FROM sessions');
      },
    );
    expect(find.byType(WorkoutScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(key('start-today').hitTestable(), findsOneWidget);
  });

  for (final (label, size, padding) in [
    ('375 × 667, no home bar', const Size(375, 667), const FakeViewPadding(top: 20 * 3)),
    ('393 × 852, home bar', const Size(393, 852), const FakeViewPadding(top: 59 * 3, bottom: 34 * 3)),
  ]) {
    todayTest('E02-REQ-50.1 (S7) at $label with the tab bar: Start centre below 85 % of the height, no scrolling', (
      tester,
    ) async {
      await pumpHome(tester, size: size, padding: padding, seed: legsLate);
      expect(find.byType(FluideTabBar), findsOneWidget);
      final start = key('start-today');
      expect(start.hitTestable(), findsOneWidget);
      expect(tester.getCenter(start).dy, greaterThan(size.height * 0.85));
      expect(tester.getSize(start).height, 64);
    });
  }

  // ——— Lignes inertes, « Change » et le mode « Edit » (E02-REQ-51, 76)

  todayTest('E02-REQ-76.1 a fling or a tap ending on a row opens nothing, on Today and on Change', (tester) async {
    await pumpHome(tester, seed: legsLate);
    final row = find.text('Barbell squat');
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.fling(row, const Offset(0, -200), 1000);
    await tester.pumpAndSettle();
    await tester.timedDrag(find.text('Seated leg curl'), const Offset(0, 40), const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byType(ReplaceExerciseScreen), findsNothing);
    expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);

    await tester.drag(key('today-list'), const Offset(0, 600));
    await tap(tester, key('change'));
    final other = find.text('Barbell bench press');
    await tester.tap(other);
    await tester.pumpAndSettle();
    await tester.fling(other, const Offset(0, -200), 1000);
    await tester.pumpAndSettle();
    expect(find.byType(ReplaceExerciseScreen), findsNothing);
    expect(find.byType(ChangeScreen), findsOneWidget);
  });

  todayTest('E02-REQ-51.1, 51.3 Change: the other templates, each with Start; one launches', (tester) async {
    await pumpHome(tester, seed: legsLate);
    await tap(tester, key('change'));
    expect(find.byType(ChangeScreen), findsOneWidget);
    expect(find.byType(FluideTabBar), findsNothing);
    expect(find.text(En.stillProposed('Jambes')), findsOneWidget);
    expect([key('template:$weekUpperId'), key('template:$weekEmptyId')], everyElement(findsOneWidget));
    expect(key('template:$weekLegsId'), findsNothing);
    expect(find.text('Pull-up'), findsOneWidget, reason: 'ses exercices');
    expect(tester.widget<FilledButton>(key('start:$weekEmptyId')).onPressed, isNull, reason: 'sans exercice');
    await tap(tester, key('start:$weekUpperId'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await runningTemplate(tester), weekUpperId);
  });

  todayTest('E02-REQ-51.2 Edit, on Today then on Change: tapping a row opens Replace', (tester) async {
    await pumpHome(tester, seed: legsLate);
    expect(find.text(En.tapExerciseHint), findsNothing);
    await tap(tester, key('edit'));
    expect(find.text(En.tapExerciseHint), findsOneWidget);
    await tap(tester, find.text('Barbell squat'));
    expect(find.byType(ReplaceExerciseScreen), findsOneWidget);
    await back(tester);
    await tap(tester, key('edit'));
    expect(find.text(En.tapExerciseHint), findsNothing);

    await tap(tester, key('change'));
    await tap(tester, key('edit'));
    await tap(tester, find.text('Pull-up'));
    expect(find.byType(ReplaceExerciseScreen), findsOneWidget);
  });

  todayTest('E02-REQ-51.3 a single template: no « Change »', (tester) async {
    await pumpHome(
      tester,
      week: false,
      seed: () async {
        await db.into(db.programs).insert(ProgramsCompanion.insert(id: 'week', name: 'Full body', isActive: true));
        await template('t-full', 'Full body', 0);
        await item('t-full', 0, squat);
        await target(Muscle.quads, 6);
      },
    );
    expect(display('Full body'), findsWidgets);
    expect(key('start-today'), findsOneWidget);
    expect(key('change'), findsNothing);
  });

  // ——— Onglets et séance en cours (E02-REQ-52)

  todayTest(
    'E02-REQ-52.1 from one tab to another: Today keeps its state without a loading flash; none on the workout',
    (tester) async {
      await pumpHome(tester, seed: legsLate);
      await tap(tester, key('late-line'));
      await tap(tester, key('tab-settings'));
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byType(FluideTabBar), findsOneWidget);
      await tester.tap(key('tab-today'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Quads 6 / 12 · Hamstrings 3 / 6'), findsOneWidget, reason: 'l\'état de l\'onglet est gardé');
      await tester.pumpAndSettle();
      await tap(tester, key('start-today'));
      expect(find.byType(WorkoutScreen), findsOneWidget);
      expect(find.byType(FluideTabBar), findsNothing);
    },
  );

  todayTest('E02-REQ-52.2 a workout running: the app reopened on Today, or `/` opened, shows the workout', (
    tester,
  ) async {
    await pumpHome(
      tester,
      seed: () async {
        await legsLate();
        okValue(await WorkoutRepository(db, catalogue, now: clock.now).launch(weekUpperId));
      },
    );
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    GoRouter.of(tester.element(find.byType(WorkoutScreen))).go(Routes.home);
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });

  todayTest('E02-REQ-52.2 the running workout can\'t be read: Today opens', (tester) async {
    await pumpHome(
      tester,
      seed: () async {
        await legsLate();
        await db.customStatement('DROP TABLE active_workouts');
      },
    );
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(WorkoutScreen), findsNothing);
  });

  todayTest('E02-REQ-52.3 Settings: four tiles, each opens its screen; « 1 other saved »', (tester) async {
    await pumpHome(
      tester,
      seed: () async {
        await legsLate();
        await db.into(db.programs).insert(ProgramsCompanion.insert(id: 'old', name: 'Old', isActive: false));
      },
    );
    await tap(tester, key('tab-settings'));
    final program = key('settings-program');
    expect(find.descendant(of: program, matching: display('Haut / Jambes / Vide')), findsOneWidget);
    expect(find.descendant(of: program, matching: find.text(En.sessionsValue(3))), findsOneWidget);
    expect(find.descendant(of: program, matching: find.text('1 other saved')), findsOneWidget);
    expect(find.descendant(of: key('settings-focus'), matching: display(En.focusCount(0, 3))), findsOneWidget);
    expect(find.descendant(of: key('settings-places'), matching: display(En.countPlaces(1))), findsOneWidget);
    for (final (tile, screen) in [
      ('settings-program', WeekScreen),
      ('settings-focus', FocusScreen),
      ('settings-places', PlacesScreen),
      ('settings-data', DataScreen),
    ]) {
      await tap(tester, key(tile));
      expect(find.byType(screen), findsOneWidget, reason: tile);
      expect(find.byType(FluideTabBar), findsNothing, reason: '$tile en plein écran');
      await back(tester);
      expect(find.byType(SettingsScreen), findsOneWidget);
    }
  });

  todayTest('E02-REQ-52.3 the program can\'t be read: its tile has no figures, it still opens', (tester) async {
    await pumpHome(tester, seed: () => db.customStatement('DROP TABLE program_week_days'));
    await tap(tester, key('tab-settings'));
    final program = key('settings-program');
    expect(find.descendant(of: program, matching: find.text(En.myProgram)), findsOneWidget);
    expect(
      find.descendant(of: program, matching: find.byType(Text)),
      findsOneWidget,
      reason: 'son nom seul',
    );
  });

  todayTest('E02-REQ-53.1 the full home shows nothing the app can\'t do yet', (tester) async {
    await pumpHome(tester, seed: legsLate);
    // L'écran seul : la barre d'onglets nomme Progress, qui existe (E06-REQ-75.1).
    for (final word in ['progress', 'rope', 'warm-up', 'ago']) {
      expect(
        find.descendant(
          of: find.byType(HomeScreen),
          matching: find.byWidgetPredicate((w) => w is Text && (w.data ?? '').toLowerCase().contains(word)),
        ),
        findsNothing,
        reason: word,
      );
    }
    expect(find.byType(FluideTabBar), findsOneWidget);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel(En.today), findsOneWidget);
    expect(find.bySemanticsLabel(En.settingsTitle), findsOneWidget);
    semantics.dispose();
  });

  // ——— Les règles de la proposition (E04 story 1)

  todayTest('E04-REQ-06.1, 07.1, 20.1 the first time: the sentence on the choice, once', (tester) async {
    await pumpHome(tester, seed: () => done(21, [bench, pullUp]));
    expect(display('Jambes'), findsOneWidget);
    expect(display('Legs behind'), findsOneWidget);
    expect(find.text(En.proposalExplained), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now));
    await tester.pumpAndSettle();
    expect(display('Legs behind'), findsOneWidget);
    expect(find.text(En.proposalExplained), findsNothing);
  });

  for (final (label, Future<void> Function(WidgetTester) hide) in [
    ('the Settings tab', (WidgetTester tester) => tap(tester, key('tab-settings'))),
    ('Change', (WidgetTester tester) => tap(tester, key('change'))),
  ]) {
    todayTest('E04-REQ-20.1 a reason that appears under $label is not marked as seen', (tester) async {
      Future<int> seen() async => (await tester.runAsync(() => db.select(db.seenExplanations).get()))!.length;
      await pumpHome(tester, seed: () => done(22, [bench, pullUp, squat, legCurl]));
      expect(display(En.upToDate), findsOneWidget);
      await hide(tester);
      await tester.runAsync(() => db.delete(db.workoutSets).go());
      await tester.pumpAndSettle();
      expect(await seen(), 0);
      if (label == 'Change') {
        await tester.binding.handlePopRoute();
      } else {
        await tester.tap(key('tab-today'));
      }
      await tester.pumpAndSettle();
      expect(find.text(En.proposalExplained), findsOneWidget);
      expect(await seen(), 1);
    });
  }

  todayTest('E04-REQ-06.3 Sunday, session done: Rest, and a workout can still be chosen', (tester) async {
    clock.current = december(27, 20);
    await pumpHome(tester, seed: () => done(27, [bench, pullUp]));
    expect(display(En.weekDone), findsOneWidget);
    expect(display(En.restDay), findsOneWidget);
    expect(display(En.sundayDone), findsOneWidget);
    expect(display(En.todaySession), findsNothing);
    expect(key('start-today'), findsNothing);
    await tap(tester, key('choose-anyway'));
    expect(find.byType(ChangeScreen), findsOneWidget);
    expect(
      [key('template:$weekUpperId'), key('template:$weekLegsId'), key('template:$weekEmptyId')],
      everyElement(findsOneWidget),
      reason: 'sans proposition, toutes les séances types',
    );
    await tap(tester, key('start:$weekLegsId'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
  });

  todayTest('a session done today: the proposal is the next one, under a « done » line', (tester) async {
    await pumpHome(tester, seed: () => done(23, [bench, pullUp]));
    expect(display(En.nextSession), findsOneWidget);
    expect(display(En.todaySession), findsNothing);
    expect(find.text(En.todayDone), findsOneWidget);
  });

  todayTest('every target reached: no reason made up, no sentence', (tester) async {
    await pumpHome(tester, seed: () => done(22, [bench, pullUp, squat, legCurl]));
    expect(display(En.upToDate), findsOneWidget);
    expect(find.text(En.nothingToCatchUp), findsOneWidget);
    expect(find.text(En.proposalExplained), findsNothing);
    expect(key('late-line'), findsNothing);
  });

  todayTest('the week can\'t be read: Today, the program, and a workout to choose', (tester) async {
    await pumpHome(tester, seed: () => db.customStatement('DROP TABLE planned_weeks'));
    expect(display(En.today), findsOneWidget);
    expect(find.text(En.noWorkoutToday), findsOneWidget);
    await tap(tester, key('choose-workout'));
    expect(find.byType(ChangeScreen), findsOneWidget);
  });

  todayTest('the templates can\'t be read: an error, and My data to open', (tester) async {
    await pumpHome(tester, seed: () => db.customStatement('DROP TABLE program_week_days'));
    expect(display(En.errorTitle), findsOneWidget);
    expect(find.text(En.homeLoadError), findsOneWidget);
    await tap(tester, key('open-data'));
    expect(find.byType(DataScreen), findsOneWidget);
  });

  todayTest('back to the foreground the next day: the title follows the date', (tester) async {
    await pumpHome(tester, seed: () => done(23, [bench, pullUp]));
    expect(find.text(En.todayDate(december(23))), findsOneWidget);
    clock.current = december(24);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(display(En.todaySession), findsOneWidget);
    expect(find.text('Thursday, December 24'), findsOneWidget);
  });

  // ——— La semaine qui ne peut plus être complète (E04 story 3)

  /// Quadris à 40 séries, que seul le squat travaille ; Haut fait lundi. Vendredi : 72 % visés, 20 % faits.
  Future<void> incomplete() async {
    await target(Muscle.quads, 40);
    await done(21, [bench, pullUp]);
  }

  /// Les semaines où le message a été vu.
  Future<List<String>> seenKeys(WidgetTester tester) async => [
    for (final row in (await tester.runAsync(() => db.select(db.seenExplanations).get()))!)
      if (row.key.startsWith('week_incomplete')) row.key,
  ];

  /// Les parts de la piste : piste, visé, fait.
  List<double?> gaugeShares(WidgetTester tester) => [
    for (final box in tester.widgetList<FractionallySizedBox>(
      find.descendant(of: key('week-gauge'), matching: find.byType(FractionallySizedBox)),
    ))
      box.widthFactor,
  ];

  todayTest('E04-REQ-17.1, 17.2, 17.3 Friday, 1 workout done out of 4: said under the lateness, marked as seen; '
      '« Got it »: the gauge', (tester) async {
    clock.current = december(25);
    await pumpHome(tester, seed: incomplete);
    expect(display(En.weekIncompleteTitle), findsOneWidget);
    expect(find.text(En.weekIncompleteBody(1, 4, 72)), findsOneWidget);
    expect(
      find.text(
        '1 workout done out of 4. With the days left, Fluide aims for 72% of your sets. '
        'Your workouts won\'t get longer.',
      ),
      findsOneWidget,
    );
    expect(tester.getTopLeft(key('week-notice')).dy, greaterThan(tester.getBottomLeft(key('late-line')).dy));
    expect(tester.getSize(key('got-it')).height, 44);
    expect(key('week-gauge'), findsNothing);
    expect(await seenKeys(tester), ['week_incomplete:2026-12-21']);

    await tap(tester, key('got-it'));
    expect(key('week-notice'), findsNothing);
    // E06-REQ-39.4 : le visé et le fait, dits autrement ; le fait est celui de Progress (E06-REQ-39.3).
    expect(display('Fluide aims for 72% this week'), findsOneWidget);
    expect(find.text('12 of 58 sets done'), findsOneWidget);
    // La piste et le fait ; le visé est un repère blanc de 4 × 16, centré sur 72 %, qui dépasse de 4 en haut et en bas
    // (E06-REQ-74.10, maquette 10.2 corrigée).
    expect(gaugeShares(tester), [1, 0.2]);
    final track = tester.getRect(
      find.descendant(of: key('week-gauge'), matching: find.byType(FractionallySizedBox)).first,
    );
    final aim = tester.getRect(key('week-gauge-aim'));
    expect(aim.size, const Size(4, 16));
    expect(aim.center.dx, moreOrLessEquals(track.left + track.width * 0.72));
    expect((aim.top, aim.bottom), (track.top - 4, track.bottom + 4));
    BoxDecoration paint(Finder of) =>
        tester.widget<DecoratedBox>(find.descendant(of: of, matching: find.byType(DecoratedBox)).first).decoration
            as BoxDecoration;
    final scheme = fluideTheme.colorScheme;
    final segments = find.descendant(of: key('week-gauge'), matching: find.byType(FractionallySizedBox));
    expect(
      [paint(segments.at(0)).color, paint(segments.at(1)).color, paint(key('week-gauge-aim')).color],
      [scheme.outline, fluideTheme.extension<FluideAccents>()!.done, scheme.onSurface],
    );
    expect(paint(key('week-gauge-aim')).borderRadius, const BorderRadius.all(Radius.circular(4)));
    // Le fait passe sous le visé : chacun tient sur sa ligne.
    expect(tester.getSize(key('week-gauge')).height, 80);
    expect(
      tester.getSemantics(key('week-gauge')),
      matchesSemantics(label: 'Fluide aims for 72% of your sets this week, 12 of 58 sets done.'),
    );
  });

  todayTest('E04-REQ-17.3 Saturday without a workout on Friday: the gauge at 58 %, no new message', (tester) async {
    clock.current = december(25);
    await pumpHome(tester, seed: incomplete);
    expect(key('week-notice'), findsOneWidget);
    // Fermé sans « Got it » : l'app rouverte le lendemain.
    await tester.pumpWidget(const SizedBox());
    clock.current = december(26);
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now));
    await tester.pumpAndSettle();
    expect(key('week-notice'), findsNothing);
    expect(display(En.aimsFor(58)), findsOneWidget);
    expect(find.text(En.setsDone(12, 58)), findsOneWidget);
  });

  todayTest('E04-REQ-17.3 a notice that appears under the Settings tab is marked as seen only once shown', (
    tester,
  ) async {
    clock.current = december(25);
    await pumpHome(tester, seed: () => done(21, [bench, pullUp]));
    expect([key('week-notice'), key('week-gauge')], everyElement(findsNothing));
    await tap(tester, key('tab-settings'));
    await tester.runAsync(() => target(Muscle.quads, 40));
    await tester.pumpAndSettle();
    expect(await seenKeys(tester), isEmpty);
    await tester.tap(key('tab-today'));
    await tester.pumpAndSettle();
    expect(key('week-notice'), findsOneWidget);
    expect(await seenKeys(tester), ['week_incomplete:2026-12-21']);
  });

  for (final (label, Future<void> Function(WidgetTester) leave, Future<void> Function(WidgetTester) back) in [
    (
      'the Settings tab',
      (WidgetTester tester) => tap(tester, key('tab-settings')),
      (WidgetTester tester) async {
        await tester.tap(key('tab-today'));
        await tester.pumpAndSettle();
      },
    ),
    ('Change', (WidgetTester tester) => tap(tester, key('change')), back),
  ]) {
    todayTest('E04-REQ-17.3 the message shown, then $label and back the same day: the gauge, no message', (
      tester,
    ) async {
      clock.current = december(25);
      await pumpHome(tester, seed: incomplete);
      expect(key('week-notice'), findsOneWidget);
      await leave(tester);
      await back(tester);
      expect(key('week-notice'), findsNothing);
      expect(key('week-gauge'), findsOneWidget);
    });
  }

  todayTest('a week within reach: neither message nor gauge', (tester) async {
    clock.current = december(25);
    await pumpHome(tester, seed: () => done(21, [bench, pullUp]));
    expect(display('Jambes'), findsOneWidget);
    expect([key('week-notice'), key('week-gauge')], everyElement(findsNothing));
  });

  todayTest('E04-REQ-17.2 at 320 px, text × 1.6: the message and the gauge readable, nothing overflows', (
    tester,
  ) async {
    clock.current = december(25);
    await pumpHome(
      tester,
      size: const Size(320, 568),
      padding: const FakeViewPadding(top: 20 * 3),
      text: 1.6,
      seed: incomplete,
    );
    final list = find.descendant(of: key('today-list'), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(key('got-it'), 100, scrollable: list);
    expect(tester.takeException(), isNull);
    expect(find.text(En.weekIncompleteBody(1, 4, 72)), findsOneWidget);
    await tap(tester, key('got-it'));
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(key('week-gauge'), -100, scrollable: list);
    expect(display(En.aimsFor(72)), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(En.setsDone(12, 58))).dy,
      greaterThan(tester.getTopLeft(display(En.aimsFor(72))).dy),
      reason: 'le fait passe dessous',
    );
    expect(tester.takeException(), isNull);
  });
}
