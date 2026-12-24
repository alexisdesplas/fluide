// Rapports du physique visé : cibles de l'epic, mouvements de référence (port de `PATTERNS`, js/athletic.js), charge
// d'un groupe sur 8 semaines, puis la matrice de la story E03 3.2 (montée refusée, bord, pecs qui distancent,
// rattrapage, groupe sans référence, sans physique).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

import 'support/catalogue.dart';

const _bench = 'developpe-couche-avec-barre';
const _squat = 'squat-avec-barre';
const _row = 'rowing-barre-buste-penche';

/// Une montée (pas de matériel par défaut) partie de [from] kg × [fromReps].
NextLoad _up(double weightKg, {double from = 60, int fromReps = 12, ProgressionHint hint = ProgressionHint.step}) =>
    NextLoad(weightKg: weightKg, reps: 8, hint: hint, fromWeightKg: from, fromReps: fromReps, fromSets: 3);

/// [next] jugée pour un exercice de [group] à la barre, fourchette 8-12 : le 1RM demandé vaut charge × 4/3.
NextLoad _balanced(
  NextLoad next,
  MuscleGroup group,
  Map<MuscleGroup, double> loads, {
  PhysiqueTarget? physique = PhysiqueTarget.gymnast,
  double factor = 1,
  Equipment equipment = Equipment.barbell,
  StackSetting? stack,
  double pulleyRatio = 1,
  double? previous,
}) => balancedNextLoad(
  next,
  physique: physique,
  groupLoads: loads,
  reference: ReferenceMovement(group, factor),
  previousWeightKg: previous,
  repsMin: 8,
  repsMax: 12,
  equipment: equipment,
  stack: stack,
  pulleyRatio: pulleyRatio,
);

(double, int, ProgressionHint, MuscleGroup?) _summary(NextLoad n) => (n.weightKg, n.reps, n.hint, n.ratioGroup);

