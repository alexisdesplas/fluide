// Mise en page de la Séance (story 4, maquettes 2.1 à 5.5), avec les vraies polices : ce qui tient sans défiler sur un
// iPhone de 390 × 844, et aucun débordement à 320 px de large avec un texte agrandi (E02-REQ-36 à 39). L'action
// principale au même endroit sur chaque écran, dans le bas de l'écran d'un iPhone SE comme d'un grand iPhone (E02-REQ-58).

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/app/routes.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_components.dart';
import 'package:fluide/ui/core/fluide_icon.dart';
import 'package:fluide/ui/workout/workout_widgets.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
import '../fixtures/workout_fixtures.dart';

/// Un parcours : une séance type, puis des étapes ; chaque étape est un écran à vérifier.
typedef _Journey = ({String name, String template, List<(String screen, Future<void> Function(_Phone) act)> steps});

class _Phone {
  _Phone(this.tester, this.clock);
  final WidgetTester tester;
  final TestClock clock;

  Future<void> settle() async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle();
    clock.advance(const Duration(seconds: 1));
  }

  Future<void> tapKey(String key) => tap(find.byKey(ValueKey(key)));
  Future<void> next() => tap(find.byTooltip(En.nextExercise));

  Future<void> wait(int seconds) async {
    clock.advance(Duration(seconds: seconds));
    await tester.pump(const Duration(seconds: 1));
    await settle();
  }

  Finder keyStarting(String prefix) =>
      find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith(prefix));

  /// Note une série et saute son repos.
  Future<void> doSet() async {
    await tapKey('note-set');
    if (find.byKey(const ValueKey('start-set')).evaluate().isNotEmpty) await tapKey('start-set');
  }
}

Future<void> _nothing(_Phone p) async {}

/// Photos du développé couché dans le catalogue des tests (`loadWorkoutCatalogue`).
const benchPhoto = 'assets/photos/Barbell_Bench_Press_-_Medium_Grip';

