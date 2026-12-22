// Charges affichées comme sur le matériel : lbs pour les piles, kg sinon, lest au poids du corps.

import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/ui/core/formatters.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loads', () {
    expect(formatLoad(62.5, Equipment.barbell), '62,5 kg');
    expect(formatLoad(45.4, Equipment.cable), '100 lbs');
    expect(formatLoad(45.4, Equipment.machine), '100 lbs');
    expect(formatLoad(0, Equipment.bodyweight), 'poids du corps');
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
    expect(formatPrescription(amrap(rounds: 6)), 'AMRAP · 12 min · 6 tours visés · 10 reps');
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
    expect(formatPrescription(emom), 'EMOM · 10 rounds · toutes les 1 min · 5 reps');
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
    expect(formatPrescription(next), 'EMOM · 10 rounds · toutes les 1 min · 6 reps');
  });

  test('E08-REQ-02 a proposed program does not call a loaded exercise « sans charge »: it gets a starting load', () {
    TemplateItemOverview item(Equipment equipment, {String? id}) =>
        TemplateItemOverview(id: id, name: 'x', equipment: equipment, format: ExerciseFormat.series, isCircuit: false);
    expect(formatItemLoad(item(Equipment.barbell)), isEmpty);
    expect(formatItemLoad(item(Equipment.bodyweight)), 'sans charge');
    expect(formatItemLoad(item(Equipment.barbell, id: 'u1')), 'sans charge', reason: 'saved without a load');
  });
}
