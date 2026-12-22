// Mouvements à faire progresser : trois au plus (E03-REQ-16), en tête de séance avec leur superset (E03-REQ-17),
// séance type d'accueil d'un mouvement absent du programme (E03-REQ-19).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

/// Élément de séance pour les tests : exercice et clé de groupe.
typedef _Item = (String id, String? group);

List<String> _ids(List<_Item> items) => [for (final (id, _) in items) id];

List<_Item> _first(List<_Item> items, Set<String> focus) =>
    focusFirst(items, groupKeyOf: (i) => i.$2, isFocus: (i) => focus.contains(i.$1));

void main() {
  group('E03-REQ-16 three at most', () {
    test('16.1 choose A, B, C: the three, in the order of the choice', () {
      var focus = <String>[];
      for (final id in ['A', 'B', 'C']) {
        focus = withFocus(focus, id);
      }
      expect(focus, ['A', 'B', 'C']);
      expect(focusMax, 3);
    });

    test('16.2 a fourth choice: the oldest leaves', () {
      expect(withFocus(['A', 'B', 'C'], 'D'), ['B', 'C', 'D']);
    });

    test('16.2 chosen again: it becomes the most recent, nothing leaves', () {
      expect(withFocus(['A', 'B', 'C'], 'A'), ['B', 'C', 'A']);
      expect(withFocus(['A'], 'A'), ['A']);
    });

    test('the list given is not changed', () {
      final focus = ['A', 'B', 'C'];
      withFocus(focus, 'D');
      expect(focus, ['A', 'B', 'C']);
    });
  });

  group('E03-REQ-17 first in the Séance', () {
    test('17.1 Haut A: bench, row, overhead press; press chosen → press, bench, row', () {
      expect(_ids(_first([('bench', null), ('row', null), ('press', null)], {'press'})), ['press', 'bench', 'row']);
    });

    test('17.1 with its superset: press and curl first, in their order; then the rest in order', () {
      final items = [('bench', null), ('row', null), ('press', 'g1'), ('curl', 'g1'), ('dips', null)];
      expect(_ids(_first(items, {'press'})), ['press', 'curl', 'bench', 'row', 'dips']);
      expect(_ids(_first(items, {'curl'})), ['press', 'curl', 'bench', 'row', 'dips']);
    });

    test('17.1 two chosen in the same Séance: both first, in the order of the template', () {
      final items = [('bench', null), ('row', null), ('press', null), ('raise', null)];
      expect(_ids(_first(items, {'raise', 'row'})), ['row', 'raise', 'bench', 'press']);
    });

    test('nothing chosen in the Séance: the order of the template', () {
      final items = [('bench', 'g1'), ('row', 'g1'), ('press', null)];
      expect(_ids(_first(items, {'squat'})), ['bench', 'row', 'press']);
    });

    test('the same group key further on is another block', () {
      final items = [('a', 'g'), ('b', 'g'), ('c', null), ('d', 'g')];
      expect(_ids(_first(items, {'d'})), ['d', 'a', 'b', 'c']);
    });

    test('empty Séance: empty', () {
      expect(_first(const [], {'a'}), isEmpty);
    });
  });

  group('E03-REQ-19 host template of a movement outside the program', () {
    test('19.1 Haut A has 2 shoulder items, Haut B 1: Haut A', () {
      expect(
        templateForMuscle([
          [Muscle.chest, Muscle.shoulders, Muscle.shoulders],
          [Muscle.shoulders, Muscle.back],
        ], Muscle.shoulders),
        0,
      );
      expect(
        templateForMuscle([
          [Muscle.shoulders, Muscle.back],
          [Muscle.chest, Muscle.shoulders, Muscle.shoulders],
        ], Muscle.shoulders),
        1,
      );
    });

    test('19.1 a tie: the first', () {
      expect(
        templateForMuscle([
          [Muscle.quads],
          [Muscle.shoulders],
          [Muscle.shoulders, null],
        ], Muscle.shoulders),
        1,
      );
    });

    test('19.1 no template works the muscle: the first template of the program', () {
      expect(
        templateForMuscle([
          [Muscle.quads],
          [Muscle.chest, null],
        ], Muscle.shoulders),
        0,
      );
      expect(templateForMuscle([<Muscle?>[]], Muscle.shoulders), 0);
    });

    test('no template: null', () {
      expect(templateForMuscle(const [], Muscle.shoulders), isNull);
    });
  });
}
