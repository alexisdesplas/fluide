// Les textes de « ce qui change » (E05-REQ-18.1) : chaque changement dit ce qui le cause et ce qui le remplace. Ce sont
// des données, sans écran.

import 'package:fluide/data/models/place_adaptation.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/home/place_change_rows.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

TemplateItemOverview _item(
  String name,
  Equipment equipment, {
  double? kg,
  Muscle muscle = Muscle.quads,
  ExerciseFormat format = ExerciseFormat.series,
}) => TemplateItemOverview(
  id: name,
  exerciseId: name,
  name: name,
  equipment: equipment,
  format: format,
  isCircuit: false,
  muscle: muscle,
  sets: 3,
  repsMin: 6,
  repsMax: 10,
  rounds: format == ExerciseFormat.emom ? 8 : null,
  everySeconds: format == ExerciseFormat.emom ? 60 : null,
  referenceWeightKg: kg,
);

void main() {
  PlaceChangeRow row(PlaceChange change, [PlaceKind place = PlaceKind.home]) {
    const template = TemplateOverview(id: 't', name: 'Legs', weekdays: [], items: []);
    return placeChangeRows(
      PlaceAdaptation(place: place, planned: template, adapted: template, changes: [change], changedIds: const {'i'}),
    ).single;
  }

  final squat = _item('Barbell squat', Equipment.barbell, kg: 50);
  final legExtension = _item('Leg extension', Equipment.machine, kg: 36);
  final dumbbellSquat = _item('Dumbbell squat', Equipment.dumbbell, kg: 24);
  final splitSquat = _item('Bulgarian split squat', Equipment.bodyweight);

  String reason(
    TemplateItemOverview planned,
    TemplateItemOverview item,
    PlaceObstacle obstacle, {
    bool isSameMovement = false,
    bool hasLoads = true,
    PlaceKind place = PlaceKind.home,
  }) => row(
    ExerciseSwapped(
      planned: planned,
      item: item,
      obstacle: obstacle,
      isSameMovement: isSameMovement,
      hasLoads: hasLoads,
    ),
    place,
  ).reason;

  test('same movement with other equipment: name, tag, sets and load', () {
    final swapped = row(
      ExerciseSwapped(
        planned: squat,
        item: dumbbellSquat,
        obstacle: const MissingEquipment(Equipment.barbell),
        isSameMovement: true,
        hasLoads: true,
      ),
    );
    expect(
      (swapped.name, swapped.tag, swapped.detail, swapped.isRemoved),
      ('Dumbbell squat', En.tagSwapped, '3 × 6–10 reps · 24 kg', false),
    );
    expect(swapped.reason, 'Instead of barbell squat. No barbell at Home: same movement with dumbbells.');
    expect(swapped.shortReason, 'Instead of barbell squat. No barbell at Home.', reason: 'maquette 8.5');
  });

  test('another exercise of the muscle, with or without loaded equipment there', () {
    expect(
      reason(legExtension, dumbbellSquat, const MissingEquipment(Equipment.machine)),
      'Instead of leg extension. No machine at Home: another quads exercise.',
    );
    expect(
      reason(squat, splitSquat, const MissingEquipment(Equipment.barbell), hasLoads: false, place: PlaceKind.street),
      'Instead of barbell squat. No equipment for this movement at Street: another quads exercise.',
    );
  });

  test('same movement at bodyweight: « without a machine »', () {
    expect(
      reason(legExtension, splitSquat, const MissingEquipment(Equipment.machine), isSameMovement: true),
      'Instead of leg extension. Same movement without a machine.',
    );
    expect(
      reason(dumbbellSquat, splitSquat, const MissingEquipment(Equipment.dumbbell), isSameMovement: true),
      'Instead of dumbbell squat. Same movement without dumbbells.',
    );
  });

  test('something missing around, or no weight close enough', () {
    expect(
      reason(dumbbellSquat, splitSquat, const MissingNeed(PlaceNeed.bench)),
      'Instead of dumbbell squat. No bench at Home: another quads exercise.',
    );
    expect(
      reason(squat, dumbbellSquat, const NoCloseLoad(40), isSameMovement: true),
      'Instead of barbell squat. No weight close to 40 kg at Home: same movement with dumbbells.',
    );
    expect(
      reason(splitSquat, dumbbellSquat, const NoCloseLoad(10)),
      'Instead of Bulgarian split squat. No weight close to 10 kg at Home: another quads exercise.',
    );
    expect(
      reason(legExtension, dumbbellSquat, const NoCloseLoad(36.29)),
      contains('No weight close to 80 lbs at Home'),
      reason: 'la pile se lit en lbs',
    );
  });

  test('every piece of equipment and every need has its words', () {
    for (final e in Equipment.values) {
      expect(reason(squat, dumbbellSquat, MissingEquipment(e)), startsWith('Instead of barbell squat. No '));
      expect(En.sameMovementWith(e), startsWith('same movement '));
    }
    for (final n in PlaceNeed.values) {
      expect(reason(squat, dumbbellSquat, MissingNeed(n)), contains(' at Home: another quads exercise.'));
    }
  });

  test('a muscle removed: only the sets really missing this week are announced', () {
    String removed(Muscle muscle, int sets, int missing) =>
        row(MuscleRemoved(muscle: muscle, sets: sets, missingSets: missing), PlaceKind.street).reason;
    final change = row(const MuscleRemoved(muscle: Muscle.hamstrings, sets: 6, missingSets: 6), PlaceKind.street);
    expect((change.name, change.tag, change.detail, change.isRemoved), ('Hamstrings', En.tagRemoved, '6 sets', true));
    expect(change.reason, 'Nothing at Street trains them. Their 6 sets stay in your missing sets this week.');
    expect(
      removed(Muscle.hamstrings, 6, 3),
      'Nothing at Street trains them. 3 of their 6 sets stay in your missing sets this week.',
    );
    expect(removed(Muscle.hamstrings, 6, 0), 'Nothing at Street trains them.');
    expect(removed(Muscle.chest, 1, 1), 'Nothing at Street trains it. Its 1 set stays in your missing sets this week.');
  });

  test('an exercise removed, its muscle still trained', () {
    final change = row(ExerciseRemoved(item: legExtension, sets: 3, missingSets: 1));
    expect((change.name, change.detail, change.isRemoved), ('Leg extension', '3 sets', true));
    expect(change.reason, 'Nothing at Home replaces it. 1 of its 3 sets stays in your missing sets this week.');
  });

  test('only the load changes: lighter or heavier, and why', () {
    final lighter = row(LoadChanged(item: _item('Lateral raise', Equipment.dumbbell, kg: 5), plannedKg: 5.5));
    expect((lighter.tag, lighter.detail), (En.tagLighter, '3 × 6–10 reps · 5 kg'));
    expect(lighter.reason, 'Instead of 5.5 kg: the closest weight you have at Home.');
    expect(row(LoadChanged(item: _item('Lateral raise', Equipment.dumbbell, kg: 7), plannedKg: 6)).tag, En.tagHeavier);
  });

  group('slow tempo (E05-REQ-19.1, 12.1)', () {
    final press = _item('Dumbbell floor press', Equipment.dumbbell, kg: 8, muscle: Muscle.chest).withSlowTempo(5);

    test('a slow tempo line: its tag, 15–20 reps at the load of the place, and why', () {
      final change = row(SlowTempo(item: press, plannedKg: 8));
      expect((change.tag, change.isTempo, change.isRemoved), (En.tagSlowTempo, true, false));
      expect(change.detail, '3 × 15–20 reps · 5 kg');
      expect(
        change.reason,
        'Planned at 8 kg, and Home stops at 5 kg. Lower the weight for 3 s on every rep to keep it hard.',
      );
      expect(change.shortReason, change.reason);
    });

    test('the note under the changes: the planned load, or the planned weights when there are several', () {
      PlaceAdaptation of(List<PlaceChange> changes) {
        const template = TemplateOverview(id: 't', name: 'Upper', weekdays: [], items: []);
        return PlaceAdaptation(
          place: PlaceKind.home,
          planned: template,
          adapted: template,
          changes: changes,
          changedIds: const {},
        );
      }

      final raise = _item('Lateral raise', Equipment.dumbbell, kg: 8, muscle: Muscle.shoulders).withSlowTempo(5);
      expect(
        slowTempoNote(of([SlowTempo(item: press, plannedKg: 8)])),
        'Slow tempo sets count for your week. Your 8 kg stays your reference for next time.',
      );
      expect(
        slowTempoNote(of([SlowTempo(item: press, plannedKg: 8), SlowTempo(item: raise, plannedKg: 8)])),
        'Slow tempo sets count for your week. Your planned weights stay your reference for next time.',
      );
      expect(slowTempoNote(of([LoadChanged(item: press, plannedKg: 5.5)])), isNull);
    });
  });

  test('bodyweight and timed formats in the detail', () {
    ExerciseSwapped swap(TemplateItemOverview item) => ExerciseSwapped(
      planned: squat,
      item: item,
      obstacle: const MissingEquipment(Equipment.barbell),
      isSameMovement: false,
      hasLoads: true,
    );
    expect(row(swap(splitSquat)).detail, '3 × 6–10 reps · bodyweight');
    expect(
      row(swap(_item('Goblet squat', Equipment.dumbbell, kg: 10, format: ExerciseFormat.emom))).detail,
      'EMOM · 8 rounds · every 1 min · 6–10 reps · 10 kg',
    );
  });
}
