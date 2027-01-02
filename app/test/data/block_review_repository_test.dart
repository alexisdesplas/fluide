// Le bilan de bloc lu dans la base (E06, story 3), les décisions et leur entrée dans les séances types. Bloc du
// 12 octobre 2026, deload le 9 novembre, bloc suivant le 16.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/block_review.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/repositories/block_review_repository.dart';
import 'package:fluide/data/repositories/focus_repository.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/block_review_fixtures.dart';
import '../fixtures/onboarding.dart' show adoptionFor;
import '../fixtures/progress_fixtures.dart';
import '../fixtures/week_fixtures.dart' show squat;
import '../fixtures/workout_fixtures.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late ProgramRepository programs;
  late ProgressRepository progress;
  late BlockRepository blocks;
  late BlockReviewRepository reviews;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(reviewDay);
    programs = ProgramRepository(db, catalogue);
    progress = ProgressRepository(db, catalogue, WeekRepository(db, catalogue, now: clock.now), now: clock.now);
    blocks = BlockRepository(db, catalogue, now: clock.now);
    reviews = BlockReviewRepository(db, catalogue, programs, progress, now: clock.now);
  });
  tearDown(() => db.close());

  Future<BlockReview> load() async => okValue<BlockReview?>(await reviews.load())!;
  Future<bool> isDue() async => okValue(await reviews.isDue());
  Future<Map<String, int?>> templateSets([AppDatabase? of]) async => {
    for (final i in await (of ?? db).select((of ?? db).templateItems).get()) i.id: i.sets,
  };
  Future<List<(String, int, int, bool)>> stored() async => [
    for (final a in await db.select(db.blockAdjustments).get()) (a.templateItemId, a.setsFrom, a.setsTo, a.isAccepted),
  ];

  Future<DroppedAdjustments?> dropped() async => okValue(await reviews.watchDropped().first);
  Future<List<String>> droppedItems() async => [
    for (final a in await db.select(db.blockAdjustments).get())
      if (a.droppedAt != null) a.templateItemId,
  ];

  /// « muscle semaines : exercice de>à » de chaque proposition.
  List<String> proposed(BlockReview review) => [
    for (final a in review.adjustments)
      for (final l in a.lines) '${a.muscle.key} ${a.weeks} : ${l.templateName} ${l.itemId} ${l.setsFrom}>${l.setsTo}',
  ];

  const whole = {reviewBenchItem: 3, reviewLateralItem: 3, reviewRowItem: 3, reviewCalfItem: 3};

  group('E06-REQ-18.1 when it opens', () {
    test('on the first Monday of the deload, once', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db);
      clock.current = DateTime(2026, 11, 8, 23, 59);
      expect(await isDue(), isFalse, reason: 'dimanche de la semaine 4');
      expect(okValue(await reviews.load()), isNull);
      clock.current = DateTime(2026, 11, 9);
      expect(await isDue(), isTrue);
      final review = await load();
      okValue(await reviews.markOpened(review));
      clock.current = DateTime(2026, 11, 11);
      okValue(await reviews.markOpened(review));
      expect(await isDue(), isFalse);
      expect(
        (await db.select(db.blockReviews).getSingle()).openedAt,
        DateTime(2026, 11, 9).millisecondsSinceEpoch,
        reason: 'garde sa première date',
      );
      expect((await load()).weeks, hasLength(4), reason: 'se rouvre jusqu\'au dimanche');
      clock.current = nextBlockDay;
      expect(await isDue(), isFalse);
      expect(okValue(await reviews.load()), isNull);
    });

    test('the next block, never recorded, has its own review', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db);
      await markReviewOpened(db, reviewStart);
      clock.current = DateTime(2026, 12, 14, 8);
      expect(await isDue(), isTrue);
      expect((await load()).block.start, DateTime(2026, 11, 16));
    });

    test('without an active program, never', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db);
      await db.update(db.programs).write(const ProgramsCompanion(isActive: Value(false)));
      expect(await isDue(), isFalse);
    });

    test('E06-REQ-30 a deload brought forward to week 1: no finished week, no review', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db, deload: reviewStart);
      clock.current = DateTime(2026, 10, 14, 8);
      expect(await isDue(), isFalse);
      expect(okValue(await reviews.load()), isNull);
    });

    test('E06-REQ-30 a deload brought forward to week 3: weeks 1 and 2 only', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db, deload: '2026-10-26');
      clock.current = DateTime(2026, 10, 28, 8);
      expect(await isDue(), isTrue);
      final review = await load();
      expect([for (final w in review.weeks) w.week], [1, 2]);
      expect(review.completeWeeks, 2);
      expect(review.averageGoal, closeTo(0.85, 1e-9));
    });

    test('an unreadable base is an error, never wrong figures', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db);
      await db.customStatement('DROP TABLE block_adjustments');
      expect(await reviews.load(), isA<Error<BlockReview?>>());
    });
  });

  group('measures', () {
    test('E06-REQ-19.1, 20.1, 24.1 four weeks logged, 85% on average, 78% at the start', () async {
      await seedReviewProgram(db);
      await seedPwaHistory(db);
      await seedReviewedBlock(db);
      final review = await load();
      expect((review.completeWeeks, review.weeks.length), (4, 4));
      expect(review.averageGoal, closeTo(0.85, 1e-9));
      expect(review.startingGoal, closeTo(0.78, 1e-9));
      expect(review.startingLiftsUp, 1, reason: 'le développé est monté, le rowing n\'y est pas');
    });

    test('E06-REQ-24.1, story 6.5 a past block taken over from the PWA keeps the start on the PWA weeks', () async {
      await seedReviewProgram(db);
      await seedPwaHistory(db);
      await seedReviewedBlock(db);
      // Le bloc de la PWA du 10/08, deload le 7/09, devient le premier bloc de la base : il ne déplace pas le départ.
      await db
          .into(db.blocks)
          .insert(BlocksCompanion.insert(startWeek: '2026-08-10', deloadWeek: const Value('2026-09-07')));
      expect((await load()).startingGoal, closeTo(0.78, 1e-9));
    });

    test('E06-REQ-24.1 the targets in use can change: the start stays on the original ones', () async {
      await seedReviewProgram(db);
      await seedPwaHistory(db);
      await seedReviewedBlock(db);
      await db.update(db.muscleSettings).write(const MuscleSettingsCompanion(targetSets: Value(40)));
      expect((await load()).startingGoal, closeTo(0.78, 1e-9));
    });

    test('E06-REQ-24.1 no original targets, or no PWA week: no starting point', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db);
      await db
          .into(db.originalMuscleTargets)
          .insert(OriginalMuscleTargetsCompanion.insert(muscle: Muscle.chest, targetSets: 25));
      final fresh = await load();
      expect((fresh.startingGoal, fresh.startingLiftsUp), (null, null));
      await db.delete(db.originalMuscleTargets).go();
      await seedPwaHistory(db, hasOriginalTargets: false);
      expect((await load()).startingGoal, isNull);
    });

    test('OKR-4 the start leaves out the PWA sets done with another equipment, as Progress does', () async {
      await seedReviewProgram(db);
      await seedPwaHistory(db);
      await seedReviewedBlock(db);
      // Le rowing monte aussi pendant ces semaines, mais avec un haltère puis à la poulie.
      await insertLifts(db, DateTime(2026, 9, 17), const [
        DoneLift(row, [(20, 10)], equipment: Equipment.dumbbell),
      ]);
      await insertLifts(db, DateTime(2026, 10, 8), const [
        DoneLift(row, [(40, 10)]),
      ]);
      expect((await load()).startingLiftsUp, 1);
    });

    test('E06-REQ-20.1 two complete weeks out of four: the average still counts the four', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db, complete: const {1, 4});
      final review = await load();
      expect((review.completeWeeks, review.weeks.length), (2, 4));
      expect(review.averageGoal, closeTo(0.85, 1e-9));
    });

    test(
      'E06-REQ-21.1, 22.1, 23.1 the row went up, the bench did not; 70% as is; two sets at RPE 10 in week 3',
      () async {
        await seedReviewProgram(db);
        await seedReviewedBlock(db);
        final review = await load();
        expect([for (final l in review.focusLifts) (l.exerciseId, l.wentUpInBlock)], [(row, true), (bench, false)]);
        expect((review.canCompareLifts, review.focusLiftsUp), (true, 1));
        expect((review.weightAcceptance.accepted, review.weightAcceptance.proposed), (7, 10));
        expect([for (final w in review.weeks) w.rpe10Sets], [0, 0, 2, 0]);
      },
    );

    test('E06-REQ-21.2 the row at the same load, 8 then 11 reps: up in the review, the block rule kept', () async {
      await seedReviewProgram(db);
      await startBlock(db, reviewStart);
      await chooseFocus(db, row, 1);
      await insertLifts(db, DateTime(2026, 10, 12, 18), const [
        DoneLift(row, [(60, 8)]),
      ]);
      await insertLifts(db, DateTime(2026, 11, 2, 18), const [
        DoneLift(row, [(60, 11)]),
      ]);
      final review = await load();
      final lift = review.focusLifts.single;
      expect((lift.progress!.blockTrend, lift.wentUpInBlock), (LiftTrend.up, true));
      expect((review.canCompareLifts, review.focusLiftsUp), (true, 1));
      expect(okValue(await progress.load()).liftOf(row)!.wentUpInBlock, isTrue);
    });

    test('E06-REQ-21.1 a deload brought forward midweek, kept from before E06-REQ-77: the same lifts are up here and '
        'in Progress', () async {
      await seedReviewProgram(db);
      await startBlock(db, reviewStart, deload: '2026-10-26');
      await chooseFocus(db, bench, 1);
      await chooseFocus(db, row, 2);
      await chooseFocus(db, squat, 3);
      Future<void> trained(DateTime at, double benchKg, double rowKg, {bool isDeload = false}) => insertLifts(db, at, [
        DoneLift(bench, [(benchKg, 8)]),
        DoneLift(row, [(rowKg, 8)]),
        // Une charge plus légère avec plus de reps n'est pas montée.
        DoneLift(squat, [(at.day == 12 ? 80 : 70, at.day == 12 ? 8 : 12)]),
      ], isDeload: isDeload);
      await trained(DateTime(2026, 10, 12, 18), 60, 40);
      await trained(DateTime(2026, 10, 19, 18), 60, 40);
      // Semaine 3 : le développé monte le lundi, le deload avancé commence le mercredi, puis tout est allégé ou alourdi.
      await trained(DateTime(2026, 10, 26, 18), 62.5, 40);
      clock.current = DateTime(2026, 10, 28, 8);
      await trained(DateTime(2026, 10, 28, 18), 40, 50, isDeload: true);
      clock.current = DateTime(2026, 10, 29, 8);

      final review = await load();
      final overview = okValue(await progress.load());
      expect(
        [for (final l in review.focusLifts) (l.exerciseId, l.wentUpInBlock)],
        [(bench, true), (row, false), (squat, false)],
      );
      expect(
        [for (final l in overview.focusLifts) (l.exerciseId, l.wentUpInBlock)],
        [for (final l in review.focusLifts) (l.exerciseId, l.wentUpInBlock)],
      );
      expect(review.focusLiftsUp, overview.focusLifts.where((l) => l.wentUpInBlock).length);
      expect(
        review.focusLifts.first.progress!.blockLatest!.best.weightKg,
        62.5,
        reason: 'la séance d\'avant le deload',
      );
    });

    test('no focus lift, or a single week: nothing to compare; no proposed weight: no rate', () async {
      await seedReviewProgram(db);
      await startBlock(db, reviewStart, deload: '2026-10-19');
      clock.current = DateTime(2026, 10, 20);
      await insertLifts(db, DateTime(2026, 10, 13), const [
        DoneLift(bench, [(60, 8)]),
      ]);
      expect((await load()).canCompareLifts, isFalse);
      await chooseFocus(db, bench, 1);
      final review = await load();
      expect((review.focusLifts.length, review.canCompareLifts, review.weightAcceptance.rate), (1, false, null));
    });
  });

  group('E06-REQ-25.1, 26.1 adjustments', () {
    test('shoulders 3 then 2 sets short, every workout done: two more sets, and how long it takes', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db);
      final review = await load();
      expect(proposed(review), ['shoulders [2, 3] : Upper $reviewLateralItem 3>5']);
      final line = review.adjustments.single.lines.single;
      // 9 séries de 2 min 15 et 5 min d'échauffement : 25 min ; deux séries de plus : 30.
      expect((line.exerciseName, line.minutesBefore, line.minutesAfter), ('Dumbbell lateral raise', 25, 30));
      expect((review.adjustments.single.addedSets, review.adjustments.single.isAccepted), (2, null));
    });

    test('the same gap with a workout missed every week: none, the muscle is named', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db, complete: const {});
      final review = await load();
      expect(review.adjustments, isEmpty);
      expect(review.musclesWithMissedWorkouts, [Muscle.shoulders]);
    });

    test('no time left in the workout: reduced, then none', () async {
      await seedReviewProgram(db, minutes: 28);
      await seedReviewedBlock(db);
      expect(proposed(await load()), ['shoulders [2, 3] : Upper $reviewLateralItem 3>4']);
      await db.update(db.weekSettings).write(const WeekSettingsCompanion(minutesPerSession: Value(25)));
      final full = await load();
      expect(full.adjustments, isEmpty);
      expect(full.musclesWithoutRoom, [Muscle.shoulders]);
    });

    test('a week started with another program does not count', () async {
      await seedReviewProgram(db);
      await seedReviewedBlock(db);
      await db
          .update(db.programs)
          .write(ProgramsCompanion(createdAt: Value(DateTime(2026, 10, 20, 9).millisecondsSinceEpoch)));
      final review = await load();
      expect(review.adjustments, isEmpty, reason: 'semaine 2 commencée avant le programme');
      expect(review.musclesWithMissedWorkouts, isEmpty);
      expect(review.weeks, hasLength(4), reason: 'les mesures gardent toutes les semaines');
    });
  });

  group('E06-REQ-27.1, 28.1 decisions', () {
    const adjusted = [Muscle.shoulders, Muscle.calves];
    setUp(() async {
      await seedReviewProgram(db, calfTarget: 4);
      await seedReviewedBlock(db);
    });

    test('one accepted, one declined: nothing in the deload, on Monday only the accepted one, once', () async {
      final review = await load();
      expect(proposed(review), [
        'shoulders [2, 3] : Upper $reviewLateralItem 3>5',
        'calves [1, 2, 3, 4] : Legs $reviewCalfItem 3>4',
      ]);
      okValue(await reviews.saveDecisions(review, {Muscle.shoulders: true, Muscle.calves: false}));
      expect(await stored(), [(reviewLateralItem, 3, 5, true), (reviewCalfItem, 3, 4, false)]);
      clock.current = DateTime(2026, 11, 15, 23, 59);
      okValue(await blocks.ensureStarted());
      expect(await templateSets(), whole);

      clock.current = nextBlockDay;
      okValue(await blocks.ensureStarted());
      expect(await templateSets(), {...whole, reviewLateralItem: 5});
      expect(await dropped(), isNull, reason: 'ni ce qui est ajouté, ni ce qui est refusé');
      // Ramenées à 3 à la main ensuite : l'ajustement ne revient pas.
      await db.update(db.templateItems).write(const TemplateItemsCompanion(sets: Value(3)));
      okValue(await blocks.ensureStarted());
      expect(await templateSets(), whole);
    });

    test('a review opened again shows the choices, and only the last one counts on Monday', () async {
      okValue(await reviews.saveDecisions(await load(), {Muscle.shoulders: true, Muscle.calves: false}));
      final again = await load();
      expect([for (final a in again.adjustments) a.isAccepted], [true, false]);
      okValue(await reviews.saveDecisions(again, {Muscle.shoulders: false, Muscle.calves: true}));
      clock.current = nextBlockDay;
      okValue(await blocks.ensureStarted());
      expect(await templateSets(), {...whole, reviewCalfItem: 4});
    });

    test('a choice does not carry over to another proposal', () async {
      okValue(await reviews.saveDecisions(await load(), {Muscle.shoulders: true, Muscle.calves: true}));
      await db.update(db.weekSettings).write(const WeekSettingsCompanion(minutesPerSession: Value(28)));
      expect(
        [for (final a in (await load()).adjustments) (a.lines.single.setsTo, a.isAccepted)],
        [(4, null), (4, true)],
      );
    });

    test('a failed write leaves nothing behind, neither the old choices nor the program changed', () async {
      final review = await load();
      okValue(await reviews.saveDecisions(review, {Muscle.shoulders: true, Muscle.calves: false}));
      final before = await stored();
      // La seconde ligne échoue : la première ne doit pas rester.
      await db.customStatement(
        "CREATE TRIGGER broken BEFORE INSERT ON block_adjustments WHEN NEW.muscle = 'calves' "
        "BEGIN SELECT RAISE(ABORT, 'x'); END",
      );
      expect(await reviews.saveDecisions(review, {Muscle.shoulders: false, Muscle.calves: true}), isA<Error<void>>());
      expect(await stored(), before);
      expect(await templateSets(), whole);
    });

    test('an adjustment left undecided is refused', () async {
      expect(await reviews.saveDecisions(await load(), {Muscle.shoulders: true}), isA<Error<void>>());
      expect(await stored(), isEmpty);
    });

    test('Done after midnight on Sunday, screen left open: applied at once, still once', () async {
      final review = await load();
      clock.current = nextBlockDay;
      okValue(await reviews.saveDecisions(review, {Muscle.shoulders: true, Muscle.calves: false}));
      expect(await templateSets(), {...whole, reviewLateralItem: 5});
      okValue(await blocks.ensureStarted());
      expect(await templateSets(), {...whole, reviewLateralItem: 5});
    });

    group('E06-REQ-28.1 dropped if the program changed before Monday', () {
      Future<void> accept() async =>
          okValue(await reviews.saveDecisions(await load(), {Muscle.shoulders: true, Muscle.calves: true}));
      Future<void> monday() async {
        clock.current = nextBlockDay;
        okValue(await blocks.ensureStarted());
      }

      test('the exercise replaced', () async {
        await accept();
        okValue(await programs.replaceTemplateExercise(reviewLateralItem, 'elevation-laterale-a-la-machine'));
        await monday();
        expect(await templateSets(), {...whole, reviewCalfItem: 4});
        expect(await dropped(), DroppedAdjustments.some);
        // Remis en cours de bloc, l'accord ne vaut plus.
        okValue(await programs.replaceTemplateExercise(reviewLateralItem, lateralRaise));
        await monday();
        expect(await templateSets(), {...whole, reviewCalfItem: 4});
      });

      test('E07-REQ-28.1 the exercise kept as an EMOM: no sets written on it', () async {
        await accept();
        await (db.update(db.templateItems)..where((i) => i.id.equals(reviewLateralItem))).write(
          const TemplateItemsCompanion(
            format: Value(ExerciseFormat.emom),
            sets: Value(null),
            rounds: Value(9),
            everySeconds: Value(60),
          ),
        );
        await monday();
        final item = await (db.select(db.templateItems)..where((i) => i.id.equals(reviewLateralItem))).getSingle();
        expect([item.format, item.sets, item.rounds], [ExerciseFormat.emom, null, 9]);
        expect(await droppedItems(), [reviewLateralItem]);
        expect(await dropped(), DroppedAdjustments.some);
      });

      test('its sets changed', () async {
        await accept();
        await (db.update(
          db.templateItems,
        )..where((i) => i.id.equals(reviewLateralItem))).write(const TemplateItemsCompanion(sets: Value(4)));
        await monday();
        expect(await templateSets(), {...whole, reviewLateralItem: 4, reviewCalfItem: 4});
        expect(await dropped(), DroppedAdjustments.some);
      });

      test('the program generated again: neither the old one nor the new one changes', () async {
        await accept();
        okValue(await programs.adoptProgram(adoptionFor(catalogue, now: clock.current)));
        final before = await templateSets();
        await monday();
        expect(await templateSets(), before);
        expect(await dropped(), DroppedAdjustments.all);
      });

      test('nothing said before Monday; said until it is seen, even weeks later, then never again', () async {
        await accept();
        okValue(await programs.replaceTemplateExercise(reviewLateralItem, 'elevation-laterale-a-la-machine'));
        clock.current = DateTime(2026, 11, 15, 23, 59);
        okValue(await blocks.ensureStarted());
        expect(await dropped(), isNull);
        clock.current = DateTime(2026, 12, 2);
        for (var opening = 0; opening < 2; opening++) {
          okValue(await blocks.ensureStarted());
          expect(await dropped(), DroppedAdjustments.some);
        }
        okValue(await reviews.markDroppedSeen());
        expect(await dropped(), isNull);
        expect((await stored()).map((a) => a.$1), [reviewCalfItem], reason: 'ce qui est ajouté reste noté');
        okValue(await blocks.ensureStarted());
        expect(await dropped(), isNull);
        expect(await templateSets(), {...whole, reviewCalfItem: 4});
      });

      test('one accepted and dropped, the other refused: none was added', () async {
        okValue(await reviews.saveDecisions(await load(), {Muscle.shoulders: true, Muscle.calves: false}));
        okValue(await programs.replaceTemplateExercise(reviewLateralItem, 'elevation-laterale-a-la-machine'));
        await monday();
        expect(await dropped(), DroppedAdjustments.all);
      });

      test('AD-12 a backup made before it was seen still says it once restored', () async {
        await accept();
        okValue(await programs.replaceTemplateExercise(reviewLateralItem, 'elevation-laterale-a-la-machine'));
        await monday();
        final backup = okValue(await ImportRepository(db, catalogue, now: clock.now).exportBackup());
        final other = AppDatabase(NativeDatabase.memory());
        addTearDown(other.close);
        final restoring = ImportRepository(other, catalogue, now: clock.now);
        okValue(await restoring.replaceWith(okValue(restoring.readFile(backup))));
        final restored = reviewRepository(other, catalogue, now: clock.now);
        expect(okValue(await restored.watchDropped().first), DroppedAdjustments.some);
      });

      group('E06-REQ-26.1 its workout filled up since', () {
        Future<void> focus(String exercise) async =>
            okValue(await FocusRepository(db, catalogue, now: clock.now).choose(exercise));
        Future<Map<String, int?>> knownSets() async => {
          for (final MapEntry(:key, :value) in (await templateSets()).entries)
            if (whole.containsKey(key)) key: value,
        };
        Future<void> setMinutes(int? minutes) async => minutes == null
            ? await db.delete(db.weekSettings).go()
            : await db.update(db.weekSettings).write(WeekSettingsCompanion(minutesPerSession: Value(minutes)));

        test('a focus lift that leaves room: still applied', () async {
          await accept();
          await focus('elevation-laterale-a-la-machine');
          await monday();
          expect(await knownSets(), {...whole, reviewLateralItem: 5, reviewCalfItem: 4});
        });

        test('focus lifts that would bring the muscle to 11 sets: dropped, the other workout still changes', () async {
          await accept();
          await focus('elevation-laterale-a-la-machine');
          await focus('elevation-laterale-a-la-poulie');
          await monday();
          expect(await knownSets(), {...whole, reviewCalfItem: 4});
          expect(await droppedItems(), [reviewLateralItem], reason: 'abandonné pour de bon');
          expect(await dropped(), DroppedAdjustments.some);
        });

        for (final hasTime in [true, false]) {
          test(
            'a focus lift that takes the time per workout, ${hasTime ? 'set: dropped' : 'not set: applied'}',
            () async {
              // 30 min avec les deux séries acceptées ; 3 séries de plus avec le mouvement choisi.
              await setMinutes(31);
              await accept();
              await focus('elevation-laterale-a-la-machine');
              if (!hasTime) await setMinutes(null);
              await monday();
              expect(await knownSets(), {...whole, reviewLateralItem: hasTime ? 3 : 5, reviewCalfItem: 4});
              expect(await dropped(), hasTime ? DroppedAdjustments.some : null);
            },
          );
        }

        test('two adjustments in one workout: the second counts the first', () async {
          await setMinutes(31);
          await accept();
          await db
              .into(db.blockAdjustments)
              .insert(
                BlockAdjustmentsCompanion.insert(
                  startWeek: reviewStart,
                  templateItemId: reviewBenchItem,
                  exerciseId: bench,
                  muscle: Muscle.chest,
                  setsFrom: 3,
                  setsTo: 5,
                  isAccepted: true,
                  appliesOn: '2026-11-16',
                ),
              );
          await monday();
          final after = await templateSets();
          expect([after[reviewLateralItem], after[reviewBenchItem]], unorderedEquals([3, 5]));
        });
      });
    });

    group('E06-REQ-27.1 a review opened again, left without Done', () {
      /// Une autre cible d'épaules : 5 est toujours atteinte, 7 ne demande plus qu'une série.
      Future<void> reopenWithTarget(int target) async {
        await (db.update(db.muscleSettings)..where((m) => m.muscle.equalsValue(Muscle.shoulders))).write(
          MuscleSettingsCompanion(targetSets: Value(target)),
        );
        okValue(await reviews.markOpened(await load()));
        clock.current = nextBlockDay;
        okValue(await blocks.ensureStarted());
      }

      setUp(() async => okValue(await reviews.saveDecisions(await load(), {for (final m in adjusted) m: true})));

      test('the same proposals: the choices still apply on Monday', () async {
        await reopenWithTarget(8);
        expect(await templateSets(), {...whole, reviewLateralItem: 5, reviewCalfItem: 4});
      });

      test('no longer proposed: its choice is gone, the other one still applies', () async {
        await reopenWithTarget(5);
        expect(await templateSets(), {...whole, reviewCalfItem: 4});
      });

      test('another number of sets: its choice is gone, the other one still applies', () async {
        await reopenWithTarget(7);
        expect(await templateSets(), {...whole, reviewCalfItem: 4});
      });
    });

    test('AD-12 a backup made between Done and Monday, restored: the same adjustments, once', () async {
      okValue(await reviews.saveDecisions(await load(), {Muscle.shoulders: true, Muscle.calves: false}));
      final backup = okValue(await ImportRepository(db, catalogue, now: clock.now).exportBackup());
      for (final day in [DateTime(2026, 11, 12), DateTime(2026, 11, 18)]) {
        final other = AppDatabase(NativeDatabase.memory());
        addTearDown(other.close);
        clock.current = day;
        final restoring = ImportRepository(other, catalogue, now: clock.now);
        okValue(await restoring.replaceWith(okValue(restoring.readFile(backup))));
        final isDue = day.isAfter(nextBlockDay);
        expect(await templateSets(other), isDue ? {...whole, reviewLateralItem: 5} : whole);
        clock.current = DateTime(2026, 11, 19);
        for (var opening = 0; opening < 2; opening++) {
          okValue(await BlockRepository(other, catalogue, now: clock.now).ensureStarted());
          expect(await templateSets(other), {...whole, reviewLateralItem: 5});
        }
      }
    });

    test('E06-REQ-26.1 all accepted: ten sets of the muscle at most, and the time per workout, hold', () async {
      await db.update(db.weekSettings).write(const WeekSettingsCompanion(minutesPerSession: Value(28)));
      final review = await load();
      okValue(await reviews.saveDecisions(review, {for (final a in review.adjustments) a.muscle: true}));
      clock.current = nextBlockDay;
      okValue(await blocks.ensureStarted());
      final after = okValue<ProgramOverview?>(await programs.loadActiveProgram())!;
      expect(await templateSets(), isNot(whole));
      for (final template in after.templates) {
        expect(template.estimatedMinutes, lessThanOrEqualTo(28));
        for (final muscle in Muscle.tracked) {
          final sets = template.items.where((i) => i.muscle == muscle).fold(0, (sum, i) => sum + i.plannedSets);
          expect(sets, lessThanOrEqualTo(maxAdaptedSetsPerMuscle));
        }
      }
    });
  });
}
