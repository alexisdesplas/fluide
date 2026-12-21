// Propositions de la feuille Remplacer (E02-REQ-13, 14) : clé du mouvement portée d'`EQUIP_WORDS`,
// un exercice par autre matériel, puis le reste du muscle ; favoris en tête et qui tournent, douleur exclue.

import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/catalogue/replacements.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/workout_fixtures.dart';

const _dumbbellBench = 'developpe-couche-avec-halteres';
const _smithBench = 'developpe-couche-a-la-smith-machine';
const _machineBench = 'developpe-couche-a-la-machine';
const _cableBench = 'developpe-couche-au-cable';
const _inclineDumbbell = 'developpe-incline-avec-halteres'; // rang 0 des pecs
const _pecDeck = 'ecarte-a-la-machine-pour-pectoraux'; // rang 2
const _cableFly = 'ecartes-a-la-poulie'; // rang 3
const _pushUp = 'pompe'; // rang 8

void main() {
  late Catalogue catalogue;
  setUpAll(() => catalogue = loadWorkoutCatalogue());

  List<String> ids(List<CatalogueExercise> list) => [for (final e in list) e.id];

  group('movementKey (port of EQUIP_WORDS)', () {
    test('the name without its equipment, case ignored', () {
      expect(movementKey('Développé couché avec barre'), 'développé couché');
      expect(movementKey('Développé Couché à la Smith Machine'), 'développé couché');
      expect(movementKey('Développé couché à la machine'), 'développé couché');
      expect(movementKey('Développé Couché au Câble'), 'développé couché');
      expect(movementKey('Développé incliné à la machine Smith'), 'développé incliné');
      expect(movementKey('Écarté à la poulie basse'), 'écarté');
      expect(movementKey('Curl avec barre EZ'), 'curl');
      expect(movementKey('Pompes au poids du corps'), 'pompes');
    });

    test('a word that is not equipment stays', () {
      expect(movementKey('Développé couché avec haltères prise serrée'), 'développé couché prise serrée');
      expect(movementKey('Traction'), 'traction');
      expect(movementKey('Écarté à la machine pec deck'), 'écarté pec deck');
    });
  });

  group('E02-REQ-13 same movement, then the rest of the muscle', () {
    test('barbell bench press: dumbbells, Smith, machine, cable — one per other equipment', () {
      final r = replacementsFor(catalogue, bench);
      expect(ids(r.sameMovement), [_dumbbellBench, _smithBench, _machineBench, _cableBench]);
      expect(r.sameMovement.map((e) => e.equipment).toSet(), hasLength(4));
      expect(r.sameMovement.map((e) => e.equipment), isNot(contains(Equipment.barbell)));
    });

    test('the rest of the muscle, by catalogue rank, without the current exercise or the same-movement ones', () {
      final r = replacementsFor(catalogue, bench);
      expect(r.sameMuscle.map((e) => e.muscle).toSet(), {Muscle.chest});
      expect(ids(r.sameMuscle).take(4), [_inclineDumbbell, _pecDeck, _cableFly, 'developpe-couche-incline']);
      expect(ids(r.sameMuscle), isNot(contains(bench)));
      expect(ids(r.sameMuscle).toSet().intersection(ids(r.sameMovement).toSet()), isEmpty);
      final chest = catalogue.exercises.where((e) => e.muscle == Muscle.chest).length;
      expect(r.sameMovement.length + r.sameMuscle.length, chest - 1);
    });

    test('from a replacement, the original exercise comes back in the same movement', () {
      final r = replacementsFor(catalogue, _dumbbellBench);
      expect(ids(r.sameMovement), contains(bench));
      expect(ids(r.sameMovement), isNot(contains(_dumbbellBench)));
    });

    test('exercises marked pain are never offered, in either section', () {
      final r = replacementsFor(catalogue, bench, excluded: {_dumbbellBench, _pecDeck});
      expect(ids(r.sameMovement), [_smithBench, _machineBench, _cableBench]);
      expect(ids(r.sameMuscle), isNot(contains(_pecDeck)));
      expect(ids(r.sameMuscle), isNot(contains(_dumbbellBench)));
    });

    test('an unknown exercise has nothing to offer', () {
      final r = replacementsFor(catalogue, 'nope');
      expect(r.sameMovement, isEmpty);
      expect(r.sameMuscle, isEmpty);
    });
  });

  group('E02-REQ-14 favorites first, rotating', () {
    test('a favorite comes first, before better-ranked exercises', () {
      final r = replacementsFor(catalogue, bench, favorites: {_pushUp});
      expect(r.sameMuscle.first.id, _pushUp);
      expect(r.sameMuscle[1].id, _inclineDumbbell);
    });

    test('several favorites: never done first, then the least recently done; equal, the catalogue rank', () {
      final r = replacementsFor(
        catalogue,
        bench,
        favorites: {_inclineDumbbell, _pecDeck, _cableFly, _pushUp},
        history: {_inclineDumbbell: DateTime(2026, 12, 18), _pecDeck: DateTime(2026, 12, 11)},
      );
      expect(ids(r.sameMuscle).take(4), [_cableFly, _pushUp, _pecDeck, _inclineDumbbell]);
    });

    test('done the next time, a favorite goes to the back of the favorites', () {
      final favorites = {_inclineDumbbell, _pecDeck};
      final first = replacementsFor(catalogue, bench, favorites: favorites);
      expect(ids(first.sameMuscle).take(2), [_inclineDumbbell, _pecDeck]);
      final then = replacementsFor(
        catalogue,
        bench,
        favorites: favorites,
        history: {_inclineDumbbell: DateTime(2026, 12, 21)},
      );
      expect(ids(then.sameMuscle).take(2), [_pecDeck, _inclineDumbbell]);
    });

    test('after the favorites, exercises already done, then the catalogue rank', () {
      final r = replacementsFor(
        catalogue,
        bench,
        favorites: {_cableFly},
        history: {_pushUp: DateTime(2026, 12, 1), _cableFly: DateTime(2026, 12, 2)},
      );
      expect(ids(r.sameMuscle).take(3), [_cableFly, _pushUp, _inclineDumbbell]);
    });

    test('the same order picks the exercise of each equipment: a favorite variant wins its equipment', () {
      const machine = 'curl-au-pupitre-a-la-machine', ez = 'curl-au-pupitre-avec-barre-ez';
      const straight = 'curl-au-pupitre-avec-barre'; // barre aussi, rang 18 contre 7 pour la barre EZ
      expect(ids(replacementsFor(catalogue, machine).sameMovement), contains(ez));
      final r = replacementsFor(catalogue, machine, favorites: {straight});
      expect(r.sameMovement.first.id, straight);
      expect(ids(r.sameMovement), isNot(contains(ez)));
      expect(ids(r.sameMuscle), contains(ez));
    });
  });

  test('disliked exercises come after the other non-favorites, favorites stay first', () {
    final r = replacementsFor(
      catalogue,
      bench,
      favorites: {_cableFly},
      disliked: {_inclineDumbbell, _pushUp, _machineBench},
      history: {_pushUp: DateTime(2026, 12, 1)},
    );
    expect(ids(r.sameMuscle).take(2), [_cableFly, _pecDeck]);
    final chest = ids(r.sameMuscle);
    expect(chest.sublist(chest.length - 2), [_pushUp, _inclineDumbbell], reason: 'done first, then rank');
    expect(ids(r.sameMovement).last, _machineBench);
  });
}
