// Chrono d'intervalles de l'EMOM et du Tabata (E07, AD-10) : il part d'une heure de fin, jamais d'un décompte.
// L'écran recalcule round, phase et temps restant à chaque affichage ; un verrouillage d'écran ou une app fermée
// ne le faussent pas. Le moteur ne lit jamais l'horloge : `now` est passé.
//
// EMOM : un round par intervalle (`everySeconds`), l'effort au début, le reste sert de repos ; un round est fini à la
// fin de son intervalle. Tabata : effort (`workSeconds`) puis repos (`offSeconds`) ; un round est fini à la fin de son
// effort, et le chrono finit à la fin du dernier effort, sans dernier repos. Le Tabata de la maison se découpe en blocs
// de rounds (E07-REQ-35.3) : après le dernier effort d'un bloc, une minute de repos remplace la pause du round.

import 'dart:math' as math;

import 'enums.dart';
import 'volume.dart' show defaultTabataWorkSeconds;

/// Phase du chrono à un instant.
enum IntervalPhase {
  /// Effort du round (EMOM : tout l'intervalle).
  effort,

  /// Repos d'un Tabata, entre deux efforts.
  rest,
}

/// Rounds d'un bloc du Tabata de la maison, au plus (E07-REQ-35.3).
const homeTabataBlockRounds = 8;

/// Le début réservé de la clé de groupe du Tabata de la maison : seul ce Tabata s'alterne et se mène en blocs. Un
/// Tabata groupé d'une autre source (un import de la PWA) a une autre clé et reste un Tabata seul.
const _homeTabataKeyPrefix = 'home-tabata-';

/// La [n]-ième clé de groupe du Tabata de la maison.
String homeTabataKey(int n) => '$_homeTabataKeyPrefix$n';

/// [key] est celle d'un Tabata de la maison.
bool isHomeTabataKey(String? key) => key != null && key.startsWith(_homeTabataKeyPrefix);

/// Repos entre deux blocs d'un Tabata, en secondes (E07-REQ-35.3).
const tabataBlockRestSeconds = 60;

/// Réglages d'un EMOM ou d'un Tabata. Défauts de la PWA (`FORMAT_DEFAULTS`) : EMOM 10 × 60 s, Tabata 8 × 20 s / 10 s.
class IntervalPlan {
  const IntervalPlan._(
    this.format,
    this.rounds,
    this.everySeconds,
    this.workSeconds,
    this.offSeconds, {
    this.blockRounds = 0,
    this.blockRestSeconds = 0,
  });

  /// EMOM : [rounds] intervalles de [everySeconds].
  const IntervalPlan.emom({int rounds = defaultEmomRounds, int everySeconds = defaultEmomEverySeconds})
    : this._(ExerciseFormat.emom, rounds, everySeconds, 0, 0);

  /// Tabata : [rounds] efforts de [workSeconds], séparés par [offSeconds] de repos. [blockRounds] : rounds d'un bloc,
  /// suivi de [blockRestSeconds] de repos ; 0 : pas de blocs.
  const IntervalPlan.tabata({
    int rounds = defaultTabataRounds,
    int workSeconds = defaultTabataWorkSeconds,
    int offSeconds = defaultTabataOffSeconds,
    int blockRounds = 0,
    int blockRestSeconds = tabataBlockRestSeconds,
  }) : this._(
         ExerciseFormat.tabata,
         rounds,
         0,
         workSeconds,
         offSeconds,
         blockRounds: blockRounds,
         blockRestSeconds: blockRestSeconds,
       );

  /// Le plan d'un exercice en [format], d'après ses réglages copiés ; une valeur absente ou invalide prend le défaut.
  /// [blockRounds] : blocs d'un Tabata (absent : pas de blocs). null : ni EMOM ni Tabata.
  static IntervalPlan? of(
    ExerciseFormat format, {
    int? rounds,
    int? everySeconds,
    int? workSeconds,
    int? offSeconds,
    int? blockRounds,
  }) {
    int pick(int? value, int fallback, {int min = 1}) => value == null || value < min ? fallback : value;
    return switch (format) {
      ExerciseFormat.emom => IntervalPlan.emom(
        rounds: pick(rounds, defaultEmomRounds),
        everySeconds: pick(everySeconds, defaultEmomEverySeconds),
      ),
      ExerciseFormat.tabata => IntervalPlan.tabata(
        rounds: pick(rounds, defaultTabataRounds),
        workSeconds: pick(workSeconds, defaultTabataWorkSeconds),
        offSeconds: pick(offSeconds, defaultTabataOffSeconds, min: 0),
        blockRounds: pick(blockRounds, 0),
      ),
      ExerciseFormat.series || ExerciseFormat.amrap => null,
    };
  }

