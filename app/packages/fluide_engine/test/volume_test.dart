// Compteur de volume (AD-4, E08-REQ-01) : séries classiques par muscle et par semaine, lundi-dimanche heure locale.
// Cas repris de test/weekly-volume.test.js (PWA) ; les formats comptent 0 jusqu'à E07.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  test('countedSets: classic sets count one each; EMOM, Tabata, AMRAP count 0 until E07', () {
    expect(countedSets(ExerciseFormat.series, 3), 3);
    expect(countedSets(ExerciseFormat.series, 0), 0);
    expect(countedSets(ExerciseFormat.tabata, 8), 0);
    expect(countedSets(ExerciseFormat.emom, 10), 0);
    expect(countedSets(ExerciseFormat.amrap, 5), 0);
  });

  test('E08-REQ-01.1 sets per tracked muscle, forearms and warm-up ignored', () {
    final volume = volumeOf(const [
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 3),
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 2),
      VolumeItem(muscle: Muscle.back, format: ExerciseFormat.tabata, sets: 8),
      VolumeItem(muscle: Muscle.forearms, format: ExerciseFormat.series, sets: 4),
      VolumeItem(muscle: Muscle.warmup, format: ExerciseFormat.series, sets: 1),
    ]);
    expect(volume.keys, Muscle.tracked);
    expect(volume[Muscle.chest], 5);
    expect(volume[Muscle.back], 0);
    expect(volume.values.fold(0, (a, b) => a + b), 5);
  });

  test('E08-REQ-01.2 Sunday 23:58 and Monday 00:01, local time, fall in two weeks', () {
    final sunday = DateTime(2026, 12, 27, 23, 58), monday = DateTime(2026, 12, 28, 0, 1);
    final items = [
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 3, at: sunday),
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 2, at: monday),
    ];
    expect(weeklyVolume(items, sunday)[Muscle.chest], 3);
    expect(weeklyVolume(items, monday)[Muscle.chest], 2);
  });

  test('week from Monday to Sunday: the Sunday before is not counted (PWA case)', () {
    final monday = DateTime(2026, 12, 21, 1);
    final items = [
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 3, at: monday),
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 2, at: DateTime(2026, 12, 20, 23)),
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.emom, sets: 9, at: monday),
      const VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 4), // sans heure : prévu, pas noté
    ];
    expect(weeklyVolume(items, DateTime(2026, 12, 24, 18))[Muscle.chest], 3);
  });

  test('a UTC instant is placed in its local week', () {
    final sunday = DateTime(2026, 12, 27, 23, 58);
    final items = [VolumeItem(muscle: Muscle.abs, format: ExerciseFormat.series, sets: 1, at: sunday.toUtc())];
    expect(weeklyVolume(items, DateTime(2026, 12, 21))[Muscle.abs], 1);
    expect(weeklyVolume(items, DateTime(2026, 12, 28))[Muscle.abs], 0);
  });

  test('E07-REQ-05.1 a superset bench + row, 3 rounds: chest 3 and back 3, as classic sets', () {
    // Un superset ne convertit rien : chaque série de chaque membre compte une série (AD-4).
    final day = DateTime(2026, 12, 21, 18, 30);
    final items = [
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 3, at: day),
      VolumeItem(muscle: Muscle.back, format: ExerciseFormat.series, sets: 3, at: day),
    ];
    final volume = weeklyVolume(items, day);
    expect(volume[Muscle.chest], 3);
    expect(volume[Muscle.back], 3);
  });
}
