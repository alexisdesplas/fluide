// Les semaines d'un muscle (E06, story 9) : ses séries brutes de chaque semaine, sur tout l'historique, comptées par le
// seul compteur de volume (AD-4). Aucune cible n'est gardée ni rendue pour une semaine passée (D19, W1) : seule la
// semaine en cours se juge face à sa cible, ailleurs. Le moteur reçoit la date (AD-3, AD-5).

import 'enums.dart';
import 'volume.dart';
import 'week.dart';

/// Une semaine d'un muscle : ses séries comptées (AD-4), 0 sans série.
class MuscleWeek {
  const MuscleWeek({required this.monday, required this.sets, this.isDeload = false, this.isCurrent = false});

  /// Le lundi 00:00, heure locale.
  final DateTime monday;

  /// Séries comptées du muscle dans la semaine, formats compris ; 0 sans série (E06-REQ-48.6).
  final int sets;

  /// Semaine de deload du bloc : plus légère exprès (E06-REQ-48.6).
  final bool isDeload;

  /// La semaine de la date reçue.
  final bool isCurrent;

  @override
  String toString() =>
      'MuscleWeek(${monday.toIso8601String().substring(0, 10)} $sets${isDeload ? ' deload' : ''}'
      '${isCurrent ? ' current' : ''})';
}

/// Les semaines de chaque muscle suivi (E06-REQ-53.3), de la première où il a une série comptée jusqu'à la semaine de
/// [day], une par lundi, la plus ancienne d'abord. Une semaine sans série compte 0. Les séries datées après la semaine
/// de [day], ou sans heure, sont ignorées. Un muscle ne compte que les séries de son propre muscle (`VolumeItem.muscle`),
/// jamais celles où il n'est que secondaire. Toutes les séances comptent, quel que soit leur programme (E06-REQ-57.4).
/// [deloadWeeks] : les lundis des semaines de deload. Un muscle jamais travaillé a une liste vide.
Map<Muscle, List<MuscleWeek>> muscleWeeks(
  Iterable<VolumeItem> items, {
  required DateTime day,
  Set<DateTime> deloadWeeks = const {},
}) {
  final current = weekStart(day);
  final byWeek = <DateTime, List<VolumeItem>>{};
  for (final item in items) {
    final at = item.at;
    if (at == null) continue;
    final monday = weekStart(at);
    if (monday.isAfter(current)) continue;
    byWeek.putIfAbsent(monday, () => []).add(item);
  }
  final volumes = {for (final MapEntry(:key, :value) in byWeek.entries) key: volumeOf(value)};
  final deloads = {for (final monday in deloadWeeks) weekStart(monday)};
  final out = <Muscle, List<MuscleWeek>>{};
  for (final muscle in Muscle.tracked) {
    DateTime? first;
    for (final MapEntry(key: monday, value: volume) in volumes.entries) {
      if (volume[muscle]! > 0 && (first == null || monday.isBefore(first))) first = monday;
    }
    out[muscle] = [
      if (first != null)
        for (var monday = first; !monday.isAfter(current); monday = DateTime(monday.year, monday.month, monday.day + 7))
          MuscleWeek(
            monday: monday,
            sets: volumes[monday]?[muscle] ?? 0,
            isDeload: deloads.contains(monday),
            isCurrent: monday == current,
          ),
    ];
  }
  return out;
}