final _journeys = <_Journey>[
  (
    name: 'sets',
    template: layoutId,
    steps: [
      (
        '2.1 first set',
        (p) async {
          await p.doSet();
        },
      ),
      (
        '2.2 next set',
        (p) async {
          await p.doSet();
          await p.tapKey('rpe:8');
        },
      ),
      // Les charges proches, en feuille, au tap sur la charge (E02-REQ-70.1).
      ('2.11 nearby loads', (p) => p.tapKey('pick-load')),
      (
        '2.3 rest',
        (p) async {
          await p.tap(find.byTooltip('Close'));
          await p.tapKey('note-set');
          await p.wait(35);
        },
      ),
      ('2.6 correct', (p) => p.tap(p.keyStarting('set:').first)),
      (
        '2.7 prepare',
        (p) async {
          await p.tapKey('edit-back');
          await p.tapKey('next-set');
        },
      ),
      (
        '2.4 rest over',
        (p) async {
          await p.tapKey('edit-back');
          await p.wait(120);
        },
      ),
      // Favori et « Replace » dans le menu « ⋯ » du haut (E02-REQ-45.2).
      ('2.9 menu', (p) => p.tapKey('workout-menu')),
      ('2.9 replace', (p) => p.tapKey('replace')),
      ('2.10 why', (p) => p.tap(p.keyStarting('replacement:').first)),
      (
        '2.8 movement',
        (p) async {
          await p.tap(find.byTooltip('Close'));
          await p.tapKey('movement');
        },
      ),
      (
        '5.3 finish',
        (p) async {
          await p.tap(find.byTooltip('Close'));
          await p.tapKey('finish');
        },
      ),
      ('5.4 discard', (p) => p.tapKey('discard')),
      (
        '2.5 bodyweight',
        (p) async {
          await p.tapKey('keep-going');
          await p.next();
        },
      ),
      ('longest name', (p) => p.next()),
      ('tabata before', (p) => p.next()),
      (
        'tabata work',
        (p) async {
          await p.tapKey('start-clock');
          await p.wait(65);
        },
      ),
      ('prepare rounds', (p) => p.tapKey('coming-round:3')),
      (
        '4.9 correct round',
        (p) async {
          await p.tapKey('edit-back');
          await p.tap(p.keyStarting('set:').first);
        },
      ),
      (
        'tabata rest',
        (p) async {
          await p.tapKey('edit-back');
          await p.wait(17);
        },
      ),
      ('4.5 stop', (p) => p.tapKey('stop-clock')),
      ('tabata after', (p) => p.tapKey('confirm-stop')),
      (
        '5.2 summary',
        (p) async {
          await p.tapKey('finish');
          await p.tapKey('save-workout');
        },
      ),
    ],
  ),
  (
    name: 'superset',
    template: layoutSupersetId,
    steps: [
      ('3.1 first round', (p) => p.doSet()),
      (
        '3.1 second round',
        (p) async {
          await p.doSet();
          await p.doSet();
        },
      ),
      ('3.2 second exercise', (p) => p.tapKey('note-set')),
      (
        '3.3 rest',
        (p) async {
          await p.tapKey('rpe:8');
          await p.tapKey('note-set');
        },
      ),
    ],
  ),
  (
    name: 'triset',
    template: layoutTrisetId,
    steps: [
      (
        '3.4 last round',
        (p) async {
          for (var i = 0; i < 7; i++) {
            await p.doSet();
          }
        },
      ),
      ('3.4 longest name', (p) => p.doSet()),
    ],
  ),
  (
    name: 'formats',
    template: formatsId,
    steps: [
      ('4.6 emom before', _nothing),
      ('5.5 nothing logged', (p) => p.tapKey('finish')),
      (
        '4.7 emom running',
        (p) async {
          await p.tapKey('keep-going');
          await p.tapKey('start-clock');
          await p.wait(202);
        },
      ),
      ('4.8 emom after', (p) => p.wait(600)),
      ('4.1 tabata before', (p) => p.tapKey('interval-next')),
      (
        '4.2 tabata work',
        (p) async {
          await p.tapKey('start-clock');
          await p.wait(130);
        },
      ),
      ('4.3 tabata rest', (p) => p.wait(30)),
      ('4.4 tabata after', (p) => p.wait(600)),
      ('amrap alone before', (p) => p.tapKey('interval-next')),
      (
        'amrap alone running',
        (p) async {
          await p.tapKey('start-clock');
          await p.tapKey('note-set');
        },
      ),
    ],
  ),
  (
    name: 'amrap',
    template: amrapId,
    steps: [
      ('4.10 before', _nothing),
      (
        '4.11 running',
        (p) async {
          await p.tapKey('start-clock');
          for (var i = 0; i < 4; i++) {
            await p.tapKey('note-set');
          }
        },
      ),
      ('4.12 end of round', (p) => p.tapKey('note-set')),
      ('4.13 after', (p) => p.wait(900)),
      (
        '5.3 after the amrap',
        (p) async {
          await p.tapKey('interval-next');
          await p.tapKey('finish');
        },
      ),
      (
        '5.1 all done',
        (p) async {
          await p.tapKey('keep-going');
          await p.tapKey('note-set');
        },
      ),
    ],
  ),
];

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFonts();
    catalogue = loadWorkoutCatalogue(photos: {romanianDeadlift: 'Romanian_Deadlift', pullUp: 'Pullups'});
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
  });
  tearDown(() => db.close());

  Future<_Phone> pumpApp(
    WidgetTester tester,
    String template, {
    Size size = const Size(390, 844),
    FakeViewPadding padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3),
    double textScale = 1,
    Future<void> Function()? seed,
    Future<void> Function(WorkoutRepository repository)? started,
  }) async {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = size * 3
      ..padding = padding
      ..viewPadding = padding;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await seedProgram(db);
      await seedFormats(db);
      await seedAmrap(db);
      await seedLayout(db);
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
      final repository = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await repository.launch(template));
      await started?.call(repository);
    });
    await tester.pumpWidget(
      FluideApp(
        database: db,
        catalogue: catalogue,
        restAlarm: FakeRestAlarm(),
        haptics: FakeHaptics(),
        screenWake: FakeScreenWake(),
        now: clock.now,
        initialLocation: Routes.workout,
      ),
    );
    final phone = _Phone(tester, clock);
    await phone.settle();
    return phone;
  }

  for (final journey in _journeys) {
    for (final (label, size, padding, scale) in [
      ('390 × 844', const Size(390, 844), const FakeViewPadding(top: 47 * 3, bottom: 34 * 3), 1.0),
      ('320 × 568, text × 1.6', const Size(320, 568), const FakeViewPadding(top: 20 * 3), 1.6),
    ]) {
      testWidgets('E02-REQ-37.1 ${journey.name} at $label: no overflow, the actions stay visible', (tester) async {
        final phone = await pumpApp(tester, journey.template, size: size, padding: padding, textScale: scale);
        for (final (screen, act) in journey.steps) {
          await act(phone);
          expect(tester.takeException(), isNull, reason: screen);
          // Une action principale, ou l'arrêt d'un chrono, est toujours touchable sans défiler.
          final actions = [
            for (final e in find.byType(PrimaryButton).hitTestable().evaluate()) e,
            for (final e in find.byType(OutlineActionButton).hitTestable().evaluate()) e,
            for (final e in find.byType(FlatActionButton).hitTestable().evaluate()) e,
            for (final e in find.byTooltip('Close').hitTestable().evaluate()) e,
            // Menu « ⋯ » ouvert : ses entrées.
            for (final e in find.byWidgetPredicate((w) => w is PopupMenuItem).hitTestable().evaluate()) e,
          ];
          expect(actions, isNotEmpty, reason: screen);
        }
      });
    }

    testWidgets('${journey.name}: every action has a name and 44 px to touch', (tester) async {
      final handle = tester.ensureSemantics();
      final phone = await pumpApp(tester, journey.template);
      for (final (screen, act) in journey.steps) {
        await act(phone);
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline), reason: screen);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline), reason: screen);
      }
      handle.dispose();
    });
  }

  /// Rien à défiler : tout le contenu tient au-dessus des actions.
  void expectFits(WidgetTester tester, String reason) {
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    expect(scroll.maxScrollExtent, 0, reason: reason);
    expect(find.byKey(const ValueKey('note-set')).hitTestable(), findsOneWidget, reason: reason);
  }

  testWidgets('E02-REQ-36.1, 38.1 at 390 × 844, the photos open, then folded with the reminder: nothing to scroll', (
    tester,
  ) async {
    final phone = await pumpApp(tester, upperId);
    await phone.tap(find.byTooltip(En.heavier));
    expect(find.text('62.5'), findsOneWidget);
    // Sans l'étoile à côté, « Barbell bench press » tient sur une ligne de 40.
    expect(tester.getSize(find.text('BARBELL BENCH PRESS')).height, 40);
    expect(find.byKey(const ValueKey('inline-photo:$benchPhoto-0.jpg')), findsOneWidget, reason: 'never done');
    expectFits(tester, 'first set, photos open');
    await phone.doSet();
    expect(find.byKey(const ValueKey('previous-set')), findsOneWidget);
    expect(find.byKey(const ValueKey('move-thumb:$benchPhoto-0.jpg')), findsOneWidget);
    expectFits(tester, 'with the reminder');
  });

  testWidgets('E02-REQ-37.1, 40.1 superset at 390 × 844: the reminder and what follows, nothing to scroll', (
    tester,
  ) async {
    final phone = await pumpApp(tester, layoutSupersetId);
    await phone.doSet();
    expectFits(tester, 'first exercise');
    await phone.doSet();
    await phone.doSet();
    for (final next in [En.chainWith('Seated cable row'), En.restThenRound('2:00', 3)]) {
      expect(find.byKey(const ValueKey('previous-set')), findsOneWidget);
      expect(find.text(next).hitTestable(), findsOneWidget);
      expectFits(tester, next);
      await phone.tapKey('note-set');
    }
  });

  // ——— Le bilan (E02-REQ-79)

  /// Séance type de huit exercices d'une série chacun : un long bilan.
  const eightId = 't-eight';
  Future<void> seedEight() async {
    await db
        .into(db.sessionTemplates)
        .insert(SessionTemplatesCompanion.insert(id: eightId, programId: 'prog', name: 'Full body', position: 20));
    for (final (i, (exercise, weight)) in [
      (bench, 80.0),
      (romanianDeadlift, 62.5),
      (pullUp, 0.0),
      (longestName, 24.0),
      (row, 40.0),
      (curl, 30.0),
      (cableCrunch, lbsToKg(75)),
      (kettlebellPress, 16.0),
    ].indexed) {
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: '$eightId-$i',
              templateId: eightId,
              position: i,
              exerciseId: Value(exercise),
              format: ExerciseFormat.series,
              sets: const Value(1),
              repsMin: const Value(8),
              repsMax: const Value(12),
              restSeconds: const Value(120),
              referenceWeightKg: Value(weight),
            ),
          );
    }
  }

  /// Lance la séance de huit exercices, chaque série au haut de la fourchette (les charges montent, la carte « Going up »
  /// allonge le bilan), puis l'enregistre : tout est fait, sans feuille.
  Future<void> pumpEightSummary(WidgetTester tester, Size size, double scale) async {
    final phone = await pumpApp(
      tester,
      eightId,
      size: size,
      padding: const FakeViewPadding(top: 60),
      textScale: scale,
      seed: seedEight,
      started: (repository) async {
        for (final e in (await active(repository)).entries) {
          okValue(await repository.noteSet(entryId: e.id, weightKg: e.plannedWeightKg ?? 0, reps: 12, rpe: 8));
        }
      },
    );
    await phone.tapKey('save-workout');
    expect(find.byKey(const ValueKey('summary-facts')), findsOneWidget);
    expect(find.byKey(const ValueKey('summary-progress')), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  for (final (label, scale) in [('', 1.0), (', text × 1.6', 1.6)]) {
    testWidgets('E02-REQ-79.1 iPhone SE at 375 × 667$label, 8 exercises done: « Back to Today » in the fixed bar', (
      tester,
    ) async {
      await pumpEightSummary(tester, const Size(375, 667), scale);
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      expect(scroll.maxScrollExtent, greaterThan(0), reason: 'a long summary');
      expect(scroll.pixels, 0);
      final home = find.byKey(const ValueKey('back-home'));
      expect(home.hitTestable(), findsOneWidget);
      expect(
        find.ancestor(of: home, matching: find.byType(Scrollable)),
        findsNothing,
        reason: 'in the bar',
      );
      final rect = tester.getRect(home);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(667));
      expect(rect.height, 64);
    });
  }

  testWidgets(
    'E02-REQ-78.1 at 320 × 568, text × 1.6: « Going up » stacks the increase under the name, nothing clipped',
    (tester) async {
      await pumpEightSummary(tester, const Size(320, 568), 1.6);
      final card = tester.getRect(find.byKey(const ValueKey('summary-progress')));
      final rows = find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('progress:'),
      );
      expect(rows, findsWidgets);
      for (final row in rows.evaluate()) {
        final texts = find.descendant(of: find.byWidget(row.widget), matching: find.byType(Text));
        expect(texts, findsNWidgets(2));
        final name = tester.getRect(texts.first), increase = tester.getRect(texts.last);
        expect(increase.top, greaterThanOrEqualTo(name.bottom), reason: 'under the name');
        for (final r in [name, increase]) {
          expect(r.left, greaterThanOrEqualTo(card.left));
          expect(r.right, lessThanOrEqualTo(card.right));
        }
        // Le nom garde la largeur de la carte, la hausse tient entière.
        expect(name.width, greaterThan(card.width / 2));
        final label = tester.widget<Text>(texts.last);
        final painter = TextPainter(
          text: TextSpan(text: label.data, style: label.style),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(tester.element(texts.last)),
        )..layout();
        expect(increase.width, greaterThanOrEqualTo(painter.width - 0.5), reason: '${label.data}');
      }
      expect(tester.takeException(), isNull);
    },
  );

  // ——— L'écran de série au strict nécessaire (E02-REQ-64 à 67, 45.2)

  /// Les éléments de la série (E02-REQ-64.1). Règle de comptage : un élément est un contrôle tel qu'on le voit ; une
  /// rangée − valeur + compte une fois, l'effort segmenté une fois, une tuile une fois, un bouton une fois. On compte
  /// chaque enfant direct du contenu qui porte une cible touchable à l'écran, plus l'action de la barre. L'en-tête fixe
  /// (« Finish », « ⋯ ») et la rangée ‹ n / N › sont le cadre de la Séance, le même au repos et pendant un chrono : ils
  /// ne comptent pas, comme dans la maquette de l'audit (✕ ⋯ en haut, 6 dessous). Charge, reps et effort, fixés sous
  /// le contenu (E02-REQ-71), comptent chacun une fois, comme les enfants du contenu.
  List<String> setElements(WidgetTester tester) {
    bool isTarget(Widget w) => switch (w) {
      InkWell(:final onTap) => onTap != null,
      ButtonStyleButton(:final onPressed) => onPressed != null,
      IconButton(:final onPressed) => onPressed != null,
      _ => false,
    };
    // Le contenu : le premier qui défile ; le bloc fixé a le sien, inerte tant qu'il tient.
    final scroll = find
        .descendant(of: find.byKey(const ValueKey('exercise-zone')), matching: find.byType(SingleChildScrollView))
        .first;
    final content = tester.widget<Column>(find.descendant(of: scroll, matching: find.byType(Column)).first);
    final controls = tester.widget<Column>(find.byKey(const ValueKey('set-controls')));
    expect(find.descendant(of: scroll, matching: find.byKey(const ValueKey('set-controls'))), findsNothing);
    return [
      for (final child in [...content.children, ...controls.children])
        if (find
            .descendant(of: find.byWidget(child), matching: find.byWidgetPredicate(isTarget))
            .hitTestable()
            .evaluate()
            .isNotEmpty)
          '${child.key ?? child.runtimeType}',
      if (find.byKey(const ValueKey('note-set')).hitTestable().evaluate().isNotEmpty) 'note-set',
    ];
  }

  testWidgets('E02-REQ-64.1, 45.2 at 393 × 852, set 2 with photos: six elements, no star nor Replace beside the name', (
    tester,
  ) async {
    final phone = await pumpApp(
      tester,
      upperId,
      size: const Size(393, 852),
      padding: const FakeViewPadding(top: 59 * 3, bottom: 34 * 3),
    );
    expect(setElements(tester), hasLength(5), reason: 'set 1: no set before');
    await phone.doSet();
    expect(find.byKey(const ValueKey('previous-set')), findsOneWidget);
    final elements = setElements(tester);
    expect(elements, hasLength(lessThanOrEqualTo(6)));
    expect(elements, hasLength(6), reason: 'movement, set before, load, reps, effort, Set done: $elements');
    for (final key in ['favorite', 'replace']) {
      expect(find.byKey(ValueKey(key)), findsNothing, reason: key);
    }
    expect(find.byWidgetPredicate((w) => w is FluideIcon && w.icon == FluideIcons.star), findsNothing);
    expect(find.byKey(const ValueKey('workout-menu')).hitTestable(), findsOneWidget);
  });

  for (final set in [1, 2]) {
    testWidgets('E02-REQ-64.2 at 393 × 852, set $set: the load is the tallest thing on screen', (tester) async {
      final phone = await pumpApp(
        tester,
        upperId,
        size: const Size(393, 852),
        padding: const FakeViewPadding(top: 59 * 3, bottom: 34 * 3),
      );
      if (set == 2) await phone.doSet();
      expect(
        find.byKey(ValueKey(set == 1 ? 'inline-photo:$benchPhoto-0.jpg' : 'move-thumb:$benchPhoto-0.jpg')),
        findsOneWidget,
      );
      final mainValue = find.byKey(const ValueKey('main-value'));
      final load = tester.getSize(find.descendant(of: mainValue, matching: find.byType(RichText))).height;
      // 104 depuis que charge et reps sont sous le pouce (E02-REQ-71) : toujours le plus haut.
      expect(load, 104);
      final inLoad = find.descendant(of: mainValue, matching: find.byType(RichText)).evaluate().toSet();
      for (final e in [...find.byType(RichText).evaluate(), ...find.byType(Image).evaluate()]) {
        if (inLoad.contains(e)) continue;
        expect(e.size!.height, lessThan(load), reason: '${e.widget}');
      }
    });
  }

  testWidgets(
    'E02-REQ-65.1 exercise 2 / 5, set 1 / 3, scrolled to the end: rank and name stay put, out of the scroll',
    (tester) async {
      final phone = await pumpApp(
        tester,
        layoutId,
        size: const Size(320, 568),
        padding: const FakeViewPadding(top: 20 * 3),
        textScale: 1.6,
      );
      await phone.next();
      final rank = find.byKey(const ValueKey('set-label')), title = find.byType(WorkoutTitle);
      expect(find.text('EXERCISE 2 / 5 · SET 1 / 3 · 8–12 REPS'), findsOneWidget);
      for (final fixed in [rank, title]) {
        expect(find.ancestor(of: fixed, matching: find.byType(Scrollable)), findsNothing);
      }
      final before = (tester.getRect(rank), tester.getRect(title));
      // Texte agrandi : charge, reps et effort rejoignent le contenu qui défile, rien ne déborde (E02-REQ-71.3).
      expect(
        find.ancestor(of: find.byKey(const ValueKey('set-controls')), matching: find.byType(Scrollable)),
        findsOneWidget,
      );
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      expect(scroll.maxScrollExtent, greaterThan(0));
      scroll.jumpTo(scroll.maxScrollExtent);
      await phone.settle();
      expect(scroll.pixels, scroll.maxScrollExtent);
      expect((tester.getRect(rank), tester.getRect(title)), before);
      expect(rank.hitTestable(), findsOneWidget);
    },
  );

  // Le développé couché, sur une ligne, puis le nom le plus long de `layoutId`, sur trois lignes de 32.
  for (final (name, template, nexts, titleHeight) in [
    ('bench', upperId, 0, 40.0),
    ('longest name', layoutId, 3, 96.0),
  ]) {
    for (final set in [1, 2]) {
      testWidgets('iPhone SE at 375 × 667, $name, set $set: load, reps and effort to touch without scrolling', (
        tester,
      ) async {
        final phone = await pumpApp(
          tester,
          template,
          size: const Size(375, 667),
          padding: const FakeViewPadding(top: 60),
        );
        for (var i = 0; i < nexts; i++) {
          await phone.next();
        }
        expect(tester.getSize(find.byType(WorkoutTitle)).height, titleHeight);
        if (set == 2) await phone.doSet();
        expect(find.byKey(const ValueKey('previous-set')), set == 2 ? findsOneWidget : findsNothing);
        expect(tester.takeException(), isNull);
        final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
        expect(scroll.pixels, 0);
        for (final control in [
          find.byTooltip(En.lighter),
          find.byTooltip(En.heavier),
          find.byTooltip(En.fewerReps),
          find.byTooltip(En.moreReps),
          for (final rpe in [7, 8, 9, 10]) find.byKey(ValueKey('rpe:$rpe')),
        ]) {
          expect(control.hitTestable(), findsOneWidget, reason: '$control');
        }
        final setDone = find.byKey(const ValueKey('note-set'));
        expect(setDone.hitTestable(), findsOneWidget);
        expect(
          find.ancestor(of: setDone, matching: find.byType(Scrollable)),
          findsNothing,
          reason: 'in the bar',
        );
      });
    }
  }

  // ——— Charge et reps faits pour le pouce (E02-REQ-68 à 71)

  /// Les quatre ± de la série : charge et reps, ou reps et lest au poids du corps.
  final thumbButtons = [En.lighter, En.heavier, En.fewerReps, En.moreReps];

  for (final (name, nexts) in [('barbell', 0), ('bodyweight', 2)]) {
    testWidgets('E02-REQ-68.1 at 393 × 852, $name: the four ± are at least 64 × 64', (tester) async {
      final phone = await pumpApp(
        tester,
        upperId,
        size: const Size(393, 852),
        padding: const FakeViewPadding(top: 59 * 3, bottom: 34 * 3),
      );
      for (var i = 0; i < nexts; i++) {
        await phone.next();
      }
      for (final tooltip in thumbButtons) {
        final size = tester.getSize(find.byTooltip(tooltip));
        expect(size.width, greaterThanOrEqualTo(64), reason: tooltip);
        expect(size.height, greaterThanOrEqualTo(64), reason: tooltip);
      }
    });
  }

  for (final set in [1, 2]) {
    testWidgets('E02-REQ-71.1, 71.2 at 393 × 852, set $set: load, reps and their ± in the lower half, ± on the right', (
      tester,
    ) async {
      const size = Size(393, 852);
      final phone = await pumpApp(
        tester,
        upperId,
        size: size,
        padding: const FakeViewPadding(top: 59 * 3, bottom: 34 * 3),
      );
      if (set == 2) await phone.doSet();
      expect(tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels, 0);
      for (final value in ['main-value', 'second-value']) {
        final finder = find.byKey(ValueKey(value));
        expect(finder.hitTestable(), findsOneWidget, reason: value);
        expect(tester.getRect(finder).top, greaterThanOrEqualTo(size.height / 2), reason: value);
      }
      for (final tooltip in thumbButtons) {
        final finder = find.byTooltip(tooltip);
        expect(finder.hitTestable(), findsOneWidget, reason: tooltip);
        expect(tester.getRect(finder).top, greaterThanOrEqualTo(size.height / 2), reason: tooltip);
        expect(tester.getCenter(finder).dx, greaterThan(size.width / 2), reason: tooltip);
      }
    });
  }

  // Le nom le plus long de `layoutId` (trois lignes de 32), un superset, puis le nom le plus long dans un triset.
  for (final (name, template, act) in <(String, String, Future<void> Function(_Phone))>[
    (
      'longest name',
      layoutId,
      (p) async {
        for (var i = 0; i < 3; i++) {
          await p.next();
        }
      },
    ),
    ('superset', layoutSupersetId, (p) => p.doSet()),
    (
      'longest name in a triset',
      layoutTrisetId,
      (p) async {
        await p.doSet();
        await p.doSet();
      },
    ),
  ]) {
    testWidgets('E02-REQ-71.3 iPhone SE at 375 × 667, no home bar, $name: load, reps and the four ± whole, '
        'above the pager, without scrolling', (tester) async {
      final phone = await pumpApp(
        tester,
        template,
        size: const Size(375, 667),
        padding: const FakeViewPadding(top: 60),
      );
      await act(phone);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(WorkoutTitle)).height, name.startsWith('longest') ? 96 : 40);
      final controls = find.byKey(const ValueKey('set-controls'));
      expect(
        find.descendant(of: find.byType(Scrollable).first, matching: controls),
        findsNothing,
        reason: 'pinned',
      );
      expect(tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels, 0);
      final pagerTop = tester.getRect(find.byKey(const ValueKey('exercise-pager'))).top;
      for (final finder in [
        find.byKey(const ValueKey('main-value')),
        find.byKey(const ValueKey('second-value')),
        for (final tooltip in thumbButtons) find.byTooltip(tooltip),
      ]) {
        expect(finder.hitTestable(), findsOneWidget, reason: '$finder');
        expect(tester.getRect(finder).bottom, lessThanOrEqualTo(pagerTop), reason: '$finder');
      }
      expect(find.byKey(const ValueKey('note-set')).hitTestable(), findsOneWidget);
    });
  }

  // Au poids du corps avec un lest qui s'écrit long, puis le texte agrandi juste sous le seuil des colonnes : le bloc
  // reste fixé, rien ne déborde.
  for (final (name, nexts, scale) in [('bodyweight with 12.5 kg added', 2, 1.0), ('bench at text × 1.3', 0, 1.3)]) {
    testWidgets('E02-REQ-71.3 iPhone SE at 375 × 667, no home bar, $name: the block pinned, the four ± to touch', (
      tester,
    ) async {
      final phone = await pumpApp(
        tester,
        upperId,
        size: const Size(375, 667),
        padding: const FakeViewPadding(top: 20 * 3),
        textScale: scale,
      );
      for (var i = 0; i < nexts; i++) {
        await phone.next();
      }
      if (nexts > 0) {
        for (var i = 0; i < 5; i++) {
          await phone.tap(find.byTooltip(En.heavier));
        }
        expect(
          find.descendant(of: find.byKey(const ValueKey('second-value')), matching: find.text('12.5')),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
      final controls = find.byKey(const ValueKey('set-controls'));
      expect(controls, findsOneWidget);
      expect(
        find.descendant(of: find.byType(Scrollable).first, matching: controls),
        findsNothing,
        reason: 'pinned',
      );
      for (final tooltip in thumbButtons) {
        expect(find.byTooltip(tooltip).hitTestable(), findsOneWidget, reason: tooltip);
      }
    });
  }

  // ——— La barre d'action ne bouge plus (E02-REQ-58)

  for (final (label, size, padding) in [
    ('375 × 667, no home bar', const Size(375, 667), const FakeViewPadding(top: 20 * 3)),
    ('393 × 852, home bar', const Size(393, 852), const FakeViewPadding(top: 59 * 3, bottom: 34 * 3)),
  ]) {
    testWidgets('E02-REQ-58.1, 58.3 at $label, a long name: « Set done » in the lower 15 %, no scrolling', (
      tester,
    ) async {
      await pumpApp(tester, upperId, size: size, padding: padding);
      expect(tester.takeException(), isNull);
      // Sans l'étoile à côté, le nom tient sur une ligne de 40.
      expect(tester.getSize(find.text('BARBELL BENCH PRESS')).height, 40);
      // Ni scrollUntilVisible ni ensureVisible : le bouton est touchable tel que l'écran s'ouvre.
      final setDone = find.byKey(const ValueKey('note-set'));
      expect(setDone.hitTestable(), findsOneWidget);
      expect(tester.getCenter(setDone).dy, greaterThan(size.height * 0.85));
      await tester.tap(setDone);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      final startSet = find.byKey(const ValueKey('start-set'));
      expect(startSet.hitTestable(), findsOneWidget);
      expect(tester.getCenter(startSet).dy, greaterThan(size.height * 0.85));
    });
  }

  // ——— Le repos montre la série suivante (E02-REQ-62, 63)

  for (final (label, size, padding) in [
    ('375 × 667, no home bar', const Size(375, 667), const FakeViewPadding(top: 20 * 3)),
    ('393 × 852, home bar', const Size(393, 852), const FakeViewPadding(top: 59 * 3, bottom: 34 * 3)),
  ]) {
    testWidgets('E02-REQ-62.1, 63.1, 63.2 rest at $label, a name on two lines: « Up next » whole without scrolling, '
        'exits at the top, « Start set » in the bar', (tester) async {
      // Comme dans le catalogue livré, le développé couché a ses photos (`benchPhoto`) : « Movement » s'affiche au repos.
      final phone = await pumpApp(tester, upperId, size: size, padding: padding);
      await phone.tap(find.byTooltip(En.heavier));
      // Ni scrollUntilVisible ni ensureVisible : l'écran du repos tel qu'il s'ouvre.
      await tester.tap(find.byKey(const ValueKey('note-set')));
      await phone.settle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('rest-clock')), findsOneWidget);
      // L'étoile reste à côté du nom au repos : deux lignes de 40, une de 32 sur un écran court.
      expect(tester.getSize(find.text('BARBELL BENCH PRESS')).height, size.height < 720 ? 32 : 80);

      // 62.1 : la carte entière, sous le chrono, au-dessus de la barre.
      final card = find.byKey(const ValueKey('next-set'));
      final scrollable = find.byType(Scrollable).first;
      expect(tester.state<ScrollableState>(scrollable).position.pixels, 0);
      expect(card.hitTestable(), findsOneWidget);
      expect(find.text('62.5 KG × 10').hitTestable(), findsOneWidget);
      final cardRect = tester.getRect(card), contentRect = tester.getRect(scrollable);
      expect(cardRect.top, greaterThanOrEqualTo(tester.getRect(find.byKey(const ValueKey('rest-clock'))).bottom));
      expect(cardRect.bottom, lessThanOrEqualTo(contentRect.bottom), reason: 'the whole card above the bar');
      // « Movement » de l'exercice qui vient, sous la carte : il ne la repousse plus sous la barre.
      final movement = find.byKey(const ValueKey('movement'));
      expect(movement, findsOneWidget);
      expect(tester.getRect(movement).top, greaterThanOrEqualTo(cardRect.bottom));

      // 63.1 : « Finish » et toute sortie hors du tiers bas.
      final finish = find.byKey(const ValueKey('finish'));
      expect(finish.hitTestable(), findsOneWidget);
      final exits = [...find.byType(OutlineActionButton).evaluate(), ...find.byType(FlatActionButton).evaluate()];
      expect(exits, isNotEmpty);
      for (final exit in exits) {
        expect(
          tester.getCenter(find.byWidget(exit.widget)).dy,
          lessThan(size.height * 2 / 3),
          reason: '${exit.widget}',
        );
      }

      // 63.2 : « Start set » dans la barre fixe, hors du contenu qui défile, centre dans les 15 % du bas.
      final startSet = find.byKey(const ValueKey('start-set'));
      expect(startSet.hitTestable(), findsOneWidget);
      expect(find.ancestor(of: startSet, matching: find.byType(Scrollable)), findsNothing);
      expect(tester.getCenter(startSet).dy, greaterThan(size.height * 0.85));
    });
  }

  group('E02-REQ-58.2 the main action at the same place', () {
    // À 390 × 844, barre d'accueil de 34 : la barre de 64 posée 34 au-dessus du bas, au milieu de la largeur.
    const center = Offset(390 / 2, 844 - 34 - 64 / 2);
    void expectAtCenter(WidgetTester tester, String key, String screen) {
      final action = find.byKey(ValueKey(key));
      expect(action.hitTestable(), findsOneWidget, reason: screen);
      expect(tester.getCenter(action), center, reason: screen);
    }

    testWidgets('set, rest, set of the last exercise, all done', (tester) async {
      final phone = await pumpApp(tester, upperId);
      expectAtCenter(tester, 'note-set', 'set');
      await phone.tapKey('note-set');
      expectAtCenter(tester, 'start-set', 'rest');
      await phone.tapKey('start-set');
      await phone.next();
      await phone.next();
      expect(find.textContaining('EXERCISE 3 / 3 · '), findsOneWidget);
      expectAtCenter(tester, 'note-set', 'set of the last exercise');
      for (var i = 0; i < 20 && find.byKey(const ValueKey('save-workout')).evaluate().isEmpty; i++) {
        await phone.doSet();
      }
      expectAtCenter(tester, 'save-workout', 'all done');
    });

    testWidgets('a clock before and running', (tester) async {
      final phone = await pumpApp(tester, fullBodyId);
      expectAtCenter(tester, 'note-set', 'set');
      await phone.next();
      expectAtCenter(tester, 'start-clock', 'interval before');
      await phone.tapKey('start-clock');
      expectAtCenter(tester, 'stop-clock', 'interval running');
    });
  });

  // ——— Tempo lent (E05-REQ-20.1, maquette 12.2)

  group('E05-REQ-20.1 slow tempo reminder', () {
    /// Le développé couché de la séance en cours passe en tempo lent, comme le lancement l'écrit au lieu du jour.
    Future<void> benchInTempo() => db.customStatement(
      'UPDATE session_entries SET is_tempo = 1, reps_min = 15, reps_max = 20, planned_reps = 15, planned_weight_kg = 5 '
      'WHERE position = 0',
    );
    final pill = find.byKey(const ValueKey('tempo-reminder'));

    for (final (label, size, padding) in [
      ('390 × 844', const Size(390, 844), const FakeViewPadding(top: 47 * 3, bottom: 34 * 3)),
      ('iPhone SE at 375 × 667', const Size(375, 667), const FakeViewPadding(top: 60)),
    ]) {
      testWidgets('$label: the orange pill between the load and the reps, everything to touch without scrolling', (
        tester,
      ) async {
        final phone = await pumpApp(tester, upperId, size: size, padding: padding, started: (_) => benchInTempo());
        expect(tester.takeException(), isNull);
        expect(find.text('EXERCISE 1 / 3 · SET 1 / 3 · 15–20 REPS'), findsOneWidget);
        expect(pill.hitTestable(), findsOneWidget);
        expect(find.descendant(of: pill, matching: find.text('3 S DOWN')), findsOneWidget);
        expect(find.descendant(of: pill, matching: find.text('on every rep')), findsOneWidget);
        expect(find.descendant(of: pill, matching: find.byType(FluideIcon)), findsOneWidget);
        final load = tester.getRect(find.byKey(const ValueKey('load-row')));
        final reps = tester.getRect(find.byKey(const ValueKey('second-value'))), box = tester.getRect(pill);
        expect((box.height, box.width), (40, load.width));
        expect((box.top - load.bottom, reps.top - box.bottom), (8, 8));
        expect(find.descendant(of: find.byKey(const ValueKey('second-value')), matching: find.text('15')), findsOne);
        final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
        expect(scroll.pixels, 0);
        for (final control in [
          find.byTooltip(En.lighter),
          find.byTooltip(En.heavier),
          find.byTooltip(En.fewerReps),
          find.byTooltip(En.moreReps),
          for (final rpe in [7, 8, 9, 10]) find.byKey(ValueKey('rpe:$rpe')),
          find.byKey(const ValueKey('note-set')),
        ]) {
          expect(control.hitTestable(), findsOneWidget, reason: '$control');
        }
        expect(
          find.descendant(of: find.byType(Scrollable).first, matching: pill),
          findsNothing,
          reason: 'pinned',
        );
        await phone.doSet();
        expect(pill.hitTestable(), findsOneWidget, reason: 'set 2, with the reminder of set 1');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('never on the rest screen, nor on an exercise without tempo', (tester) async {
      final phone = await pumpApp(tester, upperId, started: (_) => benchInTempo());
      expect(pill, findsOneWidget);
      await phone.tapKey('note-set');
      expect(find.byKey(const ValueKey('start-set')), findsOneWidget);
      expect(pill, findsNothing);
      await phone.tapKey('start-set');
      expect(pill, findsOneWidget);
      await phone.next();
      expect(find.textContaining('EXERCISE 2 / 3 · '), findsOneWidget);
      expect(pill, findsNothing);
    });

    testWidgets('320 × 568, text × 1.6: the pill doesn\'t overflow', (tester) async {
      await pumpApp(
        tester,
        upperId,
        size: const Size(320, 568),
        padding: const FakeViewPadding(top: 20 * 3),
        textScale: 1.6,
        started: (_) => benchInTempo(),
      );
      expect(tester.takeException(), isNull);
      expect(pill, findsOneWidget);
    });
  });
}
