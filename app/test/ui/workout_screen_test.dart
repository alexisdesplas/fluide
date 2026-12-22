// Écran de séance : photo, pas de la pile, double tap, exercice suivant, sans photo sans cadre,
// correction, fin et abandon ; feuille Remplacer et favori (story 2.2) ; sans quitter la route /workout
// (E02-REQ-02.1) ; EMOM et Tabata (story 7.1) ; AMRAP (story 7.2).

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/app/routes.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/home/home_screen.dart';
import 'package:fluide/ui/workout/replace_sheet.dart';
import 'package:fluide/ui/workout/workout_view_model.dart';
import 'package:fluide/ui/workout/workout_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/workout_fixtures.dart';

/// PNG transparent de 1 × 1 px : les photos du test ne dépendent pas des photos téléchargées.
final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

/// Assets de l'app, avec une photo factice pour toute photo d'exercice ; garde les photos demandées.
class _PhotoBundle extends CachingAssetBundle {
  final requested = <String>[];

  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('$photoAssetDirectory/')) {
      requested.add(key);
      return ByteData.sublistView(_png);
    }
    return rootBundle.load(key);
  }
}

const _dumbbellBench = 'developpe-couche-avec-halteres';
const _smithBench = 'developpe-couche-a-la-smith-machine';
const _dumbbellBenchName = 'Dumbbell bench press';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late FakeRestAlarm alarm;
  late _PhotoBundle bundle;

  /// Réglages du superset lancé par [pumpApp] ; null : couché et rowing, 3 séries.
  Map<String, int>? supersetSets;
  var supersetFollowed = true;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue(photos: {_dumbbellBench: 'Dumbbell_Bench_Press'});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
    alarm = FakeRestAlarm();
    bundle = _PhotoBundle();
  });
  tearDown(() => db.close());

  Future<void> pumpApp(
    WidgetTester tester, {
    bool running = true,
    String template = upperId,
    bool formats = false,
    Future<void> Function(WorkoutRepository repository)? before,
  }) async {
    tester.view.physicalSize = const Size(1170, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await seedProgram(db);
      if (formats) await seedFormats(db);
      if (template == supersetId) {
        await seedSuperset(db, sets: supersetSets ?? const {bench: 3, row: 3}, followed: supersetFollowed);
      }
      if (template == amrapId) await seedAmrap(db);
      await before?.call(WorkoutRepository(db, catalogue, now: clock.now));
      // Profil renseigné (E08) : sans lui, l'accueil demanderait l'objectif et le physique visé.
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
      if (running) okValue(await WorkoutRepository(db, catalogue, now: clock.now).launch(template));
    });
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: bundle,
        child: FluideApp(
          database: db,
          catalogue: catalogue,
          restAlarm: alarm,
          now: clock.now,
          initialLocation: running ? Routes.workout : Routes.home,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Laisse la base répondre et l'écran se redessiner, sans attendre la fin d'un repos.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
    clock.advance(const Duration(seconds: 1));
  }

  Future<int> setCount(WidgetTester tester) async =>
      (await tester.runAsync(() => db.select(db.workoutSets).get()))!.length;

  void expectOnWorkoutRoute() {
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  }

  testWidgets('E02-REQ-57.2 the alarm hears when the app leaves the screen and comes back, wherever it is open', (
    tester,
  ) async {
    await pumpApp(tester, running: false);
    void go(AppLifecycleState state) => tester.binding.handleAppLifecycleStateChanged(state);
    // Centre de contrôle, appel : l'app reste à l'écran.
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.resumed);
    expect(alarm.screenChanges, isEmpty);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.hidden);
    go(AppLifecycleState.paused);
    expect(alarm.screenChanges, [false]);
    go(AppLifecycleState.hidden);
    go(AppLifecycleState.inactive);
    go(AppLifecycleState.resumed);
    expect(alarm.screenChanges, [false, true]);
  });

  testWidgets('E02-REQ-03.1, 27 the set to do shows the photos from the assets, set 1 / 3, load and reps', (
    tester,
  ) async {
    await pumpApp(tester);
    expectOnWorkoutRoute();
    expect(find.byKey(const ValueKey('photo:assets/photos/Barbell_Bench_Press_-_Medium_Grip-0.jpg')), findsOneWidget);
    expect(find.byKey(const ValueKey('photo:assets/photos/Barbell_Bench_Press_-_Medium_Grip-1.jpg')), findsOneWidget);
    expect(bundle.requested, contains('assets/photos/Barbell_Bench_Press_-_Medium_Grip-0.jpg'));
    expect(find.text(En.setOf(1, 3)), findsOneWidget);
    expect(find.text('Barbell bench press'), findsOneWidget);
    expect(find.text('60 kg'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
  });

  testWidgets('E02-REQ-04.1, 28 a set stack: + follows it (75 → 80 → 95 lbs); no photo, no frame', (tester) async {
    await pumpApp(tester);
    await tapAndSettle(tester, find.byTooltip(En.nextExercise));
    expect(find.text('Kneeling cable crunch'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(find.text('75 lbs · ½ pulley'), findsOneWidget);
    await tester.tap(find.byTooltip(En.heavier).first);
    await tester.pump();
    expect(find.text('80 lbs · ½ pulley'), findsOneWidget);
    await tester.tap(find.byTooltip(En.heavier).first);
    await tester.pump();
    expect(find.text('95 lbs · ½ pulley'), findsOneWidget);
    await tester.tap(find.byTooltip(En.lighter).first);
    await tester.pump();
    expect(find.text('80 lbs · ½ pulley'), findsOneWidget);
  });

  testWidgets('E02-REQ-07.1 a double tap on « Série faite » notes one set', (tester) async {
    await pumpApp(tester);
    final button = find.byKey(const ValueKey('note-set'));
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await settle(tester);
    expect(await setCount(tester), 1);
    expect(find.text(En.rest), findsOneWidget);
    // Le tap suivant tombe sur « Lancer la série », au même endroit : ignoré pendant 700 ms.
    await tester.tap(find.byKey(const ValueKey('start-set')));
    await settle(tester);
    expect(find.text(En.rest), findsOneWidget);
    expect(await setCount(tester), 1);
  });

  testWidgets('E02-REQ-09.1, 10 the rest counts down, then the next exercise comes after its last set', (tester) async {
    await pumpApp(tester);
    for (var i = 0; i < 3; i++) {
      await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
      expect(find.text('1:30'), findsOneWidget);
      if (i < 2) await tapAndSettle(tester, find.byKey(const ValueKey('start-set')));
    }
    expect(alarm.scheduled, hasLength(3));
    expect(find.text('${En.thenExercise('Kneeling cable crunch')} · ${En.setOf(1, 2)}'), findsOneWidget);
    clock.advance(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:59'), findsOneWidget);
    await tapAndSettle(tester, find.text(En.plus15));
    expect(find.text('1:14'), findsOneWidget);
    await tapAndSettle(tester, find.byKey(const ValueKey('start-set')));
    expect(find.text('Kneeling cable crunch'), findsOneWidget);
    expect(find.text(En.setOf(1, 2)), findsOneWidget);
    expect(alarm.pending, isNull);
    expectOnWorkoutRoute();
  });

  testWidgets('E02-REQ-08.1 a noted set is corrected from the rest screen', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text(En.rpeChip(8)));
    await tester.pump();
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.text('60 kg × 10 · RPE 8'), findsOneWidget);
    await tapAndSettle(tester, find.text('60 kg × 10 · RPE 8'));
    expect(find.text(En.correctSetTitle), findsOneWidget);
    await tester.tap(find.byTooltip(En.heavier).first);
    await tester.tap(find.text(En.rpeChip(8)));
    await tester.pump();
    await tapAndSettle(tester, find.text(En.save));
    expect(find.text('62.5 kg × 10'), findsOneWidget);
    expectOnWorkoutRoute();
  });

  testWidgets('E02-REQ-21.1, 23.1 finish: confirmation sheet, then the summary with date and sets', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text(En.rpeChip(8)));
    await tester.pump();
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    await tapAndSettle(tester, find.byKey(const ValueKey('start-set')));
    await tester.tap(find.widgetWithText(OutlinedButton, En.finish));
    await tester.pumpAndSettle();
    expect(find.text(En.finishTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, En.finish));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text(En.summaryTitle), findsOneWidget);
    expect(find.text(En.date(clock.current)), findsOneWidget);
    expect(find.text('Barbell bench press'), findsOneWidget);
    expect(find.text('60 kg × 10 · RPE 8'), findsOneWidget);
    // E03-REQ-15.1 : 1 série sur 3 prévues, dans la fourchette 6-10 : même charge, reps au haut de la fourchette.
    expect(find.text(En.nextTime('60 kg', 10)), findsOneWidget);
    expectOnWorkoutRoute();
    await tester.tap(find.text(En.backHome));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(En.workoutInProgress), findsNothing);
  });

  testWidgets('E02-REQ-24.1, 24.2 abandon: Annuler continues, confirming deletes the Séance', (tester) async {
    await pumpApp(tester);
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    await tester.tap(find.widgetWithText(TextButton, En.abandon));
    await tester.pumpAndSettle();
    expect(find.text(En.abandonTitle), findsOneWidget);
    await tester.tap(find.text(En.keepGoing));
    await tester.pumpAndSettle();
    expect(find.text(En.abandonTitle), findsNothing);
    expectOnWorkoutRoute();
    expect(await setCount(tester), 1);

    await tester.tap(find.widgetWithText(TextButton, En.abandon));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, En.abandonConfirm));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect((await tester.runAsync(() => db.select(db.sessions).get()))!, isEmpty);
    expect(alarm.pending, isNull);
  });

  testWidgets('home: Lancer opens the Séance; closing it shows « Séance en cours · Reprendre »', (tester) async {
    await pumpApp(tester, running: false);
    expect(find.byType(HomeScreen), findsOneWidget);
    final semantics = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel(En.launchTemplate('Haut')), findsOneWidget);
    semantics.dispose();
    await tester.tap(find.widgetWithText(FilledButton, En.launch).first);
    await settle(tester);
    await tester.pumpAndSettle();
    expectOnWorkoutRoute();
    expect(alarm.permissionRequests, 1);
    await tester.tap(find.byTooltip(En.workoutClose));
    await tester.pumpAndSettle();
    expect(find.text(En.workoutInProgress), findsOneWidget);
    // Mes données reste ouvert pour exporter, mais l'import y est fermé : il effacerait la séance en cours.
    await tester.tap(find.byTooltip(En.myData));
    await tester.pumpAndSettle();
    expect(find.text(En.exportData), findsOneWidget);
    expect(find.text(En.importDuringWorkout), findsOneWidget);
    expect(find.text(En.importFile), findsNothing, reason: 'an import would delete the running Séance');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text(En.resume));
    await tester.pumpAndSettle();
    expectOnWorkoutRoute();
    expect(find.text(En.setOf(1, 3)), findsOneWidget);
  });

  group('story 2.2 the Remplacer sheet and the star', () {
    Future<String?> entryExercise(WidgetTester tester) async =>
        (await tester.runAsync(() => db.select(db.sessionEntries).get()))!
            .firstWhere((e) => e.position == 0)
            .exerciseId;

    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('replace')));
      await tester.pumpAndSettle();
    }

    testWidgets('E02-REQ-13.1, 14.1, INV-5 sections, favorite first, thumbnails from the assets', (tester) async {
      await pumpApp(tester);
      await tester.runAsync(
        () => db
            .into(db.exerciseSettings)
            .insert(
              ExerciseSettingsCompanion.insert(exerciseId: 'pompe', preference: const Value(Preference.favorite)),
            ),
      );
      await openSheet(tester);
      expect(find.text(En.replaceExerciseTitle), findsOneWidget);
      expect(find.text(En.replaceSubtitle('Barbell bench press')), findsOneWidget);
      expect(find.text(En.sameMovementTitle), findsOneWidget);
      expect(find.text('Other exercises for chest'), findsOneWidget);
      double top(String id) => tester.getTopLeft(find.byKey(ValueKey('replacement:$id'))).dy;
      expect(top(_dumbbellBench), lessThan(top('developpe-couche-a-la-machine')));
      expect(top('developpe-couche-au-cable'), lessThan(top('pompe')), reason: 'same movement first');
      expect(top('pompe'), lessThan(top('developpe-incline-avec-halteres')), reason: 'the favorite heads the chest');
      expect(find.byKey(const ValueKey('replacement:$bench')), findsNothing);
      expect(
        find.descendant(of: find.byKey(const ValueKey('replacement:pompe')), matching: find.byIcon(Icons.star)),
        findsOneWidget,
      );
      expect(find.text('Bodyweight · ${En.favorite}'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('replacement:$_dumbbellBench')),
          matching: find.text('Dumbbells · ${En.neverDone}'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('thumb:assets/photos/Dumbbell_Bench_Press-0.jpg')), findsOneWidget);
      expect(bundle.requested, contains('assets/photos/Dumbbell_Bench_Press-0.jpg'));
      expect(
        find.descendant(of: find.byKey(const ValueKey('replacement:pompe')), matching: find.byType(Image)),
        findsNothing,
        reason: 'no photo, no frame',
      );
      expectOnWorkoutRoute();
    });

    testWidgets('E02-REQ-15.1, 16.1 nothing changes before the reason; Retour brings the list back; machine taken', (
      tester,
    ) async {
      await pumpApp(tester);
      await openSheet(tester);
      await tester.tap(find.byKey(const ValueKey('replacement:$_dumbbellBench')));
      await tester.pumpAndSettle();
      expect(find.text(En.whyTitle), findsOneWidget);
      expect(find.text(En.reasonMachineTakenBody), findsOneWidget);
      expect(find.text(En.reasonPreferredBody('Barbell bench press', 'Haut')), findsOneWidget);
      expect(await entryExercise(tester), bench);

      await tester.tap(find.text(En.back));
      await tester.pumpAndSettle();
      expect(find.text(En.sameMovementTitle), findsOneWidget);
      expect(await entryExercise(tester), bench);

      await tester.tap(find.byKey(const ValueKey('replacement:$_dumbbellBench')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reason:machine_taken')));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text(En.replaceExerciseTitle), findsNothing);
      expect(await entryExercise(tester), _dumbbellBench);
      expect(find.text(_dumbbellBenchName), findsOneWidget);
      expect(find.text(En.replacedForSession(_dumbbellBenchName)), findsOneWidget);
      expect(find.text(En.setOf(1, 3)), findsOneWidget);
      expectOnWorkoutRoute();
    });

    testWidgets('E08-REQ-03.2 back to the exercise already preferred: no « Pour cette séance seulement »', (
      tester,
    ) async {
      await pumpApp(tester);
      for (final (id, reason) in [(_dumbbellBench, 'preferred'), (_smithBench, 'machine_taken')]) {
        await openSheet(tester);
        await tester.tap(find.byKey(ValueKey('replacement:$id')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('reason:$reason')));
        await settle(tester);
        await tester.pumpAndSettle();
        clock.advance(const Duration(seconds: 1)); // passé le verrou de 700 ms
      }
      expect(await entryExercise(tester), _smithBench);
      await openSheet(tester);
      await tester.tap(find.byKey(const ValueKey('replacement:$_dumbbellBench')));
      await tester.pumpAndSettle();
      expect(find.text(En.reasonMachineTakenBody), findsNothing);
      expect(find.text(En.reasonPreferredBody('Barbell bench press', 'Haut')), findsNWidgets(2));
    });

    testWidgets('closed with « Attendre la machine »: nothing replaced', (tester) async {
      await pumpApp(tester);
      await openSheet(tester);
      await tester.tap(find.text(En.waitForMachine));
      await tester.pumpAndSettle();
      expect(find.text(En.replaceExerciseTitle), findsNothing);
      expect(await entryExercise(tester), bench);
      expect(find.text('Barbell bench press'), findsOneWidget);
    });

    testWidgets('E02-REQ-17, 19 « je préfère », then the star on the replacement', (tester) async {
      await pumpApp(tester);
      await openSheet(tester);
      await tester.tap(find.byKey(const ValueKey('replacement:$_dumbbellBench')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reason:preferred')));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(
        find.text(En.replacedInTemplate(_dumbbellBenchName, 'Barbell bench press', 'Haut')),
        findsOneWidget,
      );
      expect(find.byTooltip(En.addFavorite), findsOneWidget);
      clock.advance(const Duration(seconds: 1)); // passé le verrou de 700 ms
      await tester.tap(find.byKey(const ValueKey('favorite')));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.byTooltip(En.removeFavorite), findsOneWidget);
      expect(find.text(En.favoriteKept(_dumbbellBenchName, 'Haut')), findsOneWidget);
      final setting = await tester.runAsync(() => db.select(db.exerciseSettings).get());
      expect(setting!.where((s) => s.exerciseId == _dumbbellBench).single.preference, Preference.favorite);
    });

    testWidgets('no Remplacer row during the rest', (tester) async {
      await pumpApp(tester);
      expect(find.byKey(const ValueKey('replace')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
      expect(find.text(En.rest), findsOneWidget);
      expect(find.byKey(const ValueKey('replace')), findsNothing);
      expect(find.byKey(const ValueKey('favorite')), findsNothing);
    });

    testWidgets('nothing else for the muscle: « Rien d\'autre ici » and « Attendre la machine »', (tester) async {
      ReplaceChoice? picked;
      var closed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                picked = await showReplaceSheet(
                  context,
                  const ReplacementChoices(
                    entryId: 'e1',
                    exerciseName: 'Kneeling cable crunch',
                    originExerciseId: cableCrunch,
                    originName: 'Kneeling cable crunch',
                    templateName: 'Haut',
                    muscle: Muscle.abs,
                    sameMovement: [],
                    sameMuscle: [],
                  ),
                );
                closed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text(En.nothingElseTitle), findsOneWidget);
      expect(find.text(En.nothingElseBody(Muscle.abs)), findsOneWidget);
      expect(find.text(En.sameMovementTitle), findsNothing);
      await tester.tap(find.text(En.waitForMachine));
      await tester.pumpAndSettle();
      expect(closed, isTrue);
      expect(picked, isNull);
    });
  });

  group('story 7.1 EMOM and Tabata (E07)', () {
    Future<void> tick(WidgetTester tester, int seconds) async {
      clock.advance(Duration(seconds: seconds));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
    }

    testWidgets('E07-REQ-30.1 before the clock: what an EMOM is, its settings, then « Lancer le chrono »', (
      tester,
    ) async {
      await pumpApp(tester, template: formatsId, formats: true);
      expect(find.text(En.formatComingTitle), findsNothing);
      expect(find.text(En.emomSettings(10, '1 min')), findsOneWidget);
      final explained = find.text(En.emomExplained(5, '1 min'));
      expect(explained, findsOneWidget);
      final start = find.byKey(const ValueKey('start-clock'));
      expect(start, findsOneWidget);
      expect(tester.getTopLeft(explained).dy, lessThan(tester.getTopLeft(start).dy));
      expect(find.text('20 kg'), findsOneWidget);
      expect(find.text(En.roundReps), findsOneWidget);
      expectOnWorkoutRoute();
    });

    for (final (format, index, settings, explained, reps) in [
      (ExerciseFormat.emom, 0, En.emomSettings(10, '1 min'), En.emomExplained(5, '1 min'), 5),
      (
        ExerciseFormat.tabata,
        1,
        En.tabataSettings(10, '30 s', '30 s'),
        En.tabataMovesExplained(10, '30 s', '30 s'),
        12,
      ),
      (ExerciseFormat.amrap, 2, En.amrapSettings('10 min', 1), En.amrapExplained, 8),
    ]) {
      Future<void> openFormat(WidgetTester tester) async {
        for (var i = 0; i < index; i++) {
          await tapAndSettle(tester, find.byTooltip(En.nextExercise));
        }
        // Avec ou sans la phrase : la durée ou les intervalles, les reps et la charge restent à l'écran.
        expect(find.text(settings), findsOneWidget);
        expect(find.text(format == ExerciseFormat.amrap ? En.amrapReps : En.roundReps), findsOneWidget);
        expect(find.text('$reps'), findsWidgets);
        expect(find.text(En.load), findsOneWidget);
      }

      testWidgets('E07-REQ-30.2, 30.3 ${format.name}: the sentence at the first launch', (tester) async {
        await pumpApp(tester, template: formatsId, formats: true);
        await openFormat(tester);
        expect(find.text(explained), findsOneWidget);
      });

      testWidgets('E07-REQ-30.3 ${format.name}: its settings only at the second launch', (tester) async {
        await pumpApp(
          tester,
          template: formatsId,
          formats: true,
          before: (repository) async {
            okValue(await repository.launch(formatsId));
            final entry = (await active(repository)).entries[index];
            if (format == ExerciseFormat.amrap) {
              okValue(await repository.startAmrap(entry.id));
              okValue(await repository.noteAmrapSet(entry.id, weightKg: 0, reps: reps));
            } else {
              okValue(await repository.startClock(entry.id, weightKg: 5, reps: reps));
              // Sous la cible au premier round : les reps visées ne changent pas la fois suivante.
              okValue(await repository.noteRounds(entry.id, upTo: 1, weightKg: 5, reps: reps - 1));
            }
            okValue(await repository.finish());
          },
        );
        await openFormat(tester);
        expect(find.byKey(const ValueKey('format-explained')), findsNothing);
      });
    }

    testWidgets('E07-REQ-06.1, 08.1, 10.1 EMOM: clock, rounds noted alone, Arrêter asks first, then Suivant', (
      tester,
    ) async {
      await pumpApp(tester, template: formatsId, formats: true);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      expect(find.text(En.minuteOf(1, 10)), findsOneWidget);
      expect(find.byKey(const ValueKey('interval-clock')), findsOneWidget);
      expect(alarm.pendingBeeps, hasLength(10));
      await tick(tester, 60);
      expect(find.text(En.minuteOf(2, 10)), findsOneWidget);
      expect(find.text(En.roundsNoted(1)), findsOneWidget);
      expect(find.text('20 kg × 5'), findsOneWidget);
      expect(await setCount(tester), 1);

      await tester.tap(find.byKey(const ValueKey('stop-clock')));
      await tester.pumpAndSettle();
      expect(find.text(En.stopClockTitle), findsOneWidget);
      await tester.tap(find.text(En.continueClock));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('interval-clock')), findsOneWidget);

      await tick(tester, 70);
      await tester.tap(find.byKey(const ValueKey('stop-clock')));
      await tester.pumpAndSettle();
      expect(find.text(En.stopClockBody(2)), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, En.stopClock));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('interval-clock')), findsNothing);
      expect(find.text(En.roundsDoneTitle(2, 10)), findsOneWidget);
      expect(find.byKey(const ValueKey('interval-next')), findsOneWidget);
      expect(alarm.pendingBeeps, isEmpty);
      expect(await setCount(tester), 2);
      expectOnWorkoutRoute();
    });

    testWidgets('E07-REQ-09.1 a noted round is corrected; it cannot be removed while the clock runs', (tester) async {
      await pumpApp(tester, template: formatsId, formats: true);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      await tick(tester, 60);
      await tapAndSettle(tester, find.text('20 kg × 5'));
      expect(find.text(En.correctRoundSubtitle('Barbell bench press', 1)), findsOneWidget);
      expect(find.text(En.removeRound), findsNothing);
      await tester.tap(find.byTooltip(En.fewerReps));
      await tester.pump();
      await tapAndSettle(tester, find.text(En.save));
      expect(find.text('20 kg × 4'), findsOneWidget);
      expect(find.byKey(const ValueKey('interval-clock')), findsOneWidget);
    });

    testWidgets('E07-REQ-11.1 Tabata épaules: the move of the round in large, then the next one during the rest', (
      tester,
    ) async {
      await pumpApp(tester, template: formatsId, formats: true);
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      expect(find.text(En.tabataMovesExplained(10, '30 s', '30 s')), findsOneWidget);
      expect(find.text(shoulderMoves[3]), findsOneWidget, reason: 'the list of moves before the clock');
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      expect(find.text('${En.effortPhase} · ${En.intervalRoundOf(1, 10)}'), findsOneWidget);
      expect(find.text(En.nowMove), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('interval-move'))).data, shoulderMoves.first);
      await tick(tester, 30);
      expect(find.text('${En.restPhase} · ${En.intervalRoundOf(1, 10)}'), findsOneWidget);
      expect(find.text(En.nextMove), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('interval-move'))).data, shoulderMoves[1]);
      expect(find.text('5 kg × 12'), findsOneWidget);
    });

    testWidgets('E07-REQ-19.1 the summary gives the reps per round of next time', (tester) async {
      await pumpApp(tester, template: formatsId, formats: true);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      await tick(tester, 600);
      expect(find.text(En.roundsDoneTitle(10, 10)), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, En.finish));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, En.finish));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text(En.summaryTitle), findsOneWidget);
      expect(find.text(En.roundsNoted(10)), findsOneWidget);
      expect(find.text(En.nextRoundReps(6, '20 kg')), findsOneWidget);
    });
  });

  group('story 7.2 AMRAP (E07)', () {
    const press = 'Single-arm kettlebell floor press';
    const row = 'Kettlebell bent-over row';
    const lunge = 'Kettlebell reverse lunge';
    final noteButton = find.byKey(const ValueKey('note-set'));

    String textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(ValueKey(key))).data!;

    Future<void> doExercises(WidgetTester tester, int count) async {
      for (var i = 0; i < count; i++) {
        await tapAndSettle(tester, noteButton);
      }
    }

    testWidgets('E07-REQ-14.1, 30.2 before the clock: 12 min, the sentence, each exercise to set up', (tester) async {
      await pumpApp(tester, template: amrapId);
      expect(find.text(En.formatComingTitle), findsNothing);
      expect(find.text('12 min · 3 exercises'), findsOneWidget);
      expect(find.text(En.amrapExplained), findsOneWidget);
      expect(find.text(En.amrapTarget(6)), findsNothing);
      for (final name in [press, row, lunge]) {
        expect(find.text(name), findsOneWidget);
      }
      await tapAndSettle(tester, find.text(row));
      await tester.tap(find.byTooltip(En.moreReps));
      await tester.pump();
      expect(find.text('16 kg × 11'), findsOneWidget);
      expect(find.text('16 kg × 10'), findsNWidgets(2));
      expectOnWorkoutRoute();
    });

    testWidgets('E07-REQ-12.2, 13.1 the clock: current exercise, next one, time left, rounds done', (tester) async {
      await pumpApp(tester, template: amrapId);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      expect(textOf(tester, 'amrap-round'), 'AMRAP · Round 1');
      expect(textOf(tester, 'amrap-current'), press);
      expect(textOf(tester, 'amrap-next'), En.amrapNext(row));
      expect(alarm.pendingBeeps, hasLength(1));
      expect(find.text(En.amrapExerciseDone), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(textOf(tester, 'amrap-clock'), '11:59');

      await doExercises(tester, 2);
      expect(textOf(tester, 'amrap-current'), lunge);
      expect(textOf(tester, 'amrap-next'), En.amrapNextRound(press));
      expect(find.text(En.amrapRoundDone), findsOneWidget);
      expect(find.byKey(const ValueKey('rest-clock')), findsNothing);
      await doExercises(tester, 1);
      expect(textOf(tester, 'amrap-round'), 'AMRAP · Round 2');
      expect(textOf(tester, 'amrap-current'), press);
      expect(await setCount(tester), 3);
      expectOnWorkoutRoute();
    });

    testWidgets('stop asks first, says how many rounds stay, then Suivant leaves the circuit', (tester) async {
      await pumpApp(tester, template: amrapId);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      await tester.tap(find.byKey(const ValueKey('stop-clock')));
      await tester.pumpAndSettle();
      expect(find.text(En.stopAmrapBody(0)), findsOneWidget);
      await tester.tap(find.text(En.continueClock));
      await tester.pumpAndSettle();
      await doExercises(tester, 4);
      await tester.tap(find.byKey(const ValueKey('stop-clock')));
      await tester.pumpAndSettle();
      expect(find.text(En.stopAmrapBody(1)), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, En.stopAmrap));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(textOf(tester, 'amrap-done'), '1 round done');
      expect(await setCount(tester), 3);
      clock.advance(const Duration(seconds: 1));
      await tapAndSettle(tester, find.byKey(const ValueKey('interval-next')));
      expect(find.text('Pull-up'), findsOneWidget);
    });

    testWidgets('E07-REQ-13.2, 20.1 time over: 5 rounds, then the summary aims for 6 with the same load', (
      tester,
    ) async {
      await pumpApp(tester, template: amrapId);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      await doExercises(tester, 16);
      clock.advance(const Duration(minutes: 12));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(textOf(tester, 'amrap-done'), '5 rounds done');
      await tester.tap(find.widgetWithText(OutlinedButton, En.finish));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, En.finish));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text(En.summaryTitle), findsOneWidget);
      expect(find.text('5 rounds done'), findsNWidgets(3));
      expect(find.text('Next time: 6 rounds · 16 kg'), findsNWidgets(3));
    });

    testWidgets('E07-REQ-20.1, 30.3 the next time: 6 rounds aimed, no sentence', (tester) async {
      await pumpApp(
        tester,
        template: amrapId,
        before: (repository) async {
          okValue(await repository.launch(amrapId));
          var w = await active(repository);
          okValue(await repository.startAmrap(w.entries.first.id));
          for (var i = 0; i < 15; i++) {
            w = await active(repository);
            okValue(await repository.noteAmrapSet(w.amrapOf(w.entries.first)!.current.id, weightKg: 16, reps: 10));
          }
          okValue(await repository.finish());
        },
      );
      expect(find.text('target: 6 rounds'), findsOneWidget);
      expect(find.byKey(const ValueKey('format-explained')), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      expect(textOf(tester, 'amrap-round'), 'AMRAP · Round 1 · target: 6 rounds');
    });

    testWidgets('a noted set opens its correction, which removes the whole round', (tester) async {
      await pumpApp(tester, template: amrapId);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      await doExercises(tester, 3);
      await tapAndSettle(tester, find.text('16 kg × 10').last);
      expect(find.text(En.correctAmrapSubtitle(lunge, 1)), findsOneWidget);
      await tapAndSettle(tester, find.text(En.removeAmrapRound));
      expect(await setCount(tester), 0);
      expect(textOf(tester, 'amrap-round'), 'AMRAP · Round 1');
    });

    testWidgets('on a phone-sized screen: clock, current, next and the button show without scrolling', (tester) async {
      await pumpApp(tester, template: amrapId);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      tester.view.physicalSize = const Size(1170, 2532);
      await settle(tester);
      for (final key in ['amrap-clock', 'amrap-current', 'amrap-next', 'note-set']) {
        expect(find.byKey(ValueKey(key)).hitTestable(), findsOneWidget, reason: key);
      }
      expect(tester.getBottomLeft(noteButton).dy, lessThanOrEqualTo(844));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('E03-REQ-12.1 a load kept by a ratio: « Prochaine fois » at the old load, then the ratio named', (
    tester,
  ) async {
    const squat = WorkoutEntry(
      id: 'e1',
      position: 0,
      exerciseId: 'squat-avec-barre',
      name: 'Barbell squat',
      equipment: Equipment.barbell,
      format: ExerciseFormat.series,
      isCircuit: false,
      sets: [NotedSet(id: 's1', position: 0, weightKg: 62.5, reps: 8)],
    );
    const kept = NextLoad(
      weightKg: 62.5,
      reps: 8,
      hint: ProgressionHint.ratio,
      fromWeightKg: 62.5,
      fromReps: 8,
      fromSets: 1,
      ratioGroup: MuscleGroup.legs,
    );
    const moved = NextLoad(
      weightKg: 65,
      reps: 6,
      hint: ProgressionHint.step,
      fromWeightKg: 62.5,
      fromReps: 8,
      fromSets: 1,
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SummaryEntry(entry: squat, next: kept),
              SummaryEntry(entry: squat, next: moved),
            ],
          ),
        ),
      ),
    );
    expect(find.text(En.nextTime('62.5 kg', 8)), findsOneWidget);
    expect(find.text('Weight kept: legs / chest ratio'), findsOneWidget);
    expect(find.text(En.nextTime('65 kg', 6)), findsOneWidget);
    expect(find.textContaining('Weight kept'), findsOneWidget, reason: 'no reason under an increase');
  });

  testWidgets('E07-REQ-16 superset: the round, its band and what follows, on the same route', (tester) async {
    await pumpApp(tester, template: supersetId);
    const rowName = 'Seated cable row';
    Finder tile(RoundTileState state) => find.byWidgetPredicate(
      (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('round:${state.name}:'),
    );
    expect(find.text(En.superset), findsOneWidget);
    expect(find.text('Round 1 / 3'), findsOneWidget);
    expect(find.text(En.chainWith(rowName)), findsOneWidget);
    expect(tile(RoundTileState.now), findsOneWidget);
    expect(tile(RoundTileState.upcoming), findsOneWidget);

    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.byKey(const ValueKey('rest-clock')), findsNothing);
    expect(find.text('Then rest 1:30, and round 2.'), findsOneWidget);
    expect(tile(RoundTileState.done), findsOneWidget);

    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.byKey(const ValueKey('rest-clock')), findsOneWidget);
    expect(find.text('Start round 2'), findsOneWidget);
    expect(tile(RoundTileState.upcoming), findsNWidgets(2));

    await tapAndSettle(tester, find.byKey(const ValueKey('start-set')));
    expect(find.text('Round 2 / 3'), findsOneWidget);
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    await tapAndSettle(tester, tile(RoundTileState.done));
    expect(find.text(En.correctSetTitle), findsOneWidget);
    expect(find.text(En.correctSetSubtitle('Barbell bench press', 2)), findsOneWidget);
    expectOnWorkoutRoute();
  });

  testWidgets('E07-REQ-16.2 last round: the rest and the next exercise, or the last set of the Séance', (tester) async {
    supersetSets = {bench: 1, row: 1};
    addTearDown(() => (supersetSets, supersetFollowed) = (null, true));
    await pumpApp(tester, template: supersetId);
    expect(find.text('Last round · 1 / 1'), findsOneWidget);
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.text('Last round. Then rest 1:30, and Pull-up.'), findsOneWidget);
    expect(find.textContaining('${En.roundDone} · '), findsOneWidget);
  });

  testWidgets('E07-REQ-16.2 a superset that ends the Séance announces its last set', (tester) async {
    (supersetSets, supersetFollowed) = ({bench: 1, row: 1}, false);
    addTearDown(() => (supersetSets, supersetFollowed) = (null, true));
    await pumpApp(tester, template: supersetId);
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.text(En.lastSetOfWorkout), findsOneWidget);
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.text(En.allSetsDone), findsOneWidget);
  });

  testWidgets('E07-REQ-16 on a phone-sized screen, « Série faite » and what follows show without scrolling', (
    tester,
  ) async {
    await pumpApp(tester, template: supersetId);
    tester.view.physicalSize = const Size(1170, 2532);
    await settle(tester);
    expect(tester.getBottomLeft(find.byKey(const ValueKey('note-set'))).dy, lessThanOrEqualTo(844));
    expect(find.text(En.chainWith('Seated cable row')).hitTestable(), findsOneWidget);
  });
}
