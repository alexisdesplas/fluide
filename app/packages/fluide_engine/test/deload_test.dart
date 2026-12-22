// Deload (E06-REQ-05 à 08) : la moitié des séries, des formats et des cibles.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

PlannedExercise _amrap({int? sets = 3, int? rounds, int? time, String? group}) =>
    PlannedExercise(format: ExerciseFormat.amrap, sets: sets, rounds: rounds, timeSeconds: time, groupKey: group);

void main() {
  test('E06-REQ-05.1 sets: half, rounded up, at least 1', () {
    final sets = [
      for (final n in [1, 2, 3, 4, 5, 6]) PlannedExercise(format: ExerciseFormat.series, sets: n, groupKey: 'g'),
    ];
    final deload = deloadExercises(sets);
    expect([for (final e in deload) e.sets], [1, 1, 2, 2, 3, 3]);
    expect({for (final e in deload) e.groupKey}, {'g'}, reason: 'le superset reste');
  });

  test('E06-REQ-06.1 Tabata 8 and EMOM 10: 4 and 5 rounds, nothing else', () {
    final deload = deloadExercises(const [
      PlannedExercise(format: ExerciseFormat.tabata, rounds: 8, timeSeconds: 240),
      PlannedExercise(format: ExerciseFormat.emom, sets: 4, rounds: 10),
    ]);
    expect([for (final e in deload) (e.sets, e.rounds, e.timeSeconds)], [(null, 4, 240), (4, 5, null)]);
  });

  test('E06-REQ-06.1 AMRAP of 12 min: 6 min, on each exercise of the circuit, with its sets and aimed rounds', () {
    final deload = deloadExercises([_amrap(group: 'a'), _amrap(group: 'a', time: 720, rounds: 5)]);
    expect([for (final e in deload) (e.sets, e.rounds, e.timeSeconds)], [(2, null, 360), (2, 3, 360)]);
  });

  test('E06-REQ-06.1 AMRAP without a set time: worked out from the sets before they are halved', () {
    // 3 × 3 séries de 80 s : 12 min, puis 6 ; sur les séries divisées, ce serait 8.
    final deload = deloadExercises([_amrap(group: 'a'), _amrap(group: 'a'), _amrap(group: 'a')]);
    expect({for (final e in deload) e.timeSeconds}, {360});
  });

  test('two AMRAP circuits side by side keep their own time; one without a group is alone', () {
    final deload = deloadExercises([
      _amrap(group: 'a', time: 600),
      _amrap(group: 'b', time: 900),
      _amrap(time: 480),
      _amrap(),
    ]);
    expect([for (final e in deload) e.timeSeconds], [300, 450, 240, 240]);
  });

  test('E06-REQ-08.1 target 12: 6; an odd one is rounded up; 0 stays 0', () {
    expect(
      [
        for (final n in [12, 13, 1, 0]) deloadTarget(n),
      ],
      [6, 7, 1, 0],
    );
  });
}
