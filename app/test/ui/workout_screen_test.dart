// Écran de séance : photo, pas de la pile, double tap, exercice suivant, sans photo sans cadre,
// correction, fin et abandon ; feuille Remplacer et favori (story 2.2) ; sans quitter la route /workout
// (E02-REQ-02.1) ; EMOM et Tabata (story 7.1) ; AMRAP (story 7.2) ; changer d'exercice d'un balayage ou par la rangée
// ‹ n / N › (E02-REQ-59).

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/app/routes.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_components.dart';
import 'package:fluide/ui/core/fluide_icon.dart';
import 'package:fluide/ui/core/fluide_theme.dart';
import 'package:fluide/ui/core/formatters.dart' show formatNumber, formatVolume;
import 'package:fluide/ui/home/home_screen.dart';
import 'package:fluide/ui/workout/finish_panels.dart';
import 'package:fluide/ui/workout/replace_sheet.dart';
import 'package:fluide/ui/workout/workout_view_model.dart';
import 'package:fluide/ui/workout/workout_screen.dart';
import 'package:fluide/ui/workout/workout_widgets.dart';
import 'package:drift/drift.dart' show Value;
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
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
  late FakeHaptics haptics;
  late FakeScreenWake wake;
  late _PhotoBundle bundle;

  /// Réglages du superset lancé par [pumpApp] ; null : couché et rowing, 3 séries.
  Map<String, int>? supersetSets;
  var supersetFollowed = true;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFonts();
    catalogue = loadWorkoutCatalogue(photos: {_dumbbellBench: 'Dumbbell_Bench_Press'});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
    alarm = FakeRestAlarm();
    haptics = FakeHaptics();
    wake = FakeScreenWake();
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
          haptics: haptics,
          screenWake: wake,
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

  Finder key(String value) => find.byKey(ValueKey(value));

  /// Un titre, une étiquette ou un bouton : écrit en capitales.
  Finder shown(String text) => find.text(text.toUpperCase());

  /// La valeur en très grand : la charge, ou les reps au poids du corps.
  String mainValue(WidgetTester tester) =>
      tester.widget<Text>(find.descendant(of: key('main-value'), matching: find.byType(Text))).data!;

  /// Le texte affiché par un titre ou un chrono.
  Text textIn(WidgetTester tester, String value) =>
      tester.widget<Text>(find.descendant(of: key(value), matching: find.byType(Text)));

  String restClock(WidgetTester tester) => textIn(tester, 'rest-clock').data!;

  /// La valeur de la tuile : les reps, ou le lest.
  Finder tileValue(String value) => find.descendant(of: key('second-value'), matching: find.text(value));

  /// Les cases de la bande du tour dans cet état.
  Finder tile(RoundTileState state) => find.byWidgetPredicate(
    (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('round:${state.name}:'),
  );

  /// Un texte de la carte « Up next » du repos (E02-REQ-62) ; le rang et la charge sont écrits en capitales.
  Finder upNext(String text) => find.descendant(of: key('next-set'), matching: find.text(text));

  /// Ce que la carte annonce : rang, exercice, charge × reps ; null : sans charge.
  void expectUpNext(String rank, String name, String? value) {
    expect(upNext(En.upNextOverline(rank).toUpperCase()), findsOneWidget);
    expect(upNext(name), findsOneWidget);
    if (value == null) {
      expect(find.descendant(of: key('next-set'), matching: key('up-next-value')), findsNothing);
    } else {
      expect(upNext(value.toUpperCase()), findsOneWidget);
    }
  }

  Finder firstSet() => find
      .byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('set:'))
      .first;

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

  testWidgets('E02-REQ-03.1, 27 the set to do: set 1 / 3, load and reps, the photos from the assets in their sheet', (
    tester,
  ) async {
    await pumpApp(tester);
    expectOnWorkoutRoute();
    expect(shown('Exercise 1 / 3 · ${En.setOf(1, 3)} · 6–10 reps'), findsOneWidget);
    expect(shown('Barbell bench press'), findsOneWidget);
    expect(mainValue(tester), '60');
    expect(shown('kg'), findsOneWidget);
    expect(tileValue('10'), findsOneWidget);
    // Jamais fait : ses photos sont ouvertes ; un tap les replie en vignette, qui ouvre leur feuille (E02-REQ-41.1, 66).
    expect(key('inline-photo:assets/photos/Barbell_Bench_Press_-_Medium_Grip-0.jpg'), findsOneWidget);
    await tester.tap(key('movement'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget, reason: 'the thumbnail alone');
    expect(key('move-thumb:assets/photos/Barbell_Bench_Press_-_Medium_Grip-0.jpg'), findsOneWidget);
    await tester.tap(key('movement'));
    await tester.pumpAndSettle();
    expect(key('photo:assets/photos/Barbell_Bench_Press_-_Medium_Grip-0.jpg'), findsOneWidget);
    expect(key('photo:assets/photos/Barbell_Bench_Press_-_Medium_Grip-1.jpg'), findsOneWidget);
    expect(find.text(En.startPosition), findsOneWidget);
    expect(find.text(En.finishPosition), findsOneWidget);
    expect(bundle.requested, contains('assets/photos/Barbell_Bench_Press_-_Medium_Grip-0.jpg'));
  });

  testWidgets('E02-REQ-04.1, 28, 41.1 a set stack: + follows it (75 → 80 → 95 lbs); no photo, no button', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapAndSettle(tester, find.byTooltip(En.nextExercise));
    expect(shown('Kneeling cable crunch'), findsOneWidget);
    expect(key('movement'), findsNothing);
    expect(mainValue(tester), '75');
    expect(shown('lbs · ½ pulley'), findsOneWidget);
    await tester.tap(find.byTooltip(En.heavier));
    await tester.pump();
    expect(mainValue(tester), '80');
    await tester.tap(find.byTooltip(En.heavier));
    await tester.pump();
    expect(mainValue(tester), '95');
    await tester.tap(find.byTooltip(En.lighter));
    await tester.pump();
    expect(mainValue(tester), '80');
  });

  testWidgets('E02-REQ-07.1 a double tap on « Série faite » notes one set', (tester) async {
    await pumpApp(tester);
    final button = find.byKey(const ValueKey('note-set'));
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await settle(tester);
    expect(await setCount(tester), 1);
    expect(shown(En.rest), findsOneWidget);
    // Le tap suivant tombe sur « Lancer la série », au même endroit : ignoré pendant 700 ms.
    await tester.tap(find.byKey(const ValueKey('start-set')));
    await settle(tester);
    expect(shown(En.rest), findsOneWidget);
    expect(await setCount(tester), 1);
  });

  testWidgets(
    'E02-REQ-60, 61 relaunched on /workout: the screen stays on, ± and « Set done » vibrate; left, it sleeps',
    (tester) async {
      await pumpApp(tester);
      expectOnWorkoutRoute();
      expect(wake.isOn, isTrue);
      await tester.tap(find.byTooltip(En.heavier));
      await tester.pump();
      await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
      expect(shown(En.rest), findsOneWidget);
      expect(haptics.calls, ['light', 'medium']);
      // Retour au premier plan : le garde-écran est réappliqué.
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      expect((wake.isOn, wake.keepOns), (true, 2));
      await tester.pumpWidget(const SizedBox());
      expect(wake.isOn, isFalse, reason: 'the route is gone');
    },
  );

  testWidgets('E02-REQ-09.1, 10 the rest counts down, then the next exercise comes after its last set', (tester) async {
    await pumpApp(tester);
    for (var i = 0; i < 3; i++) {
      await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
      expect(restClock(tester), '1:30');
      if (i < 2) await tapAndSettle(tester, find.byKey(const ValueKey('start-set')));
    }
    expect(alarm.scheduled, hasLength(3));
    expect(shown('Kneeling cable crunch'), findsOneWidget);
    expect(shown(En.startSet(1)), findsOneWidget);
    clock.advance(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 1));
    expect(restClock(tester), '0:59');
    await tapAndSettle(tester, find.text(En.plus15));
    expect(restClock(tester), '1:14');
    await tapAndSettle(tester, find.byKey(const ValueKey('start-set')));
    expect(shown('Kneeling cable crunch'), findsOneWidget);
    expect(shown('Exercise 2 / 3 · ${En.setOf(1, 2)} · 10–15 reps'), findsOneWidget);
    expect(alarm.pending, isNull);
    expectOnWorkoutRoute();
  });

  testWidgets('E02-REQ-08.1 a noted set is corrected from the rest screen', (tester) async {
    await pumpApp(tester);
    await tester.tap(key('rpe:8'));
    await tester.pump();
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.text('60 kg × 10  RPE 8'), findsOneWidget);
    await tapAndSettle(tester, find.text('60 kg × 10  RPE 8'));
    expect(shown(En.correctSet(1)), findsOneWidget);
    expect(find.text('Barbell bench press'), findsOneWidget);
    await tester.tap(find.byTooltip(En.heavier));
    await tester.tap(key('rpe:8'));
    await tester.pump();
    // E02-REQ-84.1 : « Save » de la correction, bouton principal, fait 64 pt de haut.
    expect(tester.getSize(key('save-set')).height, 64);
    await tapAndSettle(tester, key('save-set'));
    expect(find.text('62.5 kg × 10'), findsOneWidget);
    expectOnWorkoutRoute();
  });

  testWidgets('E02-REQ-21.1, 23.1 finish: confirmation sheet, then the summary with date and sets', (tester) async {
    await pumpApp(tester);
    await tester.tap(key('rpe:8'));
    await tester.pump();
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    await tapAndSettle(tester, find.byKey(const ValueKey('start-set')));
    clock.advance(const Duration(minutes: 51));
    await tester.tap(key('finish'));
    await tester.pumpAndSettle();
    expect(shown(En.finishTitle), findsOneWidget);
    expect(find.text(En.finishBody(1)), findsOneWidget);
    await tester.tap(key('save-workout'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('Monday, December 21 · workout complete'), findsOneWidget);
    expect(shown('Haut'), findsOneWidget);
    // E02-REQ-77.1 : durée, séries, volume ; plus le nombre d'exercices, que la liste dessous montre.
    Finder fact(String text) => find.descendant(of: key('summary-facts'), matching: find.text(text));
    for (final text in ['51', 'minutes', '1', 'set', '600', En.volumeUnit]) {
      expect(fact(text), findsOneWidget, reason: text);
    }
    expect(fact('exercise'), findsNothing);
    // Même charge la prochaine fois : rien ne monte, pas de carte.
    expect(key('summary-progress'), findsNothing);
    expect(find.text('Barbell bench press'), findsOneWidget);
    expect(find.text('1 set'), findsOneWidget);
    // E03-REQ-15.1 : 1 série sur 3 prévues, dans la fourchette 6-10 : même charge, reps au haut de la fourchette.
    expect(find.text(En.nextTime('60 kg', 10)), findsOneWidget);
    expectOnWorkoutRoute();
    // E02-REQ-84.1 : « Back to Today », bouton principal, fait 64 pt de haut.
    expect(tester.getSize(key('back-home')).height, 64);
    await tester.tap(key('back-home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(WorkoutScreen), findsNothing);
  });

  testWidgets('E02-REQ-24.1, 24.2, 46.3 discard: Keep going continues, confirming deletes the Séance', (tester) async {
    await pumpApp(tester);
    await tapAndSettle(tester, key('note-set'));
    await tester.tap(key('finish'));
    await tester.pumpAndSettle();
    await tester.tap(key('discard'));
    await tester.pumpAndSettle();
    expect(shown(En.abandonTitle), findsOneWidget);
    expect(find.text(En.abandonBody(1)), findsOneWidget);
    await tester.tap(key('keep-going'));
    await tester.pumpAndSettle();
    expect(shown(En.abandonTitle), findsNothing);
    expectOnWorkoutRoute();
    expect(await setCount(tester), 1);

    await tester.tap(key('finish'));
    await tester.pumpAndSettle();
    await tester.tap(key('discard'));
    await tester.pumpAndSettle();
    await tester.tap(key('confirm-discard'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect((await tester.runAsync(() => db.select(db.sessions).get()))!, isEmpty);
    expect(alarm.pending, isNull);
  });

  testWidgets('home: a Start opens the Séance; the app opened again goes straight back to it (E02-REQ-52.2)', (
    tester,
  ) async {
    await pumpApp(tester, running: false);
    expect(find.byType(HomeScreen), findsOneWidget);
    // La séance du jour, en grand, se lance de « Start » (E02-REQ-50.1).
    final semantics = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel(En.launchTemplate('Haut')), findsOneWidget);
    semantics.dispose();
    await tester.tap(key('start-today'));
    await settle(tester);
    await tester.pumpAndSettle();
    expectOnWorkoutRoute();
    expect(alarm.permissionRequests, 1);
    // Plus de sortie vers l'accueil pendant la séance (E02-REQ-46.1) : rouvrir l'app y ramène, sans détour.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, restAlarm: alarm, now: clock.now));
    await tester.pumpAndSettle();
    expectOnWorkoutRoute();
    expect(find.byType(HomeScreen), findsNothing);
    expect(shown('Exercise 1 / 3 · ${En.setOf(1, 3)} · 6–10 reps'), findsOneWidget);
    // Mes données reste ouvert pour exporter, mais l'import y est fermé : il effacerait la séance en cours.
    GoRouter.of(tester.element(find.byType(WorkoutScreen))).push(Routes.data);
    await tester.pumpAndSettle();
    expect(find.text(En.exportData), findsOneWidget);
    expect(find.text(En.importDuringWorkout), findsOneWidget);
    expect(find.text(En.importFile), findsNothing, reason: 'an import would delete the running Séance');
  });

  group('story 2.2 the Remplacer sheet and the star', () {
    Future<String?> entryExercise(WidgetTester tester) async =>
        (await tester.runAsync(() => db.select(db.sessionEntries).get()))!
            .firstWhere((e) => e.position == 0)
            .exerciseId;

    /// Le menu « ⋯ » de la série porte le favori et « Replace » (E02-REQ-45.2).
    Future<void> openMenu(WidgetTester tester) async {
      await tester.tap(key('workout-menu'));
      await tester.pumpAndSettle();
    }

    Future<void> openSheet(WidgetTester tester) async {
      await openMenu(tester);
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
      expect(shown(En.replaceExerciseTitle), findsOneWidget);
      expect(find.text(En.replaceSubtitle('Barbell bench press')), findsOneWidget);
      expect(shown(En.sameMovementTitle), findsOneWidget);
      expect(shown('More for chest'), findsOneWidget);
      double top(String id) => tester.getTopLeft(find.byKey(ValueKey('replacement:$id'))).dy;
      expect(top(_dumbbellBench), lessThan(top('developpe-couche-a-la-machine')));
      expect(top('developpe-couche-au-cable'), lessThan(top('pompe')), reason: 'same movement first');
      expect(top('pompe'), lessThan(top('developpe-incline-avec-halteres')), reason: 'the favorite heads the chest');
      expect(find.byKey(const ValueKey('replacement:$bench')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('replacement:pompe')),
          matching: find.byWidgetPredicate((w) => w is FluideIcon && w.icon == FluideIcons.star && w.filled),
        ),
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
      expect(shown(En.whyTitle), findsOneWidget);
      expect(find.text(En.reasonMachineTakenBody), findsOneWidget);
      expect(find.text(En.reasonPreferredBody('Barbell bench press', 'Haut')), findsOneWidget);
      expect(await entryExercise(tester), bench);

      await tester.tap(shown(En.back));
      await tester.pumpAndSettle();
      expect(shown(En.sameMovementTitle), findsOneWidget);
      expect(await entryExercise(tester), bench);

      await tester.tap(find.byKey(const ValueKey('replacement:$_dumbbellBench')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reason:machine_taken')));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(shown(En.replaceExerciseTitle), findsNothing);
      expect(await entryExercise(tester), _dumbbellBench);
      expect(shown(_dumbbellBenchName), findsOneWidget);
      expect(find.text(En.replacedForSession(_dumbbellBenchName)), findsOneWidget);
      expect(shown('Exercise 1 / 3 · ${En.setOf(1, 3)} · 6–10 reps'), findsOneWidget);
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
      await tester.tap(shown(En.waitForMachine));
      await tester.pumpAndSettle();
      expect(shown(En.replaceExerciseTitle), findsNothing);
      expect(await entryExercise(tester), bench);
      expect(shown('Barbell bench press'), findsOneWidget);
    });

    testWidgets('E02-REQ-17, 19 « je préfère », then the star on the replacement', (tester) async {
      await pumpApp(tester);
      await openSheet(tester);
      await tester.tap(find.byKey(const ValueKey('replacement:$_dumbbellBench')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reason:preferred')));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text(En.replacedInTemplate(_dumbbellBenchName, 'Barbell bench press', 'Haut')), findsOneWidget);
      await openMenu(tester);
      expect(find.text(En.addFavorite), findsOneWidget);
      clock.advance(const Duration(seconds: 1)); // passé le verrou de 700 ms
      await tester.tap(find.byKey(const ValueKey('favorite')));
      await settle(tester);
      await tester.pumpAndSettle();
      await openMenu(tester);
      expect(find.text(En.removeFavorite), findsOneWidget);
      expect(find.text(En.favoriteKept(_dumbbellBenchName, 'Haut')), findsOneWidget);
      final setting = await tester.runAsync(() => db.select(db.exerciseSettings).get());
      expect(setting!.where((s) => s.exerciseId == _dumbbellBench).single.preference, Preference.favorite);
    });

    testWidgets('E02-REQ-45.1 no Remplacer during the rest; the star stays next to the name', (tester) async {
      await pumpApp(tester);
      await openMenu(tester);
      expect(find.byKey(const ValueKey('replace')), findsOneWidget);
      await tester.tapAt(Offset.zero); // referme le menu
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
      expect(shown(En.rest), findsOneWidget);
      expect(find.byKey(const ValueKey('replace')), findsNothing);
      expect(key('workout-menu'), findsNothing, reason: 'no menu during the rest');
      expect(key('favorite'), findsOneWidget);
      await tapAndSettle(tester, key('favorite'));
      expect(find.byTooltip(En.removeFavorite), findsOneWidget);
      final settings = (await tester.runAsync(() => db.select(db.exerciseSettings).get()))!;
      expect(settings.where((s) => s.exerciseId == bench).single.preference, Preference.favorite);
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
      expect(shown(En.sameMovementTitle), findsNothing);
      await tester.tap(shown(En.waitForMachine));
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
      for (final text in [En.rounds(10), '1:00']) {
        expect(find.descendant(of: key('interval-settings'), matching: shown(text)), findsOneWidget);
      }
      expect(find.text(En.asManyMinutes), findsOneWidget);
      final explained = find.text(En.emomExplained(5, '1 min'));
      expect(explained, findsOneWidget);
      final start = find.byKey(const ValueKey('start-clock'));
      expect(start, findsOneWidget);
      expect(tester.getTopLeft(explained).dy, lessThan(tester.getTopLeft(start).dy));
      expect(mainValue(tester), '20');
      expect(find.text(En.roundReps), findsOneWidget);
      expectOnWorkoutRoute();
    });

    for (final (format, index, settings, explained, reps) in [
      (ExerciseFormat.emom, 0, [En.rounds(10), '1:00'], En.emomExplained(5, '1 min'), 5),
      (ExerciseFormat.tabata, 1, [En.rounds(10), '0:30 / 0:30'], En.tabataMovesExplained(10, '30 s', '30 s'), 12),
      (ExerciseFormat.amrap, 2, ['AMRAP', En.amrapSettings('10:00', 1)], En.amrapExplained, 8),
    ]) {
      Future<void> openFormat(WidgetTester tester) async {
        for (var i = 0; i < index; i++) {
          await tapAndSettle(tester, find.byTooltip(En.nextExercise));
        }
        // Avec ou sans la phrase : la durée ou les intervalles, les reps et la charge restent à l'écran.
        for (final text in settings) {
          expect(find.textContaining(RegExp(RegExp.escape(text), caseSensitive: false)), findsWidgets, reason: text);
        }
        if (format == ExerciseFormat.amrap) {
          // Au poids du corps, les reps passent en grand et la charge devient un lest (E02-REQ-36.2).
          expect(mainValue(tester), '$reps');
          expect(find.text(En.addedWeight), findsOneWidget);
        } else {
          expect(find.text(En.roundReps), findsOneWidget);
          expect(tileValue('$reps'), findsOneWidget);
          expect(shown(En.load), findsOneWidget);
        }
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
      expect(shown(En.minuteOf(1, 10)), findsOneWidget);
      expect(find.byKey(const ValueKey('interval-clock')), findsOneWidget);
      expect(alarm.pendingBeeps, hasLength(10));
      await tick(tester, 60);
      expect(shown(En.minuteOf(2, 10)), findsOneWidget);
      expect(find.text('${En.roundsNoted(1)}. ${En.roundsFixLater}'), findsOneWidget);
      expect(find.descendant(of: firstSet(), matching: find.text('5')), findsOneWidget);
      expect(await setCount(tester), 1);

      await tester.tap(find.byKey(const ValueKey('stop-clock')));
      await tester.pumpAndSettle();
      expect(shown(En.stopClockTitle), findsOneWidget);
      await tester.tap(shown(En.continueClock));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('interval-clock')), findsOneWidget);

      await tick(tester, 70);
      await tester.tap(find.byKey(const ValueKey('stop-clock')));
      await tester.pumpAndSettle();
      expect(find.text(En.stopClockBody(2)), findsOneWidget);
      await tester.tap(key('confirm-stop'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('interval-clock')), findsNothing);
      expect(find.text('2 / 10'), findsOneWidget);
      expect(find.text(En.clockStopped), findsOneWidget);
      expect(find.byKey(const ValueKey('interval-next')), findsOneWidget);
      expect(alarm.pendingBeeps, isEmpty);
      expect(await setCount(tester), 2);
      expectOnWorkoutRoute();
    });

    testWidgets('E07-REQ-09.1 a noted round is corrected; it cannot be removed while the clock runs', (tester) async {
      await pumpApp(tester, template: formatsId, formats: true);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      await tick(tester, 60);
      await tapAndSettle(tester, firstSet());
      expect(shown(En.correctRound(1)), findsOneWidget);
      expect(find.text('Barbell bench press · EMOM'), findsOneWidget);
      expect(find.text(En.clockGoesOn), findsOneWidget);
      expect(key('remove-set'), findsNothing);
      expect(key('rpe:8'), findsNothing, reason: 'a round has no effort');
      await tester.tap(find.byTooltip(En.fewerReps));
      await tester.pump();
      await tapAndSettle(tester, key('save-set'));
      expect(find.descendant(of: firstSet(), matching: find.text('4')), findsOneWidget);
      expect(find.byKey(const ValueKey('interval-clock')), findsOneWidget);
    });

    testWidgets('E07-REQ-11.1 Tabata épaules: the move of the round in large, then the next one during the rest', (
      tester,
    ) async {
      await pumpApp(tester, template: formatsId, formats: true);
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      expect(find.text(En.tabataMovesExplained(10, '30 s', '30 s')), findsOneWidget);
      await tester.tap(key('movement'));
      await tester.pumpAndSettle();
      expect(find.text(shoulderMoves[3]), findsOneWidget, reason: 'the list of moves before the clock');
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, key('start-clock'));
      Finder move(String name) => find.descendant(of: key('interval-move'), matching: shown(name));
      expect(shown('Work · round 1 / 10'), findsOneWidget);
      expect(find.text(En.nowMove), findsOneWidget);
      expect(move(shoulderMoves.first), findsOneWidget);
      expect(find.text(En.nextMove(shoulderMoves[1])), findsOneWidget);
      await tick(tester, 30);
      expect(shown('Rest · round 1 / 10 done'), findsOneWidget);
      expect(find.text(En.getReady), findsOneWidget);
      expect(move(shoulderMoves[1]), findsOneWidget);
      expect(find.text(En.moveAfterNext(shoulderMoves[2])), findsOneWidget);
      expect(find.descendant(of: firstSet(), matching: find.text('12')), findsOneWidget);
    });

    testWidgets('E07-REQ-19.1 the summary gives the reps per round of next time', (tester) async {
      await pumpApp(tester, template: formatsId, formats: true);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      await tick(tester, 600);
      expect(find.text('10 / 10'), findsOneWidget);
      await tester.tap(key('finish'));
      await tester.pumpAndSettle();
      await tester.tap(key('save-workout'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(key('summary-facts'), findsOneWidget);
      expect(find.text(En.rounds(10)), findsOneWidget);
      expect(find.text(En.nextRoundReps(6, '20 kg')), findsOneWidget);
    });
  });

  group('E07, story 5 the home Tabata (11.8, 11.9)', () {
    const homeId = 't-home';
    const pushUps = 'Push-up', dumbbellRow = 'Single-arm dumbbell row';

    /// Les exercices du Tabata de la maison, avec leur charge.
    var homeExercises = const [('pompe', null), ('rowing-unilateral-avec-haltere', 5.0)];

    /// La copie que lance la maison : pompes et rowing en un Tabata de 12 rounds chacun, 20 s / 10 s.
    Future<void> seedHomeTabata(WorkoutRepository _) async {
      await db
          .into(db.sessionTemplates)
          .insert(SessionTemplatesCompanion.insert(id: homeId, programId: 'prog', name: 'Upper', position: 4));
      for (final (i, (exercise, weight)) in homeExercises.indexed) {
        await db
            .into(db.templateItems)
            .insert(
              TemplateItemsCompanion.insert(
                id: 'h$i',
                templateId: homeId,
                position: i,
                exerciseId: Value(exercise),
                format: ExerciseFormat.tabata,
                repsMin: const Value(12),
                repsMax: const Value(12),
                referenceWeightKg: Value(weight),
                rounds: const Value(12),
                workSeconds: const Value(20),
                offSeconds: const Value(10),
                groupKey: Value(homeTabataKey(1)),
              ),
            );
      }
    }

    Future<void> tick(WidgetTester tester, int seconds) async {
      clock.advance(Duration(seconds: seconds));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
    }

    Finder move(String name) => find.descendant(of: key('interval-move'), matching: shown(name));
    Finder noted(String text) => find.descendant(of: key('rounds-noted'), matching: find.text(text));

    testWidgets('E07-REQ-35 before the clock: one Tabata of 24 rounds in 3 blocks, each exercise with its rounds and '
        'load', (tester) async {
      await pumpApp(tester, template: homeId, before: seedHomeTabata);
      expect(find.text(En.tabataBlocksExplained(2, '20 s', '10 s', 8)), findsOneWidget);
      expect(find.descendant(of: key('interval-settings'), matching: shown(En.rounds(24))), findsOneWidget);
      final members = key('tabata-members');
      expect(find.descendant(of: members, matching: find.text(pushUps)), findsOneWidget);
      expect(find.descendant(of: members, matching: find.text('12 rounds · bodyweight')), findsOneWidget);
      expect(find.descendant(of: members, matching: find.text(dumbbellRow)), findsOneWidget);
      expect(find.descendant(of: members, matching: find.text('12 rounds · 5 kg')), findsOneWidget);
      expect(key('second-value'), findsNothing, reason: 'chaque exercice garde sa charge');
    });

    testWidgets('E07-REQ-35.2, 35.3 the rounds alternate, block 1 / 3, then « Rest · block 1 / 3 done » for a '
        'minute', (tester) async {
      await pumpApp(tester, template: homeId, before: seedHomeTabata);
      await tapAndSettle(tester, key('start-clock'));
      // Le bip de la fin du round 8 annonce la minute de repos du bloc.
      final blockRest = alarm.pendingBeeps.where((b) => b.body == En.blockRestBeepBody(1, 3, pushUps));
      expect(blockRest, hasLength(1));
      expect(shown('Work · round 1 / 24'), findsOneWidget);
      expect(move(pushUps), findsOneWidget);
      expect(find.text(En.nextMove(dumbbellRow)), findsOneWidget);
      await tick(tester, 29);
      expect(shown('Work · round 2 / 24'), findsOneWidget);
      expect(move(dumbbellRow), findsOneWidget);
      expect(noted('Block 1 / 3 · 1 round logged. Tap a logged round to correct it.'), findsOneWidget);
      // Fin du round 8 à 230 s : la minute de repos du bloc, une seconde plus tard.
      await tick(tester, 201);
      expect(shown('Rest · block 1 / 3 done'), findsOneWidget);
      expect(find.text(En.getReady), findsOneWidget);
      expect(move(pushUps), findsOneWidget);
      expect(noted('8 rounds logged. Block 2: rounds 9 to 16, after this minute.'), findsOneWidget);
      expect(textIn(tester, 'interval-clock').data, '0:59');
      final sets = await tester.runAsync(() async {
        final entries = await db.select(db.sessionEntries).get();
        final all = await db.select(db.workoutSets).get();
        return {for (final e in entries) e.exerciseId: all.where((s) => s.entryId == e.id).map((s) => s.weightKg)};
      });
      expect(sets!['pompe'], [0, 0, 0, 0]);
      expect(sets['rowing-unilateral-avec-haltere'], [5, 5, 5, 5]);
      await tick(tester, 59);
      expect(shown('Work · round 9 / 24'), findsOneWidget);
      expect(noted('Block 2 / 3 · 0 rounds logged. Tap a logged round to correct it.'), findsOneWidget);
    });

    testWidgets('E02-REQ-28 the movement sheet of the home Tabata: each exercise with its own first photo', (
      tester,
    ) async {
      homeExercises = const [(bench, 20.0), ('rowing-unilateral-avec-haltere', 5.0)];
      addTearDown(() => homeExercises = const [('pompe', null), ('rowing-unilateral-avec-haltere', 5.0)]);
      await pumpApp(tester, template: homeId, before: seedHomeTabata);
      await tester.tap(key('movement'));
      await tester.pumpAndSettle();
      final members = find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('move-member:'),
      );
      expect(members, findsNWidgets(2));
      expect(find.descendant(of: members.first, matching: find.text('Barbell bench press')), findsOneWidget);
      expect(find.descendant(of: members.last, matching: find.text(dumbbellRow)), findsOneWidget);
      expect(key('photo:assets/photos/Barbell_Bench_Press_-_Medium_Grip-0.jpg'), findsOneWidget);
      expect(key('photo:assets/photos/Barbell_Bench_Press_-_Medium_Grip-1.jpg'), findsNothing, reason: 'la première');
    });

    testWidgets('1.9.1 a logged round deleted while the clock runs: shown as not logged, never logged again', (
      tester,
    ) async {
      await pumpApp(tester, template: homeId, before: seedHomeTabata);
      await tapAndSettle(tester, key('start-clock'));
      // Rounds 1 à 3 finis à 80 s ; le round 4 en cours.
      await tick(tester, 89);
      expect(noted('Block 1 / 3 · 3 rounds logged. Tap a logged round to correct it.'), findsOneWidget);
      Future<List<WorkoutSet>> sets() async => (await tester.runAsync(() => db.select(db.workoutSets).get()))!;
      // Le round 2, celui du rowing : sa première série.
      final second = (await sets()).firstWhere((s) => s.position == 1);
      await tester.runAsync(() => WorkoutRepository(db, catalogue, now: clock.now).removeSet(second.id));
      await tick(tester, 1);
      // Le round 2, passé, n'est pas noté : ni à venir ni en cours, sans tap. Le round en cours reste celui du chrono.
      expect(key('missed-round:2'), findsOneWidget, reason: 'pas noté');
      expect(key('coming-round:2'), findsNothing);
      expect(find.bySemanticsLabel(En.roundNotLogged(2)), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Round 4: .*, ${En.nowMove}\$')), findsOneWidget);
      expect(key('coming-round:3'), findsNothing, reason: 'le round 3 reste noté, à sa place');
      expect(noted('Block 1 / 3 · 2 rounds logged. Tap a logged round to correct it.'), findsOneWidget);
      await tester.tap(key('missed-round:2'));
      await tester.pump();
      expect(shown(En.prepareRounds), findsNothing, reason: 'sans tap');
      await tick(tester, 30);
      expect([for (final s in await sets()) s.position + 1]..sort(), [1, 3, 4]);
      expect(key('missed-round:2'), findsOneWidget);
      // Corriger le round 3 : son titre garde son numéro.
      final third = (await sets()).firstWhere((s) => s.position == 2);
      await tapAndSettle(tester, key('set:${third.id}'));
      expect(shown(En.correctRound(3)), findsOneWidget);
    });

    testWidgets('320 px, text × 1.6: the home Tabata before and during the clock, nothing overflows', (tester) async {
      await pumpApp(tester, template: homeId, before: seedHomeTabata);
      tester.view.physicalSize = const Size(960, 1704);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tapAndSettle(tester, key('start-clock'));
      await tick(tester, 235);
      expect(tester.takeException(), isNull);
    });
  });

  group('story 7.2 AMRAP (E07)', () {
    const press = 'Single-arm kettlebell floor press';
    const row = 'Kettlebell bent-over row';
    const lunge = 'Kettlebell reverse lunge';
    final noteButton = find.byKey(const ValueKey('note-set'));

    String textOf(WidgetTester tester, String key) {
      final keyed = find.byKey(ValueKey(key));
      final text = find.descendant(of: keyed, matching: find.byType(Text), matchRoot: true);
      // Le nom de l'exercice en cours suit son étiquette « Now ».
      return tester.widget<Text>(key == 'amrap-current' ? text.at(1) : text.first).data!;
    }

    Future<void> doExercises(WidgetTester tester, int count) async {
      for (var i = 0; i < count; i++) {
        await tapAndSettle(tester, noteButton);
      }
    }

    testWidgets('E07-REQ-14.1, 30.2 before the clock: 12 min, the sentence, each exercise to set up', (tester) async {
      await pumpApp(tester, template: amrapId);
      expect(find.text(En.formatComingTitle), findsNothing);
      expect(find.text('12:00 · 3 exercises'), findsOneWidget);
      expect(find.text(En.amrapExplained), findsOneWidget);
      expect(find.textContaining(En.amrapTarget(6)), findsNothing);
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
      expect(textOf(tester, 'amrap-round'), 'ROUND 1');
      expect(textOf(tester, 'amrap-current'), press.toUpperCase());
      expect(textOf(tester, 'amrap-next'), En.amrapNext(row));
      expect(alarm.pendingBeeps, hasLength(1));
      expect(shown(En.amrapExerciseDone), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(textOf(tester, 'amrap-clock'), '11:59');

      await doExercises(tester, 2);
      expect(textOf(tester, 'amrap-current'), lunge.toUpperCase());
      expect(textOf(tester, 'amrap-next'), En.amrapNextRound(press));
      expect(shown(En.amrapRoundDone), findsOneWidget);
      expect(find.byKey(const ValueKey('rest-clock')), findsNothing);
      await doExercises(tester, 1);
      expect(textOf(tester, 'amrap-round'), 'ROUND 2');
      expect(textOf(tester, 'amrap-current'), press.toUpperCase());
      expect(await setCount(tester), 3);
      expectOnWorkoutRoute();
    });

    testWidgets('stop asks first, says how many rounds stay, then Suivant leaves the circuit', (tester) async {
      await pumpApp(tester, template: amrapId);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      await tester.tap(find.byKey(const ValueKey('stop-clock')));
      await tester.pumpAndSettle();
      expect(find.text(En.stopAmrapBody(0)), findsOneWidget);
      await tester.tap(shown(En.continueClock));
      await tester.pumpAndSettle();
      await doExercises(tester, 4);
      await tester.tap(find.byKey(const ValueKey('stop-clock')));
      await tester.pumpAndSettle();
      expect(find.text(En.stopAmrapBody(1)), findsOneWidget);
      await tester.tap(key('confirm-stop'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(textOf(tester, 'amrap-done'), '1 ROUND');
      expect(await setCount(tester), 3);
      clock.advance(const Duration(seconds: 1));
      await tapAndSettle(tester, find.byKey(const ValueKey('interval-next')));
      expect(shown('Pull-up'), findsOneWidget);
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
      expect(textOf(tester, 'amrap-done'), '5 ROUNDS');
      await tester.tap(key('finish'));
      await tester.pumpAndSettle();
      await tester.tap(key('save-workout'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(key('summary-facts'), findsOneWidget);
      expect(find.text('5 rounds'), findsNWidgets(3));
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
      expect(find.text('12:00 · 3 exercises · target: 6 rounds'), findsOneWidget);
      expect(find.byKey(const ValueKey('format-explained')), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      expect(textOf(tester, 'amrap-round'), 'ROUND 1 · TARGET: 6 ROUNDS');
    });

    testWidgets('a noted set opens its correction, which removes the whole round', (tester) async {
      await pumpApp(tester, template: amrapId);
      await tapAndSettle(tester, find.byKey(const ValueKey('start-clock')));
      await doExercises(tester, 3);
      await tapAndSettle(tester, tile(RoundTileState.upcoming).last);
      expect(shown(En.correctRound(1)), findsOneWidget);
      expect(find.text('$lunge · AMRAP'), findsOneWidget);
      expect(find.text(En.removeAmrapRound), findsOneWidget);
      await tapAndSettle(tester, key('remove-set'));
      expect(await setCount(tester), 0);
      expect(textOf(tester, 'amrap-round'), 'ROUND 1');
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

  group('story 13 the summary rewards the workout (E02-REQ-77, 78)', () {
    WorkoutEntry entry(String id, String name, Equipment equipment, List<(double, int)> sets) => WorkoutEntry(
      id: id,
      position: 0,
      name: name,
      equipment: equipment,
      format: ExerciseFormat.series,
      isCircuit: false,
      sets: [for (final (i, (kg, reps)) in sets.indexed) NotedSet(id: '$id-$i', position: i, weightKg: kg, reps: reps)],
    );
    NextLoad next(double kg, ProgressionHint hint, {required double from}) =>
        NextLoad(weightKg: kg, reps: 6, hint: hint, fromWeightKg: from, fromReps: 10, fromSets: 3);

    final benchEntry = entry('bench', 'Barbell bench press', Equipment.barbell, List.filled(7, (60.0, 10)));
    final rowEntry = entry('row', 'Seated cable row', Equipment.cable, List.filled(6, (35.0, 10)));
    final pullUpEntry = entry('pull-up', 'Pull-up', Equipment.bodyweight, [(0, 8)]);
    final start = DateTime(2026, 12, 21, 18);

    FinishedWorkout summary(Map<String, NextLoad> nextLoads) => FinishedWorkout(
      name: 'Haut',
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 52)),
      entries: [benchEntry, rowEntry, pullUpEntry],
      nextLoads: nextLoads,
    );

    Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        theme: fluideTheme,
        home: Scaffold(body: Column(children: [child])),
      ),
    );

    testWidgets('E02-REQ-77.1 facts: duration, sets, volume, in that order; a bodyweight set counts 0 kg', (
      tester,
    ) async {
      await pump(tester, SummaryFacts(summary: summary(const {})));
      Finder fact(String text) => find.descendant(of: key('summary-facts'), matching: find.text(text));
      final values = ['52', '14', '6,300'];
      for (final text in [...values, 'minutes', 'sets', En.volumeUnit]) {
        expect(fact(text), findsOneWidget, reason: text);
      }
      final xs = [for (final v in values) tester.getTopLeft(fact(v)).dx];
      expect(xs, orderedEquals([...xs]..sort()), reason: 'minutes, then sets, then volume');
      expect(fact('exercises'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('E02-REQ-77.1 large text: one tile per line, nothing clipped', (tester) async {
      tester.view
        ..devicePixelRatio = 3
        ..physicalSize = const Size(320, 568) * 3;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, SummaryFacts(summary: summary(const {})));
      expect(tester.takeException(), isNull);
      final ys = [
        for (final v in ['52', '14', '6,300']) tester.getTopLeft(find.text(v)).dy,
      ];
      expect(ys[0], lessThan(ys[1]));
      expect(ys[1], lessThan(ys[2]));
    });

    testWidgets('E02-REQ-78.1 one exercise up 2.5 kg among three: one « Going up » line, green; next time muted', (
      tester,
    ) async {
      final workout = summary({
        'bench': next(62.5, ProgressionHint.step, from: 60),
        'row': next(35, ProgressionHint.reps, from: 35),
        'pull-up': next(0, ProgressionHint.held, from: 0),
      });
      await pump(
        tester,
        Column(
          children: [
            SummaryProgress(summary: workout),
            SummaryEntry(entry: benchEntry, next: workout.nextLoads['bench']),
          ],
        ),
      );
      expect(key('summary-progress'), findsOneWidget);
      final title = find.text(En.summaryProgressTitle.toUpperCase());
      expect(title, findsOneWidget);
      // VoiceOver lit « Going up », pas des capitales épelées.
      expect(tester.widget<Text>(title).semanticsLabel, En.summaryProgressTitle);
      final rows = find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('progress:'),
      );
      expect(rows, findsOneWidget);
      expect(key('progress:bench'), findsOneWidget);
      final increase = find.descendant(of: key('progress:bench'), matching: find.text('+2.5 kg next time'));
      expect(increase, findsOneWidget);
      expect(find.descendant(of: key('progress:bench'), matching: find.text('Barbell bench press')), findsOneWidget);
      final accents = FluideAccents.of(tester.element(increase));
      expect(tester.widget<Text>(increase).style!.color, accents.done);
      // Le vert ne marque plus que ce qui monte : « Next time » passe en gris.
      final nextTime = find.text(En.nextTime('62.5 kg', 6));
      expect(nextTime, findsOneWidget);
      expect(tester.widget<Text>(nextTime).style!.color, accents.textMuted);
    });

    testWidgets('E02-REQ-78.1 a cable up one plate: « +5 lbs next time »', (tester) async {
      final cable = WorkoutEntry(
        id: 'crunch',
        position: 0,
        name: 'Kneeling cable crunch',
        equipment: Equipment.cable,
        format: ExerciseFormat.series,
        isCircuit: false,
        pulleyRatio: 0.5,
        sets: [NotedSet(id: 'c1', position: 0, weightKg: lbsToKg(50), pulleyRatio: 0.5, reps: 15)],
      );
      await pump(
        tester,
        SummaryProgress(
          summary: FinishedWorkout(
            name: 'Haut',
            startedAt: start,
            endedAt: start.add(const Duration(minutes: 30)),
            entries: [cable],
            nextLoads: {'crunch': next(lbsToKg(55), ProgressionHint.step, from: lbsToKg(50) * 0.5)},
          ),
        ),
      );
      expect(find.descendant(of: key('progress:crunch'), matching: find.text('+5 lbs next time')), findsOneWidget);
    });

    testWidgets('E02-REQ-78.1 nothing goes up: no card at all', (tester) async {
      await pump(
        tester,
        SummaryProgress(
          summary: summary({
            'bench': next(60, ProgressionHint.reps, from: 60),
            'row': next(30, ProgressionHint.down, from: 35),
            'pull-up': next(0, ProgressionHint.ratio, from: 0),
          }),
        ),
      );
      expect(key('summary-progress'), findsNothing);
      expect(find.text(En.summaryProgressTitle.toUpperCase()), findsNothing);
    });

    testWidgets('E02-REQ-78.1 timed formats only: no card at all', (tester) async {
      WorkoutEntry timed(String id, ExerciseFormat format) => WorkoutEntry(
        id: id,
        position: 0,
        name: 'Timed $id',
        equipment: Equipment.dumbbell,
        format: format,
        isCircuit: false,
        plannedWeightKg: 20,
        sets: [NotedSet(id: '$id-0', position: 0, weightKg: 20, reps: 10)],
      );
      // EMOM : des reps par round ; AMRAP : des tours visés ; aucun NextLoad.
      await pump(
        tester,
        SummaryProgress(
          summary: FinishedWorkout(
            name: 'Formats',
            startedAt: start,
            endedAt: start.add(const Duration(minutes: 20)),
            entries: [timed('emom', ExerciseFormat.emom), timed('amrap', ExerciseFormat.amrap)],
            nextRoundReps: const {'emom': 6},
            nextAmraps: const {'amrap': (rounds: 5, weightKg: 22.5)},
          ),
        ),
      );
      expect(key('summary-progress'), findsNothing);
    });

    testWidgets('E02-REQ-78.1 one exercise in two entries: one row, the gap from its last entry', (tester) async {
      // `finish()` donne le même NextLoad à chaque entrée d'un exercice, calculé avec la poulie de la dernière.
      WorkoutEntry crunch(String id, double? ratio) => WorkoutEntry(
        id: id,
        position: 0,
        exerciseId: 'crunch-a-la-poulie-a-genoux',
        name: 'Kneeling cable crunch',
        equipment: Equipment.cable,
        format: ExerciseFormat.series,
        isCircuit: false,
        pulleyRatio: ratio,
        sets: [NotedSet(id: '$id-0', position: 0, weightKg: lbsToKg(50), pulleyRatio: ratio, reps: 15)],
      );
      final pooled = next(lbsToKg(55), ProgressionHint.step, from: lbsToKg(50) * 0.5);
      await pump(
        tester,
        SummaryProgress(
          summary: FinishedWorkout(
            name: 'Haut',
            startedAt: start,
            endedAt: start.add(const Duration(minutes: 30)),
            entries: [crunch('c1', null), benchEntry, crunch('c2', 0.5)],
            nextLoads: {'c1': pooled, 'c2': pooled, 'bench': next(62.5, ProgressionHint.step, from: 60)},
          ),
        ),
      );
      final rows = find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('progress:'),
      );
      expect(rows, findsNWidgets(2));
      final crunchRow = key('progress:crunch-a-la-poulie-a-genoux');
      expect(find.descendant(of: crunchRow, matching: find.text('+5 lbs next time')), findsOneWidget);
      // Ordre de première apparition : le crunch avant le développé couché.
      expect(tester.getTopLeft(crunchRow).dy, lessThan(tester.getTopLeft(key('progress:bench')).dy));
    });
  });

  group('story 11 the summary announces the records (E06-REQ-59, maquette 20.1)', () {
    final start = DateTime(2026, 12, 21, 18);
    LiftSet set(String exerciseId, Equipment equipment, double kg, int reps, DateTime at, {double? rpe}) => LiftSet(
      performedAt: at,
      set: DoneSet(weightKg: kg, reps: reps, rpe: rpe),
      exerciseId: exerciseId,
      equipment: equipment,
      sessionId: at == start ? 'now' : 'before',
    );
    WorkoutEntry entry(String id, String name, Equipment equipment) => WorkoutEntry(
      id: id,
      position: 0,
      name: name,
      exerciseId: id,
      equipment: equipment,
      format: ExerciseFormat.series,
      isCircuit: false,
      sets: [NotedSet(id: '$id-0', position: 0, weightKg: 70, reps: 12)],
    );
    final before = DateTime(2026, 12, 15, 18);
    final records = [
      LiftRecord(
        kind: LiftRecordKind.bestSet,
        set: set(bench, Equipment.barbell, 70, 12, start),
        previous: set(bench, Equipment.barbell, 70, 11, before),
      ),
      LiftRecord(
        kind: LiftRecordKind.heaviest,
        set: set(bench, Equipment.barbell, 70, 12, start),
        previous: set(bench, Equipment.barbell, 67.5, 12, before),
      ),
      // 59.2 : un record battu à RPE 10 s'affiche comme les autres.
      LiftRecord(
        kind: LiftRecordKind.mostReps,
        set: set(pullUp, Equipment.bodyweight, 0, 13, start, rpe: 10),
        previous: set(pullUp, Equipment.bodyweight, 0, 12, before),
      ),
    ];
    FinishedWorkout summary(List<LiftRecord> records) => FinishedWorkout(
      name: 'Haut',
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 52)),
      entries: [entry(bench, 'Barbell bench press', Equipment.barbell), entry(pullUp, 'Pull-up', Equipment.bodyweight)],
      records: records,
    );

    Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        theme: fluideTheme,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

    testWidgets('59.1, 59.2 two lifts beat a record, one at RPE 10: two gold cards, a line per record', (tester) async {
      await pump(tester, SummaryRecords(summary: summary(records)));
      final card = key('summary-record-$bench'), pullUps = key('summary-record-$pullUp');
      expect(card, findsOneWidget);
      expect(pullUps, findsOneWidget);
      expect(tester.getTopLeft(card).dy, lessThan(tester.getTopLeft(pullUps).dy));
      Finder inCard(Finder f) => find.descendant(of: card, matching: f);
      expect(inCard(shown(En.newRecord)), findsOneWidget);
      expect(inCard(find.text('Barbell bench press')), findsOneWidget);
      expect(inCard(find.text('Best set · 70 kg × 12 · was 70 kg × 11 on Dec 15')), findsOneWidget);
      expect(inCard(find.text('Heaviest · 70 kg · was 67.5 kg on Dec 15')), findsOneWidget);
      expect(
        find.descendant(of: pullUps, matching: find.text('Most reps · 13 reps · was 12 reps on Dec 15')),
        findsOneWidget,
      );
      // L'or (20.1) : fond tertiaryContainer, rayon 20 ; titre et trophée en tertiary ; nom en blanc, lignes en
      // textBase, jamais le gris le plus discret.
      final scheme = fluideTheme.colorScheme;
      final material = tester.widget<Material>(inCard(find.byType(Material)).first);
      expect(material.color, scheme.tertiaryContainer);
      expect(material.borderRadius, BorderRadius.circular(20));
      expect(tester.widget<Text>(inCard(shown(En.newRecord))).style?.color, scheme.tertiary);
      expect(tester.widget<FluideIcon>(inCard(find.byType(FluideIcon))).icon, FluideIcons.trophy);
      expect(tester.widget<FluideIcon>(inCard(find.byType(FluideIcon))).color, scheme.tertiary);
      expect(tester.widget<Text>(inCard(find.text('Barbell bench press'))).style?.color, scheme.onSurface);
      final line = tester.widget<Text>(inCard(find.text('Heaviest · 70 kg · was 67.5 kg on Dec 15')));
      expect(line.style?.color, scheme.onSurfaceVariant);
      // VoiceOver lit « New record », pas des capitales épelées.
      expect(tester.widget<Text>(inCard(shown(En.newRecord))).semanticsLabel, En.newRecord);
    });

    testWidgets('no record, or the records unread: no card at all', (tester) async {
      await pump(tester, SummaryRecords(summary: summary(const [])));
      expect(find.byWidgetPredicate((w) => '${w.key}'.contains('summary-record-')), findsNothing);
      expect(shown(En.newRecord), findsNothing);
    });

    testWidgets('text × 2 at 320: the cards fit', (tester) async {
      tester.view
        ..devicePixelRatio = 3
        ..physicalSize = const Size(320, 568) * 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, SummaryRecords(summary: summary(records)));
      expect(tester.takeException(), isNull);
    });

    testWidgets('20.1 the card after the facts and before Going up, in the real summary', (tester) async {
      await pumpApp(tester, before: (_) => insertBench(db, DateTime(2026, 12, 14, 18), 57.5));
      for (var i = 0; i < 3; i++) {
        await tapAndSettle(tester, key('note-set'));
        if (key('start-set').evaluate().isNotEmpty) await tapAndSettle(tester, key('start-set'));
      }
      await tester.tap(key('finish'));
      await tester.pumpAndSettle();
      await tester.tap(key('save-workout'));
      await settle(tester);
      await tester.pumpAndSettle();
      final card = key('summary-record-$bench');
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text('Best set · 60 kg × 10 · was 57.5 kg × 10 on Dec 14')),
        findsOneWidget,
      );
      expect(tester.getTopLeft(card).dy, greaterThan(tester.getBottomLeft(key('summary-facts')).dy));
      expect(key('summary-progress'), findsOneWidget);
      expect(tester.getBottomLeft(card).dy, lessThan(tester.getTopLeft(key('summary-progress')).dy));
    });
  });

  testWidgets('E07-REQ-16 superset: the round, its band and what follows, on the same route', (tester) async {
    await pumpApp(tester, template: supersetId);
    const rowName = 'Seated cable row';
    expect(find.text('Haut lié'), findsOneWidget, reason: 'the workout alone at the top');
    expect(shown('Exercises 1–2 / 3 · Round 1 / 3 · 8–12 reps'), findsOneWidget);
    expect(find.text(En.chainWith(rowName)), findsOneWidget);
    expect(tile(RoundTileState.now), findsOneWidget);
    expect(tile(RoundTileState.upcoming), findsOneWidget);

    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.byKey(const ValueKey('rest-clock')), findsNothing);
    expect(find.text('Then rest 1:30, and round 2.'), findsOneWidget);
    expect(tile(RoundTileState.done), findsOneWidget);

    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.byKey(const ValueKey('rest-clock')), findsOneWidget);
    expect(shown('Start round 2'), findsOneWidget);
    expect(find.text('Haut lié · superset · round 1 / 3 done'), findsOneWidget);
    // Le premier exercice du tour 2 dans la carte, puis les deux séries du tour fait, à corriger.
    expectUpNext('Round 2 / 3', 'Barbell bench press', '60 kg × 12');
    expect(find.text('60 kg × 12  Barbell bench press'), findsOneWidget);
    expect(find.text('90 lbs × 12  $rowName'), findsOneWidget);

    await tapAndSettle(tester, find.byKey(const ValueKey('start-set')));
    expect(shown('Exercises 1–2 / 3 · Round 2 / 3 · 8–12 reps'), findsOneWidget);
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    await tapAndSettle(tester, tile(RoundTileState.done));
    expect(shown(En.correctSet(2)), findsOneWidget);
    expect(find.text('Barbell bench press'), findsOneWidget);
    expectOnWorkoutRoute();
  });

  testWidgets('E07-REQ-16.2 last round: the rest and the next exercise, or the last set of the Séance', (tester) async {
    supersetSets = {bench: 1, row: 1};
    addTearDown(() => (supersetSets, supersetFollowed) = (null, true));
    await pumpApp(tester, template: supersetId);
    expect(shown('Exercises 1–2 / 3 · Last round · 1 / 1 · 8–12 reps'), findsOneWidget);
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.text('Last round. Then rest 1:30, and Pull-up.'), findsOneWidget);
    expect(tile(RoundTileState.done), findsOneWidget);
  });

  testWidgets('E07-REQ-16.2 a superset that ends the Séance announces its last set', (tester) async {
    (supersetSets, supersetFollowed) = ({bench: 1, row: 1}, false);
    addTearDown(() => (supersetSets, supersetFollowed) = (null, true));
    await pumpApp(tester, template: supersetId);
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(find.text(En.lastSetOfWorkout), findsOneWidget);
    await tapAndSettle(tester, find.byKey(const ValueKey('note-set')));
    expect(shown(En.allSetsDone), findsOneWidget);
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

  group('story 4 the screens follow the mockups', () {
    final accents = fluideTheme.extension<FluideAccents>()!, scheme = fluideTheme.colorScheme;

    Color chipColor(WidgetTester tester, String chip) =>
        tester.widget<Material>(find.descendant(of: key(chip), matching: find.byType(Material)).first).color!;

    double rulerLeft(WidgetTester tester) => tester.widget<GraduatedRuler>(find.byType(GraduatedRuler)).remaining;

    List<StepStage> stages(WidgetTester tester) =>
        tester.widget<ProgressSegments>(find.byType(ProgressSegments)).stages;

    testWidgets('E02-REQ-35.1 green is done, yellow is rest, orange is effort, blue is the load', (tester) async {
      await pumpApp(tester);
      expect(textIn(tester, 'main-value').style!.color, scheme.primary);
      expect(chipColor(tester, 'rpe:8'), isNot(accents.effort));
      await tester.tap(key('rpe:8'));
      await tester.pump();
      expect(chipColor(tester, 'rpe:8'), accents.effort);
      await tapAndSettle(tester, key('note-set'));
      expect(textIn(tester, 'rest-clock').style!.color, scheme.tertiary);
      final badge = tester.widget<Container>(
        find.descendant(
          of: find.descendant(of: firstSet(), matching: find.byType(StepBadge)),
          matching: find.byType(Container),
        ),
      );
      expect((badge.decoration! as BoxDecoration).color, accents.done);
    });

    testWidgets('E02-REQ-36.2 bodyweight: the reps in large, the added weight in its tile', (tester) async {
      await pumpApp(tester);
      for (var i = 0; i < 2; i++) {
        await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      }
      expect(mainValue(tester), '10');
      expect(shown('reps'), findsOneWidget);
      expect(find.text(En.addedWeight), findsOneWidget);
      expect(tileValue('0'), findsOneWidget);
      await tapAndSettle(tester, key('note-set'));
      expect(find.text('10 reps'), findsOneWidget, reason: 'no load without added weight');
      await tapAndSettle(tester, key('start-set'));
      while (tileValue('5').evaluate().isEmpty) {
        await tester.tap(find.byTooltip(En.heavier));
        await tester.pump();
      }
      expect(mainValue(tester), '10');
      await tapAndSettle(tester, key('note-set'));
      expect(find.text('+5 kg × 10'), findsOneWidget);
    });

    testWidgets('E02-REQ-36.2 bodyweight Tabata: the reps per round in large', (tester) async {
      await pumpApp(tester, template: fullBodyId);
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      expect(shown(En.roundReps), findsOneWidget);
      expect(mainValue(tester), '10');
      expect(find.text(En.addedWeight), findsOneWidget);
    });

    testWidgets('E02-REQ-39.1 one segment per exercise: done, current, upcoming', (tester) async {
      await pumpApp(tester);
      expect(stages(tester), [StepStage.current, StepStage.upcoming, StepStage.upcoming]);
      // Sur la série, le rang passe sous les segments ; la ligne du haut ne dit que la séance (E02-REQ-65.1).
      expect(find.text('Haut'), findsOneWidget);
      expect(find.textContaining('EXERCISE 1 / 3 · '), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tapAndSettle(tester, key('note-set'));
        await tapAndSettle(tester, key('start-set'));
      }
      expect(stages(tester), [StepStage.done, StepStage.current, StepStage.upcoming]);
      expect(find.textContaining('EXERCISE 2 / 3 · '), findsOneWidget);
    });

    testWidgets('E02-REQ-40.1 the set before, and what to aim for; nothing on the first set', (tester) async {
      await pumpApp(tester);
      expect(key('previous-set'), findsNothing);
      await tester.tap(find.byTooltip(En.heavier));
      await tester.pump();
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('start-set'));
      expect(find.text('Set 1: 62.5 kg × 10. Aim for 10 reps again.'), findsOneWidget);
      expect(tester.getSize(key('previous-set')).height, greaterThanOrEqualTo(44));
      // Une reps de moins : on vise de nouveau le prévu.
      await tester.tap(find.byTooltip(En.fewerReps));
      await tester.pump();
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('start-set'));
      expect(find.text('Set 2: 62.5 kg × 9. Aim for 10 reps.'), findsOneWidget);
      // Un tap ouvre les séries notées, puis la correction de celle qu'on choisit.
      await tester.tap(key('previous-set'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('62.5 kg × 10'));
      await tester.pumpAndSettle();
      expect(shown(En.correctSet(1)), findsOneWidget);
      await tester.tap(key('edit-back'));
      await tester.pumpAndSettle();
      expect(shown('Exercise 1 / 3 · Set 3 / 3 · 6–10 reps'), findsOneWidget);
    });

    testWidgets('E02-REQ-42.1 effort: its hint, a second tap removes it, the set is noted without it', (tester) async {
      await pumpApp(tester);
      expect(key('rpe:6'), findsNothing);
      Finder hint(String text) => find.descendant(of: key('effort-hint'), matching: find.text(text), matchRoot: true);
      expect(hint(En.optional), findsOneWidget);
      await tester.tap(key('rpe:9'));
      await tester.pump();
      expect(hint('1 rep left'), findsOneWidget);
      await tester.tap(key('rpe:8'));
      await tester.pump();
      expect(hint('2 reps left'), findsOneWidget);
      await tester.tap(key('rpe:8'));
      await tester.pump();
      expect(hint(En.optional), findsOneWidget);
      await tapAndSettle(tester, key('note-set'));
      expect((await tester.runAsync(() => db.select(db.workoutSets).getSingle()))!.rpe, isNull);
    });

    testWidgets('E02-REQ-42 a set noted at RPE 6 is shown and kept as it is', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      await tester.runAsync(() => db.update(db.workoutSets).write(const WorkoutSetsCompanion(rpe: Value(6))));
      await settle(tester);
      await tapAndSettle(tester, find.text('60 kg × 10  RPE 6'));
      expect(find.text('4 reps left'), findsOneWidget);
      await tester.tap(find.byTooltip(En.moreReps));
      await tester.pump();
      await tapAndSettle(tester, key('save-set'));
      final set = (await tester.runAsync(() => db.select(db.workoutSets).getSingle()))!;
      expect((set.reps, set.rpe), (11, 6));
    });

    testWidgets('E02-REQ-43.1 the ruler shows the time left, and its scale gets longer with +15', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      expect(rulerLeft(tester), closeTo(89 / 90, 0.02));
      clock.advance(const Duration(seconds: 59));
      await tester.pump(const Duration(seconds: 1));
      expect(rulerLeft(tester), closeTo(30 / 90, 0.001));
      expect(find.descendant(of: find.byType(GraduatedRuler), matching: find.text('1:30')), findsOneWidget);
      await tapAndSettle(tester, find.byTooltip(En.extendRest));
      expect(rulerLeft(tester), closeTo(45 / 105, 0.02));
      expect(find.descendant(of: find.byType(GraduatedRuler), matching: find.text('1:45')), findsOneWidget);
    });

    testWidgets('the rest of a superset with a replaced exercise shows its set of the round', (tester) async {
      await pumpApp(tester, template: supersetId);
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('start-set'));
      await tester.runAsync(() async {
        final repository = WorkoutRepository(db, catalogue, now: clock.now);
        final entry = (await active(repository)).entries.first;
        okValue(await repository.replaceExercise(entry.id, _dumbbellBench, SwapReason.machineTaken));
      });
      await settle(tester);
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('note-set'));
      expect(find.text('Haut lié · superset · round 2 / 3 done'), findsOneWidget);
      expect(find.textContaining(RegExp('× 12  $_dumbbellBenchName')), findsOneWidget);
      expect(find.textContaining(RegExp('× 12  Seated cable row')), findsOneWidget);
    });

    testWidgets('a rest that leads back to a started superset shows the exercise just done', (tester) async {
      await pumpApp(tester, template: supersetId);
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('start-set'));
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      await tapAndSettle(tester, key('note-set'));
      expect(shown('Barbell bench press'), findsOneWidget, reason: 'what comes next');
      expect(find.text('Haut lié · superset · ex. 1 and 2 / 3'), findsOneWidget);
      expect(find.textContaining(En.restAfterSet('2:00')), findsOneWidget);
      expect(find.text('12 reps  Pull-up'), findsOneWidget);
      expect(find.textContaining('Seated cable row'), findsNothing);
    });

    testWidgets('E02-REQ-43.2 rest at 0:00: the next set shows by itself, « Your turn » in green', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      expect(key('rest-over'), findsNothing);
      clock.advance(const Duration(seconds: 90));
      await tester.pump(const Duration(seconds: 1));
      expect(key('rest-clock'), findsNothing);
      expect(shown('${En.restOver} · Exercise 1 / 3 · Set 2 / 3 · 6–10 reps'), findsOneWidget);
      final turn = (tester.widget<Text>(key('rest-over')).textSpan! as TextSpan).children!.first as TextSpan;
      expect((turn.text, turn.style!.color), (En.restOver.toUpperCase(), accents.done));
    });

    testWidgets('E02-REQ-43.2 back to the foreground after the end of the rest: the set, at once', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      clock.advance(const Duration(minutes: 5));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(key('rest-over'), findsOneWidget);
      expect(key('note-set'), findsOneWidget);
    });

    testWidgets('E02-REQ-43.3 set 3 started at 1:24: the rest stops, the set shows', (tester) async {
      await pumpApp(tester);
      for (var i = 0; i < 2; i++) {
        await tapAndSettle(tester, key('note-set'));
        if (i == 0) await tapAndSettle(tester, key('start-set'));
      }
      clock.advance(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(restClock(tester), '1:24');
      expect(shown('Start set 3'), findsOneWidget);
      await tapAndSettle(tester, key('start-set'));
      expect(shown('Exercise 1 / 3 · Set 3 / 3 · 6–10 reps'), findsOneWidget);
      expect(alarm.pending, isNull);
    });

    testWidgets('E02-REQ-44.1, 44.2 during the rest: sets 1 and 2 corrected, set 3 prepared', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('start-set'));
      await tapAndSettle(tester, key('note-set'));
      expect(find.text('60 kg × 10'), findsNWidgets(2));
      expectUpNext('Set 3 / 3', 'Barbell bench press', '60 kg × 10');

      // Revenir sans garder ne change rien.
      await tapAndSettle(tester, key('next-set'));
      expect(shown(En.prepareSet(3)), findsOneWidget);
      expect(find.text('Set 3 will open with these values. Rest keeps going.'), findsOneWidget);
      await tester.tap(find.byTooltip(En.heavier));
      await tapAndSettle(tester, key('edit-back'));
      expectUpNext('Set 3 / 3', 'Barbell bench press', '60 kg × 10');

      await tapAndSettle(tester, key('next-set'));
      await tester.tap(find.byTooltip(En.heavier));
      await tapAndSettle(tester, key('keep-prepared'));
      expectUpNext('Set 3 / 3', 'Barbell bench press', '62.5 kg × 10');

      // Corriger la série 2 ensuite garde la série préparée.
      await tapAndSettle(tester, find.text('60 kg × 10').last);
      expect(shown(En.correctSet(2)), findsOneWidget);
      await tester.tap(find.byTooltip(En.fewerReps));
      await tapAndSettle(tester, key('save-set'));
      expect(find.text('60 kg × 9'), findsOneWidget);
      await tapAndSettle(tester, key('start-set'));
      expect(mainValue(tester), '62.5');
      expect(tileValue('10'), findsOneWidget);
    });

    testWidgets('E02-REQ-44.2 the rest ends while preparing: the screen stays, then the set opens', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('next-set'));
      await tester.tap(find.byTooltip(En.heavier));
      clock.advance(const Duration(seconds: 90));
      await tester.pump(const Duration(seconds: 1));
      expect(shown(En.prepareSet(2)), findsOneWidget);
      expect(find.text('Set 2 will open with these values. Rest is over.'), findsOneWidget);
      await tapAndSettle(tester, key('keep-prepared'));
      expect(key('note-set'), findsOneWidget);
      expect(mainValue(tester), '62.5');
    });

    testWidgets('E02-REQ-62.1 under the clock, « Up next »: the exercise, set 2 / 3, 62.5 kg × 10 in blue', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.byTooltip(En.heavier));
      await tapAndSettle(tester, key('note-set'));
      expectUpNext('Set 2 / 3', 'Barbell bench press', '62.5 kg × 10');
      final value = tester.widget<Text>(upNext('62.5 KG × 10'));
      expect(value.style!.color, Theme.of(tester.element(key('next-set'))).colorScheme.primary);
      expect(tester.getTopLeft(key('next-set')).dy, greaterThan(tester.getBottomLeft(key('rest-clock')).dy));
      // Une seule série à venir : la liste ne garde que la série faite, à corriger.
      expect(find.text('62.5 kg × 10'), findsOneWidget);
      expect(find.byType(SetRow), findsOneWidget);
      // Le lecteur d'écran lit la carte d'un bloc, dans l'ordre de l'écran, comme un bouton.
      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(key('next-set')),
        matchesSemantics(
          label: 'Up next · Set 2 / 3: Barbell bench press, 62.5 kg × 10',
          isButton: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('E02-REQ-62.2 after the last set of an exercise: the next exercise, set 1', (tester) async {
      await pumpApp(tester);
      for (var i = 0; i < 3; i++) {
        if (i > 0) await tapAndSettle(tester, key('start-set'));
        await tapAndSettle(tester, key('note-set'));
      }
      expect(key('rest-clock'), findsOneWidget);
      expectUpNext('Set 1 / 2', 'Kneeling cable crunch', '75 lbs · ½ pulley × 15');
      expect(find.text('60 kg × 10  Barbell bench press'), findsNWidgets(3));
    });

    testWidgets('E02-REQ-62.3 a set prepared at another weight during the rest: the card shows it', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      expectUpNext('Set 2 / 3', 'Barbell bench press', '60 kg × 10');
      // Revenir sans garder : la carte ne change pas.
      await tapAndSettle(tester, key('next-set'));
      await tester.tap(find.byTooltip(En.heavier));
      await tapAndSettle(tester, key('edit-back'));
      expectUpNext('Set 2 / 3', 'Barbell bench press', '60 kg × 10');
      await tapAndSettle(tester, key('next-set'));
      await tester.tap(find.byTooltip(En.heavier));
      await tester.tap(find.byTooltip(En.heavier));
      await tapAndSettle(tester, key('keep-prepared'));
      expectUpNext('Set 2 / 3', 'Barbell bench press', '65 kg × 10');
      expect(key('rest-clock'), findsOneWidget);
    });

    testWidgets('a rest before a timed format: the card names it, without weight nor tap', (tester) async {
      await pumpApp(tester, template: fullBodyId);
      for (var i = 0; i < 3; i++) {
        if (i > 0) await tapAndSettle(tester, key('start-set'));
        await tapAndSettle(tester, key('note-set'));
      }
      expect(key('rest-clock'), findsOneWidget);
      expectUpNext(En.formatName(ExerciseFormat.tabata), 'Pull-up', null);
      expect(find.descendant(of: key('next-set'), matching: find.byType(FluideIcon)), findsNothing);
      await tapAndSettle(tester, key('next-set'));
      expect(key('rest-clock'), findsOneWidget, reason: 'nothing to prepare here');
      expect(key('edit-back'), findsNothing);
    });

    testWidgets('a rest before an AMRAP: the card names the format, without weight nor tap', (tester) async {
      // Développé couché, une série, puis tractions en AMRAP de 10 min.
      const template = 't-amrap-next';
      await pumpApp(
        tester,
        template: template,
        before: (_) async {
          await db
              .into(db.sessionTemplates)
              .insert(SessionTemplatesCompanion.insert(id: template, programId: 'prog', name: 'AMRAP', position: 5));
          for (final (i, (exercise, format)) in [
            (bench, ExerciseFormat.series),
            (pullUp, ExerciseFormat.amrap),
          ].indexed) {
            await db
                .into(db.templateItems)
                .insert(
                  TemplateItemsCompanion.insert(
                    id: 'an$i',
                    templateId: template,
                    position: i,
                    exerciseId: Value(exercise),
                    format: format,
                    sets: const Value(1),
                    repsMin: const Value(8),
                    repsMax: const Value(10),
                    restSeconds: const Value(90),
                    referenceWeightKg: const Value(0),
                    timeSeconds: Value(format == ExerciseFormat.amrap ? 600 : null),
                  ),
                );
          }
        },
      );
      await tapAndSettle(tester, key('note-set'));
      expect(key('rest-clock'), findsOneWidget);
      expect(upNext(En.upNextOverline(null).toUpperCase()), findsOneWidget);
      expect(upNext(En.formatName(ExerciseFormat.amrap)), findsOneWidget);
      expect(upNext('Pull-up'), findsNothing);
      expect(find.descendant(of: key('next-set'), matching: key('up-next-value')), findsNothing);
      expect(find.descendant(of: key('next-set'), matching: find.byType(FluideIcon)), findsNothing);
      await tapAndSettle(tester, key('next-set'));
      expect(key('rest-clock'), findsOneWidget, reason: 'nothing to prepare here');
      expect(key('edit-back'), findsNothing);
    });

    testWidgets('the values of the next rounds are set during a clock, which keeps going', (tester) async {
      await pumpApp(tester, template: formatsId, formats: true);
      await tapAndSettle(tester, key('start-clock'));
      await tapAndSettle(tester, key('coming-round:1'));
      await tester.tap(find.byTooltip(En.moreReps));
      await tapAndSettle(tester, key('keep-prepared'));
      expect(key('interval-clock'), findsOneWidget);
      clock.advance(const Duration(seconds: 60));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      final set = (await tester.runAsync(() => db.select(db.workoutSets).getSingle()))!;
      expect((set.weightKg, set.reps), (20, 6));
    });

    testWidgets('AMRAP: the current tile sets its load, kept for this exercise', (tester) async {
      await pumpApp(tester, template: amrapId);
      await tapAndSettle(tester, key('start-clock'));
      await tapAndSettle(tester, tile(RoundTileState.now));
      expect(shown(En.prepareRounds), findsOneWidget);
      await tester.tap(find.byTooltip(En.moreReps));
      await tapAndSettle(tester, key('keep-prepared'));
      expect(shown('16 kg × 11'), findsOneWidget);
      await tapAndSettle(tester, key('note-set'));
      expect((await tester.runAsync(() => db.select(db.workoutSets).getSingle()))!.reps, 11);
    });

    // ——— Terminer (E02-REQ-46)

    testWidgets('E02-REQ-46.1 no way home during a Séance, only « Finish »', (tester) async {
      await pumpApp(tester);
      expect(find.byTooltip('Close'), findsNothing);
      expect(find.byType(AppBar), findsNothing);
      expect(key('finish'), findsOneWidget);
      await tapAndSettle(tester, key('note-set'));
      expect(key('finish'), findsOneWidget, reason: 'during the rest too');
    });

    testWidgets('E02-REQ-46.3 no set: discarded at once, without a second question', (tester) async {
      await pumpApp(tester);
      await tester.tap(key('finish'));
      await tester.pumpAndSettle();
      expect(find.text(En.finishNoSets), findsOneWidget);
      expect(key('save-workout'), findsNothing);
      await tester.tap(key('discard'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect((await tester.runAsync(() => db.select(db.sessions).get()))!, isEmpty);
    });

    testWidgets('E02-REQ-46.1 a failed write: a message, the Séance is kept', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      await tester.runAsync(() async {
        for (final action in ['UPDATE', 'DELETE']) {
          await db.customStatement(
            "CREATE TRIGGER fail_$action BEFORE $action ON sessions BEGIN SELECT RAISE(ABORT, 'disk full'); END",
          );
        }
      });
      await tester.tap(key('finish'));
      await tester.pumpAndSettle();
      await tester.tap(key('save-workout'));
      await settle(tester);
      expect(find.text(En.finishError), findsOneWidget);
      expect(await setCount(tester), 1);
      await tester.tap(key('finish'));
      await tester.pumpAndSettle();
      await tester.tap(key('discard'));
      await tester.pumpAndSettle();
      await tester.tap(key('confirm-discard'));
      await settle(tester);
      expect(find.text(En.abandonError), findsOneWidget);
      expect(await setCount(tester), 1);
      expectOnWorkoutRoute();
    });

    Future<void> androidBack(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await settle(tester);
    }

    testWidgets('E02-REQ-46.2 back gesture: Finish on a set, the rest and a clock; closing it changes nothing', (
      tester,
    ) async {
      await pumpApp(tester, template: formatsId, formats: true);
      await androidBack(tester);
      expect(shown(En.finishTitle), findsOneWidget);
      await androidBack(tester);
      expect(shown(En.finishTitle), findsNothing, reason: 'the sheet closes first');
      await tapAndSettle(tester, key('start-clock'));
      final before = textIn(tester, 'interval-clock').data;
      await androidBack(tester);
      clock.advance(const Duration(seconds: 65));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(find.text(En.finishBody(1)), findsOneWidget, reason: 'the round noted under the sheet counts');
      await tester.tap(key('keep-going'));
      await tester.pumpAndSettle();
      expect(textIn(tester, 'interval-clock').data, isNot(before));
      expect(await setCount(tester), 1);
      expectOnWorkoutRoute();
    });

    testWidgets('E02-REQ-46.2 back gesture: it first closes a correction or a preparation', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      for (final open in [firstSet(), key('next-set')]) {
        await tapAndSettle(tester, open);
        expect(key('rest-clock'), findsNothing);
        await androidBack(tester);
        expect(shown(En.finishTitle), findsNothing);
        expect(key('rest-clock'), findsOneWidget);
      }
      await androidBack(tester);
      expect(shown(En.finishTitle), findsOneWidget);
    });

    testWidgets('E02-REQ-46.2 iPhone: a swipe from the left edge opens Finish, then home from the summary', (
      tester,
    ) async {
      await pumpApp(tester);
      Future<void> swipe() async {
        await tester.dragFrom(const Offset(4, 300), const Offset(160, 0));
        await settle(tester);
      }

      await tapAndSettle(tester, key('note-set'));
      await swipe();
      expect(shown(En.finishTitle), findsOneWidget);
      await tester.tap(key('save-workout'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.byType(SummaryPanel), findsOneWidget);
      await swipe();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('E02-REQ-46.4 last set noted: a set corrected, then saved to the summary without a sheet', (
      tester,
    ) async {
      (supersetSets, supersetFollowed) = ({bench: 1, row: 1}, false);
      addTearDown(() => (supersetSets, supersetFollowed) = (null, true));
      await pumpApp(tester, template: supersetId);
      await tapAndSettle(tester, key('note-set'));
      clock.advance(const Duration(minutes: 4));
      await tapAndSettle(tester, key('note-set'));
      expect(find.text(En.allSetsDoneBody(2, 4)), findsOneWidget);
      expect(find.text('Haut lié · 2 / 2 exercises'), findsOneWidget);
      expect(stages(tester), [StepStage.done, StepStage.done]);
      await tapAndSettle(tester, find.text('60 × 12'));
      await tester.tap(find.byTooltip(En.fewerReps));
      await tapAndSettle(tester, key('save-set'));
      expect(find.text('60 × 11'), findsOneWidget);
      await tester.tap(key('save-workout'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(shown(En.finishTitle), findsNothing);
      expect(find.byType(SummaryPanel), findsOneWidget);
      expect(find.byType(NotStartedEntry), findsNothing, reason: 'E02-REQ-73.1: everything done, no grey row');
    });
  });

  group('story 7 the action bar stays put (E02-REQ-59)', () {
    Future<void> pumpLayout(WidgetTester tester) => pumpApp(tester, template: layoutId, before: (_) => seedLayout(db));

    /// Le rang de l'exercice à l'écran, dans la pastille entre ‹ et ›.
    String position(WidgetTester tester) =>
        tester.widget<Text>(find.descendant(of: key('exercise-position'), matching: find.byType(Text))).data!;

    Future<void> swipe(WidgetTester tester, Offset by) async {
      await tester.drag(key('exercise-zone'), by);
      await settle(tester);
      clock.advance(const Duration(seconds: 1));
    }

    void expectAt(WidgetTester tester, int n) {
      expect(position(tester), En.exercisePosition(n, 5));
      // La série le dit sous les segments, un chrono dans la ligne du haut.
      expect(
        find.textContaining(RegExp('^(${En.exerciseOf('Legs', n, 5)}|${En.exerciseRank(n, 5).toUpperCase()} · )')),
        findsOneWidget,
        reason: 'the header says the same',
      );
    }

    testWidgets('E02-REQ-59.1, 59.2 a swipe on the exercise changes it; towards nothing, nothing happens', (
      tester,
    ) async {
      await pumpLayout(tester);
      expect(key('exercise-pager'), findsOneWidget);
      expectAt(tester, 1);
      await swipe(tester, const Offset(200, 0));
      expectAt(tester, 1);
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      expectAt(tester, 2);
      await swipe(tester, const Offset(-200, 0));
      expectAt(tester, 3);
      await swipe(tester, const Offset(200, 0));
      expectAt(tester, 2);
      // Un geste vertical fait défiler, il ne change pas d'exercice.
      await swipe(tester, const Offset(0, -200));
      expectAt(tester, 2);
      for (var n = 3; n <= 5; n++) {
        await swipe(tester, const Offset(-200, 0));
        expectAt(tester, n);
      }
      expect(key('start-clock'), findsOneWidget, reason: 'the Tabata, last of the workout');
      await swipe(tester, const Offset(-200, 0));
      expectAt(tester, 5);
      expectOnWorkoutRoute();
    });

    testWidgets('E02-REQ-59.3 screen reader: the pager buttons change the exercise, the pill reads its rank', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpLayout(tester);
      SemanticsFinder button(String tooltip) => find.semantics.byPredicate((n) => n.tooltip == tooltip);
      expect(find.bySemanticsLabel(En.exercisePositionLabel(1, 5)), findsOneWidget);
      expect(
        tester.getSemantics(find.byTooltip(En.previousExercise)),
        isSemantics(tooltip: En.previousExercise, isButton: true, hasEnabledState: true, isEnabled: false),
      );
      expect(
        tester.getSemantics(find.byTooltip(En.nextExercise)),
        isSemantics(tooltip: En.nextExercise, isButton: true, isEnabled: true, hasTapAction: true),
      );
      tester.semantics.tap(button(En.nextExercise));
      await settle(tester);
      clock.advance(const Duration(seconds: 1));
      expect(find.bySemanticsLabel(En.exercisePositionLabel(2, 5)), findsOneWidget);
      tester.semantics.tap(button(En.previousExercise));
      await settle(tester);
      clock.advance(const Duration(seconds: 1));
      expect(find.bySemanticsLabel(En.exercisePositionLabel(1, 5)), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        tester.semantics.tap(button(En.nextExercise));
        await settle(tester);
        clock.advance(const Duration(seconds: 1));
      }
      expect(find.bySemanticsLabel(En.exercisePositionLabel(5, 5)), findsOneWidget);
      expect(
        tester.getSemantics(find.byTooltip(En.nextExercise)),
        isSemantics(tooltip: En.nextExercise, hasEnabledState: true, isEnabled: false),
      );
      handle.dispose();
    });

    /// Le nombre d'étapes des segments du Haut.
    int segments(WidgetTester tester) => tester.widget<ProgressSegments>(find.byType(ProgressSegments)).stages.length;

    testWidgets('E02-REQ-59.2 a superset: each member has its own rank, out of as many steps as the segments', (
      tester,
    ) async {
      await pumpApp(tester, template: layoutSupersetId, before: (_) => seedLayout(db));
      expect(segments(tester), 4);
      expect(position(tester), En.exercisePosition(1, 4));
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      expect(position(tester), En.exercisePosition(2, 4));
      expect(find.bySemanticsLabel(En.exercisePositionLabel(2, 4)), findsOneWidget);
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      expect(position(tester), En.exercisePosition(3, 4));
      expect(segments(tester), 4);
    });

    testWidgets('E02-REQ-59.2 an AMRAP circuit counts once; no pager and no swipe while its clock runs', (
      tester,
    ) async {
      await pumpApp(tester, template: amrapId);
      expect(segments(tester), 2);
      expect(position(tester), En.exercisePosition(1, 2));
      // Un autre exercice du circuit garde le rang du circuit.
      await tapAndSettle(tester, find.text('Kettlebell bent-over row'));
      expect(position(tester), En.exercisePosition(1, 2));
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      expect(position(tester), En.exercisePosition(2, 2));
      await tapAndSettle(tester, find.byTooltip(En.previousExercise));
      expect(position(tester), En.exercisePosition(1, 2));
      await tapAndSettle(tester, key('start-clock'));
      expect(key('amrap-clock'), findsOneWidget);
      expect(key('exercise-pager'), findsNothing);
      expect(key('exercise-zone'), findsNothing);
      expect(find.byTooltip(En.previousExercise), findsNothing);
      expect(find.byTooltip(En.nextExercise), findsNothing);
    });

    testWidgets('after a clock: ‹ stays, the only « Next exercise » is the bar', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, template: formatsId, formats: true);
      await tapAndSettle(tester, key('start-clock'));
      clock.advance(const Duration(seconds: 70));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      await tester.tap(key('stop-clock'));
      await tester.pumpAndSettle();
      await tester.tap(key('confirm-stop'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(key('interval-next'), findsOneWidget);
      expect(key('exercise-pager'), findsOneWidget);
      expect(find.byTooltip(En.previousExercise), findsOneWidget);
      expect(find.byTooltip(En.nextExercise), findsNothing);
      expect(find.semantics.byPredicate((n) => n.tooltip == En.nextExercise), findsNothing);
      expect(find.semantics.byLabel(En.nextExercise), findsOne);
      // La place de › reste : la pastille est au milieu.
      expect(tester.getCenter(key('exercise-position')).dx, tester.getCenter(key('exercise-pager')).dx);
      handle.dispose();
    });

    testWidgets('no pager and no swipe on the rest', (tester) async {
      await pumpLayout(tester);
      await tapAndSettle(tester, key('note-set'));
      expect(key('rest-clock'), findsOneWidget);
      expect(key('exercise-pager'), findsNothing);
      expect(key('exercise-zone'), findsNothing);
      expect(find.byTooltip(En.nextExercise), findsNothing);
    });
  });

  group('story 10 the set screen at the bare minimum (E02-REQ-45.2, 64 to 67)', () {
    final accents = fluideTheme.extension<FluideAccents>()!, scheme = fluideTheme.colorScheme;
    const photo0 = 'assets/photos/Barbell_Bench_Press_-_Medium_Grip-0.jpg';
    const photo1 = 'assets/photos/Barbell_Bench_Press_-_Medium_Grip-1.jpg';

    Color chipColor(WidgetTester tester, String chip) =>
        tester.widget<Material>(find.descendant(of: key(chip), matching: find.byType(Material)).first).color!;

    Future<void> openMenu(WidgetTester tester) async {
      await tester.tap(key('workout-menu'));
      await tester.pumpAndSettle();
    }

    testWidgets('E02-REQ-66.1, 66.2 never done: the photos open on set 1; on set 2 a thumbnail opens their sheet', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(key('inline-photo:$photo0'), findsOneWidget);
      expect(key('inline-photo:$photo1'), findsOneWidget);
      expect(find.text(En.showTheMove), findsNothing);
      expect(bundle.requested, contains(photo0), reason: 'from the app assets (INV-5)');
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('start-set'));
      expect(shown('Exercise 1 / 3 · Set 2 / 3 · 6–10 reps'), findsOneWidget);
      expect(find.byKey(const ValueKey('inline-photo:$photo0')), findsNothing);
      expect(find.descendant(of: key('movement'), matching: key('move-thumb:$photo0')), findsOneWidget);
      expect(find.descendant(of: key('movement'), matching: find.text(En.showTheMove)), findsOneWidget);
      await tester.tap(key('movement'));
      await tester.pumpAndSettle();
      expect(key('photo:$photo0'), findsOneWidget);
      expect(key('photo:$photo1'), findsOneWidget);
      expect(find.text(En.startPosition), findsOneWidget);
    });

    testWidgets('E02-REQ-66.2 done in another workout: a thumbnail from set 1; no photo, no tile', (tester) async {
      await pumpApp(
        tester,
        before: (repository) async {
          okValue(await repository.launch(upperId));
          final first = (await active(repository)).entries.first;
          okValue(await repository.noteSet(entryId: first.id, weightKg: 60, reps: 10));
          okValue(await repository.finish());
        },
      );
      expect(shown('Exercise 1 / 3 · Set 1 / 3 · 6–10 reps'), findsOneWidget);
      expect(key('inline-photo:$photo0'), findsNothing);
      expect(key('move-thumb:$photo0'), findsOneWidget);
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      expect(shown('Kneeling cable crunch'), findsOneWidget);
      expect(key('movement'), findsNothing, reason: 'E02-REQ-28');
    });

    testWidgets('E02-REQ-67.1 at 375 × 667, effort 7 to 10 on one line: 8 in orange, a second tap removes it; the tile '
        'keeps its height, at 320 too', (tester) async {
      await pumpApp(tester);
      tester.view.physicalSize = const Size(375 * 3, 667 * 3);
      await settle(tester);
      expect(key('rpe:6'), findsNothing);
      final line = tester.getRect(key('rpe:7'));
      for (final rpe in [8, 9, 10]) {
        expect(tester.getCenter(key('rpe:$rpe')).dy, line.center.dy, reason: 'rpe:$rpe on the same line');
        expect(tester.getSize(key('rpe:$rpe')).height, 44);
      }
      // « Effort » et son indication à gauche des segments, sur la même ligne.
      final hint = tester.getRect(key('effort-hint'));
      expect(hint.right, lessThanOrEqualTo(line.left));
      expect(hint.center.dy, closeTo(line.center.dy, 12));
      Finder hintText(String text) =>
          find.descendant(of: key('effort-hint'), matching: find.text(text), matchRoot: true);
      double tileHeight() => tester.getSize(find.byType(EffortTile)).height;
      final height = tileHeight();
      expect(hintText(En.optional), findsOneWidget);
      await tester.tap(key('rpe:8'));
      await tester.pump();
      expect(chipColor(tester, 'rpe:8'), accents.effort);
      for (final rpe in [7, 9, 10]) {
        expect(chipColor(tester, 'rpe:$rpe'), scheme.surfaceContainerHighest);
      }
      expect(hintText('2 reps left'), findsOneWidget);
      expect(tester.getCenter(key('rpe:10')).dy, line.center.dy, reason: 'the hint does not push the segments');
      expect(tileHeight(), height, reason: 'an effort chosen');
      await tester.tap(key('rpe:8'));
      await tester.pump();
      expect(chipColor(tester, 'rpe:8'), scheme.surfaceContainerHighest);
      expect(hintText(En.optional), findsOneWidget);
      expect(tileHeight(), height, reason: 'the effort removed');

      // À 320 de large, le libellé passe au-dessus des segments, toujours sur une ligne ; la hauteur ne bouge pas.
      tester.view.physicalSize = const Size(320 * 3, 667 * 3);
      await settle(tester);
      expect(tester.takeException(), isNull);
      final narrow = tileHeight(), row = tester.getCenter(key('rpe:7')).dy;
      expect(tester.getRect(key('effort-hint')).bottom, lessThanOrEqualTo(tester.getRect(key('rpe:7')).top));
      for (final rpe in [8, 9, 10]) {
        expect(tester.getCenter(key('rpe:$rpe')).dy, row);
      }
      await tester.ensureVisible(key('rpe:10'));
      await tester.pump();
      await tester.tap(key('rpe:10'));
      await tester.pump();
      expect(hintText('nothing left'), findsOneWidget);
      expect(tileHeight(), narrow, reason: 'an effort chosen at 320');
      await tester.tap(key('rpe:10'));
      await tester.pump();
      expect(tileHeight(), narrow, reason: 'the effort removed at 320');
    });

    testWidgets('E02-REQ-45.2 the ⋯ menu holds the star and Replace, with the same effects', (tester) async {
      await pumpApp(tester);
      expect(key('favorite'), findsNothing, reason: 'no star on the set screen itself');
      expect(key('replace'), findsNothing);
      expect(tester.getCenter(key('workout-menu')).dy, lessThan(tester.getCenter(key('main-value')).dy));
      await openMenu(tester);
      expect(find.descendant(of: key('favorite'), matching: find.text(En.addFavorite)), findsOneWidget);
      expect(find.descendant(of: key('replace'), matching: find.text(En.replaceExercise)), findsOneWidget);
      for (final item in ['favorite', 'replace']) {
        expect(tester.getSize(key(item)).height, greaterThanOrEqualTo(44), reason: item);
      }
      await tester.tap(key('favorite'));
      await settle(tester);
      await tester.pumpAndSettle();
      expect(find.text(En.favoriteOn('Barbell bench press')), findsOneWidget);
      final settings = (await tester.runAsync(() => db.select(db.exerciseSettings).get()))!;
      expect(settings.where((s) => s.exerciseId == bench).single.preference, Preference.favorite);
      await openMenu(tester);
      expect(
        find.descendant(
          of: key('favorite'),
          matching: find.byWidgetPredicate((w) => w is FluideIcon && w.icon == FluideIcons.star && w.filled),
        ),
        findsOneWidget,
      );
      expect(find.text(En.removeFavorite), findsOneWidget);
      clock.advance(const Duration(seconds: 1)); // passé le verrou de 700 ms
      await tester.tap(key('replace'));
      await tester.pumpAndSettle();
      expect(shown(En.replaceExerciseTitle), findsOneWidget);
      expect(find.text(En.replaceSubtitle('Barbell bench press')), findsOneWidget);
      expectOnWorkoutRoute();
    });
  });

  group('story 11 load and reps made for the thumb (E02-REQ-68 to 71)', () {
    final scheme = fluideTheme.colorScheme;

    Color cellColor(WidgetTester tester, String cell) =>
        tester.widget<Material>(find.descendant(of: key(cell), matching: find.byType(Material)).first).color!;

    /// Les valeurs de la feuille des charges proches, dans l'ordre.
    List<String> cells(WidgetTester tester) => [
      for (final e
          in find
              .descendant(
                of: key('nearby-loads'),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is ValueChip &&
                      w.key is ValueKey<String> &&
                      (w.key! as ValueKey<String>).value.startsWith('load:'),
                ),
              )
              .evaluate())
        (e.widget.key! as ValueKey<String>).value.substring('load:'.length),
    ];

    Future<void> pickLoad(WidgetTester tester) async {
      await tester.tap(key('pick-load'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'E02-REQ-70.1 barbell at 40 kg: a tap on the load, a tap on 60, the sheet closes; closed without a pick, '
      'the load stays',
      (tester) async {
        await pumpApp(tester);
        await pickLoad(tester);
        await tester.tap(key('load:40'));
        await tester.pumpAndSettle();
        expect(mainValue(tester), '40');
        haptics.calls.clear();

        // Deux gestes : la charge, puis 60.
        await pickLoad(tester);
        expect(shown(En.pickWeight('kg')), findsOneWidget);
        expect(cells(tester), [for (var kg = 15.0; kg <= 65; kg += 2.5) formatNumber(kg)]);
        expect(cellColor(tester, 'load:40'), scheme.primary, reason: 'the current load');
        expect(cellColor(tester, 'load:60'), isNot(scheme.primary));
        await tester.tap(key('load:60'));
        await tester.pumpAndSettle();
        expect(key('nearby-loads'), findsNothing, reason: 'the sheet closes');
        expect(mainValue(tester), '60');
        expect(haptics.calls, ['light']);

        // Fermée sans choisir : la charge reste.
        await pickLoad(tester);
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(key('nearby-loads'), findsNothing);
        expect(mainValue(tester), '60');
        expect(haptics.calls, ['light']);
        await tapAndSettle(tester, key('note-set'));
        expect(find.text('60 kg × 10'), findsOneWidget);
      },
    );

    testWidgets('E02-REQ-70.1 a cable with its stack: lbs from the stack itself, the pulley line unchanged', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      expect(mainValue(tester), '75');
      expect(shown('lbs · ½ pulley'), findsOneWidget);
      await pickLoad(tester);
      expect(shown(En.pickWeight('lbs')), findsOneWidget);
      // Par 5 jusqu'à 80, puis par 15 : la pile réglée, rien d'inventé entre deux plaques.
      expect(cells(tester), [
        '25', '30', '35', '40', '45', '50', '55', '60', '65', '70', '75', //
        '80', '95', '110', '125', '140', '155', '170', '185', '200', '215',
      ]);
      expect(cellColor(tester, 'load:75'), scheme.primary);
      await tester.tap(key('load:110'));
      await tester.pumpAndSettle();
      expect(mainValue(tester), '110');
      expect(shown('lbs · ½ pulley'), findsOneWidget);
      await tester.tap(find.byTooltip(En.lighter));
      await tester.pump();
      expect(mainValue(tester), '95', reason: '± still follow the stack');
    });

    testWidgets('E02-REQ-69.1, 69.2 + held 2 s: steps that speed up after 1 s, release stops; a tap is one step', (
      tester,
    ) async {
      await pumpApp(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.byTooltip(En.heavier)));
      await tester.pump(const Duration(milliseconds: 400));
      expect(mainValue(tester), '60', reason: 'not a long press yet');
      await tester.pump(const Duration(milliseconds: 100));
      expect(mainValue(tester), '62.5', reason: 'a step as soon as the long press is recognised');
      // Avant 1 s : un pas toutes les 250 ms ; après, toutes les 100 ms.
      await tester.pump(const Duration(milliseconds: 500));
      expect(mainValue(tester), '67.5', reason: '2 steps from 0.5 to 1 s');
      await tester.pump(const Duration(milliseconds: 500));
      expect(mainValue(tester), '80', reason: '5 steps from 1 to 1.5 s');
      await tester.pump(const Duration(milliseconds: 500));
      expect(mainValue(tester), '92.5');
      await gesture.up();
      await tester.pump(const Duration(seconds: 1));
      expect(mainValue(tester), '92.5', reason: 'released: no more steps, no extra tap');
      expect(haptics.calls, List.filled(13, 'light'));
      expect(find.text(En.heavier), findsNothing, reason: 'no tooltip bubble while held');

      await tester.tap(find.byTooltip(En.heavier));
      await tester.pump(const Duration(seconds: 1));
      expect(mainValue(tester), '95', reason: 'a plain tap is still one step');

      // Les reps aussi.
      final reps = await tester.startGesture(tester.getCenter(find.byTooltip(En.fewerReps)));
      await tester.pump(const Duration(milliseconds: 800));
      await reps.up();
      await tester.pump();
      expect(tileValue('8'), findsOneWidget);
    });

    testWidgets('E02-REQ-69 bodyweight: − held at no added weight changes nothing and does not vibrate; the added '
        'weight from the nearby loads', (tester) async {
      await pumpApp(tester);
      for (var i = 0; i < 2; i++) {
        await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      }
      expect(mainValue(tester), '10');
      expect(tileValue('0'), findsOneWidget);
      haptics.calls.clear();
      final gesture = await tester.startGesture(tester.getCenter(find.byTooltip(En.lighter)));
      await tester.pump(const Duration(milliseconds: 1500));
      await gesture.up();
      await tester.pump();
      expect(tileValue('0'), findsOneWidget);
      expect(haptics.calls, isEmpty, reason: 'the end of the scale');
      // Le lest ouvre les mêmes charges, coupées au bas de l'échelle.
      await pickLoad(tester);
      expect(cells(tester), [for (var kg = 0.0; kg <= 25; kg += 2.5) formatNumber(kg)]);
      await tester.tap(key('load:5'));
      await tester.pumpAndSettle();
      expect(tileValue('5'), findsOneWidget);
      expect(mainValue(tester), '10');
      await tester.tap(find.byTooltip(En.moreReps));
      await tester.pump();
      expect(mainValue(tester), '11');
      await tapAndSettle(tester, key('note-set'));
      expect(find.text('+5 kg × 11'), findsOneWidget);
    });
  });

  group('story 12 finish without ambiguity (E02-REQ-72 to 74)', () {
    /// Les exercices gris du bilan.
    Finder notStartedRows() => find.byType(NotStartedEntry);

    /// La couleur du texte d'un bouton telle qu'elle est dessinée.
    Color? labelColor(WidgetTester tester, String value) =>
        DefaultTextStyle.of(tester.element(find.descendant(of: key(value), matching: find.byType(Text)))).style.color;

    Future<void> openFinish(WidgetTester tester) async {
      await tester.tap(key('finish'));
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(key('save-workout'));
      await settle(tester);
      await tester.pumpAndSettle();
    }

    testWidgets('E02-REQ-72.1, 73.1 5 exercises, 1 set: « 4 exercises not started », then 4 grey rows under it', (
      tester,
    ) async {
      await pumpApp(tester, template: layoutId, before: (_) => seedLayout(db));
      await tapAndSettle(tester, key('note-set'));
      clock.advance(const Duration(minutes: 20));
      await openFinish(tester);
      expect(find.text(En.finishBody(1)), findsOneWidget);
      expect(find.descendant(of: key('not-started'), matching: find.text(En.notStarted(4))), findsOneWidget);
      expect(find.text('4 exercises not started'), findsOneWidget);
      await save(tester);

      // Les chiffres du bilan ne comptent que l'exercice fait : sa série, et son volume.
      final logged = (await tester.runAsync(() => db.select(db.workoutSets).get()))!;
      expect(logged, hasLength(1));
      final volume = formatVolume(logged.single.weightKg * logged.single.reps);
      expect(volume, isNot('0'));
      Finder fact(String text) => find.descendant(of: key('summary-facts'), matching: find.text(text));
      for (final text in ['20', 'minutes', '1', 'set', volume, En.volumeUnit]) {
        expect(fact(text), findsOneWidget, reason: text);
      }
      final entries = (await tester.runAsync(() => db.select(db.sessionEntries).get()))!
        ..sort((a, b) => a.position.compareTo(b.position));
      expect(entries, hasLength(5), reason: 'the empty entries stay in the saved workout (INV-3)');
      expect(notStartedRows(), findsNWidgets(4));
      expect(find.text(En.notStartedTag), findsNWidgets(4));
      final muted = FluideAccents.of(tester.element(key('summary-facts'))).textMuted;
      var above = tester.getBottomLeft(find.text('1 set')).dy;
      for (final e in entries.skip(1)) {
        final row = key('not-started:${e.id}');
        expect(row, findsOneWidget);
        final texts = tester.widgetList<Text>(find.descendant(of: row, matching: find.byType(Text))).toList();
        expect(texts.map((t) => t.data).last, En.notStartedTag);
        expect(texts.map((t) => t.style!.color), [muted, muted], reason: 'name and tag in grey');
        // Sous l'exercice fait, dans l'ordre de la séance, sans « Next time ».
        expect(tester.getTopLeft(row).dy, greaterThan(above));
        above = tester.getBottomLeft(row).dy;
      }
      expect(find.textContaining('Next time'), findsOneWidget, reason: 'the done exercise only');
    });

    testWidgets('E02-REQ-72.1 one left: « 1 exercise not started »', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('start-set'));
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      await tapAndSettle(tester, key('note-set'));
      await openFinish(tester);
      expect(find.text(En.finishBody(2)), findsOneWidget);
      expect(find.text('1 exercise not started'), findsOneWidget);
      await save(tester);
      expect(notStartedRows(), findsOneWidget);
      expect(find.text(En.notStartedTag), findsOneWidget);
    });

    testWidgets('E02-REQ-72.1 no line without a set; the count follows a round logged under the sheet', (tester) async {
      await pumpApp(tester, template: formatsId, formats: true);
      await tapAndSettle(tester, key('start-clock'));
      await openFinish(tester);
      expect(find.text(En.finishNoSets), findsOneWidget);
      expect(key('not-started'), findsNothing, reason: 'the sentence already says nothing is saved');
      clock.advance(const Duration(seconds: 65));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(find.text(En.finishBody(1)), findsOneWidget);
      expect(find.text(En.notStarted(3)), findsOneWidget, reason: 'the Tabata and both AMRAPs');
    });

    testWidgets('E02-REQ-72.1 a set logged under the open sheet: 2 not started, then 1, the sheet still open', (
      tester,
    ) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      await tapAndSettle(tester, key('start-set'));
      await tapAndSettle(tester, find.byTooltip(En.nextExercise));
      await openFinish(tester);
      expect(find.text(En.notStarted(2)), findsOneWidget);
      // La série de l'exercice à l'écran, notée sous la feuille.
      final vm = tester.widget<WorkoutScreen>(find.byType(WorkoutScreen)).viewModel;
      await tester.runAsync(() => vm.noteSet.execute());
      await settle(tester);
      expect(shown(En.finishTitle), findsOneWidget, reason: 'the sheet stays open');
      expect(find.text(En.notStarted(2)), findsNothing);
      expect(find.text(En.notStarted(1)), findsOneWidget);
      expect(find.text(En.finishBody(2)), findsOneWidget);
    });

    testWidgets('E02-REQ-74.1 « Discard workout » and « Discard » in the error colour', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, key('note-set'));
      await openFinish(tester);
      final context = tester.element(key('discard'));
      final danger = FluideAccents.of(context).danger;
      expect(danger, Theme.of(context).colorScheme.error);
      expect(labelColor(tester, 'discard'), danger);
      expect(labelColor(tester, 'keep-going'), isNot(danger));
      await tester.tap(key('discard'));
      await tester.pumpAndSettle();
      expect(shown(En.abandonTitle), findsOneWidget);
      expect(labelColor(tester, 'confirm-discard'), danger);
    });
  });
}

/// Une séance finie à [at], hors programme : le développé couché, une série à [kg] × 10.
Future<void> insertBench(AppDatabase db, DateTime at, double kg) async {
  await db
      .into(db.places)
      .insertOnConflictUpdate(
        PlacesCompanion.insert(id: 'gym', kind: PlaceKind.gym, equipmentFamilies: const [], extras: const []),
      );
  await db
      .into(db.sessions)
      .insert(
        SessionsCompanion.insert(
          id: 'before',
          name: 'Haut',
          placeId: 'gym',
          startedAt: at.millisecondsSinceEpoch,
          endedAt: Value(at.add(const Duration(hours: 1)).millisecondsSinceEpoch),
        ),
      );
  await db
      .into(db.sessionEntries)
      .insert(
        SessionEntriesCompanion.insert(
          id: 'before-0',
          sessionId: 'before',
          position: 0,
          exerciseId: const Value(bench),
          format: ExerciseFormat.series,
        ),
      );
  await db
      .into(db.workoutSets)
      .insert(WorkoutSetsCompanion.insert(id: 'before-0-0', entryId: 'before-0', position: 0, weightKg: kg, reps: 10));
}
