// Superset (E07-REQ-15, 17) : règle de la PWA (`groupOf`, `logSet` de js/store.js, test/weekly-volume.test.js),
// puis la matrice de la story « Alexis enchaîne en superset ».

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

/// Membre en séries du groupe [key], [done] séries faites sur [planned].
SupersetSlot slot(String? key, {int done = 0, int planned = 3, bool timed = false}) =>
    SupersetSlot(groupKey: key, isTimed: timed, done: done, planned: planned);

void main() {
  group('members', () {
    test('PWA case: two linked exercises form a superset; alone in its group, no superset', () {
      final slots = [slot('a'), slot('a'), slot(null), slot('b')];
      expect(supersetMembers(slots, 0), [0, 1]);
      expect(supersetMembers(slots, 1), [0, 1]);
      expect(supersetMembers(slots, 2), isNull);
      expect(supersetMembers(slots, 3), isNull, reason: 'alone in its group');
      expect(supersetMembers([slot('t'), slot('t'), slot('t')], 2), [0, 1, 2], reason: 'triset');
    });

    test('only contiguous members in series: a timed format breaks the group', () {
      expect(supersetMembers([slot('a'), slot('a', timed: true), slot('a')], 0), isNull);
      expect(supersetMembers([slot('a'), slot('b'), slot('a')], 0), isNull);
      expect(supersetMembers([slot('a'), slot('a'), slot('b'), slot('b')], 3), [2, 3]);
    });

    test('E07-REQ-17 three at most: the first three are linked, the next ones are alone', () {
      final slots = [for (var i = 0; i < 5; i++) slot('a')];
      expect(supersetMembers(slots, 0), [0, 1, 2]);
      expect(supersetMembers(slots, 2), [0, 1, 2]);
      expect(supersetMembers(slots, 3), isNull);
      expect(supersetMembers(slots, 4), isNull);
      expect(maxSupersetSize, 3);
    });

    test('out of range: no superset', () {
      expect(supersetMembers([slot('a'), slot('a')], 5), isNull);
      expect(supersetMembers(const [], 0), isNull);
    });

    test('rounds: the exercise with the most planned sets', () {
      final slots = [slot('a', planned: 4), slot('a', planned: 3)];
      expect(supersetRounds(slots, [0, 1]), 4);
    });
  });

  test('a replacement goes on at the round of the exercise it replaces', () {
    final slots = withReplacedRounds(const [
      SupersetSlot(itemId: 'i0', done: 1, planned: 1),
      SupersetSlot(groupKey: 'a', itemId: 'i0', planned: 2),
      SupersetSlot(groupKey: 'a', itemId: 'i1', done: 1, planned: 3),
    ]);
    expect([for (final s in slots) (s.done, s.planned)], [(1, 1), (1, 3), (1, 3)]);
    expect(stepAfterSet([...slots]..[1] = slots[1].withDone(2), 1), const SupersetChain(2));
  });

  group('E07-REQ-17.1 detached beyond the limit', () {
    test('a fourth member of the same group is detached; groups of three or less are kept', () {
      expect(detachedBeyondLimit(['a', 'a', 'a', 'a']), {3});
      expect(detachedBeyondLimit(['a', 'a', 'a', 'a', 'a', null, 'b', 'b']), {3, 4});
      expect(detachedBeyondLimit(['a', 'a', 'a', null, 'a', 'a']), isEmpty, reason: 'two separate runs');
      expect(detachedBeyondLimit([null, 'a', 'a', 'b', 'b', 'b']), isEmpty);
      expect(detachedBeyondLimit(const []), isEmpty);
    });
  });

  group('E07-REQ-15 step after a set', () {
    test('15.1 bench noted (round 1): row right away, without rest', () {
      final slots = [slot('a', done: 1), slot('a')];
      expect(stepAfterSet(slots, 0), const SupersetChain(1));
    });

    test('15.2 row noted (round 1): rest of the row, then bench (round 2)', () {
      final slots = [slot('a', done: 1), slot('a', done: 1)];
      expect(stepAfterSet(slots, 1), const SupersetRest(0, lastMember: 1));
    });

    test('15.3 bench 4 sets, row 3: in round 4, after the bench, the group is done', () {
      final round3 = [slot('a', done: 3, planned: 4), slot('a', done: 3)];
      expect(stepAfterSet(round3, 1), const SupersetRest(0, lastMember: 1), reason: 'round 4 is left');
      final round4 = [slot('a', done: 4, planned: 4), slot('a', done: 3)];
      expect(stepAfterSet(round4, 0), const SupersetDone(lastMember: 1), reason: 'no row in round 4');
    });

    test('a member with more planned sets goes on alone, with the rest of the last member', () {
      final slots = [slot('a', done: 3), slot('a', done: 3, planned: 4)];
      expect(stepAfterSet(slots, 1), const SupersetRest(1, lastMember: 1));
    });

    test('triset: A then B then C without rest, then rest and back to A', () {
      expect(stepAfterSet([slot('t', done: 1), slot('t'), slot('t')], 0), const SupersetChain(1));
      expect(stepAfterSet([slot('t', done: 1), slot('t', done: 1), slot('t')], 1), const SupersetChain(2));
      expect(
        stepAfterSet([slot('t', done: 1), slot('t', done: 1), slot('t', done: 1)], 2),
        const SupersetRest(0, lastMember: 2),
      );
    });

    test('a finished member is skipped in the chain', () {
      final slots = [slot('t', done: 3, planned: 3), slot('t', done: 2, planned: 2), slot('t', done: 2)];
      expect(stepAfterSet(slots, 0), const SupersetChain(2));
    });

    test('the last member done first (moved by hand): rest, then the first open member', () {
      final slots = [slot('a'), slot('a', done: 1)];
      expect(stepAfterSet(slots, 1), const SupersetRest(0, lastMember: 1));
    });

    test('outside a superset: no step (classic sets, E02)', () {
      expect(stepAfterSet([slot(null, done: 1), slot(null)], 0), isNull);
      expect(stepAfterSet([slot('a', done: 1), slot('b')], 0), isNull);
      expect(stepAfterSet([for (var i = 0; i < 4; i++) slot('a', done: i == 3 ? 1 : 0)], 3), isNull);
    });
  });
}
