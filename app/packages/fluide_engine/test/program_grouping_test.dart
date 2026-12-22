// Séries regroupées après l'ajustement au temps (E08-REQ-06, story 6 d'E08) : dans une séance, un muscle qui a N séries
// en format séries tient sur ceil(N / 4) exercices, sans perdre une série ni dépasser le temps.

import 'dart:math' as math;

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

import 'support/catalogue.dart';

void main() {
  final catalogue = loadCatalogueOptions();

  ProgramInput input(
    int sessions,
    int minutes,
    GlobalGoal goal, {
    FormatStyle formats = FormatStyle.sets,
    Set<Muscle> strong = const {},
    Set<Muscle> weak = const {},
    Map<Muscle, TrainingGoal> goals = const {},
    List<ExerciseOption>? exercises,
    List<(String, Muscle)> focus = const [],
  }) => ProgramInput(
    sessionsPerWeek: sessions,
    minutesPerSession: minutes,
    muscles: musclesFor(goal, strong: strong, weak: weak, goals: goals),
    exercises: exercises ?? catalogue,
    focus: focus,
    goal: goal,
    formats: formats,
  );

  /// Une seule séance type à deux passages par semaine, pour [muscles] seulement.
  ProgramInput only(
    Map<Muscle, MuscleTarget> muscles,
    List<ExerciseOption> exercises, {
    int minutes = 30,
    List<(String, Muscle)> focus = const [],
    FormatStyle formats = FormatStyle.sets,
  }) => ProgramInput(
    sessionsPerWeek: 2,
    minutesPerSession: minutes,
    muscles: muscles,
    exercises: exercises,
    focus: focus,
    formats: formats,
  );

  List<GeneratedItem> seriesOf(GeneratedSession s, Muscle m) => [
    for (final it in s.items)
      if (it.muscle == m && it.format == ExerciseFormat.series) it,
  ];
  int setsOf(Iterable<GeneratedItem> items) => items.fold(0, (a, it) => a + it.sets);

  /// Le moins d'exercices possible pour ces séries.
  int fewest(List<GeneratedItem> series) => (setsOf(series) / maxSetsPerExercise).ceil();

  test('E08-REQ-06.1 three sets left on two exercises become three sets on one', () {
    // Première séance de 3 × 60 min : avant, 20 exercices ; dos, quadriceps… passaient de 1 + 2 séries à 3.
    final p = generateSplit(SplitKind.fullBody, input(3, 60, GlobalGoal.weightLoss));
    final first = p.sessions.first;
    for (final m in [Muscle.back, Muscle.quads, Muscle.hamstrings, Muscle.glutes, Muscle.calves, Muscle.abs]) {
      expect([for (final it in seriesOf(first, m)) it.sets], [3], reason: m.key);
    }
  });

  // Exercices par séance avant → après, et séries par muscle de la semaine telles que `main` les prévoyait avant le
  // regroupement (8bd57e2), dans l'ordre de Muscle.tracked.
  group('E08-REQ-06.1, 06.2 fewer exercises, the same sets for every muscle', () {
    for (final (goal, sessions, minutes, formats, planned, before, after) in [
      (GlobalGoal.weightLoss, 3, 60, FormatStyle.sets, [9, 10, 5, 5, 5, 10, 10, 10, 6, 7], [20, 10, 10], [11, 10, 10]),
      (
        GlobalGoal.weightLoss,
        3,
        60,
        FormatStyle.supersets,
        [11, 11, 10, 10, 10, 11, 11, 11, 10, 10],
        [20, 10, 10],
        [10, 10, 10],
      ),
      (
        GlobalGoal.weightLoss,
        3,
        60,
        FormatStyle.mix,
        [11, 11, 10, 10, 10, 11, 11, 11, 10, 10],
        [20, 10, 10],
        [10, 10, 10],
      ),
      (GlobalGoal.muscleGain, 3, 60, FormatStyle.sets, [10, 15, 8, 10, 10, 4, 6, 8, 4, 4], [12, 8, 20], [9, 7, 9]),
      (
        GlobalGoal.muscleGain,
        3,
        60,
        FormatStyle.mix,
        [11, 11, 10, 10, 10, 11, 12, 12, 10, 10],
        [20, 20, 20],
        [10, 10, 11],
      ),
      (
        GlobalGoal.weightLoss,
        4,
        60,
        FormatStyle.sets,
        [12, 12, 10, 10, 10, 10, 10, 12, 10, 10],
        [10, 10, 10, 10],
        [10, 10, 10, 10],
      ),
    ]) {
      test('$sessions × $minutes min, ${goal.key}, ${formats.key}: $before → $after exercises', () {
        final p = generateProgram(input(sessions, minutes, goal, formats: formats));
        expect([for (final s in p.sessions) s.items.length], after);
        expect([for (final m in Muscle.tracked) p.planned[m]], planned);
      });
    }
  });

  test('E08-REQ-06.3, 06.11 grouped, the chest would take the session over its time; it stays on two exercises', () {
    final p = generateSplit(SplitKind.fullBody, input(3, 60, GlobalGoal.weightLoss));
    final first = p.sessions.first;
    final chest = seriesOf(first, Muscle.chest);
    expect([for (final it in chest) it.sets], [1, 2]);
    expect(first.estimatedMinutes, 60);
    final opener = chest.first;
    final onOne = [
      GeneratedItem(
        exerciseId: opener.exerciseId,
        muscle: opener.muscle,
        sets: 3,
        repsMin: opener.repsMin,
        repsMax: opener.repsMax,
        restSeconds: opener.restSeconds,
      ),
      ...first.items.where((it) => it.muscle != Muscle.chest),
    ];
    expect(estimateMinutes(onOne), greaterThan(60));
  });

  group('E08-REQ-06.4, 06.10 the first exercise placed is kept', () {
    ExerciseOption option(
      String id,
      int rank, {
      Preference preference = Preference.neutral,
      Equipment equipment = Equipment.machine,
      bool isIsolation = false,
    }) => ExerciseOption(
      id: id,
      muscle: Muscle.chest,
      equipment: equipment,
      rank: rank,
      preference: preference,
      isIsolation: isIsolation,
    );

    test('the barbell opener keeps its heavy sets and receives the others', () {
      final byId = {for (final e in catalogue) e.id: e};
      final p = generateSplit(SplitKind.fullBody, input(3, 60, GlobalGoal.weightLoss, formats: FormatStyle.supersets));
      final chest = seriesOf(p.sessions.first, Muscle.chest).single;
      expect([Equipment.barbell, Equipment.smith], contains(byId[chest.exerciseId]!.equipment));
      expect((chest.sets, chest.repsMin, chest.repsMax, chest.groupKey), (4, 6, 10, null));
    });

    test('a favourite placed first is the one that stays, for every muscle', () {
      final favourites = {for (final m in Muscle.tracked) catalogue.where((e) => e.muscle == m).last.id};
      final p = generateSplit(
        SplitKind.fullBody,
        input(
          3,
          60,
          GlobalGoal.weightLoss,
          formats: FormatStyle.supersets,
          exercises: [
            for (final e in catalogue)
              ExerciseOption(
                id: e.id,
                muscle: e.muscle,
                equipment: e.equipment,
                rank: e.rank,
                isIsolation: e.isIsolation,
                preference: favourites.contains(e.id) ? Preference.favorite : Preference.neutral,
              ),
          ],
        ),
      );
      expect(p.sessions.first.items.map((it) => it.exerciseId), containsAll(favourites));
    });

    // Trois exercices de pecs et les épaules, 2 séances de 30 min : la première séance prend le favori et un neutre ; la
    // seconde s'ouvre sur le dernier neutre, puis revient au favori. Le temps ne laisse aux pecs qu'un exercice.
    List<GeneratedItem> chestOfSecond(List<ExerciseOption> options) {
      final p = generateSplit(
        SplitKind.fullBody,
        only(
          {
            Muscle.chest: const MuscleTarget(status: MuscleStatus.progress, targetSets: 10),
            Muscle.shoulders: const MuscleTarget(status: MuscleStatus.weakPoint, targetSets: 22),
          },
          [...options, ...catalogue.where((e) => e.muscle == Muscle.shoulders)],
        ),
      );
      expect(p.sessions.last.estimatedMinutes, lessThanOrEqualTo(30));
      expect(seriesOf(p.sessions.last, Muscle.chest), hasLength(1));
      return p.sessions.last.items;
    }

    List<ExerciseOption> withFavourite({required bool isolation}) => [
      option('favourite', 9, preference: Preference.favorite, isIsolation: isolation),
      option('neutral-1', 1),
      option('neutral-2', 2),
    ];

    test('a disliked exercise placed first gives way to a neutral one, which opens heavy', () {
      // Comme ci-dessous, avec un évité : il ouvre la seconde séance faute de mieux, et un neutre déjà pris le suit.
      final chest = chestOfSecond([
        option('neutral-1', 1),
        option('neutral-2', 2),
        option('disliked', 0, preference: Preference.dislike),
      ]);
      expect(chest.first.exerciseId, 'neutral-1');
      expect((chest.first.repsMin, chest.first.repsMax), (6, 10));
    });

    test('a favourite placed after a neutral opener takes its place, heavy', () {
      final chest = chestOfSecond(withFavourite(isolation: false));
      expect(chest.first.exerciseId, 'favourite');
      expect((chest.first.repsMin, chest.first.repsMax), (6, 10));
    });

    test('an isolation favourite takes the place of the opener with its usual reps', () {
      final chest = chestOfSecond(withFavourite(isolation: true));
      expect(chest.first.exerciseId, 'favourite');
      expect((chest.first.repsMin, chest.first.repsMax), (8, 12));
    });
  });

  group('E08-REQ-06.5 movements to progress', () {
    // Le dernier exercice de pecs, absent de la génération, entre en tête de la séance.
    final id = catalogue.where((e) => e.muscle == Muscle.chest).last.id;

    test('they keep their own sets, and the others are grouped without them', () {
      // 3 × 45 min : 1 série pour le mouvement, 1 + 1 pour les deux autres exercices de pecs, qui n'en font plus qu'un.
      for (final formats in [FormatStyle.sets, FormatStyle.supersets]) {
        final i = input(3, 45, GlobalGoal.weightLoss, formats: formats, focus: [(id, Muscle.chest)]);
        final p = generateSplit(SplitKind.fullBody, i);
        final host = p.sessions.singleWhere((s) => s.items.any((it) => it.exerciseId == id));
        final it = host.items.first;
        expect((it.exerciseId, it.format, it.groupKey), (id, ExerciseFormat.series, null), reason: formats.key);
        expect([for (final it in seriesOf(host, Muscle.chest)) it.sets], [1, 2], reason: formats.key);
      }
    });

    test('two of the same muscle both stay', () {
      final ids = [for (final e in catalogue.where((e) => e.muscle == Muscle.chest).toList().reversed.take(2)) e.id];
      final i = input(2, 30, GlobalGoal.weightLoss, focus: [for (final id in ids) (id, Muscle.chest)]);
      final p = generateSplit(SplitKind.fullBody, i);
      final host = p.sessions.firstWhere((s) => s.items.any((it) => ids.contains(it.exerciseId)));
      expect(host.items.take(2).map((it) => it.exerciseId), ids.reversed);
    });
  });

  test('E08-REQ-06.9 five sets on three exercises become three and two', () {
    // Épaules en Point faible, 4 × 30 min : le temps les coupe à 5 séries, avant sur 3 exercices (1, 2 et 2).
    final p = generateSplit(SplitKind.upperLower, input(4, 30, GlobalGoal.muscleGain, weak: {Muscle.shoulders}));
    expect([for (final it in seriesOf(p.sessions.first, Muscle.shoulders)) it.sets], [3, 2]);
  });

  test('E08-REQ-06.6 Tabata and EMOM are left as they are', () {
    final i = input(
      2,
      60,
      GlobalGoal.weightLoss,
      formats: FormatStyle.mix,
      weak: {Muscle.abs},
      goals: {Muscle.abs: TrainingGoal.endurance, Muscle.quads: TrainingGoal.endurance},
    );
    final p = generateSplit(SplitKind.fullBody, i);
    for (final (m, format) in [(Muscle.abs, ExerciseFormat.tabata), (Muscle.quads, ExerciseFormat.emom)]) {
      for (final s in p.sessions) {
        final timed = s.items.where((it) => it.muscle == m).toList();
        expect(timed.map((it) => it.format).toSet(), {format});
        expect(timed.length, greaterThan((setsOf(timed) / maxSetsPerExercise).ceil()), reason: 'encore dispersés');
      }
    }
  });

  test('E08-REQ-06.7 the supersets of a grouped session still link two exercises of two muscles', () {
    final p = generateSplit(SplitKind.fullBody, input(3, 60, GlobalGoal.weightLoss, formats: FormatStyle.supersets));
    final items = p.sessions.first.items;
    expect(items, hasLength(10));
    final linked = [
      for (var j = 0; j + 1 < items.length; j++)
        if (items[j].groupKey != null && items[j].groupKey == items[j + 1].groupKey)
          (items[j].muscle, items[j + 1].muscle),
    ];
    expect(linked, hasLength(4));
    expect(linked.every((pair) => pair.$1 != pair.$2), isTrue);
  });

  // Un groupe de tests par nombre de séances. La règle 06.2 se vérifie contre `main`, hors du dépôt : ici, les séries par
  // muscle des cas connus sont plus haut.
  group('sweep: E08-REQ-06.1, 06.3, 06.5, 06.7, 06.9, 06.11', () {
    for (var sessions = minSessionsPerWeek; sessions <= maxSessionsPerWeek; sessions++) {
      test('$sessions sessions, 30 to 90 min, every goal, status and format, with and without focus', () {
        var grouped = 0, scattered = 0;
        for (var minutes = minMinutesPerSession; minutes <= maxMinutesPerSession; minutes += minutesStep) {
          for (final goal in GlobalGoal.values) {
            for (final (strong, weak, goals) in [
              (const <Muscle>{}, const <Muscle>{}, const <Muscle, TrainingGoal>{}),
              ({Muscle.calves, Muscle.glutes}, {Muscle.shoulders}, const <Muscle, TrainingGoal>{}),
              (
                const <Muscle>{},
                {Muscle.chest, Muscle.shoulders, Muscle.abs},
                {
                  Muscle.abs: TrainingGoal.endurance,
                  Muscle.quads: TrainingGoal.endurance,
                  Muscle.chest: TrainingGoal.strength,
                },
              ),
              ({...Muscle.tracked}, const <Muscle>{}, const <Muscle, TrainingGoal>{}),
            ]) {
              for (final focus in [
                const <(String, Muscle)>[],
                [
                  for (final m in [Muscle.chest, Muscle.abs, Muscle.shoulders])
                    (catalogue.where((e) => e.muscle == m).last.id, m),
                ],
              ]) {
                final focusIds = {for (final (id, _) in focus) id};
                for (final formats in FormatStyle.values) {
                  final i = input(
                    sessions,
                    minutes,
                    goal,
                    formats: formats,
                    strong: strong,
                    weak: weak,
                    goals: goals,
                    focus: focus,
                  );
                  for (final p in programOptions(i)) {
                    final why = '$sessions × $minutes, ${goal.key}, ${formats.key}, ${p.split.key}';
                    for (final id in focusIds) {
                      final placed = p.sessions.expand((s) => s.items).where((it) => it.exerciseId == id);
                      expect(placed, hasLength(1), reason: '$why : $id');
                      expect((placed.single.format, placed.single.groupKey), (ExerciseFormat.series, null));
                    }
                    for (final s in p.sessions) {
                      expect(s.estimatedMinutes, lessThanOrEqualTo(minutes), reason: why);
                      if ((sessions, minutes) == (3, 60)) expect(s.items.length, lessThan(20), reason: why);
                      for (final key in {for (final it in s.items) ?it.groupKey}) {
                        final members = s.items.where((it) => it.groupKey == key);
                        expect(members, hasLength(generatedSupersetSize), reason: why);
                        expect({for (final it in members) it.muscle}, hasLength(2), reason: why);
                      }
                      for (final m in {for (final it in s.items) it.muscle}) {
                        final series = [
                          for (final it in seriesOf(s, m))
                            if (!focusIds.contains(it.exerciseId)) it,
                        ];
                        expect(series.every((it) => it.sets <= maxSetsPerExercise), isTrue, reason: why);
                        if (series.length <= fewest(series)) {
                          grouped++;
                          final sets = [for (final it in series) it.sets];
                          if (sets.isNotEmpty) {
                            expect(sets.reduce(math.max) - sets.reduce(math.min), lessThan(2), reason: '$why : $sets');
                          }
                          continue;
                        }
                        scattered++;
                        // En séries seules, un muscle reste dispersé seulement si le regrouper dépasse le temps.
                        if (formats != FormatStyle.sets || fewest(series) > 1) continue;
                        final kept = series.first;
                        final alone = GeneratedItem(
                          exerciseId: kept.exerciseId,
                          muscle: m,
                          sets: setsOf(series),
                          repsMin: kept.repsMin,
                          repsMax: kept.repsMax,
                          restSeconds: kept.restSeconds,
                        );
                        expect(
                          estimateMinutes([alone, ...s.items.where((it) => !series.contains(it))]),
                          greaterThan(minutes),
                          reason: '$why : ${m.key} pouvait être regroupé',
                        );
                      }
                    }
                  }
                }
              }
            }
          }
        }
        expect(scattered / (grouped + scattered), lessThan(0.1), reason: '$scattered dispersés, $grouped regroupés');
      });
    }
  });
}
