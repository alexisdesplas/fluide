// L'estimation du temps d'une séance avec le Tabata de la maison (E07, story 5) : un seul chrono pour tout le groupe,
// avec la minute de repos entre deux blocs de 8 rounds (E07-REQ-35.3).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

/// Un exercice en Tabata, 20 s d'effort, 10 s de pause, 60 s de repos après.
class _Tabata implements EstimatedItem {
  const _Tabata(this.rounds, {this.groupKey});
  @override
  final int rounds;
  @override
  final String? groupKey;
  @override
  ExerciseFormat get format => ExerciseFormat.tabata;
  @override
  int get sets => 0;
  @override
  int get restSeconds => 60;
  @override
  int? get everySeconds => null;
  @override
  int? get workSeconds => 20;
  @override
  int? get offSeconds => 10;
  @override
  int? get timeSeconds => null;
}

void main() {
  final home = homeTabataKey(1);

  test('E07-REQ-35.3 the home Tabata: one clock for the group, with 1:00 of rest between two blocks', () {
    // 24 rounds en 3 blocs : 23 × 30 s + 20 s, 2 × 50 s de plus pour les repos de bloc, 60 s de repos, 300 s de séance.
    expect(estimateMinutes([_Tabata(12, groupKey: home), _Tabata(12, groupKey: home)]), 20);
    // Deux Tabata séparés, sans blocs : 2 × (12 × 20 s + 11 × 10 s + 60 s) + 300 s.
    expect(estimateMinutes(const [_Tabata(12), _Tabata(12)]), 19);
  });

  test('E07-REQ-35.3 one block only: no block rest', () {
    expect(estimateMinutes([_Tabata(8, groupKey: home)]), estimateMinutes(const [_Tabata(8)]));
  });

  test('E07-REQ-35.3 60 rounds of home Tabata: 59 × 30 s + 20 s + 7 × 50 s, the 1:00 replacing the 10 s pause', () {
    expect(IntervalPlan.tabata(rounds: 60, workSeconds: 20, offSeconds: 10, blockRounds: 8).totalSeconds, 2140);
    // 300 s + 2140 s + 60 s de repos : 42 min ; sans les repos de bloc, 36.
    expect(estimateMinutes([_Tabata(30, groupKey: home), _Tabata(30, groupKey: home)]), 42);
  });

  test('two Tabatas of an imported template sharing a group: separate Tabatas, the estimate before story 5', () {
    expect(
      estimateMinutes(const [_Tabata(12, groupKey: 'a'), _Tabata(12, groupKey: 'a')]),
      estimateMinutes(const [_Tabata(12), _Tabata(12)]),
    );
  });

  test('the reserved key of the home Tabata', () {
    expect(isHomeTabataKey(homeTabataKey(2)), isTrue);
    expect([
      for (final k in ['format-1', 'a', null, '']) isHomeTabataKey(k),
    ], everyElement(isFalse));
  });
}