  static const defaultEmomRounds = 10;
  static const defaultEmomEverySeconds = 60;
  static const defaultTabataRounds = 8;
  static const defaultTabataOffSeconds = 10;

  /// Reps visées par round quand la séance type n'en dit rien : 5 en EMOM, 10 en Tabata (PWA).
  int get defaultReps => format == ExerciseFormat.emom ? 5 : 10;

  final ExerciseFormat format;
  final int rounds;

  /// EMOM : durée d'un intervalle ; 0 en Tabata.
  final int everySeconds;

  /// Tabata : effort d'un round ; 0 en EMOM.
  final int workSeconds;

  /// Tabata : repos entre deux efforts ; 0 en EMOM.
  final int offSeconds;

  /// Tabata en blocs : rounds d'un bloc ; 0 sans blocs (E07-REQ-35.3).
  final int blockRounds;

  /// Repos après le dernier effort d'un bloc, à la place de [offSeconds].
  final int blockRestSeconds;

  bool get isEmom => format == ExerciseFormat.emom;

  /// Un Tabata découpé en blocs.
  bool get hasBlocks => !isEmom && blockRounds > 0;

  /// Nombre de blocs ; le dernier peut être plus court. 1 sans blocs.
  int get blocks => hasBlocks ? (rounds + blockRounds - 1) ~/ blockRounds : 1;

  /// Bloc du round [round], à partir de 1.
  int blockOf(int round) => hasBlocks ? (round - 1) ~/ blockRounds + 1 : 1;

  /// Premier et dernier round du bloc [block].
  (int first, int last) roundsOf(int block) {
    if (!hasBlocks) return (1, rounds);
    final first = (block - 1) * blockRounds + 1;
    return (first, math.min(rounds, first + blockRounds - 1));
  }

  /// Le round [round] finit un bloc, et un autre bloc suit : son repos est celui du bloc.
  bool endsBlock(int round) => hasBlocks && round % blockRounds == 0 && round < rounds;

  /// Repos après l'effort du round [round] d'un Tabata ; 0 après le dernier.
  int restAfter(int round) => round >= rounds ? 0 : (endsBlock(round) ? blockRestSeconds : offSeconds);

  /// Début du round [round], en secondes depuis le début du chrono.
  int _startOf(int round) {
    if (isEmom) return (round - 1) * everySeconds;
    final blockRests = hasBlocks ? (round - 1) ~/ blockRounds : 0;
    return (round - 1) * (workSeconds + offSeconds) + blockRests * (blockRestSeconds - offSeconds);
  }

  /// Durée du chrono : EMOM, tous ses intervalles ; Tabata, sans le repos après le dernier effort.
  int get totalSeconds => isEmom ? rounds * everySeconds : _startOf(rounds) + workSeconds;

  /// Début du chrono qui finit à [endsAt].
  DateTime startOf(DateTime endsAt) => endsAt.subtract(Duration(seconds: totalSeconds));

  /// Chaque changement de phase, dans l'ordre : fin de chaque effort et de chaque repos, puis la fin du chrono.
  /// C'est là que sonnent les bips (E07-REQ-07). Le dernier élément est la fin ([PhaseEnd.isEnd]).
  List<PhaseEnd> phaseEnds(DateTime endsAt) {
    final start = startOf(endsAt);
    DateTime at(int seconds) => start.add(Duration(seconds: seconds));
    final out = <PhaseEnd>[];
    for (var round = 1; round <= rounds; round++) {
      final roundStart = _startOf(round);
      if (round == rounds) {
        out.add(PhaseEnd(at: endsAt, round: round, next: null));
      } else if (isEmom) {
        out.add(PhaseEnd(at: at(roundStart + everySeconds), round: round, next: IntervalPhase.effort));
      } else if (restAfter(round) == 0) {
        out.add(PhaseEnd(at: at(roundStart + workSeconds), round: round, next: IntervalPhase.effort));
      } else {
        out.add(
          PhaseEnd(
            at: at(roundStart + workSeconds),
            round: round,
            next: IntervalPhase.rest,
            isBlockRest: endsBlock(round),
          ),
        );
        out.add(PhaseEnd(at: at(_startOf(round + 1)), round: round, next: IntervalPhase.effort));
      }
    }
    return out;
  }
}

