// AMRAP : durée, circuit, tours finis, exercice en cours et cible suivante (E07-REQ-12 à 14, 20).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  test('E07-REQ-14.1 80 s per planned set, between 8 and 20 minutes', () {
    expect(amrapSeconds(9), 12 * 60);
    expect(amrapSeconds(3), 8 * 60);
    expect(amrapSeconds(20), 20 * 60);
    expect(amrapSeconds(0), 8 * 60);
  });

  test('the circuit is the run of entries with the same group; without a group, the exercise alone', () {
    const keys = ['g', null, 'g', 'g', 'g', 'h', null];
    expect(amrapMembers(keys, 0), [0]);
    expect(amrapMembers(keys, 1), [1]);
    for (final i in [2, 3, 4]) {
      expect(amrapMembers(keys, i), [2, 3, 4]);
    }
    expect(amrapMembers(keys, 5), [5]);
    expect(amrapMembers(keys, 6), [6]);
  });

  test('E07-REQ-12.1 the exercises follow each other, and the last one leads back to the first', () {
    expect(amrapCurrent([0, 0, 0]), 0);
    expect(amrapCurrent([1, 0, 0]), 1);
    expect(amrapCurrent([1, 1, 0]), 2);
    expect(amrapCurrent([1, 1, 1]), 0);
    expect(amrapCurrent([4]), 0);
  });

  test('E07-REQ-13.1 a round counts once every exercise is done', () {
    expect(amrapRounds([0, 0, 0]), 0);
    expect(amrapRounds([6, 5, 5]), 5);
    expect(amrapRounds([5, 5, 5]), 5);
    expect(amrapRounds([]), 0);
  });

  test('E07-REQ-20.1 5 rounds done: 6 rounds next time', () => expect(nextAmrapRounds(5), 6));
}
