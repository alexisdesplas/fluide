import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  final all = <String, List<KeyedEnum>>{
    'Muscle': Muscle.values,
    'Equipment': Equipment.values,
    'MuscleStatus': MuscleStatus.values,
    'TrainingGoal': TrainingGoal.values,
    'ExerciseFormat': ExerciseFormat.values,
    'Preference': Preference.values,
    'PlaceKind': PlaceKind.values,
    'Feeling': Feeling.values,
    'PlaceExtra': PlaceExtra.values,
    'SwapReason': SwapReason.values,
  };

  group('keys', () {
    for (final MapEntry(:key, :value) in all.entries) {
      test('$key: unique English snake_case keys', () {
        final keys = value.map((e) => e.key).toList();
        expect(keys.toSet().length, keys.length);
        for (final k in keys) {
          expect(k, matches(RegExp(r'^[a-z]+(_[a-z]+)*$')));
        }
      });
    }

    test('weak point is stored as weak_point', () {
      expect(MuscleStatus.weakPoint.key, 'weak_point');
      expect(MuscleStatus.fromKey('weak_point'), MuscleStatus.weakPoint);
    });

    test('swap reasons are stored as machine_taken and preferred', () {
      expect(SwapReason.machineTaken.key, 'machine_taken');
      expect(SwapReason.fromKey('preferred'), SwapReason.preferred);
      expect(SwapReason.fromKey('place'), SwapReason.place);
      expect(SwapReason.fromKey('machine prise'), isNull);
    });

    test('fromKey round-trips and rejects unknown keys', () {
      for (final m in Muscle.values) {
        expect(Muscle.fromKey(m.key), m);
      }
      expect(Muscle.fromKey('Pecs'), isNull);
      expect(Equipment.fromKey(null), isNull);
    });
  });

  test('ten tracked muscles, as in the Fluide matrix', () {
    expect(Muscle.tracked, hasLength(10));
    expect(Muscle.forearms.isTracked, isFalse);
    expect(Muscle.abs.isTracked, isTrue);
  });

  test('machines and cables read in lbs', () {
    expect(Equipment.values.where((e) => e.readsInLbs), [Equipment.cable, Equipment.machine]);
  });

  group('units (cases from the PWA)', () {
    test('lbs to kg rounds to a tenth', () {
      expect(lbsToKg(5), 2.3);
      expect(lbsToKg(100), 45.4);
    });

    test('kg to lbs rounds to the pound', () {
      expect(kgToLbs(45.4), 100);
      expect(kgToLbs(2.3), 5);
    });
  });
}
