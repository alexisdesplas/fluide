// Charges affichées comme sur le matériel : lbs pour les piles, kg sinon, lest au poids du corps.

import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/ui/core/formatters.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loads', () {
    expect(formatLoad(62.5, Equipment.barbell), '62.5 kg');
    expect(formatLoad(45.4, Equipment.cable), '100 lbs');
    expect(formatLoad(45.4, Equipment.machine), '100 lbs');
    expect(formatLoad(0, Equipment.bodyweight), 'bodyweight');
    expect(formatLoad(10, Equipment.bodyweight), '+10 kg');
  });

  test('prescriptions', () {
    const series = TemplateItemOverview(
      name: 'x',
      equipment: Equipment.barbell,
      format: ExerciseFormat.series,
      isCircuit: false, //
      sets: 3,
      repsMin: 8,
      repsMax: 12,
    );
    expect(formatPrescription(series), '3 × 8–12 reps');
    const tabata = TemplateItemOverview(
      name: 'x',
      equipment: Equipment.dumbbell,
      format: ExerciseFormat.tabata,
      isCircuit: true, //
      rounds: 10,
      workSeconds: 30,
      offSeconds: 30,
      repsMin: 12,
      repsMax: 12,
    );
    expect(formatPrescription(tabata), 'Tabata · 10 rounds · 30 s / 30 s · 12 reps');
    // AMRAP : les séries prévues tant qu'il n'a pas été fait, puis les tours visés (E07-REQ-20).
    TemplateItemOverview amrap({int? rounds}) => TemplateItemOverview(
      name: 'x',
      equipment: Equipment.kettlebell,
      format: ExerciseFormat.amrap,
      isCircuit: false, //
      sets: 3,
      repsMin: 10,
      repsMax: 10,
      rounds: rounds,
      timeSeconds: 720,
    );
    expect(formatPrescription(amrap()), 'AMRAP · 12 min · 3 × 10 reps');
    expect(formatPrescription(amrap(rounds: 6)), 'AMRAP · 12 min · target: 6 rounds · 10 reps');
    const emom = TemplateItemOverview(
      name: 'x',
      equipment: Equipment.bodyweight,
      format: ExerciseFormat.emom,
      isCircuit: false, //
      rounds: 10,
      everySeconds: 60,
      repsMin: 5,
      repsMax: 5,
    );
    expect(formatPrescription(emom), 'EMOM · 10 rounds · every 1 min · 5 reps');
    // E07-REQ-19.1 : tous les rounds réussis, la séance type vise une rep de plus.
    const next = TemplateItemOverview(
      name: 'x',
      equipment: Equipment.bodyweight,
      format: ExerciseFormat.emom,
      isCircuit: false, //
      rounds: 10,
      everySeconds: 60,
      repsMin: 5,
      repsMax: 5,
      referenceReps: 6,
    );
    expect(formatPrescription(next), 'EMOM · 10 rounds · every 1 min · 6 reps');
  });

  test('E08-REQ-02 a proposed program does not call a loaded exercise « sans charge »: it gets a starting load', () {
    TemplateItemOverview item(Equipment equipment, {String? id}) =>
        TemplateItemOverview(id: id, name: 'x', equipment: equipment, format: ExerciseFormat.series, isCircuit: false);
    expect(formatItemLoad(item(Equipment.barbell)), isEmpty);
    expect(formatItemLoad(item(Equipment.bodyweight)), 'no weight');
    expect(formatItemLoad(item(Equipment.barbell, id: 'u1')), 'no weight', reason: 'saved without a load');
  });

  // ——— Bilan (E02-REQ-77.1, 78.1)

  WorkoutEntry entry(Equipment equipment, List<(double, int)> sets, {double? pulleyRatio}) => WorkoutEntry(
    id: 'e',
    position: 0,
    name: 'x',
    equipment: equipment,
    format: ExerciseFormat.series,
    isCircuit: false,
    pulleyRatio: pulleyRatio,
    sets: [for (final (i, (kg, reps)) in sets.indexed) NotedSet(id: 's$i', position: i, weightKg: kg, reps: reps)],
  );

  test('E02-REQ-77.1 volume: load × reps of every logged set, bodyweight 0 kg, lbs equipment summed in kg', () {
    expect(workoutVolumeKg(const []), 0);
    expect(
      workoutVolumeKg([
        entry(Equipment.bodyweight, [(0, 8), (0, 8), (0, 6)]),
      ]),
      0,
      reason: 'pull-ups only',
    );
    expect(
      workoutVolumeKg([
        entry(Equipment.barbell, [(60, 10), (60, 8)]),
        entry(Equipment.bodyweight, [(0, 10), (10, 6)]),
        // Pile en lbs, stockée en kg ; le rapport de la poulie ne compte pas.
        entry(Equipment.cable, [(lbsToKg(50), 10)], pulleyRatio: 0.5),
      ]),
      closeTo(60 * 18 + 10 * 6 + 22.7 * 10, 0.001),
    );
  });

  test('E02-REQ-77.1 volume rounded to the kg, thousands with a comma', () {
    expect(formatVolume(0), '0');
    expect(formatVolume(950), '950');
    expect(formatVolume(6300), '6,300');
    expect(formatVolume(12450.5), '12,451');
    expect(formatVolume(1234567), '1,234,567');
  });

  test('E02-REQ-78.1 load increase: step or jump only, in the equipment unit, read from NextLoad', () {
    NextLoad next(double kg, ProgressionHint hint, {required double from}) =>
        NextLoad(weightKg: kg, reps: 6, hint: hint, fromWeightKg: from, fromReps: 10, fromSets: 3);
    final barbell = entry(Equipment.barbell, [(60, 10)]);
    expect(formatLoadIncrease(next(62.5, ProgressionHint.step, from: 60), barbell), '+2.5 kg');
    expect(formatLoadIncrease(next(65, ProgressionHint.jump, from: 60), barbell), '+5 kg');
    // Poulie ½ : le moteur part de la charge réelle (pile × rapport) et rend une valeur de pile.
    final cable = entry(Equipment.cable, [(lbsToKg(50), 10)], pulleyRatio: 0.5);
    expect(formatLoadIncrease(next(lbsToKg(55), ProgressionHint.step, from: lbsToKg(50) * 0.5), cable), '+5 lbs');
    expect(formatLoadIncrease(next(lbsToKg(60), ProgressionHint.jump, from: lbsToKg(50) * 0.5), cable), '+10 lbs');
    final machine = entry(Equipment.machine, [(lbsToKg(100), 10)]);
    expect(formatLoadIncrease(next(lbsToKg(110), ProgressionHint.step, from: lbsToKg(100)), machine), '+10 lbs');
    // Lest au poids du corps : en kg.
    final dips = entry(Equipment.bodyweight, [(10, 12)]);
    expect(formatLoadIncrease(next(12.5, ProgressionHint.step, from: 10), dips), '+2.5 kg');
    for (final hint in [ProgressionHint.reps, ProgressionHint.held, ProgressionHint.ratio, ProgressionHint.down]) {
      expect(formatLoadIncrease(next(62.5, hint, from: 60), barbell), isNull, reason: hint.name);
    }
    // Écart nul ou négatif (la poulie a changé) : pas de ligne.
    expect(formatLoadIncrease(next(60, ProgressionHint.step, from: 60), barbell), isNull);
    expect(formatLoadIncrease(next(lbsToKg(50), ProgressionHint.step, from: lbsToKg(50)), cable), isNull);
  });

  test('1.9.1 an exercise name mid-sentence: lowercase first letter, except a proper noun or an acronym', () {
    expect(inSentence('Dumbbell lunge'), 'dumbbell lunge');
    expect(inSentence('Bulgarian split squat'), 'Bulgarian split squat');
    expect(inSentence('Zercher squat'), 'Zercher squat');
    expect(inSentence('TRX row'), 'TRX row');
    expect(inSentence(''), '');
  });
}
