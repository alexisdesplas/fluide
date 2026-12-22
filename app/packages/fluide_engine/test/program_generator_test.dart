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

  group('E01-REQ-14.5, 14.6 programOptions (decision 3)', () {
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

    test('each option has another split; the story 1 candidates, then full body; then by decreasing score', () {
      for (var n = minSessionsPerWeek; n <= maxSessionsPerWeek; n++) {
        final options = programOptions(input(n, 60, GlobalGoal.muscleGain));
        final splits = [for (final p in options) p.split];
        expect(splits.toSet(), {...candidateSplits(n), SplitKind.fullBody}, reason: '$n séances');
        expect(splits, hasLength(splits.toSet().length), reason: 'pas deux fois le même split');
        final rest = options.skip(1).map((p) => p.score).toList();
        expect(rest, [...rest]..sort((a, b) => b.compareTo(a)), reason: 'score décroissant après la première');
      }
    });

    test('2 sessions: full body alone, no other option', () {
      expect([for (final p in programOptions(input(2, 60, GlobalGoal.muscleGain))) p.split], [SplitKind.fullBody]);
    });

    test('4 sessions: upper / lower first, then full body with 4 sessions', () {
      final options = programOptions(input(4, 60, GlobalGoal.muscleGain));
      expect([for (final p in options) p.split], [SplitKind.upperLower, SplitKind.fullBody]);
      expect([for (final s in options[1].sessions) s.letter], ['A', 'B', 'C', 'D']);
      expect([for (final s in options[1].sessions) s.weekday], [0, 1, 3, 4]);
    });
  });

  group('E03-REQ-19 withFocusMovements (regeneration, decision of 2026-12-22)', () {
    GeneratedItem item(String id, Muscle muscle, {int sets = 4}) =>
        GeneratedItem(exerciseId: id, muscle: muscle, sets: sets, repsMin: 6, repsMax: 10, restSeconds: 150);
    GeneratedProgram program(List<List<GeneratedItem>> sessions) {
      final s = [
        for (final (i, items) in sessions.indexed)
          GeneratedSession(kind: SessionKind.fullBody, letter: null, weekday: i, items: items),
      ];
      return GeneratedProgram(
        split: SplitKind.fullBody,
        sessions: s,
        targets: const {Muscle.chest: 10},
        planned: plannedVolume(s),
        lowered: const [Muscle.chest],
        belowRange: const [],
        score: 42,
      );
    }

    test('movements already in the program: the program itself', () {
      final p = program([
        [item('bench', Muscle.chest)],
      ]);
      expect(identical(withFocusMovements(p, [('bench', Muscle.chest)]), p), isTrue);
      expect(identical(withFocusMovements(p, const []), p), isTrue);
    });

    test('a missing movement goes first in the session that works its muscle most, with its prescription', () {
      final p = program([
        [item('row', Muscle.back), item('fly', Muscle.chest, sets: 2)],
        [item('bench', Muscle.chest, sets: 3), item('dips', Muscle.chest)],
      ]);
      final next = withFocusMovements(p, [('incline', Muscle.chest)]);
      expect([for (final it in next.sessions[1].items) it.exerciseId], ['incline', 'bench', 'dips']);
      final added = next.sessions[1].items.first;
      expect(
        (added.muscle, added.sets, added.repsMin, added.repsMax, added.restSeconds),
        (Muscle.chest, 3, 6, 10, 150),
      );
      expect(next.sessions[0].items, p.sessions[0].items);
      expect(next.planned, plannedVolume(next.sessions));
      expect(next.planned[Muscle.chest], p.planned[Muscle.chest]! + 3);
      expect((next.split, next.targets, next.score), (p.split, p.targets, p.score));
      expect(next.lowered, p.lowered);
      expect([for (final s in next.sessions) s.weekday], [0, 1]);
    });

    test('no session works its muscle: the first session, 3 × 8-12, 90 s', () {
      final p = program([
        [item('row', Muscle.back)],
        [item('squat', Muscle.quads)],
      ]);
      final added = withFocusMovements(p, [('press', Muscle.shoulders)]).sessions.first.items.first;
      expect(
        (added.exerciseId, added.sets, added.repsMin, added.repsMax, added.restSeconds),
        ('press', focusDefaultSets, focusDefaultRepsMin, focusDefaultRepsMax, focusDefaultRestSeconds),
      );
      expect((focusDefaultSets, focusDefaultRepsMin, focusDefaultRepsMax, focusDefaultRestSeconds), (3, 8, 12, 90));
    });

    test('from the oldest choice to the newest: the newest ends first', () {
      final p = program([
        [item('row', Muscle.back)],
      ]);
      final next = withFocusMovements(p, [('press', Muscle.shoulders), ('curl', Muscle.biceps), ('row', Muscle.back)]);
      expect([for (final it in next.sessions.single.items) it.exerciseId], ['curl', 'press', 'row']);
    });

    test('every option of a regeneration gets the movement, on a generated program', () {
      for (final option in programOptions(input(4, 60, GlobalGoal.muscleGain))) {
        final missing = catalogue.firstWhere(
          (e) =>
              e.muscle == Muscle.shoulders && !option.sessions.any((s) => s.items.any((it) => it.exerciseId == e.id)),
        );
        final next = withFocusMovements(option, [(missing.id, missing.muscle)]);
        expect(
          next.sessions.where((s) => s.items.first.exerciseId == missing.id),
          hasLength(1),
          reason: '${option.split}',
        );
        expect(next.planned, plannedVolume(next.sessions));
      }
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
