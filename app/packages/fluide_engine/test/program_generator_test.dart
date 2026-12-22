// Génération du programme (E01-REQ-08, 12 ; E08-REQ-01.3), portée de la PWA, sur le catalogue livré.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

import 'support/catalogue.dart';

void main() {
  final catalogue = loadCatalogueOptions();
  final byId = {for (final e in catalogue) e.id: e};

  ProgramInput input(
    int sessions,
    int minutes,
    GlobalGoal goal, {
    Set<Muscle> strong = const {},
    Set<Muscle> weak = const {},
    Map<Muscle, TrainingGoal> goals = const {},
    List<ExerciseOption>? exercises,
  }) => ProgramInput(
    sessionsPerWeek: sessions,
    minutesPerSession: minutes,
    muscles: musclesFor(goal, strong: strong, weak: weak, goals: goals),
    exercises: exercises ?? catalogue,
  );

  /// Ce qui doit tenir pour tout programme proposé.
  void expectWellFormed(GeneratedProgram p, ProgramInput i) {
    expect(p.sessions, hasLength(i.sessionsPerWeek));
    for (final s in p.sessions) {
      expect(s.estimatedMinutes, lessThanOrEqualTo(i.minutesPerSession), reason: '${s.kind} ${s.letter}');
      for (final it in s.items) {
        expect(byId[it.exerciseId]?.muscle, it.muscle, reason: 'exercice du catalogue, du bon muscle');
        expect(it.sets, inInclusiveRange(1, maxSetsPerExercise));
        expect(it.format, ExerciseFormat.series);
      }
    }
    for (final MapEntry(key: m, value: target) in p.targets.entries) {
      expect(p.planned[m], lessThanOrEqualTo(target), reason: m.key);
      expect(p.lowered.contains(m), p.planned[m]! < target, reason: m.key);
      final low = [target, statusRange(i.muscles[m]!.status).min].reduce((a, b) => a < b ? a : b);
      expect(p.belowRange.contains(m), p.planned[m]! < low, reason: m.key);
    }
    expect(p.planned, plannedVolume(p.sessions), reason: 'compté par le compteur de volume');
  }

  group('E08-REQ-01.3, E01-REQ-08.3 enough time (decision 1: 6 × 90 min)', () {
    test('muscle gain, no point: planned volume of every muscle equals its target', () {
      final i = input(6, 90, GlobalGoal.muscleGain);
      final p = generateProgram(i);
      expectWellFormed(p, i);
      expect(p.split, SplitKind.pushPullLegsTwice);
      for (final m in Muscle.tracked) {
        expect(p.planned[m], 16, reason: m.key);
      }
      expect(p.lowered, isEmpty);
      expect(p.belowRange, isEmpty);
    });

    test('muscle gain, strong calves and weak shoulders: 8 and 22, the others 16', () {
      final i = input(6, 90, GlobalGoal.muscleGain, strong: {Muscle.calves}, weak: {Muscle.shoulders});
      final p = generateProgram(i);
      expectWellFormed(p, i);
      expect(p.planned, {for (final m in Muscle.tracked) m: p.targets[m]});
      expect(p.planned[Muscle.calves], 8);
      expect(p.planned[Muscle.shoulders], 22);
    });
  });

  test(
    'E01-REQ-08.1, 08.2, 08.5 four sessions of 45 min: one program, 4 sessions within 45 min, catalogue exercises',
    () {
      final i = input(4, 45, GlobalGoal.muscleGain);
      final p = generateProgram(i);
      expectWellFormed(p, i);
      expect(p.split, SplitKind.upperLower);
      expect(
        [for (final s in p.sessions) (s.kind, s.letter)],
        [(SessionKind.upper, 'A'), (SessionKind.lower, 'A'), (SessionKind.upper, 'B'), (SessionKind.lower, 'B')],
      );
      expect([for (final s in p.sessions) s.weekday], [0, 1, 3, 4]);
      for (final s in p.sessions) {
        expect(s.items.map((it) => it.muscle).toSet(), everyElement(isIn(s.kind.muscles)));
      }
    },
  );

  group('E01-REQ-08.4, 12.1 short time', () {
    test('muscles go down toward the bottom of their range before any warning (4 × 75, weight loss)', () {
      final i = input(4, 75, GlobalGoal.weightLoss);
      final p = generateProgram(i);
      expectWellFormed(p, i);
      expect(p.lowered, isNotEmpty);
      expect(p.belowRange, isEmpty, reason: 'descendus, mais restés dans leur fourchette : rien à signaler');
    });

    test('2 × 30 min with 3 weak points: lowered, those still below named', () {
      final i = input(2, 30, GlobalGoal.muscleGain, weak: {Muscle.chest, Muscle.shoulders, Muscle.abs});
      final p = generateProgram(i);
      expectWellFormed(p, i);
      expect(p.split, SplitKind.fullBody);
      expect(p.lowered, isNotEmpty);
      expect(p.belowRange, containsAll([Muscle.chest, Muscle.shoulders, Muscle.abs]));
    });

    test('3 × 60 min, muscle gain, 1 strong and 1 weak point: a short week (decision 1)', () {
      final i = input(3, 60, GlobalGoal.muscleGain, strong: {Muscle.calves}, weak: {Muscle.shoulders});
      final p = generateProgram(i);
      expectWellFormed(p, i);
      expect(p.lowered, isNotEmpty);
      expect(p.belowRange, isNotEmpty);
      expect(p.belowRange, everyElement(isIn(p.lowered)));
      // Le point faible garde le plus de séries : il est coupé en dernier.
      expect(p.planned[Muscle.shoulders], p.planned.values.reduce((a, b) => a > b ? a : b));
    });
  });

  test('every week from 2 × 30 to 6 × 90, both goals: well formed', () {
    for (final goal in GlobalGoal.values) {
      for (var n = minSessionsPerWeek; n <= maxSessionsPerWeek; n++) {
        for (var min = minMinutesPerSession; min <= maxMinutesPerSession; min += minutesStep) {
          final i = input(n, min, goal, strong: {Muscle.glutes}, weak: {Muscle.shoulders});
          expectWellFormed(generateProgram(i), i);
        }
      }
    }
  });

  test('E01-REQ-05.1-05.3 hypertrophy by default; quads in endurance: 15-20 reps, 45 s', () {
    final p = generateProgram(input(6, 90, GlobalGoal.muscleGain, goals: {Muscle.quads: TrainingGoal.endurance}));
    final quads = [for (final s in p.sessions) ...s.items.where((it) => it.muscle == Muscle.quads)];
    expect(quads, isNotEmpty);
    for (final it in quads) {
      expect((it.repsMin, it.repsMax, it.restSeconds), (15, 20, 45));
    }
    final chest = [for (final s in p.sessions) ...s.items.where((it) => it.muscle == Muscle.chest)];
    expect((chest.first.repsMin, chest.first.repsMax, chest.first.restSeconds), (6, 10, 150));
  });

  test('exact split of the target: 16 sets over 3 sessions → 6, 5, 5, at most 4 per exercise', () {
    final i = ProgramInput(
      sessionsPerWeek: 3,
      minutesPerSession: 90,
      muscles: {Muscle.chest: const MuscleTarget(status: MuscleStatus.progress, targetSets: 16)},
      exercises: catalogue,
    );
    final p = generateSplit(SplitKind.fullBody, i);
    expect([for (final s in p.sessions) s.items.fold(0, (a, it) => a + it.sets)], [6, 5, 5]);
    expect(
      [for (final s in p.sessions) s.items.map((it) => it.sets).toList()],
      [
        [3, 3],
        [3, 2],
        [3, 2],
      ],
    );
    expect(p.planned[Muscle.chest], 16);
  });

  test('a different exercise at each pass; first exercise of a big muscle on a barbell or Smith', () {
    final p = generateProgram(input(6, 90, GlobalGoal.muscleGain));
    for (final s in p.sessions) {
      final first = s.items.first;
      expect(bigMuscles, contains(first.muscle));
      expect([Equipment.barbell, Equipment.smith], contains(byId[first.exerciseId]!.equipment));
    }
    final ids = [for (final s in p.sessions) ...s.items.map((it) => it.exerciseId)];
    expect(ids.toSet(), hasLength(ids.length));
  });

  test('favourites first, never an exercise in pain', () {
    final chest = catalogue.where((e) => e.muscle == Muscle.chest).toList();
    final favourite = chest.firstWhere((e) => e.rank > 20 && e.equipment == Equipment.barbell);
    final pain = chest.firstWhere((e) => e.id == 'developpe-couche-avec-barre');
    final exercises = [
      for (final e in catalogue)
        e == favourite
            ? ExerciseOption(
                id: e.id,
                muscle: e.muscle,
                equipment: e.equipment,
                rank: e.rank,
                preference: Preference.favorite,
              )
            : e == pain
            ? ExerciseOption(
                id: e.id,
                muscle: e.muscle,
                equipment: e.equipment,
                rank: e.rank,
                preference: Preference.pain,
              )
            : e,
    ];
    final p = generateProgram(input(6, 90, GlobalGoal.muscleGain, exercises: exercises));
    final ids = [for (final s in p.sessions) ...s.items.map((it) => it.exerciseId)];
    expect(ids, isNot(contains(pain.id)));
    expect(p.sessions.first.items.first.exerciseId, favourite.id);
  });

  group('E01-REQ-14.13, 14.14 tastes and discarded exercises', () {
    /// Le catalogue avec la préférence donnée à chaque exercice de [preferences].
    List<ExerciseOption> withTastes(Map<String, Preference> preferences) => [
      for (final e in catalogue)
        ExerciseOption(
          id: e.id,
          muscle: e.muscle,
          equipment: e.equipment,
          rank: e.rank,
          preference: preferences[e.id] ?? Preference.neutral,
          isIsolation: e.isIsolation,
        ),
    ];
    List<ExerciseOption> chestOn(bool Function(Equipment) ok) =>
        catalogue.where((e) => e.muscle == Muscle.chest && ok(e.equipment)).toList();
    bool isFree(Equipment e) => e == Equipment.barbell || e == Equipment.smith;
    List<String> chestIn(GeneratedProgram p) => [
      for (final s in p.sessions)
        for (final it in s.items)
          if (it.muscle == Muscle.chest) it.exerciseId,
    ];

    test('14.14 a favourite off the barbell comes before a neutral barbell', () {
      final favourite = chestOn((e) => !isFree(e)).last;
      final p = generateProgram(
        input(6, 90, GlobalGoal.muscleGain, exercises: withTastes({favourite.id: Preference.favorite})),
      );
      expect(chestIn(p).first, favourite.id);
    });

    /// Le premier exercice de la première séance, avec [id] en favori.
    GeneratedItem openedBy(String id) {
      final tastes = withTastes({id: Preference.favorite});
      final first = generateProgram(input(6, 90, GlobalGoal.muscleGain, exercises: tastes)).sessions.first.items.first;
      expect(first.exerciseId, id);
      return first;
    }

    test('14.16 a favourite isolation opens the session with the usual range and rest of its muscle', () {
      final fly = chestOn((_) => true).firstWhere((e) => e.isIsolation);
      final usual = prescription(Muscle.chest, TrainingGoal.hypertrophy, heavy: false);
      final it = openedBy(fly.id);
      expect((it.repsMin, it.repsMax, it.restSeconds), (usual.repsMin, usual.repsMax, usual.restSeconds));
    });

    test('14.16 a favourite compound movement keeps the heavy sets', () {
      final press = chestOn((e) => !isFree(e)).firstWhere((e) => !e.isIsolation);
      final heavy = prescription(Muscle.chest, TrainingGoal.hypertrophy, heavy: true);
      final it = openedBy(press.id);
      expect((it.repsMin, it.repsMax, it.restSeconds), (heavy.repsMin, heavy.repsMax, heavy.restSeconds));
    });

    test('14.14 a disliked barbell on a big muscle waits until every other exercise is taken', () {
      final barbell = chestOn(isFree).first;
      final others = chestOn((e) => !isFree(e)).take(2).toList();
      final kept = {barbell.id, others[0].id, others[1].id};
      final exercises = [
        for (final e in withTastes({barbell.id: Preference.dislike}))
          if (e.muscle != Muscle.chest || kept.contains(e.id)) e,
      ];
      final chest = chestIn(generateProgram(input(6, 90, GlobalGoal.muscleGain, exercises: exercises)));
      expect(chest.length, greaterThanOrEqualTo(3));
      expect(chest.take(2).toSet(), {others[0].id, others[1].id});
      expect(chest[2], barbell.id, reason: 'il ne reste que lui');
    });

    test('14.14 within a taste, the barbell still opens a big muscle', () {
      final dumbbell = chestOn((e) => e == Equipment.dumbbell).first, barbell = chestOn(isFree).last;
      final tastes = {dumbbell.id: Preference.favorite, barbell.id: Preference.favorite};
      final p = generateProgram(input(6, 90, GlobalGoal.muscleGain, exercises: withTastes(tastes)));
      expect(chestIn(p).take(2), [barbell.id, dumbbell.id]);
    });

    test('14.13 every shoulder exercise in pain: no crash, shoulders below their range, no empty session offered', () {
      final exercises = withTastes({
        for (final e in catalogue)
          if (e.muscle == Muscle.shoulders) e.id: Preference.pain,
      });
      final i = input(5, 60, GlobalGoal.muscleGain, exercises: exercises);
      final options = programOptions(i);
      for (final p in options) {
        expect(p.belowRange, contains(Muscle.shoulders), reason: '${p.split}');
        expect(p.sessions.expand((s) => s.items).map((it) => it.muscle), isNot(contains(Muscle.shoulders)));
        expect(p.sessions.map((s) => s.items), everyElement(isNotEmpty), reason: '${p.split}');
      }
      // Un muscle par séance aurait une séance d'épaules vide.
      final splits = [for (final p in options) p.split];
      expect(splits.first, SplitKind.upperLowerPushPullLegs);
      expect(splits, isNot(contains(SplitKind.musclePerSession)));
      expect(splits.toSet(), {...availableSplits(5)}..remove(SplitKind.musclePerSession));
      expect(generateProgram(i).split, options.first.split);
    });

    test('14.13 6 sessions, back and biceps discarded: every candidate has an empty session, the full body leads', () {
      final exercises = [
        for (final e in catalogue)
          if (e.muscle != Muscle.back && e.muscle != Muscle.biceps) e,
      ];
      final options = programOptions(input(6, 60, GlobalGoal.muscleGain, exercises: exercises));
      expect(options.first.split, SplitKind.fullBody);
      for (final p in options) {
        expect(p.sessions.map((s) => s.items), everyElement(isNotEmpty), reason: '${p.split}');
      }
    });

    test('14.13 every exercise in pain: a proposal still comes, every muscle below its range', () {
      final exercises = withTastes({for (final e in catalogue) e.id: Preference.pain});
      final options = programOptions(input(3, 60, GlobalGoal.muscleGain, exercises: exercises));
      expect(options, hasLength(1));
      expect(options.single.belowRange, Muscle.tracked);
    });

    test('14.13 a focus movement in pain stays in every proposal: the latest choice wins', () {
      final focus = chestOn(isFree).first;
      for (final p in programOptions(
        ProgramInput(
          sessionsPerWeek: 3,
          minutesPerSession: 60,
          muscles: musclesFor(GlobalGoal.muscleGain),
          exercises: withTastes({focus.id: Preference.pain}),
          focus: [(focus.id, Muscle.chest)],
        ),
      )) {
        expect(chestIn(p).where((id) => id == focus.id), hasLength(1), reason: '${p.split}');
      }
    });
  });

  test('candidate splits have as many sessions as Ta semaine', () {
    for (var n = minSessionsPerWeek; n <= maxSessionsPerWeek; n++) {
      for (final split in candidateSplits(n)) {
        expect(split.sessionsFor(n), hasLength(n), reason: '$split');
      }
    }
    expect(candidateSplits(3), [SplitKind.fullBody, SplitKind.pushPullLegs]);
    expect(candidateSplits(5), [SplitKind.upperLowerPushPullLegs, SplitKind.musclePerSession]);
  });

  test('5 sessions: upper / lower + PPL wins over one muscle per session (each muscle twice)', () {
    final p = generateProgram(input(5, 90, GlobalGoal.weightLoss));
    expect(p.split, SplitKind.upperLowerPushPullLegs);
    expect([for (final s in p.sessions) s.letter], [null, 'A', null, null, 'B']);
    expect([for (final s in p.sessions) s.weekday], [0, 1, 2, 4, 5]);
  });

  group('E01-REQ-08, 14.5 programOptions: the types to choose from (decision of 2026-12-22)', () {
    test('the first option is the program of generateProgram, every week from 2 × 30 to 6 × 90', () {
      for (final goal in GlobalGoal.values) {
        for (var n = minSessionsPerWeek; n <= maxSessionsPerWeek; n++) {
          for (var min = minMinutesPerSession; min <= maxMinutesPerSession; min += minutesStep) {
            final i = input(n, min, goal, strong: {Muscle.glutes}, weak: {Muscle.shoulders});
            final options = programOptions(i);
            final expected = generateProgram(i);
            expect(options.first.split, expected.split, reason: '$n × $min, $goal');
            expect(options.first.score, expected.score);
            expect(
              [for (final s in options.first.sessions) s.items.map((it) => (it.exerciseId, it.sets)).toList()],
              [for (final s in expected.sessions) s.items.map((it) => (it.exerciseId, it.sets)).toList()],
            );
            for (final p in options) {
              expectWellFormed(p, i);
            }
          }
        }
      }
    });

    test('one option per available type; the recommendation first, then by decreasing score', () {
      for (var n = minSessionsPerWeek; n <= maxSessionsPerWeek; n++) {
        final options = programOptions(input(n, 60, GlobalGoal.muscleGain));
        final splits = [for (final p in options) p.split];
        expect(splits.toSet(), {...availableSplits(n)}, reason: '$n séances');
        for (final p in options) {
          expect(p.sessions, hasLength(n), reason: '$n séances, ${p.split}');
        }
        expect(splits, hasLength(splits.toSet().length), reason: 'pas deux fois le même split');
        final rest = options.skip(1).map((p) => p.score).toList();
        expect(rest, [...rest]..sort((a, b) => b.compareTo(a)), reason: 'score décroissant après la première');
      }
    });

    test('available types: full body and upper / legs every week, PPL from 3 (× 2 at 6), 5-session splits at 5', () {
      expect(availableSplits(2), [SplitKind.fullBody, SplitKind.upperLower]);
      expect(availableSplits(3), [SplitKind.fullBody, SplitKind.upperLower, SplitKind.pushPullLegs]);
      expect(availableSplits(4), [SplitKind.fullBody, SplitKind.upperLower, SplitKind.pushPullLegs]);
      expect(availableSplits(5), [
        SplitKind.fullBody,
        SplitKind.upperLower,
        SplitKind.pushPullLegs,
        SplitKind.upperLowerPushPullLegs,
        SplitKind.musclePerSession,
      ]);
      expect(availableSplits(6), [SplitKind.fullBody, SplitKind.upperLower, SplitKind.pushPullLegsTwice]);
      for (var n = minSessionsPerWeek; n <= maxSessionsPerWeek; n++) {
        for (final split in availableSplits(n)) {
          expect(split.sessionsFor(n), hasLength(n), reason: '$n séances, $split');
        }
      }
    });

    test('2 sessions: full body recommended, upper / legs as the other type', () {
      final options = programOptions(input(2, 60, GlobalGoal.muscleGain));
      expect([for (final p in options) p.split], [SplitKind.fullBody, SplitKind.upperLower]);
      expect([for (final s in options[1].sessions) s.kind], [SessionKind.upper, SessionKind.lower]);
    });

    test('4 sessions PPL: push, pull, legs, push again, with letters', () {
      final p = generateSplit(SplitKind.pushPullLegs, input(4, 60, GlobalGoal.muscleGain));
      expect(
        [for (final s in p.sessions) (s.kind, s.letter)],
        [(SessionKind.push, 'A'), (SessionKind.pull, null), (SessionKind.lower, null), (SessionKind.push, 'B')],
      );
    });

    test('4 sessions: upper / lower recommended, full body with 4 sessions available', () {
      final options = programOptions(input(4, 60, GlobalGoal.muscleGain));
      expect(options.first.split, SplitKind.upperLower);
      final full = options.firstWhere((p) => p.split == SplitKind.fullBody);
      expect([for (final s in full.sessions) s.letter], ['A', 'B', 'C', 'D']);
      expect([for (final s in full.sessions) s.weekday], [0, 1, 3, 4]);
    });
  });

  group('E03-REQ-19 focus movements in a regeneration (decision of 2026-12-22)', () {
    ProgramInput withFocus(ProgramInput i, List<(String, Muscle)> focus) => ProgramInput(
      sessionsPerWeek: i.sessionsPerWeek,
      minutesPerSession: i.minutesPerSession,
      muscles: i.muscles,
      exercises: i.exercises,
      focus: focus,
    );
    List<String> idsOf(GeneratedProgram p) => [
      for (final s in p.sessions)
        for (final it in s.items) it.exerciseId,
    ];

    /// Un exercice de [muscle] que [p] ne contient pas, le plus courant d'abord.
    (String, Muscle) missing(GeneratedProgram p, Muscle muscle, {Set<String> besides = const {}}) {
      final e = catalogue.firstWhere((e) => e.muscle == muscle && !idsOf(p).contains(e.id) && !besides.contains(e.id));
      return (e.id, e.muscle);
    }

    test('no focus: the same program as before', () {
      final i = input(3, 60, GlobalGoal.muscleGain, strong: {Muscle.calves}, weak: {Muscle.shoulders});
      final p = generateProgram(i), q = generateProgram(withFocus(i, const []));
      expect(idsOf(q), idsOf(p));
      expect(q.score, p.score);
    });

    test('a movement already generated is not added twice', () {
      final i = input(4, 60, GlobalGoal.muscleGain);
      final p = generateProgram(i);
      final present = p.sessions.first.items.first;
      final q = generateProgram(withFocus(i, [(present.exerciseId, present.muscle)]));
      expect(idsOf(q).where((id) => id == present.exerciseId), hasLength(1));
    });

    test('a missing movement goes first in the session that works its muscle most, with its reps', () {
      final i = input(4, 90, GlobalGoal.muscleGain);
      final focus = missing(generateProgram(i), Muscle.chest);
      final q = generateProgram(withFocus(i, [focus]));
      final host = q.sessions.singleWhere((s) => s.items.any((it) => it.exerciseId == focus.$1));
      expect(host.items.first.exerciseId, focus.$1);
      final model = host.items.skip(1).firstWhere((it) => it.muscle == Muscle.chest);
      expect((host.items.first.repsMin, host.items.first.repsMax), (model.repsMin, model.repsMax));
      final counts = [for (final s in q.sessions) s.items.where((it) => it.muscle == Muscle.chest).length];
      expect(host.items.where((it) => it.muscle == Muscle.chest).length, counts.reduce((a, b) => a > b ? a : b));
      expect(q.planned, plannedVolume(q.sessions));
    });

    test('no session works its muscle: the first session, 3 × 8-12, 90 s', () {
      final i = input(3, 90, GlobalGoal.muscleGain);
      final noCalves = ProgramInput(
        sessionsPerWeek: 3,
        minutesPerSession: 90,
        muscles: {...i.muscles}..remove(Muscle.calves),
        exercises: catalogue,
        focus: [missing(generateProgram(i), Muscle.calves)],
      );
      final added = generateProgram(noCalves).sessions.first.items.first;
      expect(
        (added.muscle, added.sets, added.repsMin, added.repsMax),
        (Muscle.calves, focusDefaultSets, focusDefaultRepsMin, focusDefaultRepsMax),
      );
      expect((focusDefaultSets, focusDefaultRepsMin, focusDefaultRepsMax, focusDefaultRestSeconds), (3, 8, 12, 90));
    });

    test('from the oldest choice to the newest: the newest ends first', () {
      final i = input(4, 90, GlobalGoal.muscleGain);
      final p = generateProgram(i);
      final older = missing(p, Muscle.shoulders);
      final newer = missing(p, Muscle.shoulders, besides: {older.$1});
      final q = generateProgram(withFocus(i, [older, newer]));
      final host = q.sessions.singleWhere((s) => s.items.any((it) => it.exerciseId == older.$1));
      expect([for (final it in host.items.take(2)) it.exerciseId], [newer.$1, older.$1]);
    });

    test('every session keeps to the time of Ta semaine, every week from 2 × 30 to 6 × 90, three movements added', () {
      for (final goal in GlobalGoal.values) {
        for (var n = minSessionsPerWeek; n <= maxSessionsPerWeek; n++) {
          for (var min = minMinutesPerSession; min <= maxMinutesPerSession; min += minutesStep) {
            final i = input(n, min, goal, strong: {Muscle.glutes}, weak: {Muscle.shoulders});
            final p = generateProgram(i);
            final focus = [missing(p, Muscle.chest), missing(p, Muscle.shoulders), missing(p, Muscle.abs)];
            for (final q in programOptions(withFocus(i, focus))) {
              final why = '$n × $min, $goal, ${q.split}';
              for (final s in q.sessions) {
                expect(s.estimatedMinutes, lessThanOrEqualTo(min), reason: why);
              }
              for (final (id, _) in focus) {
                expect(idsOf(q).where((x) => x == id), hasLength(1), reason: '$why : $id');
              }
              expect(q.planned, plannedVolume(q.sessions), reason: why);
            }
          }
        }
      }
    });

    test('it copies its muscle once fitted to the time; the other exercises give way first', () {
      final i = input(3, 60, GlobalGoal.muscleGain, strong: {Muscle.calves}, weak: {Muscle.shoulders});
      final focus = missing(generateProgram(i), Muscle.shoulders);
      final q = generateProgram(withFocus(i, [focus]));
      final host = q.sessions.singleWhere((s) => s.items.any((it) => it.exerciseId == focus.$1));
      final model = generateProgram(i).sessions[q.sessions.indexOf(host)].items
          .firstWhere((it) => it.muscle == Muscle.shoulders);
      expect(
        host.items.first.restSeconds,
        model.restSeconds,
        reason: 'la prescription du muscle une fois ajustée ; les autres exercices cèdent d\'abord',
      );
      // Il peut en recevoir de plus : les séries de son muscle se regroupent ensuite sur les premiers exercices.
      expect(host.items.first.sets, greaterThanOrEqualTo(model.sets));
      expect(host.estimatedMinutes, lessThanOrEqualTo(60));
    });
  });

  test('E01-REQ-01.2, 01.3 Ta semaine out of bounds is refused', () {
    expect(() => input(1, 60, GlobalGoal.muscleGain), throwsRangeError);
    expect(() => input(7, 60, GlobalGoal.muscleGain), throwsRangeError);
    expect(() => input(3, 15, GlobalGoal.muscleGain), throwsRangeError);
    expect(() => input(3, 100, GlobalGoal.muscleGain), throwsRangeError);
  });

  test('estimate: 45 s of effort plus the rest per set, plus 5 min of warm-up', () {
    const items = [
      GeneratedItem(exerciseId: 'a', muscle: Muscle.chest, sets: 4, repsMin: 6, repsMax: 10, restSeconds: 150),
      GeneratedItem(exerciseId: 'b', muscle: Muscle.biceps, sets: 3, repsMin: 10, repsMax: 15, restSeconds: 75),
    ];
    expect(estimateMinutes(items), ((4 * 195 + 3 * 120 + 300) / 60).round());
    expect(estimateMinutes(const []), 5);
  });
}
