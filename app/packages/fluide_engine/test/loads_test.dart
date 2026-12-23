// Pas de charge du matériel : cas de test de la PWA (test/weights.test.js), puis le pas en dessous.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  test('barbell: 2.5 kg steps', () {
    expect(nearestWeight(Equipment.barbell, 61), 60);
    expect(nearestWeight(Equipment.barbell, 61.4), 62.5);
    expect(nextWeight(Equipment.barbell, 60), 62.5);
    expect(previousWeight(Equipment.barbell, 62.5), 60);
  });

  test('dumbbells: by the kilo up to 10, then by 2', () {
    expect(nextWeight(Equipment.dumbbell, 9), 10);
    expect(nextWeight(Equipment.dumbbell, 10), 12);
    expect(nearestWeight(Equipment.dumbbell, 13.2), 14);
    expect(previousWeight(Equipment.dumbbell, 12), 10);
  });

  test('kettlebell: the weights that exist', () {
    expect(nearestWeight(Equipment.kettlebell, 25), 24);
    expect(nextWeight(Equipment.kettlebell, 24), 28);
    expect(previousWeight(Equipment.kettlebell, 28), 24);
  });

  test('machine and cable: 5 lbs stack, stored in kg', () {
    expect(nearestWeight(Equipment.machine, 20), 20.4); // 45 lbs
    expect(kgToLbs(20.4), 45);
    expect(lbsToKg(45), 20.4);
    expect(kgToLbs(nextWeight(Equipment.cable, lbsToKg(45))), 50);
    expect(kgToLbs(previousWeight(Equipment.cable, lbsToKg(45))), 40);
  });

  test('machine with a set stack: by 5 lbs, then by bigger steps', () {
    const stack = StackSetting(fromLbs: 80, stepLbs: 15);
    expect(kgToLbs(nextWeight(Equipment.machine, lbsToKg(75), stack: stack)), 80);
    expect(kgToLbs(nextWeight(Equipment.machine, lbsToKg(80), stack: stack)), 95);
    expect(kgToLbs(previousWeight(Equipment.machine, lbsToKg(95), stack: stack)), 80);
    expect(kgToLbs(previousWeight(Equipment.machine, lbsToKg(80), stack: stack)), 75);
  });

  test('a stack setting has no effect off machines and cables', () {
    const stack = StackSetting(fromLbs: 80, stepLbs: 15);
    expect(weightScale(Equipment.barbell, stack: stack), weightScale(Equipment.barbell));
  });

  test('the ends of the scale stay put', () {
    expect(previousWeight(Equipment.barbell, 0), 0);
    expect(nextWeight(Equipment.barbell, 300), 300);
    expect(nextWeight(Equipment.kettlebell, 48), 48);
  });

  test('scales are increasing', () {
    for (final e in Equipment.values) {
      final scale = weightScale(e);
      for (var i = 1; i < scale.length; i++) {
        expect(scale[i], greaterThan(scale[i - 1]), reason: '$e at $i');
      }
    }
  });

  group('convertWeight (PWA convertWeight)', () {
    test('towards dumbbells: half the load, one dumbbell', () {
      expect(convertWeight(Equipment.barbell, Equipment.dumbbell, 60), 30);
      expect(convertWeight(Equipment.machine, Equipment.dumbbell, 45.4), 22);
    });

    test('from dumbbells: twice the load', () {
      expect(convertWeight(Equipment.dumbbell, Equipment.barbell, 24), 47.5);
    });

    test('otherwise the same load, on the target equipment and its stack', () {
      expect(convertWeight(Equipment.barbell, Equipment.smith, 61), 60);
      expect(convertWeight(Equipment.barbell, Equipment.machine, 60), lbsToKg(130));
      const stack = StackSetting(fromLbs: 80, stepLbs: 15);
      expect(
        kgToLbs(convertWeight(Equipment.barbell, Equipment.cable, 40, stack: stack)),
        95,
      ); // 88 lbs : 95 plutôt que 80
      expect(convertWeight(Equipment.dumbbell, Equipment.dumbbell, 13), 12);
    });
  });

  test('a load says nothing of a bodyweight, kettlebell or band exercise', () {
    expect([
      for (final e in Equipment.values)
        if (!isLoadConvertedTo(e)) e,
    ], unorderedEquals([Equipment.bodyweight, Equipment.kettlebell, Equipment.band]));
  });

  group('freshLoad', () {
    double fresh(Equipment to, {required Equipment from, double? kg}) =>
        freshLoad(to, Muscle.hamstrings, 'Soulevé de terre roumain', from: from, fromKg: kg);

    test('the converted load, even above the usual one', () {
      expect(fresh(Equipment.barbell, from: Equipment.dumbbell, kg: 40), 80);
      expect(fresh(Equipment.dumbbell, from: Equipment.barbell, kg: 80), 40);
    });

    test('in place of a band, the lighter of the converted load and the usual one', () {
      expect(fresh(Equipment.barbell, from: Equipment.band, kg: 60), 40);
      expect(fresh(Equipment.barbell, from: Equipment.band, kg: 10), 10);
      expect(fresh(Equipment.dumbbell, from: Equipment.band, kg: 60), 20);
      expect(fresh(Equipment.dumbbell, from: Equipment.band, kg: 10), 5);
    });

    test('in place of a band without a load, the one of its usual load', () {
      for (final kg in [null, 0.0]) {
        expect(fresh(Equipment.barbell, from: Equipment.band, kg: kg), 20);
        expect(fresh(Equipment.dumbbell, from: Equipment.band, kg: kg), 10);
      }
    });

    test('the usual load without a load to convert, or when it says nothing', () {
      for (final from in Equipment.values) {
        if (from != Equipment.band) {
          expect(fresh(Equipment.barbell, from: from), 40);
          expect(fresh(Equipment.barbell, from: from, kg: 0), 40);
        }
        expect(fresh(Equipment.band, from: from, kg: 80), 20);
        expect(fresh(Equipment.kettlebell, from: from, kg: 80), 16);
        expect(fresh(Equipment.bodyweight, from: from, kg: 80), 0);
      }
    });
  });

  group('typicalLoad (PWA typicalLoad)', () {
    test('the usual load of a never-done exercise, by equipment, muscle and movement', () {
      expect(typicalLoad(Equipment.bodyweight, Muscle.chest, 'Pompe'), 0);
      expect(typicalLoad(Equipment.kettlebell, Muscle.glutes, 'Swing'), 16);
      expect(typicalLoad(Equipment.kettlebell, Muscle.shoulders, 'Développé'), 12);
      expect(typicalLoad(Equipment.barbell, Muscle.quads, 'Squat avec barre'), 40);
      expect(typicalLoad(Equipment.barbell, Muscle.biceps, 'Curl à la barre'), 20);
      expect(typicalLoad(Equipment.barbell, Muscle.shoulders, 'Développé militaire'), 30);
      expect(typicalLoad(Equipment.dumbbell, Muscle.quads, 'Squat bulgare avec haltères'), 20);
      expect(typicalLoad(Equipment.dumbbell, Muscle.shoulders, 'Élévation latérale'), 8);
      expect(typicalLoad(Equipment.dumbbell, Muscle.triceps, 'Développé serré'), 14);
    });

    test('snapped on the machine stack', () {
      expect(typicalLoad(Equipment.machine, Muscle.quads, 'Presse à cuisses'), nearestWeight(Equipment.machine, 20));
    });
  });
}
