// Formats du programme proposé (E08-REQ-05, story 5 d'E08) : séries seules, supersets, mélange de Fluide.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

import 'support/catalogue.dart';

void main() {
  final catalogue = loadCatalogueOptions();

  ProgramInput input(
    int sessions,
    int minutes,
    GlobalGoal goal, {
    FormatStyle formats = FormatStyle.mix,
    Map<Muscle, TrainingGoal> goals = const {},
    Set<Muscle> weak = const {},
    Set<Muscle> strong = const {},
  }) => ProgramInput(
    sessionsPerWeek: sessions,
    minutesPerSession: minutes,
    muscles: musclesFor(goal, weak: weak, strong: strong, goals: goals),
    exercises: catalogue,
    goal: goal,
    formats: formats,
  );

  Map<FormatStyle, GeneratedProgram> bySplit(ProgramInput i, SplitKind split) => {
    for (final f in FormatStyle.values) f: generateSplit(split, i.withFormats(f)),
  };

  Iterable<GeneratedItem> itemsOf(GeneratedProgram p) => p.sessions.expand((s) => s.items);

  /// Ce qui doit tenir pour tout programme proposé, quel que soit son format.
  void expectWellFormed(GeneratedProgram p, ProgramInput i) {
    for (final s in p.sessions) {
      expect(s.estimatedMinutes, lessThanOrEqualTo(i.minutesPerSession), reason: '${s.kind} ${s.letter}');
      final items = s.items;
      for (final (j, it) in items.indexed) {
        if (it.isTimed) expect(it.groupKey, isNull, reason: 'un format chronométré est seul');
        if (it.groupKey case final key?) {
          final members = [
            for (final (k, o) in items.indexed)
              if (o.groupKey == key) k,
          ];
          expect(members, hasLength(generatedSupersetSize), reason: 'deux exercices par superset');
          expect(members.last - members.first, 1, reason: 'côte à côte');
          expect(items[members.first].muscle, isNot(items[members.last].muscle), reason: 'deux muscles différents');
          expect(j == members.first || j == members.last, isTrue);
        }
      }
    }
    for (final MapEntry(key: m, value: target) in p.targets.entries) {
      expect(p.planned[m], lessThanOrEqualTo(target), reason: m.key);
    }
    expect(p.planned, plannedVolume(p.sessions), reason: 'compté par le compteur de volume');
  }

  group('E08-REQ-05.1 opener and strength', () {
    test('mix, weight loss, chest in strength: the opener stays in sets and no chest exercise is linked', () {
      final i = input(4, 60, GlobalGoal.weightLoss, goals: {Muscle.chest: TrainingGoal.strength});
      final p = generateSplit(SplitKind.upperLower, i);
      expectWellFormed(p, i);
      for (final s in p.sessions) {
        final first = s.items.first;
        expect(first.format, ExerciseFormat.series);
        expect(first.groupKey, isNull, reason: 'ouverture lourde seule');
      }
      for (final it in itemsOf(p).where((it) => it.muscle == Muscle.chest)) {
        expect(it.groupKey, isNull);
        expect(it.format, ExerciseFormat.series);
      }
      expect(itemsOf(p).any((it) => it.groupKey != null), isTrue, reason: 'les autres muscles sont liés');
    });

    test('a focus movement stays in sets, alone, at the head of its session', () {
      final squat = catalogue.firstWhere((e) => e.muscle == Muscle.quads && e.rank == 0);
      final i = ProgramInput(
        sessionsPerWeek: 3,
        minutesPerSession: 60,
        muscles: musclesFor(GlobalGoal.weightLoss, goals: {Muscle.quads: TrainingGoal.endurance}),
        exercises: [
          for (final e in catalogue)
            if (e.id != squat.id) e,
        ],
        focus: [(squat.id, Muscle.quads)],
        goal: GlobalGoal.weightLoss,
        formats: FormatStyle.mix,
      );
      final p = generateSplit(SplitKind.fullBody, i);
      final host = p.sessions.firstWhere((s) => s.items.any((it) => it.exerciseId == squat.id));
      final focus = host.items.first;
      expect(focus.exerciseId, squat.id);
      expect(focus.format, ExerciseFormat.series);
      expect(focus.groupKey, isNull);
    });
    test('a focus movement the generator places itself is never linked nor timed (supersets and mix)', () {
      var checked = 0;
      for (final goal in GlobalGoal.values) {
        for (final sessions in [3, 4]) {
          for (final endurance in [false, true]) {
            final goals = endurance
                ? {
                    Muscle.quads: TrainingGoal.endurance,
                    Muscle.abs: TrainingGoal.endurance,
                    Muscle.back: TrainingGoal.endurance,
                  }
                : const <Muscle, TrainingGoal>{};
            for (final formats in [FormatStyle.supersets, FormatStyle.mix]) {
              final base = input(sessions, 60, goal, formats: formats, goals: goals);
              final placed = {
                for (final p in programOptions(base)) ...itemsOf(p).map((it) => (it.exerciseId, it.muscle)),
              };
              for (final (id, muscle) in placed) {
                final i = ProgramInput(
                  sessionsPerWeek: base.sessionsPerWeek,
                  minutesPerSession: base.minutesPerSession,
                  muscles: base.muscles,
                  exercises: base.exercises,
                  focus: [(id, muscle)],
                  goal: goal,
                  formats: formats,
                );
                for (final p in programOptions(i)) {
                  for (final it in itemsOf(p).where((it) => it.exerciseId == id)) {
                    expect((it.format, it.groupKey), (ExerciseFormat.series, null), reason: '$id $formats $goal');
                    checked++;
                  }
                }
              }
            }
          }
        }
      }
      expect(checked, greaterThan(100));
    });
  });

  group('E08-REQ-05.2 hypertrophy', () {
    test('muscle gain with time to spare: the mix is sets only, recommended, no mix chip', () {
      // Tout en Maintenir (8 séries) : chaque séance tient en 90 min sans superset.
      final i = input(6, 90, GlobalGoal.muscleGain, strong: {...Muscle.tracked});
      final programs = bySplit(i, SplitKind.pushPullLegsTwice);
      expect(sameProgram(programs[FormatStyle.mix]!, programs[FormatStyle.sets]!), isTrue);
      expect(itemsOf(programs[FormatStyle.mix]!).every((it) => it.groupKey == null), isTrue);
      final choices = formatChoices(programs);
      expect(choices.recommended, FormatStyle.sets);
      expect(choices.styles, [FormatStyle.sets, FormatStyle.supersets]);
    });

    test('weight loss, all in hypertrophy: the mix is the supersets, recommended, no mix chip', () {
      final i = input(4, 90, GlobalGoal.weightLoss);
      final programs = bySplit(i, SplitKind.upperLower);
      expect(itemsOf(programs[FormatStyle.mix]!).where((it) => it.groupKey != null), isNotEmpty);
      final choices = formatChoices(programs);
      expect(choices.recommended, FormatStyle.supersets);
      expect(choices.styles, [FormatStyle.sets, FormatStyle.supersets]);
    });
  });

  group('E08-REQ-05.3, 05.5, 05.6 endurance', () {
    test('abs in Tabata, quads in EMOM, the heavy opener in sets; 10 reps a round', () {
      final i = input(
        4,
        60,
        GlobalGoal.muscleGain,
        goals: {Muscle.abs: TrainingGoal.endurance, Muscle.quads: TrainingGoal.endurance},
      );
      final p = generateSplit(SplitKind.upperLower, i);
      expectWellFormed(p, i);
      final abs = itemsOf(p).where((it) => it.muscle == Muscle.abs).toList();
      expect(abs, isNotEmpty);
      for (final it in abs) {
        expect(it.format, ExerciseFormat.tabata);
        expect(it.rounds, it.sets * tabataRoundsPerSet);
        expect((it.workSeconds, it.offSeconds), (20, 10));
        expect((it.repsMin, it.repsMax), (10, 10));
        expect(countedSets(it.format, it.rounds!, workSeconds: it.workSeconds), it.sets);
      }
      for (final s in p.sessions.where((s) => s.kind == SessionKind.lower)) {
        expect(s.items.first.muscle, Muscle.quads);
        expect(s.items.first.format, ExerciseFormat.series, reason: 'ouverture lourde');
      }
      final emom = itemsOf(p).where((it) => it.muscle == Muscle.quads && it.format == ExerciseFormat.emom).toList();
      expect(emom, isNotEmpty);
      for (final it in emom) {
        expect(it.rounds, it.sets * emomRoundsPerSet);
        expect(it.everySeconds, 60);
        expect((it.repsMin, it.repsMax), (10, 10));
        expect(countedSets(it.format, it.rounds!), it.sets);
      }
      final choices = formatChoices(bySplit(i, SplitKind.upperLower));
      expect(choices.recommended, FormatStyle.mix);
      expect(choices.styles, FormatStyle.values);
    });
  });

  group('E08-REQ-05.4 supersets', () {
    test('upper session: chest with back, biceps with triceps, side by side', () {
      final i = input(4, 90, GlobalGoal.muscleGain, formats: FormatStyle.supersets);
      final p = generateSplit(SplitKind.upperLower, i);
      expectWellFormed(p, i);
      final upper = p.sessions.firstWhere((s) => s.kind == SessionKind.upper).items;
      final pairs = <(Muscle, Muscle)>{};
      for (var j = 0; j + 1 < upper.length; j++) {
        if (upper[j].groupKey != null && upper[j].groupKey == upper[j + 1].groupKey) {
          pairs.add((upper[j].muscle, upper[j + 1].muscle));
          expect(upper[j + 1].restSeconds, greaterThanOrEqualTo(upper[j].restSeconds), reason: 'le plus long repos');
        }
      }
      expect(pairs, contains((Muscle.biceps, Muscle.triceps)));
      expect(pairs.any((p) => {p.$1, p.$2}.containsAll([Muscle.chest, Muscle.back])), isTrue);
      expect(itemsOf(p).every((it) => !it.isTimed), isTrue, reason: 'aucun format chronométré');
    });
  });

  group('E08-REQ-05.7 volume kept', () {
    test('time to spare: the three formats plan the same sets for every muscle', () {
      final i = input(
        5,
        90,
        GlobalGoal.weightLoss,
        goals: {Muscle.abs: TrainingGoal.endurance, Muscle.back: TrainingGoal.endurance},
      );
      final programs = bySplit(i, SplitKind.upperLowerPushPullLegs);
      for (final p in programs.values) {
        expectWellFormed(p, i);
        expect(p.planned, programs[FormatStyle.sets]!.planned);
      }
    });
  });

  group('E08-REQ-05.8, 05.9 time', () {
    test('2 × 30 min, muscle gain: the mix keeps at least the sets of sets only, every session in its time', () {
      final i = input(2, 30, GlobalGoal.muscleGain);
      final programs = bySplit(i, SplitKind.fullBody);
      int total(GeneratedProgram p) => p.planned.values.fold(0, (a, b) => a + b);
      expectWellFormed(programs[FormatStyle.mix]!, i);
      expect(total(programs[FormatStyle.mix]!), greaterThanOrEqualTo(total(programs[FormatStyle.sets]!)));
      expect(itemsOf(programs[FormatStyle.mix]!).any((it) => it.groupKey != null), isTrue, reason: 'supersets d’abord');
    });

    test('estimate: no rest between linked exercises, the last one rests once a round; formats by their clock', () {
      GeneratedItem series(int sets, int rest, {String? group}) => GeneratedItem(
        exerciseId: 'x',
        muscle: Muscle.chest,
        sets: sets,
        repsMin: 8,
        repsMax: 12,
        restSeconds: rest,
        groupKey: group,
      );
      // 3 × (45 + 120) + 300 = 795 s ≈ 13 min.
      expect(estimateMinutes([series(3, 120)]), 13);
      // Superset 3 + 3 : 6 × 45 + 3 × 120 + 300 = 930 s ≈ 16 min (au lieu de 22).
      expect(estimateMinutes([series(3, 90, group: 'a'), series(3, 120, group: 'a')]), 16);
      // Tabata 8 × 20 s / 10 s + 45 s : 160 + 70 + 45 + 300 = 575 s ≈ 10 min.
      final tabata = GeneratedItem(
        exerciseId: 'x',
        muscle: Muscle.abs,
        format: ExerciseFormat.tabata,
        sets: 2,
        repsMin: 10,
        repsMax: 10,
        restSeconds: 45,
        rounds: 8,
        workSeconds: 20,
        offSeconds: 10,
      );
      expect(estimateMinutes([tabata]), 10);
      // EMOM 12 × 60 s + 45 s + 300 = 1065 s ≈ 18 min.
      final emom = GeneratedItem(
        exerciseId: 'x',
        muscle: Muscle.quads,
        format: ExerciseFormat.emom,
        sets: 4,
        repsMin: 10,
        repsMax: 10,
        restSeconds: 45,
        rounds: 12,
        everySeconds: 60,
      );
      expect(estimateMinutes([emom]), 18);
    });

    test('estimate of a stored template: an AMRAP circuit counts its clock once, as in the workout', () {
      // AMRAP de 12 min + 60 s de repos + 300 = 1080 s = 18 min.
      expect(estimateMinutes([const _Stored(ExerciseFormat.amrap, sets: 3, rest: 60, time: 720)]), 18);
      // Sans durée : celle de ses séries prévues, 8 min au moins (E07-REQ-14) ; 480 + 60 + 300 = 840 s = 14 min.
      expect(estimateMinutes([const _Stored(ExerciseFormat.amrap, sets: 3, rest: 60)]), 14);
      // Un circuit de trois exercices de 4 séries, durée portée par chacun : un seul chrono de 12 min.
      expect(
        estimateMinutes([
          for (var i = 0; i < 3; i++) const _Stored(ExerciseFormat.amrap, sets: 4, rest: 90, time: 720, groupKey: 'c'),
        ]),
        ((720 + 90 + 300) / 60).round(),
      );
      // Sans durée : 12 séries × 80 s = 960 s, un repos, 300 = 1350 s ≈ 23 min.
      expect(
        estimateMinutes([
          for (var i = 0; i < 3; i++) const _Stored(ExerciseFormat.amrap, sets: 4, rest: 90, groupKey: 'c'),
        ]),
        23,
      );
      expect(
        estimateMinutes([const _Stored(ExerciseFormat.series, sets: 3, rest: 60)]),
        estimateMinutes([
          const GeneratedItem(exerciseId: 'x', muscle: Muscle.chest, sets: 3, repsMin: 8, repsMax: 12, restSeconds: 60),
        ]),
      );
    });
  });

  test('every week, every format: sessions in their time, supersets of two, volume counted by the counter', () {
    for (final goal in GlobalGoal.values) {
      for (var sessions = minSessionsPerWeek; sessions <= maxSessionsPerWeek; sessions++) {
        for (final minutes in [30, 45, 60, 90]) {
          for (final formats in FormatStyle.values) {
            final i = input(
              sessions,
              minutes,
              goal,
              formats: formats,
              weak: {Muscle.shoulders},
              goals: {
                Muscle.abs: TrainingGoal.endurance,
                Muscle.glutes: TrainingGoal.endurance,
                Muscle.chest: TrainingGoal.strength,
              },
            );
            for (final p in programOptions(i)) {
              expectWellFormed(p, i);
            }
          }
        }
      }
    }
  });
}

/// Un exercice de séance type enregistrée, vu par l'estimation.
class _Stored implements EstimatedItem {
  const _Stored(this.format, {required this.sets, required int rest, int? time, this.groupKey})
    : restSeconds = rest,
      timeSeconds = time;
  @override
  final ExerciseFormat format;
  @override
  final int sets;
  @override
  final int restSeconds;
  @override
  final int? timeSeconds;
  @override
  final String? groupKey;
  @override
  int? get rounds => null;
  @override
  int? get everySeconds => null;
  @override
  int? get workSeconds => null;
  @override
  int? get offSeconds => null;
}