/// Un changement de phase : à [at], le round [round] quitte sa phase pour [next] (null : le chrono est fini).
class PhaseEnd {
  const PhaseEnd({required this.at, required this.round, required this.next, this.isBlockRest = false});
  final DateTime at;
  final int round;

  /// Phase qui commence : repos du même round, effort du round suivant ; null à la fin du chrono.
  final IntervalPhase? next;

  /// Le repos qui commence est celui de la fin d'un bloc (E07-REQ-35.3).
  final bool isBlockRest;

  bool get isEnd => next == null;
}

/// Où en est le chrono à un instant.
class IntervalState {
  const IntervalState({
    required this.round,
    required this.phase,
    required this.secondsLeft,
    required this.phaseSeconds,
    required this.roundsDone,
    required this.isFinished,
    this.block = 1,
    this.blocks = 1,
    this.isBlockRest = false,
  });

  /// Round en cours, de 1 au nombre de rounds prévus.
  final int round;
  final IntervalPhase phase;

  /// Secondes restantes dans la phase, arrondies au-dessus ; 0 une fois fini.
  final int secondsLeft;

  /// Durée de la phase en cours, pour une barre de progression.
  final int phaseSeconds;

  /// Rounds finis : effort fini en Tabata, intervalle fini en EMOM ; plafonnés aux rounds prévus.
  final int roundsDone;
  final bool isFinished;

  /// Bloc du round en cours, et nombre de blocs ; 1 et 1 sans blocs (E07-REQ-35.3).
  final int block;
  final int blocks;

  /// Repos entre deux blocs : le bloc [block] est fini.
  final bool isBlockRest;
}

/// L'état du chrono [plan] qui finit à [endsAt], à l'instant [now] (E07-REQ-06). Une heure de fin passée : chrono fini,
/// tous les rounds faits. Un [now] avant le début (horloge reculée) se lit comme le début.
IntervalState intervalStateAt(IntervalPlan plan, DateTime endsAt, DateTime now) {
  final totalMs = plan.totalSeconds * 1000;
  final elapsedMs = now.difference(plan.startOf(endsAt)).inMilliseconds.clamp(0, totalMs);
  if (elapsedMs >= totalMs) {
    return IntervalState(
      round: plan.rounds,
      phase: IntervalPhase.effort,
      secondsLeft: 0,
      phaseSeconds: plan.isEmom ? plan.everySeconds : plan.workSeconds,
      roundsDone: plan.rounds,
      isFinished: true,
      block: plan.blocks,
      blocks: plan.blocks,
    );
  }
  int up(int ms) => (ms + 999) ~/ 1000;
  if (plan.isEmom) {
    final cycleMs = plan.everySeconds * 1000;
    final round = elapsedMs ~/ cycleMs + 1;
    final inCycle = elapsedMs - (round - 1) * cycleMs;
    return IntervalState(
      round: round,
      phase: IntervalPhase.effort,
      secondsLeft: up(cycleMs - inCycle),
      phaseSeconds: plan.everySeconds,
      roundsDone: round - 1,
      isFinished: false,
    );
  }
  var round = 1;
  while (round < plan.rounds && plan._startOf(round + 1) * 1000 <= elapsedMs) {
    round++;
  }
  final inRound = elapsedMs - plan._startOf(round) * 1000;
  final workMs = plan.workSeconds * 1000, rest = plan.restAfter(round);
  final working = inRound < workMs;
  return IntervalState(
    round: round,
    phase: working ? IntervalPhase.effort : IntervalPhase.rest,
    secondsLeft: up(working ? workMs - inRound : (plan.workSeconds + rest) * 1000 - inRound),
    phaseSeconds: working ? plan.workSeconds : rest,
    roundsDone: working ? round - 1 : round,
    isFinished: false,
    block: plan.blockOf(round),
    blocks: plan.blocks,
    isBlockRest: !working && plan.endsBlock(round),
  );
}

/// Reps visées par round la prochaine fois (E07-REQ-18, 19) : une rep de plus quand les [plannedRounds] rounds sont
/// tous notés à [target] reps ou plus ; sinon (un round sous la cible, arrêt avant la fin) les mêmes reps.
/// La charge ne change jamais ici.
int nextRoundReps(List<int> reps, int plannedRounds, int target) =>
    plannedRounds > 0 && reps.length >= plannedRounds && reps.every((r) => r >= target) ? target + 1 : target;
