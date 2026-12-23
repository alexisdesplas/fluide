// La séance au lieu du jour (E05-REQ-07 à 16), sur le catalogue livré avec l'app.

import 'dart:math';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

import 'support/catalogue.dart';

void main() {
  final catalogue = {for (final e in loadPlaceExercises()) e.id: e};
  PlaceExercise ex(String id, {double? last, Equipment? equipment}) {
    final e = catalogue[id]!;
    return PlaceExercise(
      id: e.id,
      pwaName: e.pwaName,
      muscle: e.muscle,
      equipment: equipment ?? e.equipment,
      lastLoadKg: last,
    );
  }

  final byRank = catalogue.values.toList();
  Iterable<PlaceExercise> candidates(Muscle muscle) => byRank.where((e) => e.muscle == muscle);

  PlaceLine line(
    String id, {
    double? kg,
    ExerciseFormat format = ExerciseFormat.series,
    int rest = 90,
    String? group,
    int? time,
  }) => PlaceLine(
    id: 'line-$id',
    exercise: ex(id),
    muscle: catalogue[id]!.muscle,
    format: format,
    referenceKg: kg,
    restSeconds: rest,
    groupKey: group,
    timeSeconds: time,
  );

  PlaceDescription home({
    List<double>? dumbbells = const [5],
    List<double>? kettlebells,
    double? barbellMax,
    List<EquipmentFamily> families = const [EquipmentFamily.dumbbell, EquipmentFamily.bodyweight],
    List<PlaceExtra> extras = const [PlaceExtra.chair],
  }) => PlaceDescription(
    kind: PlaceKind.home,
    families: families,
    dumbbellsKg: dumbbells,
    kettlebellsKg: kettlebells,
    barbellMaxKg: barbellMax,
    extras: extras,
  );
  final street = PlaceDescription(
    kind: PlaceKind.street,
    families: const [EquipmentFamily.bodyweight],
    extras: const [PlaceExtra.pullup, PlaceExtra.dips],
  );

  const squat = 'squat-avec-barre',
      bench = 'developpe-couche-avec-barre',
      dumbbellBench = 'developpe-couche-avec-halteres';
  const pulldown = 'tirage-vertical-a-la-poulie', pullUp = 'traction';
  const lateralRaise = 'elevation-laterale-avec-halteres';

  group('placeNeedsOf (port of needsOf)', () {
    for (final (equipment, name, needs) in <(Equipment, String, Set<PlaceNeed>)>[
      (Equipment.barbell, 'Développé couché avec barre', {PlaceNeed.bench}),
      (Equipment.dumbbell, 'Développé incliné avec haltères', {PlaceNeed.incline}),
      (Equipment.dumbbell, 'Développé Couché au Sol avec Haltères', {}),
      (Equipment.dumbbell, 'Élévation latérale inclinée avec haltère à un bras', {}),
      (Equipment.barbell, 'Hip thrust à la barre', {PlaceNeed.seat}),
      (Equipment.dumbbell, 'Curl assis avec haltères', {PlaceNeed.seat}),
      (Equipment.bodyweight, 'Traction', {PlaceNeed.pullup}),
      (Equipment.bodyweight, 'Tractions lestées', {PlaceNeed.gym, PlaceNeed.pullup}),
      (Equipment.band, 'Traction assistée par bande élastique', {}),
      (Equipment.bodyweight, 'Dips', {PlaceNeed.dips}),
      (Equipment.bodyweight, 'Dips sur banc', {PlaceNeed.bench}),
      (Equipment.bodyweight, 'Rowing avec anneaux', {PlaceNeed.rings}),
      (Equipment.bodyweight, 'Roue abdominale', {PlaceNeed.gym}),
      (Equipment.bodyweight, 'Pompe inclinée', {PlaceNeed.seat}),
      (Equipment.machine, 'Curl assis incliné à la poulie', {}),
    ]) {
      test('$name (${equipment.name})', () => expect(placeNeedsOf(equipment, name), needs));
    }

    test(
      'an adjustable bench is a flat bench and a seat; a flat bench is no adjustable one; a chair is only a seat',
      () {
        bool meets(List<PlaceExtra> extras, PlaceNeed need) => placeMeets(home(extras: extras), need);
        expect(meets([PlaceExtra.incline], PlaceNeed.bench), isTrue);
        expect(meets([PlaceExtra.incline], PlaceNeed.seat), isTrue);
        expect(meets([PlaceExtra.bench], PlaceNeed.incline), isFalse);
        expect(meets([PlaceExtra.bench], PlaceNeed.seat), isTrue);
        expect(meets([PlaceExtra.chair], PlaceNeed.bench), isFalse);
        expect(meets(PlaceExtra.values, PlaceNeed.gym), isFalse);
        expect(placeMeets(PlaceDescription.gym, PlaceNeed.gym), isTrue);
      },
    );
  });

  group('closeLoad', () {
    test('E05-REQ-09.1 5 kg dumbbells: 5.5 kg is done with 5, 8 kg is not (62 %, slow tempo is another story)', () {
      expect(closeLoad(home(), Equipment.dumbbell, 5.5), 5);
      expect(closeLoad(home(), Equipment.dumbbell, 8), isNull);
    });

    test('E05-REQ-09.1 the heaviest below first, from 85 %; else the lightest above, up to 125 %', () {
      final place = home(dumbbells: [8, 10, 12]);
      expect(closeLoad(place, Equipment.dumbbell, 11.9), closeTo(12, 0.001), reason: '10 ne fait que 84 %');
      expect(closeLoad(place, Equipment.dumbbell, 11.5), 10);
      expect(closeLoad(place, Equipment.dumbbell, 6.4), 8);
      expect(closeLoad(place, Equipment.dumbbell, 6.3), isNull);
      expect(closeLoad(place, Equipment.dumbbell, 14), 12);
      expect(closeLoad(place, Equipment.dumbbell, 14.2), isNull);
    });

    test('a barbell up to a maximum; no list, the target itself', () {
      final place = home(families: EquipmentFamily.values, dumbbells: null, barbellMax: 60);
      expect(closeLoad(place, Equipment.barbell, 57.5), 57.5);
      expect(closeLoad(place, Equipment.barbell, 70), 60);
      expect(closeLoad(place, Equipment.barbell, 80), isNull);
      expect(closeLoad(place, Equipment.dumbbell, 21), 21);
      expect(closeLoad(place, Equipment.machine, 33), 33);
    });
  });

  group('placeObstacle (E05-REQ-08)', () {
    test('E05-REQ-08.1 the equipment, then what is around, then the load', () {
      expect(placeObstacle(home(), ex(bench), 40), const MissingEquipment(Equipment.barbell));
      expect(placeObstacle(home(), ex(dumbbellBench), 20), const MissingNeed(PlaceNeed.bench));
      expect(placeObstacle(home(), ex(lateralRaise), 8), const NoCloseLoad(8));
      expect(placeObstacle(home(), ex(lateralRaise), 5.5), isNull);
      expect(placeObstacle(street, ex(pullUp), 0), isNull);
      expect(placeObstacle(PlaceDescription.gym, ex('roulade-avec-roue-abdominale'), 0), isNull);
    });
  });

  group('adaptToPlace', () {
    List<PlaceDecision> adapt(PlaceDescription place, List<PlaceLine> lines, {List<PlaceExercise>? among}) =>
        adaptToPlace(place, lines, candidatesOf: (m) => among?.where((e) => e.muscle == m) ?? candidates(m));

    test('E05-REQ-07.1 at the gym nothing changes, loads included', () {
      final lines = [line(squat, kg: 81.3), line(bench), line('roulade-avec-roue-abdominale')];
      final decisions = adapt(PlaceDescription.gym, lines);
      expect(decisions.map((d) => d.outcome), everyElement(PlaceOutcome.kept));
      expect(decisions.map((d) => d.weightKg), [81.3, null, null]);
    });

    test('E05-REQ-11.1, 14.1 barbell bench at 40, no barbell, 20 kg dumbbells: dumbbell bench at 20', () {
      final d = adapt(home(dumbbells: [10, 20], extras: [PlaceExtra.bench]), [line(bench, kg: 40)]).single;
      expect((d.outcome, d.exercise!.id, d.weightKg), (PlaceOutcome.sameMovement, dumbbellBench, 20));
      expect(d.obstacle, const MissingEquipment(Equipment.barbell));
    });

    test('E05-REQ-14.1 a replacement already done keeps its own last load; never done, the usual one', () {
      final place = home(dumbbells: [10, 16, 20], extras: [PlaceExtra.bench]);
      final known = adapt(place, [line(bench, kg: 40)], among: [ex(dumbbellBench, last: 16)]).single;
      expect(known.weightKg, 16);
      final other = adapt(place, [line(pulldown, kg: 45)], among: [ex('rowing-unilateral-avec-haltere')]).single;
      expect((other.outcome, other.weightKg), (PlaceOutcome.sameMuscle, 20), reason: '45 kg de poulie ne disent rien');
    });

    for (final (label, last, kg) in [
      ('never done', null, 20.0),
      ('last noted at 0 kg', 0.0, 20.0),
      ('done at 10 kg', 10.0, 10.0),
    ]) {
      test('E05-REQ-14.1 a band $label never takes the 80 kg of the barbell it replaces', () {
        final place = home(families: const [EquipmentFamily.band]);
        final d = adapt(
          place,
          [line('souleve-de-terre-roumain', kg: 80)],
          among: [ex('souleve-de-terre-roumain-avec-elastique', last: last)],
        ).single;
        expect((d.outcome, d.weightKg), (PlaceOutcome.sameMovement, kg));
      });
    }

    for (final (bandKg, label, id, family, last, kg) in [
      (null, 'a barbell never done', 'souleve-de-terre-roumain', EquipmentFamily.barbell, null, 20.0),
      (null, 'dumbbells never done', 'souleve-de-terre-roumain-avec-halteres', EquipmentFamily.dumbbell, null, 10.0),
      (0.0, 'a barbell never done', 'souleve-de-terre-roumain', EquipmentFamily.barbell, null, 20.0),
      (0.0, 'dumbbells never done', 'souleve-de-terre-roumain-avec-halteres', EquipmentFamily.dumbbell, null, 10.0),
      (80.0, 'a barbell never done', 'souleve-de-terre-roumain', EquipmentFamily.barbell, null, 40.0),
      (80.0, 'dumbbells never done', 'souleve-de-terre-roumain-avec-halteres', EquipmentFamily.dumbbell, null, 20.0),
      (80.0, 'a barbell done at 50 kg', 'souleve-de-terre-roumain', EquipmentFamily.barbell, 50.0, 50.0),
      (10.0, 'a barbell never done', 'souleve-de-terre-roumain', EquipmentFamily.barbell, null, 10.0),
      (10.0, 'dumbbells never done', 'souleve-de-terre-roumain-avec-halteres', EquipmentFamily.dumbbell, null, 5.0),
      (10.0, 'a barbell done at 50 kg', 'souleve-de-terre-roumain', EquipmentFamily.barbell, 50.0, 50.0),
    ]) {
      test('E05-REQ-14.1 a band at $bandKg kg replaced by $label: $kg kg', () {
        final d = adapt(
          home(families: [family], dumbbells: null),
          [line('souleve-de-terre-roumain-avec-elastique', kg: bandKg)],
          among: [ex(id, last: last)],
        ).single;
        expect((d.outcome, d.weightKg), (PlaceOutcome.sameMovement, kg));
      });
    }

    test(
      'E05-REQ-14.1 a barbell last noted at 0 kg starts from its usual load, not from the dumbbells it replaces',
      () {
        final place = home(families: const [EquipmentFamily.barbell]);
        final d = adapt(
          place,
          [line('souleve-de-terre-roumain-avec-halteres', kg: 40)],
          among: [ex('souleve-de-terre-roumain', last: 0)],
        ).single;
        expect((d.outcome, d.weightKg), (PlaceOutcome.sameMovement, 40));
      },
    );

    test('E05-REQ-12.1 a cable pulldown at the street becomes a pull-up', () {
      final d = adapt(street, [line(pulldown, kg: 45)]).single;
      expect((d.outcome, d.exercise!.id, d.weightKg), (PlaceOutcome.sameMuscle, pullUp, null));
    });

    test('E05-REQ-12.2 never an exercise of another line: planned later, or already taken', () {
      final planned = adapt(street, [line(pulldown, kg: 45), line(pullUp)]);
      expect(planned.first.exercise!.id, isNot(pullUp));
      expect(planned.last.exercise!.id, pullUp);
      final twice = adapt(street, [line(pulldown, kg: 45), line('tirage-vertical-a-la-poulie-prise-large', kg: 45)]);
      expect(twice.map((d) => d.exercise!.id).toSet(), hasLength(2));
    });

    test('never picked by itself: too hard or too easy (NOT_AUTO)', () {
      final d = adapt(street, [line(bench, kg: 60)], among: [ex('pompes-sur-les-genoux'), ex('pompe')]).single;
      expect(d.exercise!.id, 'pompe');
    });

    test('E05-REQ-13.1 nothing feasible: removed, the muscle gone unless another line works it', () {
      final only = [ex('curl-des-ischio-jambiers-assis'), ex(pullUp)];
      final gone = adapt(street, [line('curl-des-ischio-jambiers-assis', kg: 30), line(pullUp)], among: only);
      expect(gone.first.outcome, PlaceOutcome.removed);
      expect(musclesGone(gone), {Muscle.hamstrings});
      final some = adapt(street, [line(pulldown, kg: 45), line(pullUp)], among: const []);
      expect(some.first.isRemoved, isTrue);
      expect(musclesGone(some), isEmpty);
    });

    test('only the load changes: 6 kg planned, 5 kg here', () {
      final d = adapt(home(), [line(lateralRaise, kg: 5.8)]).single;
      expect((d.outcome, d.weightKg, d.targetKg), (PlaceOutcome.load, 5, 5.8));
    });

    test('no reference on loaded equipment: judged on the usual load, and nothing written when it is there', () {
      expect(adapt(home(dumbbells: [3]), [line(lateralRaise)]).single.obstacle, const NoCloseLoad(8));
      final light = adapt(home(), [line(lateralRaise)]).single;
      expect((light.outcome, light.weightKg, light.targetKg), (PlaceOutcome.slowTempo, 5, 8));
      final d = adapt(home(dumbbells: [8]), [line(lateralRaise)]).single;
      expect((d.outcome, d.weightKg), (PlaceOutcome.kept, null));
    });

    group('slow tempo (E05-REQ-10, 19)', () {
      const press = 'developpe-couche-au-sol-avec-halteres';

      test('E05-REQ-10.1, 19.1 dumbbell press planned at 8 kg, 5 kg dumbbells at Home (62 %): same exercise at 5', () {
        final d = adapt(home(), [line(press, kg: 8)]).single;
        expect((d.outcome, d.exercise!.id, d.weightKg, d.targetKg), (PlaceOutcome.slowTempo, press, 5, 8));
        expect((d.isReplaced, d.isRemoved, d.obstacle, d.restSeconds), (false, false, null, 90));
      });

      test('E05-REQ-10.1 planned at 12 kg, 5 kg dumbbells (42 %): no tempo, the chain of story 2 goes on', () {
        final d = adapt(home(), [line(press, kg: 12)]).single;
        expect(d.outcome, isNot(PlaceOutcome.slowTempo));
        expect(d.obstacle, const NoCloseLoad(12));
      });

      test('E05-REQ-10.1 bounds: 50 % is tempo, 84.9 % is tempo, 85 % is done as is', () {
        PlaceDecision at(double kg) => adapt(home(dumbbells: [8.5]), [line(press, kg: kg)]).single;
        expect((at(17).outcome, at(17).weightKg), (PlaceOutcome.slowTempo, 8.5));
        expect(at(17.2).outcome, isNot(PlaceOutcome.slowTempo), reason: '49 %');
        expect((at(8.5 / 0.849).outcome, at(8.5 / 0.849).weightKg), (PlaceOutcome.slowTempo, 8.5));
        expect((at(10).outcome, at(10).weightKg), (PlaceOutcome.load, 8.5));
      });

      test('a close load above wins over the tempo: 125 % at most', () {
        final d = adapt(home(dumbbells: [5, 10]), [line(press, kg: 8)]).single;
        expect((d.outcome, d.weightKg), (PlaceOutcome.load, 10));
      });

      test('E05-REQ-10.1 never for AMRAP, EMOM, Tabata or a circuit', () {
        for (final format in [ExerciseFormat.amrap, ExerciseFormat.emom, ExerciseFormat.tabata]) {
          final d = adapt(home(), [line(press, kg: 8, format: format)]).single;
          expect(d.outcome, isNot(PlaceOutcome.slowTempo), reason: format.name);
        }
        final circuit = adapt(home(), [
          PlaceLine(
            id: 'c',
            exercise: ex(press),
            muscle: Muscle.chest,
            isCircuit: true,
            referenceKg: 8,
            restSeconds: 60,
          ),
        ]).single;
        expect(circuit.outcome, PlaceOutcome.kept);
      });

      test('E05-REQ-11.1 only the planned exercise: a replacement at 50–85 % of its load is skipped', () {
        // Le développé haltères visé à 8 kg (sa dernière charge), haltères de 5 kg : 62 %, faisable en tempo s'il était
        // prévu ; comme remplaçant du développé barre, il est écarté.
        final place = home(extras: [PlaceExtra.bench]);
        final light = ex(dumbbellBench, last: 8);
        expect(placeObstacle(place, light, 8), const NoCloseLoad(8));
        expect(slowTempoLoad(place, Equipment.dumbbell, 8), 5);

        final other = adapt(place, [line(bench, kg: 16)], among: [light, ex('pompe')]).single;
        expect((other.outcome, other.exercise!.id), (PlaceOutcome.sameMuscle, 'pompe'));
        final none = adapt(place, [line(bench, kg: 16)], among: [light]).single;
        expect(none.outcome, PlaceOutcome.removed);

        final both = adapt(place, [line(bench, kg: 16), line(press, kg: 8)], among: [light, ex(press), ex('pompe')]);
        expect(both.first.exercise!.id, isNot(dumbbellBench));
        expect([for (final d in both) d.outcome], [PlaceOutcome.sameMuscle, PlaceOutcome.slowTempo]);
        for (final d in both.where((d) => d.isSlowTempo)) {
          expect(d.exercise, d.line.exercise, reason: 'tempo for a planned exercise only');
        }
      });

      test('no list of loads at the place: never a slow tempo', () {
        expect(slowTempoLoad(home(dumbbells: null), Equipment.dumbbell, 8), isNull);
        expect(slowTempoLoad(home(), Equipment.machine, 8), isNull);
        expect(slowTempoLoad(home(), Equipment.dumbbell, 8), 5);
        expect(slowTempoLoad(home(), Equipment.dumbbell, 0), isNull);
      });
    });

    test('EMOM, Tabata and AMRAP keep their format and change exercise; a circuit never changes', () {
      final decisions = adapt(street, [
        line(pulldown, kg: 45, format: ExerciseFormat.emom),
        const PlaceLine(
          id: 'c',
          isCircuit: true,
          muscle: Muscle.shoulders,
          format: ExerciseFormat.tabata,
          restSeconds: 60,
        ),
      ]);
      expect(decisions.first.exercise!.id, pullUp);
      expect(decisions.last.outcome, PlaceOutcome.kept);
    });

    test('a superset that loses its last member: the new last rests the shorter of the two', () {
      List<int> rests(int first, int last) => [
        for (final d in adapt(street, [
          line(pullUp, rest: first, group: 'a'),
          line('curl-des-ischio-jambiers-assis', rest: last, group: 'a'),
        ], among: const []))
          if (!d.isRemoved) d.restSeconds,
      ];
      expect(rests(120, 60), [60]);
      expect(rests(30, 90), [30]);
    });

    test('an AMRAP that loses the member with the time gives it to the next', () {
      final decisions = adapt(street, [
        line('curl-des-ischio-jambiers-assis', format: ExerciseFormat.amrap, group: 'a', time: 900),
        line(pullUp, format: ExerciseFormat.amrap, group: 'a'),
        line('pompe', format: ExerciseFormat.amrap, group: 'a'),
      ], among: const []);
      expect(
        [
          for (final d in decisions)
            if (!d.isRemoved) d.timeSeconds,
        ],
        [900, null],
      );
    });

    test('E05-REQ-16.1 any session, any place: never a longer rest, more sets or a new muscle', () {
      final random = Random(5);
      final all = catalogue.values.toList();
      T pick<T>(List<T> from) => from[random.nextInt(from.length)];
      final places = [
        street,
        home(),
        home(dumbbells: [8, 16], extras: PlaceExtra.values),
        home(families: EquipmentFamily.values, dumbbells: null, barbellMax: 40),
      ];
      for (var round = 0; round < 200; round++) {
        final lines = <PlaceLine>[
          for (var i = 0; i < 8; i++)
            () {
              final e = pick(all), group = random.nextBool() ? 'g${i ~/ 3}' : null;
              return PlaceLine(
                id: '$i',
                exercise: e,
                muscle: e.muscle,
                format: group == null
                    ? pick(ExerciseFormat.values)
                    : pick([ExerciseFormat.series, ExerciseFormat.amrap]),
                referenceKg: pick([null, 0, 5, 12, 40, 80]),
                restSeconds: pick([30, 60, 120]),
                groupKey: group,
                timeSeconds: pick([null, 600]),
              );
            }(),
        ];
        final place = pick(places);
        final decisions = adapt(place, lines);
        expect(decisions.map((d) => d.line), lines);
        final ids = [
          for (final d in decisions)
            if (d.isReplaced) d.exercise!.id,
        ];
        expect(ids.toSet(), hasLength(ids.length));
        expect(ids.toSet().intersection({for (final l in lines) l.exercise!.id}), isEmpty);
        for (final d in decisions) {
          expect(d.restSeconds, lessThanOrEqualTo(d.line.restSeconds));
          if (d.isRemoved) continue;
          expect(d.exercise!.muscle, d.line.muscle);
          expect(placeObstacle(place, d.exercise!, d.weightKg), isNull, reason: '${d.exercise!.pwaName} ${d.weightKg}');
          expect(d.obstacle == null, !d.isReplaced);
          if (d.isSlowTempo) {
            expect((d.exercise, d.line.format, d.line.isCircuit), (d.line.exercise, ExerciseFormat.series, false));
            expect(d.weightKg! / d.targetKg!, inInclusiveRange(minSlowTempoRatio, minCloseLoadRatio));
          }
        }
      }
    });
  });
}
