// Régularité (E06, story 6) : les semaines faites, parfaites, et la série de semaines faites d'affilée, sur tout
// l'historique (W3). Une semaine est faite quand ses séances prévues sont notées, deload compris (E06-REQ-33, 36) ;
// parfaite quand son volume gardé atteint 90 % de ses cibles (W6, E06-REQ-34). Une semaine finie sans séances prévues
// enregistrées n'est pas faite (AD-19) ; la semaine en cours ne casse jamais la série (E06-REQ-37.2).
// Le moteur reçoit la date (AD-3, AD-5).

import 'dart:math' as math;

import 'block.dart';
import 'enums.dart';
import 'physique.dart';
import 'volume.dart';
import 'week.dart';

/// Séries d'un muscle qui comptent au plus dans une séance, pour juger une semaine parfaite (E06-REQ-34.2, W2).
const maxCountedSetsPerSession = 10;

/// Volume gardé de la semaine de [day] (E06-REQ-34.2) : le compteur de volume (AD-4), chaque muscle arrêté à
/// [maxCountedSetsPerSession] séries dans chaque séance. Les séances se reconnaissent à leur heure ([VolumeItem.at]) ;
/// les éléments sans heure sont ignorés. La cible de la semaine plafonne ensuite chaque muscle (`muscleGaps`). Ne sert
/// qu'à « parfaite » : l'objectif affiché reste celui du compteur plafonné par muscle (`fluideGoal`, AD-16).
Map<Muscle, int> guardedWeeklyVolume(Iterable<VolumeItem> items, DateTime day) {
  final bySession = <DateTime, List<VolumeItem>>{};
  for (final item in items) {
    final at = item.at;
    if (at == null || !isSameWeek(at, day)) continue;
    bySession.putIfAbsent(at, () => []).add(item);
  }
  final out = {for (final m in Muscle.tracked) m: 0};
  for (final session in bySession.values) {
    for (final MapEntry(key: muscle, value: sets) in volumeOf(session).entries) {
      out[muscle] = out[muscle]! + math.min(sets, maxCountedSetsPerSession);
    }
  }
  return out;
}

/// Semaine parfaite (E06-REQ-34.1, W6) : le volume gardé atteint au moins 90 % des cibles, en entiers
/// (done × 10 ≥ target × 9). Sans cible, elle ne l'est pas. [guardedGoal] : `fluideGoalSets` du volume gardé.
bool isPerfectWeek(({int done, int target}) guardedGoal) =>
    guardedGoal.target > 0 && guardedGoal.done * 10 >= guardedGoal.target * 9;

/// Une semaine du calendrier (E06-REQ-32) : ses séances faites, rangées par jour local de début (AD-5), et sa mesure.
class WeekRecord {
  const WeekRecord({
    required this.monday,
    this.sessions = const [],
    this.plannedSessions,
    this.isDeload = false,
    this.isCurrent = false,
    this.isPerfect = false,
    this.weakSpotReached,
    this.physiqueInBand,
  });

  /// Le lundi 00:00, heure locale.
  final DateTime monday;

  /// Heure de début de chaque séance faite (pas en cours, au moins une série).
  final List<DateTime> sessions;

  /// Séances prévues enregistrées (`planned_weeks`) ; null : pas de ligne, la semaine n'est pas faite (AD-19).
  final int? plannedSessions;

  /// Semaine de deload du bloc : ses séances allégées la font (E06-REQ-36.1).
  final bool isDeload;

  /// La semaine d'aujourd'hui : elle ne casse pas la série (E06-REQ-37.2).
  final bool isCurrent;

  /// Volume gardé à 90 % des cibles (`planned_weeks.is_perfect` ; la semaine en cours, calculée).
  final bool isPerfect;

  /// Un point faible y a fait 90 % de sa cible, en volume gardé (`planned_weeks.weak_spot_reached`, E06-REQ-43.7) ;
  /// null : pas mesurée depuis la mise en service des badges.
  final bool? weakSpotReached;

  /// Les groupes du physique visé dans leur cible à la fin de la semaine (`planned_weeks.physique_in_band`,
  /// E06-REQ-43.15) ; null : rien à calculer, ou pas mesurée depuis la mise en service des badges.
  final Set<MuscleGroup>? physiqueInBand;

  int get sessionsDone => sessions.length;

  /// Ses séances prévues sont toutes faites (E06-REQ-33.1).
  bool get isDone => plannedSessions != null && sessionsDone >= plannedSessions!;

  /// Jours qui ont une séance, de 1 (lundi) à 7 (dimanche), heure locale (E06-REQ-32.2).
  Set<int> get trainedDays => {for (final s in sessions) s.toLocal().weekday};

  @override
  String toString() =>
      'WeekRecord($monday, $sessionsDone/${plannedSessions ?? '-'}${isDeload ? ', deload' : ''}'
      '${isCurrent ? ', en cours' : ''}${isPerfect ? ', parfaite' : ''})';
}

