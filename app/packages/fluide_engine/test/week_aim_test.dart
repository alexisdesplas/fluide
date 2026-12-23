// Semaine qui ne peut plus être complète (E04, story 3) : les séances qui restent jouées par les règles de Fluide, et
// l'objectif visé qu'elles donnent, dans le temps par séance et sous 10 séries par muscle.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

/// Un exercice en séries, 90 s de repos : 135 s par série, 300 s de plus par séance (`estimateMinutes`).
class _Item implements AdaptableItem {
  const _Item(this.id, this.muscle, this.sets);

  @override
  final String id;
  @override
  final Muscle? muscle;
  @override
  final int sets;
  @override
  String? get exerciseId => id;
  @override
  ExerciseFormat get format => ExerciseFormat.series;
  @override
  int get restSeconds => 90;
  @override
  String? get groupKey => null;
  @override
  bool get isCircuit => false;
  @override
  bool get isFocus => false;
  @override
  bool get isDiscarded => false;
  @override
  int? get rounds => null;
  @override
  int? get everySeconds => null;
  @override
  int? get workSeconds => null;
  @override
  int? get offSeconds => null;
  @override
  int? get timeSeconds => null;
  @override
  int get volumeSets => sets;
}

void main() {
  /// (séries faites, cible) de chaque muscle.
  List<MuscleGap> gapsOf(Map<Muscle, (int, int)> week) => muscleGaps(
    targets: {for (final MapEntry(:key, :value) in week.entries) key: value.$2},
    done: {for (final MapEntry(:key, :value) in week.entries) key: value.$1},
  );

  final monday = DateTime(2026, 12, 21, 18);

  /// Full body : Pecs, Dos et Quadris, 3 séries chacun, fait lundi.
  AimTemplate full({int sets = 3}) => AimTemplate(
    id: 'full',
    items: [_Item('press', Muscle.chest, sets), _Item('row', Muscle.back, sets), _Item('squat', Muscle.quads, sets)],
    lastDoneAt: monday,
  );

  /// Vendredi, 1 séance faite sur 4 : 3 séries de chaque muscle sur 20 ; vendredi, samedi et dimanche restent.
  final friday = gapsOf({Muscle.chest: (3, 20), Muscle.back: (3, 20), Muscle.quads: (3, 20)});

  /// Séries d'une séance simulée, sans les muscles à 0.
  Map<Muscle, int> worked(SimulatedSession s) => {
    for (final MapEntry(:key, :value) in s.sets.entries)
      if (value > 0) key: value,
  };

  group('E04-REQ-17.1, 17.2, 18.1 Friday, 1 workout done out of 4', () {
    // Le mieux atteignable dans les règles de l'adaptation (4.2) : 10 séries par muscle, temps par séance, 2 séries de
    // plus par exercice prévu, exercices ajoutés pris dans les séances types.
    test('45 min: 2 more sets on each exercise at most, 18 / 20 each muscle: 90 %, the best within Fluide\'s '
        'adaptation rules', () {
      final aim = aimWeek(templates: [full()], gaps: friday, remaining: 3, minutes: 45);
      expect((aim.donePercent, aim.aimPercent, aim.isComplete), (15, 90, false));
      expect(
        [for (final g in aim.aimed) (g.muscle, g.done)],
        [(Muscle.chest, 18), (Muscle.back, 18), (Muscle.quads, 18)],
      );
      expect(aim.sessions.map((s) => s.templateId), ['full', 'full', 'full']);
      expect(aim.done, closeTo(0.15, 1e-9));
      expect(aim.aim, closeTo(0.9, 1e-9));
    });

    test('35 min: 13 sets a workout, all useful, 9 + 3 × 13 = 48 / 60: 80 %, the best within the time', () {
      // 300 s + 13 × 135 s : 34 min ; 14 séries : 37 min.
      final aim = aimWeek(templates: [full()], gaps: friday, remaining: 3, minutes: 35);
      expect(aim.aimPercent, 80);
      expect([for (final s in aim.sessions) s.sets.values.fold(0, (a, b) => a + b)], [13, 13, 13]);
    });

    test('Saturday without a workout on Friday: the aim drops, 9 + 2 × 13 = 35 / 60: 58 %', () {
      final aim = aimWeek(templates: [full()], gaps: friday, remaining: 2, minutes: 35);
      expect((aim.donePercent, aim.aimPercent), (15, 58));
    });
  });

  test('E04-REQ-18.2 no longer workout: each simulated one within the time, 10 sets a muscle at most', () {
    for (final minutes in [35, 45]) {
      final heavy = AimTemplate(
        id: 'heavy',
        items: const [_Item('press', Muscle.chest, 3), _Item('fly', Muscle.chest, 3), _Item('dip', Muscle.chest, 3)],
      );
      final aim = aimWeek(
        templates: [heavy, full()],
        gaps: gapsOf({Muscle.chest: (0, 40), Muscle.back: (0, 20), Muscle.quads: (0, 20)}),
        remaining: 3,
        minutes: minutes,
      );
      expect(aim.isComplete, isFalse);
      for (final s in aim.sessions) {
        expect(s.minutes, lessThanOrEqualTo(minutes), reason: '${s.templateId} à $minutes min');
        expect(s.sets.values, everyElement(lessThanOrEqualTo(maxAdaptedSetsPerMuscle)));
      }
    }
  });

  test('Monday, nothing done, the targets within reach: complete, 100 %', () {
    final aim = aimWeek(
      templates: [full()],
      gaps: gapsOf({Muscle.chest: (0, 9), Muscle.back: (0, 9), Muscle.quads: (0, 9)}),
      remaining: 3,
      minutes: 45,
    );
    expect((aim.donePercent, aim.aimPercent, aim.isComplete), (0, 100, true));
  });

  test('no workout left: the aim is what is done', () {
    final aim = aimWeek(templates: [full()], gaps: friday, remaining: 0, minutes: 45);
    expect(aim.sessions, isEmpty);
    expect((aim.donePercent, aim.aimPercent, aim.isComplete), (15, 15, false));
  });

  test('a week without a usable template: nothing simulated', () {
    final aim = aimWeek(
      templates: const [AimTemplate(id: 'empty', items: [])],
      gaps: friday,
      remaining: 3,
    );
    expect(aim.sessions, isEmpty);
    expect(aim.aimPercent, 15);
  });

  group('templates in rotation', () {
    // Upper fait lundi ; il manque 9 séries de Pecs et de Dos, 12 de Quadris et d'Ischios.
    final upper = AimTemplate(
      id: 'upper',
      items: const [_Item('press', Muscle.chest, 3), _Item('row', Muscle.back, 3)],
      lastDoneAt: monday,
    );
    const legs = AimTemplate(id: 'legs', items: [_Item('squat', Muscle.quads, 3), _Item('curl', Muscle.hamstrings, 3)]);
    final gaps = gapsOf({
      Muscle.chest: (3, 12),
      Muscle.back: (3, 12),
      Muscle.quads: (0, 12),
      Muscle.hamstrings: (0, 12),
    });

    test('the one proposed each time, the one just simulated becomes the most recent; 41 / 48: 85 %', () {
      final aim = aimWeek(templates: [upper, legs], gaps: gaps, remaining: 3, minutes: 45);
      expect(aim.sessions.map((s) => s.templateId), ['legs', 'upper', 'legs']);
      expect(
        [for (final s in aim.sessions) worked(s)],
        [
          {Muscle.quads: 4, Muscle.hamstrings: 4},
          {Muscle.chest: 5, Muscle.back: 5},
          // Dernière séance : la place pour 3 séries de Dos sur 4.
          {Muscle.quads: 5, Muscle.hamstrings: 5, Muscle.chest: 4, Muscle.back: 3},
        ],
      );
      expect(aim.aimPercent, 85);
      expect(
        aimWeek(templates: [upper, legs], gaps: gaps, remaining: 3).aimPercent,
        87,
        reason: 'sans limite de temps',
      );
    });

    test('the first one is the workout Today proposes', () {
      final aim = aimWeek(templates: [upper, legs], gaps: gaps, remaining: 3, minutes: 45, firstTemplateId: 'upper');
      expect(aim.sessions.first.templateId, 'upper');
    });
  });

  test('E06-REQ-08 deload: halved targets against the workouts as they will be done', () {
    // Dimanche, rien de fait : la séance de 2 séries par exercice en prend 2 de plus.
    final deload = aimWeek(
      templates: [full(sets: 2)],
      gaps: gapsOf({
        Muscle.chest: (0, deloadTarget(20)),
        Muscle.back: (0, deloadTarget(20)),
        Muscle.quads: (0, deloadTarget(20)),
      }),
      remaining: 1,
      minutes: 45,
    );
    expect(deload.aimPercent, 40);
    expect(worked(deload.sessions.single), {Muscle.chest: 4, Muscle.back: 4, Muscle.quads: 4});
  });

  test('AD-16, E06-REQ-39.1 what is done reads the one percentage of the week, rounded down: 47 of 84 is 55 %', () {
    final gaps = gapsOf({Muscle.chest: (20, 28), Muscle.back: (17, 28), Muscle.quads: (10, 28)});
    final aim = aimWeek(templates: [full()], gaps: gaps, remaining: 0);
    final sets = fluideGoalSets(gaps);
    expect((sets.done, sets.target), (47, 84));
    expect(aim.donePercent, goalPercentOf(sets.done, sets.target));
    expect(aim.donePercent, 55);
  });
}
