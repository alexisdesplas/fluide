// Séance passée (E06, story 7 ; maquettes 16.2 à 16.5), avec les vraies polices : rouvrir une séance depuis le
// calendrier, corriger une série (en kg, en lbs pour une poulie), la supprimer après confirmation, un format sans série
// à corriger, une séance disparue, et le texte agrandi. « Haut » fait le lundi 21 décembre 2026 à 18 h 30 : développé
// couché 3 × 60 kg × 10 RPE 8, crunch poulie ½ 2 × 75 lbs × 12.

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/app/routes.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_components.dart';
import 'package:fluide/ui/past_workout/past_set_screen.dart';
import 'package:fluide/ui/past_workout/past_workout_screen.dart';
import 'package:fluide/ui/progress/calendar_screen.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
import '../fixtures/progress_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late String sessionId;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFonts();
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
  });
  tearDown(() => db.close());

  Finder key(String value) => find.byKey(ValueKey(value));
  Finder display(String text) => find.text(text.toUpperCase());

  /// Démonte l'app à la fin : la base relâche ses lectures avant d'être fermée.
  void pastTest(String description, Future<void> Function(WidgetTester tester) body) {
    testWidgets(description, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    });
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// « Haut » fait, puis l'app ouverte sur la séance ; [format] : « Full body » fait, avec 10 rounds de Tabata.
  /// [before] : des séances faites avant, à battre.
  Future<void> pumpPast(
    WidgetTester tester, {
    double text = 1,
    bool format = false,
    Future<void> Function()? before,
  }) async {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = const Size(390, 844) * 3
      ..padding = const FakeViewPadding(top: 20 * 3)
      ..viewPadding = const FakeViewPadding(top: 20 * 3);
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await seedProgram(db);
      await before?.call();
      final repository = WorkoutRepository(db, catalogue, now: clock.now);
      sessionId = okValue(await repository.launch(format ? fullBodyId : upperId));
      final w = await active(repository);
      if (format) {
        okValue(await repository.noteSet(entryId: w.entries[0].id, weightKg: 50, reps: 10));
        for (var i = 0; i < 10; i++) {
          await db
              .into(db.workoutSets)
              .insert(
                WorkoutSetsCompanion.insert(
                  id: 'round-$i',
                  entryId: w.entries[1].id,
                  position: i,
                  weightKg: i < 6 ? 5 : 8,
                  reps: 12,
                ),
              );
        }
      } else {
        for (var i = 0; i < 3; i++) {
          okValue(await repository.noteSet(entryId: w.entries[0].id, weightKg: 60, reps: 10, rpe: 8));
        }
        for (var i = 0; i < 2; i++) {
          okValue(await repository.noteSet(entryId: w.entries[1].id, weightKg: lbsToKg(75), reps: 12));
        }
      }
      clock.advance(const Duration(hours: 1));
      okValue(await repository.finish());
    });
    await tester.pumpWidget(
      FluideApp(
        database: db,
        catalogue: catalogue,
        restAlarm: FakeRestAlarm(),
        now: clock.now,
        initialLocation: Routes.pastWorkout(sessionId),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<List<WorkoutSet>> benchSets() async {
    final entry = (await db.select(db.sessionEntries).get()).firstWhere(
      (e) => e.exerciseId == bench && e.sessionId == sessionId,
    );
    return (db.select(db.workoutSets)..where((s) => s.entryId.equals(entry.id))).get();
  }

  pastTest('16.2 the workout: name, day, place, sets, the hint, each exercise and its sets, Delete workout', (
    tester,
  ) async {
    await pumpPast(tester);
    expect(find.byType(PastWorkoutScreen), findsOneWidget);
    expect(find.text(En.calendarTitle), findsOneWidget);
    expect(display('Haut'), findsOneWidget);
    expect(find.text('Mon, Dec 21 · Gym · 5 sets'), findsOneWidget);
    expect(find.text(En.pastWorkoutHint), findsOneWidget);
    expect(find.text('Barbell bench press'), findsOneWidget);
    expect(find.text('Planned: 3 × 6–10 · 60 kg'), findsOneWidget);
    expect(find.text('60 kg × 10'), findsNWidgets(3));
    expect(find.text('RPE 8'), findsNWidgets(3));
    // La poulie lue en lbs, son rapport à côté.
    expect(find.textContaining('75 lbs'), findsWidgets);
    expect(key('delete-workout'), findsOneWidget);
    // Une ligne de série fait au moins 44 de haut et se lit d'une phrase.
    final set = (await tester.runAsync(benchSets))!.first;
    expect(tester.getSize(key('past-set-${set.id}')).height, greaterThanOrEqualTo(44));
    final handle = tester.ensureSemantics();
    await tester.pump();
    final semantics = tester.getSemantics(key('past-set-${set.id}')).getSemanticsData();
    expect(semantics.label, 'Set 1: 60 kg × 10 · RPE 8. Edit it');
    expect(semantics.flagsCollection.isButton, isTrue);
    handle.dispose();
    // Retour : le calendrier.
    await tap(tester, key('past-back'));
    expect(find.byType(CalendarScreen), findsOneWidget);
  });

  pastTest('E06-REQ-41.1, 41.2 a set corrected: 60 kg to 28 kg, back on the workout with the set at 28 kg', (
    tester,
  ) async {
    await pumpPast(tester);
    final set = (await tester.runAsync(benchSets))![1];
    await tap(tester, key('past-set-${set.id}'));
    expect(find.byType(PastSetScreen), findsOneWidget);
    expect(display(En.editSet), findsOneWidget);
    expect(find.text('Barbell bench press · set 2 · Mon, Dec 21'), findsOneWidget);
    expect(find.text('Haut'), findsOneWidget, reason: 'back label');
    expect(find.text(En.editSetNote), findsOneWidget);
    // Un pas de plus, puis la charge tapée au clavier.
    await tap(tester, find.descendant(of: key('past-weight'), matching: find.byTooltip(En.heavier)));
    expect(find.descendant(of: key('past-weight'), matching: find.text('62.5')), findsOneWidget);
    await tester.enterText(find.descendant(of: key('past-weight'), matching: find.byType(TextField)), '28');
    await tester.pumpAndSettle();
    await tap(tester, find.descendant(of: key('past-reps'), matching: find.byTooltip(En.fewerReps)));
    expect(find.descendant(of: key('past-reps'), matching: find.text('9')), findsOneWidget);
    // Effort : 8, puis 9 ; « 1 rep left ».
    await tap(tester, find.descendant(of: key('past-effort'), matching: find.byTooltip(En.moreEffort)));
    expect(find.descendant(of: key('past-effort'), matching: find.text('RPE 9')), findsOneWidget);
    expect(find.descendant(of: key('past-effort'), matching: find.text('1 rep left')), findsOneWidget);
    await tap(tester, key('save-past-set'));
    expect(find.byType(PastSetScreen), findsNothing);
    expect(find.byType(PastWorkoutScreen), findsOneWidget);
    expect(find.text('28 kg × 9'), findsOneWidget);
    final saved = (await tester.runAsync(benchSets))![1];
    expect((saved.weightKg, saved.reps, saved.rpe), (28, 9, 9));
  });

  pastTest('a field cleared or below its minimum keeps Save off until it reads again', (tester) async {
    await pumpPast(tester);
    final set = (await tester.runAsync(benchSets))!.first;
    await tap(tester, key('past-set-${set.id}'));
    bool isSaveOn() => tester.widget<PrimaryButton>(key('save-past-set')).onPressed != null;
    final reps = find.descendant(of: key('past-reps'), matching: find.byType(TextField));
    expect(isSaveOn(), isTrue);
    await tester.enterText(reps, '');
    await tester.pumpAndSettle();
    expect(isSaveOn(), isFalse);
    expect(
      find.descendant(of: key('past-reps'), matching: find.text('10')),
      findsNothing,
      reason: 'the field stays empty',
    );
    await tester.enterText(reps, '0');
    await tester.pumpAndSettle();
    expect(isSaveOn(), isFalse);
    await tester.enterText(reps, '9');
    await tester.pumpAndSettle();
    expect(isSaveOn(), isTrue);
    // Un − ou un + remet un champ illisible à la valeur en cours.
    final weight = find.descendant(of: key('past-weight'), matching: find.byType(TextField));
    await tester.enterText(weight, '');
    await tester.pumpAndSettle();
    expect(isSaveOn(), isFalse);
    await tap(tester, find.descendant(of: key('past-weight'), matching: find.byTooltip(En.heavier)));
    expect(isSaveOn(), isTrue);
    expect(find.descendant(of: key('past-weight'), matching: find.text('62.5')), findsOneWidget);
    await tap(tester, key('save-past-set'));
    final saved = (await tester.runAsync(benchSets))!.first;
    expect((saved.weightKg, saved.reps), (62.5, 9));
  });

  pastTest('E06-REQ-41.3 a cable set reads and types in lbs; it is stored in kg', (tester) async {
    await pumpPast(tester);
    final crunch = await tester.runAsync(() async {
      final entry = (await db.select(db.sessionEntries).get()).firstWhere((e) => e.exerciseId == cableCrunch);
      return (db.select(db.workoutSets)..where((s) => s.entryId.equals(entry.id))).get();
    });
    await tap(tester, key('past-set-${crunch!.first.id}'));
    expect(find.descendant(of: key('past-weight'), matching: find.text('75')), findsOneWidget);
    expect(find.descendant(of: key('past-weight'), matching: find.textContaining(En.lbs)), findsOneWidget);
    await tester.enterText(find.descendant(of: key('past-weight'), matching: find.byType(TextField)), '140');
    await tester.pumpAndSettle();
    await tap(tester, key('save-past-set'));
    expect(find.textContaining('140 lbs'), findsOneWidget);
    final saved = await tester.runAsync(
      () => (db.select(db.workoutSets)..where((s) => s.id.equals(crunch.first.id))).getSingle(),
    );
    expect(saved!.weightKg, lbsToKg(140));
  });

  pastTest('E06-REQ-42 delete: Keep it changes nothing; Delete goes back to the calendar, the workout gone', (
    tester,
  ) async {
    await pumpPast(tester);
    await tap(tester, key('delete-workout'));
    expect(display(En.deleteWorkoutTitle), findsOneWidget);
    expect(find.text('Haut · Mon, Dec 21 · 5 sets.'), findsOneWidget);
    expect(find.text(En.deleteWorkoutBody), findsOneWidget);
    await tap(tester, key('keep-workout'));
    expect(find.byType(PastWorkoutScreen), findsOneWidget);
    expect(await tester.runAsync(() => db.select(db.sessions).get()), hasLength(1));

    await tap(tester, key('delete-workout'));
    await tap(tester, key('confirm-delete'));
    expect(find.byType(PastWorkoutScreen), findsNothing);
    expect(find.byType(CalendarScreen), findsOneWidget);
    expect(await tester.runAsync(() => db.select(db.sessions).get()), isEmpty);
    expect(await tester.runAsync(() => db.select(db.workoutSets).get()), isEmpty);
  });

  pastTest('16.2 a Tabata: its rounds and loads, what it counts, no set to correct', (tester) async {
    await pumpPast(tester, format: true);
    expect(find.text('Mon, Dec 21 · Gym · 1 set + Back Tabata'), findsOneWidget);
    expect(find.text('Back Tabata'), findsOneWidget);
    expect(find.text('10 rounds · 6 at +5 kg, 4 at +8 kg · 12 reps each'), findsOneWidget);
    expect(find.text('Counts as 3 sets for back. Not used for trends.'), findsOneWidget);
    expect(find.byKey(const ValueKey('past-set-round-0')), findsNothing);
  });

  pastTest('E06-REQ-40.1 a workout gone: the message and the way back to the calendar', (tester) async {
    await pumpPast(tester);
    await tester.runAsync(() => db.delete(db.sessions).go());
    await tester.pumpAndSettle();
    expect(find.text(En.workoutGone), findsOneWidget);
    await tap(tester, key('back-to-calendar'));
    expect(find.byType(CalendarScreen), findsOneWidget);
    // Une adresse vers une séance qui n'a jamais existé dit la même chose.
    GoRouter.of(tester.element(find.byType(CalendarScreen))).push(Routes.pastWorkout('nope'));
    await tester.pumpAndSettle();
    expect(find.text(En.workoutGone), findsOneWidget);
  });

  /// Le développé couché fait à 57,5 kg × 10 la semaine d'avant : 60 kg × 10 bat la meilleure série et la charge.
  Future<void> beatenBefore() => insertLifts(db, december(14), const [
    DoneLift(bench, [(57.5, 10)]),
  ]);

  pastTest('16.2, E06-REQ-40.6 the record set reopened: its tag names the records, in gold, and VoiceOver says it', (
    tester,
  ) async {
    await pumpPast(tester, before: beatenBefore);
    final sets = (await tester.runAsync(benchSets))!..sort((a, b) => a.position.compareTo(b.position));
    // Trois séries à 60 kg × 10 : la première porte le record, une seule étiquette par kind.
    final tag = key('record-tag-${sets.first.id}');
    expect(tag, findsOneWidget);
    expect(key('record-tag-${sets[1].id}'), findsNothing);
    expect(key('record-tag-${sets[2].id}'), findsNothing);
    expect(find.descendant(of: tag, matching: display('Best set · Heaviest')), findsOneWidget);
    final scheme = Theme.of(tester.element(tag)).colorScheme;
    final box =
        tester.widget<Container>(find.descendant(of: tag, matching: find.byType(Container)).first).decoration!
            as BoxDecoration;
    expect(box.color, scheme.tertiaryContainer);
    expect(box.borderRadius, BorderRadius.circular(8));
    expect(tester.getSize(tag).height, 24);
    final label = tester.widget<Text>(find.descendant(of: tag, matching: find.byType(Text)));
    expect(label.style?.color, scheme.tertiary);
    // Entre la série et le RPE, sur la même ligne.
    final row = key('past-set-${sets.first.id}');
    final load = find.descendant(of: row, matching: find.text('60 kg × 10'));
    final rpe = find.descendant(of: row, matching: find.text('RPE 8'));
    expect(tester.getTopLeft(tag).dx, greaterThan(tester.getTopRight(load).dx));
    expect(tester.getTopRight(tag).dx, lessThan(tester.getTopLeft(rpe).dx));
    expect(tester.getCenter(tag).dy, closeTo(tester.getCenter(load).dy, 2));
    final handle = tester.ensureSemantics();
    await tester.pump();
    expect(
      tester.getSemantics(row).getSemanticsData().label,
      'Set 1: 60 kg × 10 · RPE 8 · Best set and Heaviest records. Edit it',
    );
    expect(
      tester.getSemantics(key('past-set-${sets[1].id}')).getSemanticsData().label,
      'Set 2: 60 kg × 10 · RPE 8. Edit it',
    );
    handle.dispose();
  });

  pastTest('E06-REQ-58.5 a first workout: no tag', (tester) async {
    await pumpPast(tester);
    expect(find.byWidgetPredicate((w) => '${w.key}'.contains('record-tag-')), findsNothing);
  });

  pastTest('text × 2: the record tag goes under its set, nothing overflows', (tester) async {
    await pumpPast(tester, text: 2, before: beatenBefore);
    expect(tester.takeException(), isNull);
    final set = (await tester.runAsync(benchSets))!.firstWhere((s) => s.position == 0);
    final tag = key('record-tag-${set.id}');
    await tester.ensureVisible(tag);
    await tester.pumpAndSettle();
    final load = find.descendant(of: key('past-set-${set.id}'), matching: find.text('60 kg × 10'));
    expect(tester.getTopLeft(tag).dy, greaterThanOrEqualTo(tester.getBottomLeft(load).dy));
    expect(tester.takeException(), isNull);
  });

  pastTest('text × 2: the workout and the set screen still fit, nothing overflows', (tester) async {
    await pumpPast(tester, text: 2);
    expect(tester.takeException(), isNull);
    final set = (await tester.runAsync(benchSets))!.first;
    await tap(tester, key('past-set-${set.id}'));
    expect(tester.takeException(), isNull);
    expect(find.byType(PastSetScreen), findsOneWidget);
    final handle = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('^${En.load}')), findsWidgets);
    handle.dispose();
  });
}