/// Chaque semaine, du lundi de la première séance de [sessions] à celui de [day] compris, dans l'ordre, sans trou
/// (AD-19) : une semaine sans séance y est aussi. Sans séance, la semaine de [day] seule. Une séance compte dans la
/// semaine où elle a commencé (AD-5) ; celles d'après la semaine de [day] sont ignorées. Les clés de [plannedSessions],
/// [perfectWeeks], [deloadWeeks], [weakSpotWeeks] et [physiqueWeeks] sont des lundis (`weekStart`) ; [weakSpotWeeks] et
/// [physiqueWeeks] portent les mesures écrites pour les badges.
List<WeekRecord> weekRecords({
  required Iterable<DateTime> sessions,
  required DateTime day,
  Map<DateTime, int> plannedSessions = const {},
  Set<DateTime> perfectWeeks = const {},
  Set<DateTime> deloadWeeks = const {},
  Map<DateTime, bool> weakSpotWeeks = const {},
  Map<DateTime, Set<MuscleGroup>> physiqueWeeks = const {},
}) {
  final current = weekStart(day);
  final byWeek = <DateTime, List<DateTime>>{};
  for (final at in sessions) {
    final monday = weekStart(at);
    if (monday.isAfter(current)) continue;
    byWeek.putIfAbsent(monday, () => []).add(at);
  }
  var monday = byWeek.keys.fold(current, (first, m) => m.isBefore(first) ? m : first);
  final weeks = <WeekRecord>[];
  while (!monday.isAfter(current)) {
    weeks.add(
      WeekRecord(
        monday: monday,
        sessions: [...?byWeek[monday]]..sort(),
        plannedSessions: plannedSessions[monday],
        isDeload: deloadWeeks.contains(monday),
        isCurrent: monday == current,
        isPerfect: perfectWeeks.contains(monday),
        weakSpotReached: weakSpotWeeks[monday],
        physiqueInBand: physiqueWeeks[monday],
      ),
    );
    monday = DateTime(monday.year, monday.month, monday.day + 7);
  }
  return weeks;
}

/// Semaines faites d'affilée qui finissent à la dernière semaine finie, plus la semaine en cours si elle est déjà
/// faite (E06-REQ-35.1, 35.2). Une semaine finie pas faite, ou absente de [weeks], remet à 0 (E06-REQ-38.1, AD-19) ;
/// la semaine en cours pas faite ne change rien (E06-REQ-37.2). [weeks] : dans l'ordre, tout l'historique (W3).
int currentStreak(List<WeekRecord> weeks) {
  final current = weeks.where((w) => w.isCurrent).lastOrNull;
  final finished = [
    for (final w in weeks)
      if (!w.isCurrent) w,
  ];
  var run = 0;
  // La course part de la semaine juste avant la semaine en cours ; sans semaine en cours, de la dernière.
  var next = current?.monday;
  for (final w in finished.reversed) {
    if (!w.isDone || (next != null && !_isWeekBefore(w.monday, next))) break;
    run++;
    next = w.monday;
  }
  return run + (current?.isDone ?? false ? 1 : 0);
}

/// La plus longue série de semaines faites d'affilée sur [weeks], la semaine en cours comprise si elle est faite
/// (« Best »). Deux semaines faites séparées d'une semaine absente de [weeks] ne se suivent pas (AD-19).
int longestStreak(List<WeekRecord> weeks) {
  var best = 0, run = 0;
  DateTime? previous;
  for (final w in weeks) {
    if (!w.isDone) {
      run = 0;
    } else {
      run = previous != null && run > 0 && _isWeekBefore(previous, w.monday) ? run + 1 : 1;
      best = math.max(best, run);
    }
    previous = w.monday;
  }
  return best;
}

/// Le numéro du bloc de la semaine de [day] (E06-REQ-32.5) : les blocs arrivés à leur deload de [firstWeek] à [day],
/// plus celui de [day] s'il n'y est pas encore. Un bloc interrompu n'est pas un bloc (E06-REQ-76.6). null : la semaine
/// de [day] est hors bloc.
int? blockNumber(Iterable<TrainingBlock> blocks, {required DateTime firstWeek, required DateTime day}) {
  final current = weekStart(day);
  final position = blockAt(blocks, current);
  if (position == null) return null;
  final finished = <DateTime>{};
  for (
    var monday = weekStart(firstWeek);
    !monday.isAfter(current);
    monday = DateTime(monday.year, monday.month, monday.day + 7)
  ) {
    if (blockAt(blocks, monday) case final p? when p.isDeload) finished.add(p.start);
  }
  return finished.length + (position.isDeload ? 0 : 1);
}

/// [a] est-il le lundi de la semaine juste avant celle de [b] ? Compté en jours sur des dates UTC : une semaine de
/// changement d'heure dure 7 jours.
bool _isWeekBefore(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays == 7;