void main() {
  test('target ratios of every physique, chest = 1 (decision of 2026-12-21)', () {
    (double, double, double) targets(PhysiqueTarget p) =>
        (targetRatio(p, MuscleGroup.back), targetRatio(p, MuscleGroup.arms), targetRatio(p, MuscleGroup.legs));
    expect(
      {for (final p in PhysiqueTarget.values) p: targets(p)},
      {
        PhysiqueTarget.sprinter: (0.85, 0.45, 1.4),
        PhysiqueTarget.gymnast: (1.0, 0.55, 0.9),
        PhysiqueTarget.swimmer: (1.0, 0.45, 1.0),
        PhysiqueTarget.climber: (1.1, 0.55, 0.8),
        PhysiqueTarget.boxer: (0.85, 0.45, 1.1),
        PhysiqueTarget.classicBodybuilder: (0.85, 0.5, 1.3),
        PhysiqueTarget.rugbyPlayer: (0.85, 0.5, 1.5),
        PhysiqueTarget.weightlifter: (0.9, 0.4, 1.6),
      },
    );
    for (final p in PhysiqueTarget.values) {
      expect(targetRatio(p, MuscleGroup.chest), 1);
    }
    expect(ratioTolerance, 0.10);
  });

  group('reference movements (PATTERNS of the PWA, by catalogue id)', () {
    test('chest: bench press; barbell, smith, machine 1; dumbbells 1.25 / 0.42; incline ÷ 0.85', () {
      expect(referenceMovement(_bench, Muscle.chest, Equipment.barbell), const ReferenceMovement(MuscleGroup.chest, 1));
      expect(referenceMovement('developpe-couche-a-la-smith-machine', Muscle.chest, Equipment.smith)!.factor, 1);
      expect(referenceMovement('developpe-couche-a-la-machine', Muscle.chest, Equipment.machine)!.factor, 1);
      expect(
        referenceMovement('developpe-couche-avec-halteres', Muscle.chest, Equipment.dumbbell)!.factor,
        1.25 / 0.42,
      );
      expect(referenceMovement('developpe-couche-incline', Muscle.chest, Equipment.barbell)!.factor, 1 / 0.85);
      expect(referenceMovement('developpe-couche-au-cable', Muscle.chest, Equipment.cable), isNull);
      expect(referenceMovement('developpe-incline-avec-halteres', Muscle.chest, Equipment.dumbbell), isNull);
      expect(
        referenceMovement('developpe-couche-prise-serree', Muscle.triceps, Equipment.barbell),
        isNull,
        reason: 'close-grip bench works the triceps',
      );
    });

    test('back: rows, not inverted, suspended or renegade; machine 1 / 1.1, dumbbells 2', () {
      expect(referenceMovement(_row, Muscle.back, Equipment.barbell), const ReferenceMovement(MuscleGroup.back, 1));
      expect(referenceMovement('rowing-assis-a-la-poulie', Muscle.back, Equipment.cable)!.factor, 1);
      expect(
        referenceMovement('rowing-poitrine-appuyee-a-la-machine', Muscle.back, Equipment.machine)!.factor,
        1 / 1.1,
      );
      expect(referenceMovement('rowing-unilateral-avec-haltere', Muscle.back, Equipment.dumbbell)!.factor, 2);
      expect(referenceMovement('rowing-inverse', Muscle.back, Equipment.bodyweight), isNull);
      expect(referenceMovement('rowing-en-suspension', Muscle.back, Equipment.bodyweight), isNull);
      expect(referenceMovement('rowing-renegat-alterne', Muscle.back, Equipment.dumbbell), isNull);
      expect(referenceMovement('rowing-penche-avec-kettlebell', Muscle.back, Equipment.kettlebell), isNull);
      expect(referenceMovement('rowing-menton-a-la-barre-prise-large', Muscle.shoulders, Equipment.barbell), isNull);
    });

    test('arms: biceps curls; barbell, cable, machine 1; dumbbells 0.6 / 0.26', () {
      expect(
        referenceMovement('curl-a-la-barre', Muscle.biceps, Equipment.barbell),
        const ReferenceMovement(MuscleGroup.arms, 1),
      );
      expect(referenceMovement('curl-biceps-a-la-machine', Muscle.biceps, Equipment.machine)!.factor, 1);
      expect(referenceMovement('curl-biceps-avec-halteres', Muscle.biceps, Equipment.dumbbell)!.factor, 0.6 / 0.26);
      expect(referenceMovement('curl-des-ischio-jambiers-assis', Muscle.hamstrings, Equipment.machine), isNull);
      expect(referenceMovement('curl-inverse-a-la-poulie', Muscle.forearms, Equipment.cable), isNull);
      expect(referenceMovement('curl-biceps-avec-elastique', Muscle.biceps, Equipment.band), isNull);
    });

    test('legs: squat with a bar, smith, front, hack, leg press (two legs); machine 1.5 / 2.5', () {
      expect(referenceMovement(_squat, Muscle.quads, Equipment.barbell), const ReferenceMovement(MuscleGroup.legs, 1));
      expect(referenceMovement('squat-a-la-smith-machine', Muscle.quads, Equipment.smith)!.factor, 1);
      expect(referenceMovement('squat-avant', Muscle.quads, Equipment.barbell)!.factor, 1);
      expect(referenceMovement('squat-hack-a-la-machine', Muscle.quads, Equipment.machine)!.factor, 1.5 / 2.5);
      expect(referenceMovement('presse-a-cuisses', Muscle.quads, Equipment.machine)!.factor, 1.5 / 2.5);
      expect(referenceMovement('presse-a-cuisses-a-une-jambe', Muscle.quads, Equipment.machine), isNull);
      bool substitute(String id, Equipment e) => referenceMovement(id, Muscle.quads, e)!.isSubstitute;
      expect(substitute(_squat, Equipment.barbell), isFalse);
      expect(substitute('squat-a-la-smith-machine', Equipment.smith), isFalse);
      expect(substitute('squat-avant', Equipment.barbell), isFalse);
      expect(substitute('squat-hack-a-la-machine', Equipment.machine), isTrue);
      expect(substitute('squat-hack-a-la-barre', Equipment.barbell), isTrue, reason: 'a hack squat, whatever the bar');
      expect(substitute('presse-a-cuisses', Equipment.machine), isTrue);
      expect(referenceMovement('squat-bulgare-avec-halteres', Muscle.quads, Equipment.dumbbell), isNull);
      expect(referenceMovement('squat-avant-avec-halteres', Muscle.quads, Equipment.dumbbell), isNull);
      expect(referenceMovement('squat-gobelet-avec-kettlebell', Muscle.glutes, Equipment.kettlebell), isNull);
    });

    test('the equipment set by the user wins: a bench press on dumbbells takes the dumbbell factor', () {
      expect(referenceMovement(_bench, Muscle.chest, Equipment.dumbbell)!.factor, 1.25 / 0.42);
    });

    test('every id named here is in the shipped catalogue, with that muscle', () {
      final muscles = {for (final e in loadCatalogueOptions()) e.id: e.muscle};
      expect(muscles[_bench], Muscle.chest);
      expect(muscles[_row], Muscle.back);
      expect(muscles[_squat], Muscle.quads);
      expect(muscles['curl-a-la-barre'], Muscle.biceps);
      expect(muscles['developpe-couche-incline'], Muscle.chest);
      expect(muscles['developpe-couche-prise-serree'], Muscle.triceps);
      expect(muscles['presse-a-cuisses'], Muscle.quads);
      expect(muscles['squat-hack-a-la-machine'], Muscle.quads);
      expect(muscles['rowing-renegat-alterne'], Muscle.back);
    });
  });

  group('load of a group: best estimated 1RM × factor over 8 weeks', () {
    final at = DateTime(2026, 12, 21, 19);
    ReferenceSet set(MuscleGroup g, double kg, int reps, DateTime doneAt, {double factor = 1, double? pulley}) =>
        ReferenceSet(
          movement: ReferenceMovement(g, factor),
          set: DoneSet(weightKg: kg, reps: reps, pulleyRatio: pulley),
          doneAt: doneAt,
        );

    test('the best set of each group, with its factor and its real load (pulley)', () {
      final loads = groupLoads([
        set(MuscleGroup.chest, 60, 10, at), // 80
        set(MuscleGroup.chest, 70, 1, at), // 70
        set(MuscleGroup.back, 30, 1, at, factor: 2), // 60 (dumbbell row)
        set(MuscleGroup.arms, 100, 1, at, pulley: 0.5), // 50 (cable ½)
      ], at: at);
      expect(loads, {MuscleGroup.chest: 80, MuscleGroup.back: 60, MuscleGroup.arms: 50});
    });

    test('56 days before the end, the end included; older or later sets do not count', () {
      final loads = groupLoads([
        set(MuscleGroup.chest, 80, 1, at.subtract(const Duration(days: 56))),
        set(MuscleGroup.chest, 120, 1, at.subtract(const Duration(days: 56, minutes: 1))),
        set(MuscleGroup.chest, 130, 1, at.add(const Duration(minutes: 1))),
        set(MuscleGroup.legs, 100, 1, at.subtract(const Duration(days: 57))),
      ], at: at);
      expect(loads, {MuscleGroup.chest: 80});
    });

    test('a group without a loaded set has no load', () {
      expect(groupLoads([set(MuscleGroup.chest, 0, 10, at)], at: at), isEmpty);
    });
  });

  group('legs: squat first (decision of 2026-12-22)', () {
    final at = DateTime(2026, 12, 22, 19);
    final benchMovement = referenceMovement(_bench, Muscle.chest, Equipment.barbell)!;
    final squat = referenceMovement(_squat, Muscle.quads, Equipment.barbell)!;
    final press = referenceMovement('presse-a-cuisses', Muscle.quads, Equipment.machine)!;
    final hack = referenceMovement('squat-hack-a-la-machine', Muscle.quads, Equipment.machine)!;
    ReferenceSet done(ReferenceMovement m, double kg, int reps, {int daysAgo = 0}) => ReferenceSet(
      movement: m,
      set: DoneSet(weightKg: kg, reps: reps),
      doneAt: at.subtract(Duration(days: daysAgo)),
    );

    /// La montée [next] du mouvement [m], fourchette 8-12, jugée pour le Gymnaste contre [sets].
    NextLoad judged(NextLoad next, ReferenceMovement m, List<ReferenceSet> sets) => balancedNextLoad(
      next,
      physique: PhysiqueTarget.gymnast,
      groupLoads: groupLoads(sets, at: at),
      reference: countedReference(m, sets, at: at),
      previousWeightKg: next.fromWeightKg,
      repsMin: 8,
      repsMax: 12,
      equipment: Equipment.barbell,
    );

    test('E03-REQ-10.4 light squat, very heavy press: the squat alone counts, both increases are accepted', () {
      // Squat 45 × 10 : 60. Presse 200 × 10 : 266,7 × 0,6 = 160, soit 2,0 si elle comptait.
      final sets = [done(benchMovement, 60, 10), done(squat, 45, 10, daysAgo: 50), done(press, 200, 10)];
      expect(groupRatios(groupLoads(sets, at: at)), {MuscleGroup.legs: 0.75});
      final squatUp = _up(47.5, from: 45);
      expect(judged(squatUp, squat, sets), same(squatUp));
      final pressUp = _up(210, from: 200);
      expect(judged(pressUp, press, sets), same(pressUp));
      final hackUp = _up(150, from: 140);
      expect(judged(hackUp, hack, [...sets, done(hack, 140, 12)]), same(hackUp));
    });

    test('E03-REQ-10.4 the squat itself is still held when it makes the legs too strong', () {
      final sets = [done(benchMovement, 60, 10), done(squat, 54, 10), done(press, 200, 10)];
      expect(judged(_up(66), squat, sets).ratioGroup, MuscleGroup.legs);
    });

    test('E03-REQ-10.5 press alone, last squat 9 weeks ago: legs from the press, a too strong increase is held', () {
      // Presse 90 × 10 : 120 × 0,6 = 72, soit 0,9. Montée à 110 : 110 × 0,6 × 4/3 = 88, soit 1,1.
      final sets = [done(benchMovement, 60, 10), done(squat, 100, 10, daysAgo: 63), done(press, 90, 10)];
      expect(groupRatios(groupLoads(sets, at: at))[MuscleGroup.legs], closeTo(0.9, 1e-9));
      final kept = judged(_up(110, from: 90), press, sets);
      expect(_summary(kept), (90, 12, ProgressionHint.ratio, MuscleGroup.legs));
      final small = _up(92.5, from: 90); // 74 : 0,925
      expect(judged(small, press, sets), same(small));
    });

    test('E03-REQ-10.5 without a squat, the best of the press and the hack squat', () {
      final sets = [done(press, 90, 10), done(hack, 100, 10)];
      expect(groupLoads(sets, at: at)[MuscleGroup.legs], closeTo(80, 1e-9));
    });

    test('a squat noted without a load does not lead; a movement that is no substitute is always counted', () {
      final sets = [done(squat, 0, 10), done(press, 90, 10)];
      expect(countedReference(press, sets, at: at), press);
      expect(countedReference(squat, sets, at: at), squat);
      expect(countedReference(null, sets, at: at), isNull);
    });
  });

  group('story E03 3.2 matrix (Gymnaste unless stated)', () {
    test('E03-REQ-10.1, 10.2 bench 80, squat 70 in estimated 1RM: legs / chest 0.875 against 0.9, within', () {
      final at = DateTime(2026, 12, 21);
      final loads = groupLoads([
        ReferenceSet(
          movement: referenceMovement(_bench, Muscle.chest, Equipment.barbell)!,
          set: const DoneSet(weightKg: 60, reps: 10),
          doneAt: at,
        ),
        ReferenceSet(
          movement: referenceMovement(_squat, Muscle.quads, Equipment.barbell)!,
          set: const DoneSet(weightKg: 52.5, reps: 10),
          doneAt: at,
        ),
      ], at: at);
      expect(loads, {MuscleGroup.chest: 80, MuscleGroup.legs: 70});
      expect(groupRatios(loads), {MuscleGroup.legs: 0.875});
      expect(isWithinTolerance(0.875, targetRatio(PhysiqueTarget.gymnast, MuscleGroup.legs)), isTrue);
      expect(breaksRatio(PhysiqueTarget.gymnast, raised: MuscleGroup.legs, before: loads, after: loads), isFalse);
    });

    test('E03-REQ-10.3, 11.1 a squat increase that makes legs 1.1: the done load is kept, legs named', () {
      // 66 × 4/3 = 88, soit 1,1 × 80. Gardé : la charge faite (60) et le haut de la fourchette, comme le RPE 10.
      final next = _balanced(_up(66), MuscleGroup.legs, {MuscleGroup.chest: 80, MuscleGroup.legs: 72});
      expect(_summary(next), (60, 12, ProgressionHint.ratio, MuscleGroup.legs));
      expect((next.fromWeightKg, next.fromReps, next.fromSets), (60, 12, 3));
    });

    test('E03-REQ-10.3 edge of the tolerance: legs 0.99 for a target of 0.9 is accepted; 1.0 is not', () {
      final loads = {MuscleGroup.chest: 80.0, MuscleGroup.legs: 72.0};
      final edge = _up(59.4, from: 55); // 59,4 × 4/3 = 79,2 = 0,99 × 80
      expect(_balanced(edge, MuscleGroup.legs, loads), same(edge));
      expect(_balanced(_up(60, from: 55), MuscleGroup.legs, loads).hint, ProgressionHint.ratio);
    });

    test('E03-REQ-11.4 legs at 0.7 for a target of 0.9: the bench increase is accepted', () {
      final next = _up(62.5);
      expect(_balanced(next, MuscleGroup.chest, {MuscleGroup.chest: 80, MuscleGroup.legs: 56}), same(next));
    });

    test('E03-REQ-11.4 the chest always goes up, whatever the physique, even when it leaves every group behind', () {
      // 65 × 4/3 = 86,7 kg aux pecs : dos 73,6 / 86,7 = 0,85 pour 1,0, bras et jambes aussi sous leur cible.
      final loads = {MuscleGroup.chest: 80.0, MuscleGroup.arms: 30.0, MuscleGroup.back: 73.6, MuscleGroup.legs: 50.0};
      for (final p in PhysiqueTarget.values) {
        final next = _up(65);
        expect(_balanced(next, MuscleGroup.chest, loads, physique: p), same(next), reason: p.name);
      }
    });

    test('E03-REQ-11.2 catching up: back 0.7 for 1.0, a row increase is accepted, even past the target', () {
      final loads = {MuscleGroup.chest: 80.0, MuscleGroup.back: 56.0};
      final closer = _up(45, from: 42.5); // 60 : 0,75
      expect(_balanced(closer, MuscleGroup.back, loads), same(closer));
      final past = _up(75); // 100 : 1,25, plus près de 1,0 que 0,7
      expect(_balanced(past, MuscleGroup.back, loads), same(past));
      final tooFar = _up(81); // 108 : 1,35, plus loin que 0,7
      expect(_balanced(tooFar, MuscleGroup.back, loads).ratioGroup, MuscleGroup.back);
    });

    test('E03-REQ-11.3 no squat in 8 weeks: legs ignored, bench, row and curl increases accepted', () {
      final loads = {MuscleGroup.chest: 80.0, MuscleGroup.back: 80.0, MuscleGroup.arms: 44.0};
      for (final (group, next) in [
        (MuscleGroup.chest, _up(61.5)), // pecs 82 : dos 0,98, bras 0,54
        (MuscleGroup.back, _up(63)), // dos 84 : 1,05
        (MuscleGroup.arms, _up(34.5, from: 32.5)), // bras 46 : 0,575
      ]) {
        expect(_balanced(next, group, loads), same(next), reason: group.name);
      }
    });

    test('E03-REQ-11.3 no bench in 8 weeks: no ratio, double progression alone', () {
      final next = _up(150);
      expect(_balanced(next, MuscleGroup.back, {MuscleGroup.back: 80, MuscleGroup.legs: 300}), same(next));
      expect(groupRatios({MuscleGroup.back: 80}), isEmpty);
    });

    test('E03-REQ-11.1 no physique (no profile): double progression alone', () {
      final next = _up(66);
      expect(
        _balanced(next, MuscleGroup.legs, {MuscleGroup.chest: 80, MuscleGroup.legs: 72}, physique: null),
        same(next),
      );
    });

    test('not a reference movement: double progression alone', () {
      final next = _up(66);
      expect(
        balancedNextLoad(
          next,
          physique: PhysiqueTarget.gymnast,
          groupLoads: const {MuscleGroup.chest: 80, MuscleGroup.legs: 72},
          reference: null,
          previousWeightKg: 60,
          repsMin: 8,
          repsMax: 12,
          equipment: Equipment.barbell,
        ),
        same(next),
      );
    });

    test('only a load heavier than the one of the template is checked, whatever its hint', () {
      // Jambes déjà hors cible (1,25) : tout ce qui dépasse l'ancienne charge est refusé, le reste passe.
      final loads = {MuscleGroup.chest: 80.0, MuscleGroup.legs: 100.0};
      for (final hint in [ProgressionHint.reps, ProgressionHint.held, ProgressionHint.down, ProgressionHint.step]) {
        final same60 = _up(60, hint: hint);
        expect(_balanced(same60, MuscleGroup.legs, loads, previous: 60), same(same60), reason: hint.name);
        final back = _up(62.5, hint: hint);
        expect(_balanced(back, MuscleGroup.legs, loads, previous: 65), same(back), reason: '${hint.name}, lighter');
        final up = _balanced(_up(62.5, hint: hint), MuscleGroup.legs, loads, previous: 60);
        expect(_summary(up), (60, 12, ProgressionHint.ratio, MuscleGroup.legs), reason: '${hint.name}, heavier');
      }
    });

    test('E03-REQ-06, 11.1 done heavier than planned: the load of the template is kept, not the done one', () {
      // Prévu 60, fait 75 × 10 : la double progression garde 75 ; jambes 1,25 (100 / 80) → la séance type reste à 60.
      final next = _up(75, from: 75, fromReps: 10, hint: ProgressionHint.reps);
      final kept = _balanced(next, MuscleGroup.legs, {MuscleGroup.chest: 80, MuscleGroup.legs: 100}, previous: 60);
      expect(_summary(kept), (60, 12, ProgressionHint.ratio, MuscleGroup.legs));
      expect(kept.fromWeightKg, 75);
    });

    test('a template without a load yet: the done load is the old one', () {
      final loads = {MuscleGroup.chest: 80.0, MuscleGroup.legs: 100.0};
      for (final previous in [null, 0.0]) {
        final kept = _balanced(_up(62.5), MuscleGroup.legs, loads, previous: previous);
        expect(_summary(kept), (60, 12, ProgressionHint.ratio, MuscleGroup.legs));
      }
    });

    test('E03-REQ-11.1 a group already too strong does not go up, even for less than its current load', () {
      // Jambes déjà à 1,25 : la montée demande 90 kg (< 100), le rapport reste sorti sans se rapprocher.
      final next = _balanced(_up(67.5), MuscleGroup.legs, {MuscleGroup.chest: 80, MuscleGroup.legs: 100});
      expect(_summary(next), (60, 12, ProgressionHint.ratio, MuscleGroup.legs));
    });

    test('an increase below the current load of its group goes through while the ratio holds', () {
      final next = _up(52, from: 50); // 69,3 demandés, sous les 76 du groupe : jambes 0,95
      expect(_balanced(next, MuscleGroup.legs, {MuscleGroup.chest: 80, MuscleGroup.legs: 76}), same(next));
    });

    test('E03-REQ-11.2 a ratio out on the other side is catching up, even when the increase leaves it unchanged', () {
      final row = _up(40, from: 37.5); // 53,3 demandés, sous les 56 du groupe : dos 0,7
      expect(_balanced(row, MuscleGroup.back, {MuscleGroup.chest: 80, MuscleGroup.back: 56}), same(row));
      final bench = _up(58, from: 55); // jambes 1,25 : les pecs qui montent les rapprochent de 0,9
      expect(_balanced(bench, MuscleGroup.chest, {MuscleGroup.chest: 80, MuscleGroup.legs: 100}), same(bench));
    });

    test('another ratio already out does not hold a group that does not move it', () {
      final row = _up(61.5); // dos 82 / 80 ; jambes 1,25, sans rapport avec le rowing
      final loads = {MuscleGroup.chest: 80.0, MuscleGroup.back: 80.0, MuscleGroup.legs: 100.0};
      expect(_balanced(row, MuscleGroup.back, loads), same(row));
    });

    test('the requested 1RM counts the pulley and the factor; the kept load is the stack value', () {
      final loads = {MuscleGroup.chest: 80.0, MuscleGroup.arms: 44.0};
      // Curl poulie ½, 60 kg affichés : 60 × 0,5 × 4/3 (fourchette 8-12) = 40 < 44 : la charge du groupe ne bouge pas.
      final light = _up(60, from: 20);
      expect(_balanced(light, MuscleGroup.arms, loads, equipment: Equipment.cable, pulleyRatio: 0.5), same(light));
      // 90 kg affichés : 60 kg demandés, bras 0,75. Gardé à la pile de la charge faite : 20 kg réels → 40 kg affichés.
      final heavy = _balanced(_up(90, from: 20), MuscleGroup.arms, loads, equipment: Equipment.cable, pulleyRatio: 0.5);
      expect(heavy.ratioGroup, MuscleGroup.arms);
      expect(heavy.weightKg, nearestWeight(Equipment.cable, 40));
      // Rowing aux haltères (facteur 2) : 30 kg × 2 × 4/3 = 80, dos 1,0 ; 36 kg : 96, dos 1,2.
      final row = {MuscleGroup.chest: 80.0, MuscleGroup.back: 80.0};
      final ok = _up(30, from: 28);
      expect(_balanced(ok, MuscleGroup.back, row, factor: 2, equipment: Equipment.dumbbell), same(ok));
      final kept = _balanced(_up(36, from: 28), MuscleGroup.back, row, factor: 2, equipment: Equipment.dumbbell);
      expect(_summary(kept), (28, 12, ProgressionHint.ratio, MuscleGroup.back));
    });

    test('with the double progression: 3 × 8 squat at 70 kg in 6-8 with bench 80 for a sprinter', () {
      // Squat 70 × 8 : 1RM 88,7 (jambes 1,11 pour 1,4 : rattrapage). Montée 72,5 : 1RM demandé 91,8, plus près.
      final done = [for (var i = 0; i < 3; i++) const DoneSet(weightKg: 70, reps: 8)];
      final next = nextLoad(done, plannedSets: 3, repsMin: 6, repsMax: 8, equipment: Equipment.barbell);
      final at = DateTime(2026, 12, 21);
      final loads = groupLoads([
        ReferenceSet(
          movement: const ReferenceMovement(MuscleGroup.chest, 1),
          set: const DoneSet(weightKg: 80, reps: 1),
          doneAt: at,
        ),
        for (final s in done) ReferenceSet(movement: const ReferenceMovement(MuscleGroup.legs, 1), set: s, doneAt: at),
      ], at: at);
      NextLoad judge(PhysiqueTarget p) => balancedNextLoad(
        next,
        physique: p,
        groupLoads: loads,
        reference: const ReferenceMovement(MuscleGroup.legs, 1),
        previousWeightKg: 70,
        repsMin: 6,
        repsMax: 8,
        equipment: Equipment.barbell,
      );
      expect((next.weightKg, next.hint), (72.5, ProgressionHint.step));
      expect(judge(PhysiqueTarget.sprinter), same(next));
      // Grimpeur (jambes 0,8) : 1,11 déjà hors cible, 1,15 plus loin → gardé à 70 × 8.
      expect(_summary(judge(PhysiqueTarget.climber)), (70, 8, ProgressionHint.ratio, MuscleGroup.legs));
    });
  });

  group('E06-REQ-67 the target physique on screen: one state per group, the rules of the load refusal', () {
    const boxer = PhysiqueTarget.boxer;
    (MuscleGroup, PhysiqueState, double?, double?, RatioBand?) summary(GroupRatio r) =>
        (r.group, r.state, r.ratio, r.target, r.band);

    test('E06-REQ-67.1, 67.2 bench, row, curl and squat: back, arms, legs in that order, each with its target', () {
      final ratios = physiqueRatios(boxer, {
        MuscleGroup.chest: 100,
        MuscleGroup.back: 85,
        MuscleGroup.arms: 30,
        MuscleGroup.legs: 130,
      });
      expect(
        [for (final r in ratios) summary(r)],
        [
          (MuscleGroup.back, PhysiqueState.ratio, 0.85, 0.85, RatioBand.within),
          (MuscleGroup.arms, PhysiqueState.ratio, 0.3, 0.45, RatioBand.below),
          (MuscleGroup.legs, PhysiqueState.ratio, 1.3, 1.1, RatioBand.above),
        ],
      );
    });

    test('the band follows isWithinTolerance, both edges included', () {
      RatioBand? band(double back) =>
          physiqueRatios(boxer, {MuscleGroup.chest: 100, MuscleGroup.back: back}).first.band;
      // Boxeur, dos 0,85 : de 0,765 à 0,935.
      expect(
        [
          for (final back in [76.4, 76.5, 85.0, 93.5, 93.6]) band(back),
        ],
        [RatioBand.below, RatioBand.within, RatioBand.within, RatioBand.within, RatioBand.above],
      );
      for (final back in [76.4, 76.5, 93.5, 93.6]) {
        expect(band(back) == RatioBand.within, isWithinTolerance(back / 100, 0.85), reason: '$back');
      }
    });

    test('INV-8 the ratio is the one of groupRatios, the target the one of targetRatio', () {
      final loads = {MuscleGroup.chest: 112.0, MuscleGroup.back: 95.0, MuscleGroup.arms: 40.0, MuscleGroup.legs: 83.0};
      for (final physique in PhysiqueTarget.values) {
        for (final r in physiqueRatios(physique, loads)) {
          expect((r.ratio, r.target), (groupRatios(loads)[r.group], targetRatio(physique, r.group)));
        }
      }
    });

    test('E06-REQ-67.4 no bench press in the window: every group is noChest, with its target and no ratio', () {
      final at = DateTime(2026, 12, 23);
      ReferenceSet done(MuscleGroup group, double kg, int daysAgo) => ReferenceSet(
        movement: ReferenceMovement(group, 1),
        set: DoneSet(weightKg: kg, reps: 1),
        doneAt: at.subtract(Duration(days: daysAgo)),
      );
      // Un développé couché il y a 9 semaines : hors fenêtre.
      final loads = groupLoads([
        done(MuscleGroup.chest, 100, 63),
        done(MuscleGroup.back, 85, 2),
        done(MuscleGroup.legs, 110, 2),
      ], at: at);
      expect(
        [for (final r in physiqueRatios(boxer, loads)) summary(r)],
        [
          (MuscleGroup.back, PhysiqueState.noChest, null, 0.85, null),
          (MuscleGroup.arms, PhysiqueState.noChest, null, 0.45, null),
          (MuscleGroup.legs, PhysiqueState.noChest, null, 1.1, null),
        ],
      );
      expect(physiqueRatios(boxer, const {}).map((r) => r.state), everyElement(PhysiqueState.noChest));
      expect(
        physiqueRatios(boxer, {MuscleGroup.chest: 0, MuscleGroup.back: 85}).map((r) => r.state),
        everyElement(PhysiqueState.noChest),
      );
    });

    test(
      'E06-REQ-67.5 bench done, no squat, leg press or hack squat: legs noGroup, back and arms keep their ratio',
      () {
        final ratios = physiqueRatios(boxer, {MuscleGroup.chest: 100, MuscleGroup.back: 80, MuscleGroup.arms: 45});
        expect(
          [for (final r in ratios) summary(r)],
          [
            (MuscleGroup.back, PhysiqueState.ratio, 0.8, 0.85, RatioBand.within),
            (MuscleGroup.arms, PhysiqueState.ratio, 0.45, 0.45, RatioBand.within),
            (MuscleGroup.legs, PhysiqueState.noGroup, null, 1.1, null),
          ],
        );
      },
    );

    test('E06-REQ-67.6 no target physique: every group is noPhysique, without target, whatever the loads', () {
      for (final loads in [
        const <MuscleGroup, double>{},
        {MuscleGroup.chest: 100.0, MuscleGroup.back: 85.0, MuscleGroup.arms: 45.0, MuscleGroup.legs: 110.0},
      ]) {
        expect(
          [for (final r in physiqueRatios(null, loads)) summary(r)],
          [
            (MuscleGroup.back, PhysiqueState.noPhysique, null, null, null),
            (MuscleGroup.arms, PhysiqueState.noPhysique, null, null, null),
            (MuscleGroup.legs, PhysiqueState.noPhysique, null, null, null),
          ],
        );
      }
    });
  });
}
