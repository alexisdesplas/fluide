// Pas de charge selon le matériel (E02-REQ-04), portés de la PWA (`js/store.js`, `weightScale`).
// Les charges sont stockées en kg ; machines et poulies avancent par pas de leur pile en lbs.

import 'dart:math';

import 'enums.dart';
import 'units.dart';

/// Pile réglée sur une machine ou une poulie : par 5 lbs jusqu'à [fromLbs], puis par [stepLbs]
/// (extension des jambes : 15 en 15 après 80).
class StackSetting {
  const StackSetting({required this.fromLbs, required this.stepLbs});

  final int fromLbs;
  final int stepLbs;

  @override
  bool operator ==(Object other) => other is StackSetting && other.fromLbs == fromLbs && other.stepLbs == stepLbs;

  @override
  int get hashCode => Object.hash(fromLbs, stepLbs);
}

double _round2(num v) => (v * 100).round() / 100;

List<double> _range(num from, num to, num step) => [
  for (var i = 0; i <= ((to - from) / step).round(); i++) _round2(from + i * step),
];

List<double> _lbsToKg(List<double> lbs) => [for (final lb in lbs) lbsToKg(lb)];

final Map<Equipment, List<double>> _scales = {
  Equipment.barbell: _range(0, 300, 2.5),
  Equipment.smith: _range(0, 300, 2.5),
  Equipment.bodyweight: _range(0, 100, 2.5),
  Equipment.band: _range(0, 100, 2.5),
  Equipment.kettlebell: const [0, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 28, 32, 36, 40, 44, 48],
  Equipment.dumbbell: [0, ..._range(1, 10, 1), ..._range(12, 60, 2)],
  Equipment.machine: _lbsToKg(_range(0, 300, 5)),
  Equipment.cable: _lbsToKg(_range(0, 300, 5)),
};

List<double> _stackScale(StackSetting s) {
  final from = s.fromLbs, step = s.stepLbs;
  final top = 300 > from + step * 10 ? 300 : from + step * 10;
  return _lbsToKg([..._range(0, from, 5), ..._range(from + step, top, step)]);
}

/// Charges possibles, en kg, croissantes. La pile réglée ne vaut que pour les machines et les poulies.
List<double> weightScale(Equipment equipment, {StackSetting? stack}) =>
    stack != null && equipment.readsInLbs ? _stackScale(stack) : _scales[equipment]!;

/// La charge du matériel la plus proche de [kg] (la plus légère en cas d'égalité, comme la PWA).
double nearestWeight(Equipment equipment, double kg, {StackSetting? stack}) =>
    weightScale(equipment, stack: stack).reduce((a, b) => (b - kg).abs() < (a - kg).abs() ? b : a);

/// Le pas au-dessus de [kg] ; [kg] si c'est déjà le plus lourd.
double nextWeight(Equipment equipment, double kg, {StackSetting? stack}) {
  for (final w in weightScale(equipment, stack: stack)) {
    if (w > kg + 0.01) return w;
  }
  return kg;
}

/// Le pas en dessous de [kg] ; [kg] si c'est déjà le plus léger.
double previousWeight(Equipment equipment, double kg, {StackSetting? stack}) {
  for (final w in weightScale(equipment, stack: stack).reversed) {
    if (w < kg - 0.01) return w;
  }
  return kg;
}

/// Charge d'un exercice passé d'un matériel à un autre (port de `convertWeight`, js/store.js) : les haltères se
/// comptent à l'unité, donc la moitié de la barre, et inversement ; sinon la même charge. Calée sur le matériel visé.
double convertWeight(Equipment from, Equipment to, double kg, {StackSetting? stack}) {
  final converted = to == Equipment.dumbbell && from != Equipment.dumbbell
      ? kg / 2
      : from == Equipment.dumbbell && to != Equipment.dumbbell
      ? kg * 2
      : kg;
  return nearestWeight(to, converted, stack: stack);
}

/// La charge d'un autre matériel dit-elle quelque chose de celle à prendre avec [equipment] ? Non au poids du corps, en
/// kettlebell et à l'élastique, dont la tension ne se compare pas à un poids : un exercice jamais fait y part de sa
/// charge courante ([typicalLoad]). Pour l'élastique, la PWA convertit la charge (`convertWeight`).
bool isLoadConvertedTo(Equipment equipment) => switch (equipment) {
  Equipment.bodyweight || Equipment.kettlebell || Equipment.band => false,
  _ => true,
};

/// Charge d'un exercice jamais fait, [pwaName], qui prend la place du même mouvement fait avec [from] à [fromKg] : cette
/// charge convertie quand elle dit quelque chose ([isLoadConvertedTo]), sinon sa charge courante ([typicalLoad]). À la
/// place d'un élastique, dont la tension ne se compare pas à un poids, la plus légère des deux ; sans charge notée,
/// l'élastique compte pour sa charge courante.
double freshLoad(
  Equipment equipment,
  Muscle muscle,
  String pwaName, {
  required Equipment from,
  required double? fromKg,
  StackSetting? stack,
}) {
  final usual = typicalLoad(equipment, muscle, pwaName, stack: stack);
  if (!isLoadConvertedTo(equipment)) return usual;
  final isBand = from == Equipment.band, hasLoad = fromKg != null && fromKg > 0;
  if (!hasLoad && !isBand) return usual;
  final kg = hasLoad ? fromKg : typicalLoad(from, muscle, pwaName);
  final converted = convertWeight(from, equipment, kg, stack: stack);
  if (converted <= 0) return usual;
  return isBand ? min(converted, usual) : converted;
}

/// Isolation : un petit mouvement, qui part d'une charge plus légère (`ISOLATION`, js/store.js).
final _isolation = RegExp(
  r'élévation|écarté|curl|extension|kickback|oiseau|rotation|haussement|flexion|inclinaison|pull-over|volant|around',
  caseSensitive: false,
);

/// L'exercice [pwaName] est-il un mouvement d'isolation ? Se lit sur le nom français de la PWA, jamais sur le nom
/// affiché, en anglais.
bool isIsolationName(String pwaName) => _isolation.hasMatch(pwaName);

/// Muscles qui partent d'une charge plus lourde (`BIG`, js/store.js).
const _bigMuscles = {Muscle.chest, Muscle.back, Muscle.quads, Muscle.hamstrings, Muscle.glutes};

/// Charge courante d'un exercice jamais fait, par haltère pour les haltères (port de `typicalLoad`, js/store.js),
/// calée sur le matériel : rien au poids du corps ; kettlebell 16 kg sur un gros muscle, 12 sinon ;
/// barre 20 kg en isolation, 40 sur un gros muscle, 30 sinon ; autre matériel 8, 20 ou 14.
double typicalLoad(Equipment equipment, Muscle muscle, String pwaName, {StackSetting? stack}) {
  if (equipment == Equipment.bodyweight) return 0;
  final big = _bigMuscles.contains(muscle), small = isIsolationName(pwaName);
  final kg = switch (equipment) {
    Equipment.kettlebell => big ? 16.0 : 12.0,
    Equipment.barbell => small ? 20.0 : (big ? 40.0 : 30.0),
    _ => small ? 8.0 : (big ? 20.0 : 14.0),
  };
  return nearestWeight(equipment, kg, stack: stack);
}
