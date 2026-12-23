// Écran de séance (E02) : série à faire, repos, correction d'une série, fin et bilan, sur une seule route.
// Les séries sont écrites par le dépôt dès qu'elles sont notées (INV-3) ; le ViewModel garde seulement le brouillon
// de la série à l'écran. EMOM et Tabata (E07) : chrono ancré sur son heure de fin (AD-10), rounds notés tout seuls à
// chaque seconde et à chaque relecture, bips programmés en notifications. AMRAP (E07) : même chrono, un bip à la fin ;
// l'utilisateur note chaque exercice, le suivant s'enchaîne sans repos. Écran gardé allumé tant que la séance est
// ouverte, vibrations sur ± et « Set done » (E02-REQ-60, 61).

import 'dart:async';
import 'dart:math';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/workout.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/haptics.dart';
import '../../data/services/rest_alarm.dart';
import '../../data/services/screen_wake.dart';
import '../../l10n/en.dart';
import '../../utils/clock.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

enum WorkoutMode {
  /// Lecture de la séance en cours.
  loading,

  /// Série à faire : photo, numéro de série, charge et reps.
  toDo,

  /// Circuit en séries, pas encore mené : « Format à venir » et Suivant.
  timed,

  /// EMOM ou Tabata (E07) : avant le chrono, pendant, puis ses rounds et Suivant.
  interval,

  /// AMRAP (E07) : avant le chrono, pendant, puis ses tours et Suivant.
  amrap,

  /// Repos ancré sur son heure de fin.
  rest,

  /// Corriger une série notée.
  correct,

  /// Préparer la série à venir pendant le repos, ou les prochains rounds pendant un chrono.
  prepare,

  /// Toutes les séries prévues sont notées.
  allDone,

  /// Bilan de la séance terminée.
  summary,

  /// Plus de séance en cours (abandonnée, ou aucune) : l'écran rend la main à l'accueil.
  gone,
}

/// Charge, reps et RPE d'une série avant qu'elle soit notée (ou pendant sa correction).
class SetDraft {
  SetDraft({required this.weightKg, required this.reps, this.rpe});
  double weightKg;
  int reps;
  double? rpe;
}

/// Où en est un EMOM, un Tabata ou un AMRAP à l'écran.
enum IntervalStage {
  /// Pas encore lancé : explication, réglages, Lancer le chrono.
  before,

  /// Le chrono tourne sur cet exercice.
  running,

  /// Arrêté ou fini : ses rounds et Suivant.
  after,
}

/// Où en est un exercice du superset dans le tour en cours (E07-REQ-16.1).
enum RoundTileState {
  /// Fait ce tour-ci : la case se touche pour corriger sa série.
  done,

  /// La série à faire.
  now,

  /// À venir, avec la charge proposée.
  upcoming,

  /// Toutes ses séries sont faites : la case corrige la dernière.
  finished,
}

/// Une case de la bande du tour.
class RoundTile {
  const RoundTile({required this.entry, required this.state, required this.weightKg, required this.reps});
  final WorkoutEntry entry;
  final RoundTileState state;

  /// Charge et reps notées (fait, fini) ou proposées (à faire, à venir).
  final double weightKg;
  final int reps;
}

/// RPE proposés en puces (E02-REQ-42) ; une série déjà notée à 6 garde son effort.
const rpeChoices = [7, 8, 9, 10];

/// Choix fait dans la feuille Remplacer : l'exercice, puis la raison (E02-REQ-15).
class ReplaceChoice {
  const ReplaceChoice({required this.exerciseId, required this.name, required this.reason, required this.originName});
  final String exerciseId;
  final String name;
  final SwapReason reason;

  /// L'exercice de la séance type, que « je préfère celui-ci » remplace.
  final String originName;
}

class WorkoutViewModel extends ChangeNotifier {
  WorkoutViewModel({
    required WorkoutRepository workoutRepository,
    required RestAlarm restAlarm,
    this._haptics = const NoHaptics(),
    this._screenWake = const NoScreenWake(),
    Now? now,
    this.tick = const Duration(seconds: 1),
  }) : _repository = workoutRepository,
       _alarm = restAlarm,
       _now = now ?? DateTime.now {
    noteSet = Command0(_noteSet)..addListener(notifyListeners);
    startSet = Command0(_startSet)..addListener(notifyListeners);
    skipRest = Command0(_skipRest)..addListener(notifyListeners);
    adjustRest = Command1(_adjustRest)..addListener(notifyListeners);
    goToEntry = Command1(_goToEntry)..addListener(notifyListeners);
    openEntry = Command1(_openTile)..addListener(notifyListeners);
    passTimed = Command0(_passTimed)..addListener(notifyListeners);
    saveCorrection = Command0(_saveCorrection)..addListener(notifyListeners);
    removeCorrectedSet = Command0(_removeCorrectedSet)..addListener(notifyListeners);
    finish = Command0(_finish)..addListener(notifyListeners);
    abandon = Command0(_abandon)..addListener(notifyListeners);
    loadReplacements = Command0(_loadReplacements)..addListener(notifyListeners);
    replace = Command1(_replace)..addListener(notifyListeners);
    toggleFavorite = Command0(_toggleFavorite)..addListener(notifyListeners);
    startClock = Command0(_startClock)..addListener(notifyListeners);
    stopClock = Command0(_stopClock)..addListener(notifyListeners);
    _subscription = _repository.watchActive().listen(_onWorkout);
    _syncWake();
  }

  final WorkoutRepository _repository;
  final RestAlarm _alarm;
  final Haptics _haptics;
  final ScreenWake _screenWake;
  final Now _now;

  /// Cadence de redessin du temps restant pendant un repos ou un chrono, et du rattrapage des rounds.
  final Duration tick;
  late final StreamSubscription<Result<CurrentWorkout?>> _subscription;
  Timer? _ticker;

  /// Après une série notée (ou un changement d'écran au même endroit), le bouton principal change de sens :
  /// pendant 700 ms, un second tap ne fait rien (E02-REQ-07, comme la PWA).
  static const tapLock = Duration(milliseconds: 700);
  DateTime? _lockedUntil;

  /// Le verrou vient d'une flèche ‹ › : une autre flèche passe quand même, elle n'a pas bougé sous le doigt.
  bool _lockedByArrow = false;

  /// L'écran montrait le repos au dernier redessin.
  bool _wasResting = false;

  /// Heure de fin du chrono que l'écran montrait au dernier redessin ; null sans chrono.
  DateTime? _shownClockEnd;

  bool _loading = true;
  CurrentWorkout? _workout;
  FinishedWorkout? _summary;
  String? _message;
  String? _confirmation;

  String? _draftKey;
  SetDraft? _draft;
  String? _correctingSetId;
  SetDraft? _correction;
  SetDraft? _preparing;

  /// Ce que [_preparing] règle : son exercice, et le chrono qui tournait dessus.
  ({String entryId, String? clockId})? _preparingFor;

  /// Valeurs gardées pour la série à venir [key] : elles passent avant la proposition (E02-REQ-44.2).
  ({String key, double weightKg, int reps})? _prepared;
  String? _lastNotedEntryId;

  /// Brouillon de chaque EMOM, Tabata ou exercice d'AMRAP, par id d'entrée : il ne suit pas les rounds notés,
  /// corriger un round ne change pas les suivants.
  final _intervalDrafts = <String, SetDraft>{};

  /// Le dernier chrono arrêté à la main (id de l'entrée qui le portait) : son temps n'était pas écoulé.
  String? _stoppedClockId;

  /// Heure de fin du chrono dont les bips sont programmés ; null sans bips.
  DateTime? _beepsFor;
  bool _catchingUp = false;
  bool _disposed = false;

  /// L'écran est gardé allumé.
  bool _awake = false;

  late final Command0<void> noteSet;
  late final Command0<void> startSet;
  late final Command0<void> skipRest;
  late final Command1<void, int> adjustRest;

  /// Flèches ‹ › : −1 ou +1.
  late final Command1<void, int> goToEntry;

  /// Case de la bande du tour : va à l'exercice touché, par son id.
  late final Command1<void, String> openEntry;
  late final Command0<void> passTimed;
  late final Command0<void> saveCorrection;
  late final Command0<void> removeCorrectedSet;
  late final Command0<void> finish;
  late final Command0<void> abandon;

  /// Ouvre la feuille Remplacer : ses propositions pour l'exercice à faire (Ok(null) pendant le verrou de 700 ms).
  late final Command0<ReplacementChoices?> loadReplacements;
  late final Command1<void, ReplaceChoice> replace;

  /// Étoile : pose ou retire le favori de l'exercice à faire.
  late final Command0<void> toggleFavorite;

  /// Lance le chrono de l'EMOM, du Tabata ou de l'AMRAP à l'écran.
  late final Command0<void> startClock;

  /// Arrête le chrono en cours, après confirmation ; les rounds finis restent notés.
  late final Command0<void> stopClock;

  CurrentWorkout? get workout => _workout;
  FinishedWorkout? get summary => _summary;

  /// Message à montrer, tiré de `en.dart` ; null sans erreur.
  String? get message => _message;

  void clearMessage() {
    _message = null;
    notifyListeners();
  }

  /// Ce qu'un remplacement ou un favori vient de faire, à montrer une fois (SnackBar) ; null sinon.
  String? get confirmation => _confirmation;

  void clearConfirmation() => _confirmation = null;

  WorkoutMode get mode {
    if (_summary != null) return WorkoutMode.summary;
    final w = _workout;
    if (_loading || (w == null && (finish.running || abandon.running))) return WorkoutMode.loading;
    if (w == null) return WorkoutMode.gone;
    if (correctingSet != null) return WorkoutMode.correct;
    if (_preparing != null) return WorkoutMode.prepare;
    // Repos écoulé (fini à l'écran, ou app rouverte plus tard) : la série à faire, avec « À toi » (E02-REQ-25.1).
    if (w.restEndsAt != null && restRemaining > 0) return WorkoutMode.rest;
    if (w.allSetsDone) return WorkoutMode.allDone;
    final e = entry;
    if (e?.isInterval ?? false) return WorkoutMode.interval;
    if (e?.isAmrap ?? false) return WorkoutMode.amrap;
    return (e?.isTimed ?? false) ? WorkoutMode.timed : WorkoutMode.toDo;
  }

  /// L'exercice à l'écran : celui à faire, sinon le premier resté incomplet, sinon celui dont le chrono tourne encore
  /// (on doit pouvoir le suivre et l'arrêter). Pendant un AMRAP, l'exercice en cours du circuit, déduit de ses séries.
  WorkoutEntry? get entry {
    final w = _workout;
    if (w == null) return null;
    final e = w.currentEntry ?? w.entries.where((e) => !e.isTimed && !e.isComplete).firstOrNull ?? w.clockEntry;
    final amrap = e == null ? null : w.amrapOf(e);
    return amrap != null && amrap.lead.id == w.clockEntryId ? amrap.current : e;
  }

  int? get entryIndex {
    final e = entry;
    return e == null ? null : _workout!.entries.indexOf(e);
  }

  /// Premier et dernier exercice, en index, de ce qui est à l'écran : un circuit AMRAP entier, sinon l'exercice.
  (int first, int last)? get _span {
    final w = _workout, e = entry;
    if (w == null || e == null) return null;
    final members = w.amrapOf(e)?.members ?? [e];
    return (w.entries.indexOf(members.first), w.entries.indexOf(members.last));
  }

  bool get hasPrevious => (_span?.$1 ?? 0) > 0;
  bool get hasNext => _span != null && _span!.$2 < _workout!.entries.length - 1;

  /// Numéro de la série à faire.
  int get setNumber => (entry?.sets.length ?? 0) + 1;

  /// Brouillon de la série à faire, proposé à chaque nouvelle série : la dernière série de l'exercice,
  /// sinon sa charge prévue calée sur le matériel et les reps de la séance type (E03-REQ-02.1), à défaut le haut de
  /// sa fourchette de reps.
  SetDraft? get draft {
    final e = entry;
    if (e != null && (e.isInterval || e.isAmrap)) return _intervalDraftOf(e);
    if (e == null || e.isTimed) return null;
    final last = e.lastSet;
    // La correction de la dernière série change aussi la proposition.
    final key =
        '${e.id}:${e.exerciseId}:${e.plannedWeightKg}:${e.plannedReps}:${e.sets.length}:${last?.weightKg}:${last?.reps}';
    if (key != _draftKey || _draft == null) {
      _draftKey = key;
      _draft = switch (_prepared) {
        (:final key, :final weightKg, :final reps) when key == _setKey(e) => SetDraft(weightKg: weightKg, reps: reps),
        _ => _proposed(e),
      };
    }
    return _draft;
  }

  // ——— EMOM et Tabata (E07)

  /// Brouillon de l'EMOM, du Tabata ou de l'exercice d'AMRAP [e] : créé une fois, depuis les réglages gardés avec son
  /// chrono (reprise après fermeture), sinon le dernier round noté, sinon la charge prévue calée sur le matériel et les
  /// reps visées par round.
  SetDraft _intervalDraftOf(WorkoutEntry e) => _intervalDrafts.putIfAbsent(e.id, () {
    final w = _workout, last = e.lastSet, planned = e.plannedWeightKg;
    final weightKg = w?.clockWeightKg, reps = w?.clockReps;
    if (w?.clockEntryId == e.id && weightKg != null && reps != null) return SetDraft(weightKg: weightKg, reps: reps);
    // Un AMRAP garde ses réglages dans la prescription de la Séance : elle passe avant la dernière série notée.
    final done = e.isAmrap ? null : last;
    return SetDraft(
      weightKg: done?.weightKg ?? (planned == null ? 0 : nearestWeight(e.equipment, planned, stack: e.stack)),
      reps: done?.reps ?? e.roundReps,
    );
  });

  /// Le chrono tourne-t-il sur l'exercice à l'écran ?
  bool get clockRunsHere {
    final w = _workout, e = entry;
    // Le chrono d'un AMRAP est porté par le premier exercice de son circuit.
    return w != null && e != null && w.clockEntryId == (w.amrapOf(e)?.lead ?? e).id && w.clockEndsAt != null;
  }

  /// Le chrono d'un autre exercice tourne : on ne lance pas un second chrono.
  WorkoutEntry? get otherClockEntry {
    final w = _workout, e = w?.clockEntry;
    return e == null || clockRunsHere || w!.clockEndsAt == null ? null : e;
  }

  IntervalStage? get intervalStage {
    final e = entry;
    if (e == null || !(e.isInterval || e.isAmrap)) return null;
    if (clockRunsHere) return IntervalStage.running;
    return e.sets.isEmpty ? IntervalStage.before : IntervalStage.after;
  }

  /// Le chrono de l'exercice à l'écran a été arrêté avant la fin de son temps.
  bool get clockWasStopped => _stoppedClockId != null && _stoppedClockId == (amrap?.lead ?? entry)?.id;

  /// La phrase qui explique le format à l'écran ne s'affiche qu'avant sa première fois (E07-REQ-30.2, 30.3).
  bool get explainsFormat => !(_workout?.ledFormats.contains(entry?.format) ?? true);

  /// Round, phase et temps restant du chrono à l'écran, recalculés sur son heure de fin (AD-10) ; null sans chrono.
  IntervalState? get intervalState {
    final w = _workout, e = entry, plan = e?.intervalPlan, end = w?.clockEndsAt;
    if (!clockRunsHere || plan == null || end == null) return null;
    return intervalStateAt(plan, end, _now());
  }

  // ——— AMRAP (E07-REQ-12, 13)

  /// Le circuit AMRAP à l'écran ; null dans un autre format.
  Amrap? get amrap {
    final w = _workout, e = entry;
    return w == null || e == null ? null : w.amrapOf(e);
  }

  /// Secondes restantes de l'AMRAP lancé, recalculées sur son heure de fin (AD-10) ; sa durée avant le départ.
  int get amrapRemaining {
    final a = amrap, end = _workout?.clockEndsAt;
    if (a == null) return 0;
    return clockRunsHere && end != null ? remainingSeconds(end, _now()) : a.seconds;
  }

  /// Part du temps qui reste, de 1 à 0.
  double get amrapProgress => amrap == null ? 0 : (amrapRemaining / amrap!.seconds).clamp(0, 1);

  /// Une case par exercice du circuit : fait ce tour-ci, en cours, à venir.
  List<RoundTile> get amrapTiles {
    final a = amrap, current = entry;
    if (a == null || current == null) return const [];
    return [
      for (final e in a.members)
        () {
          final done = e.sets.length > a.roundsDone ? e.lastSet : null;
          final d = _intervalDraftOf(e);
          return RoundTile(
            entry: e,
            state: e.id == current.id
                ? RoundTileState.now
                : done != null
                ? RoundTileState.done
                : RoundTileState.upcoming,
            weightKg: done?.weightKg ?? d.weightKg,
            reps: done?.reps ?? d.reps,
          );
        }(),
    ];
  }

  /// « Exercice fait » : écrit tout de suite, puis l'exercice suivant du circuit, sans repos.
  Future<Result<void>> _noteAmrapSet(WorkoutEntry e, SetDraft d) async {
    final result = await _repository.noteAmrapSet(e.id, weightKg: d.weightKg, reps: d.reps);
    if (result case Error(:final error)) {
      _message = En.noteError;
      return Result.error(error);
    }
    _lock();
    _vibrate(_haptics.medium);
    _message = null;
    return const Result.ok(null);
  }

  /// Un round se retire, sauf pendant son chrono : il serait noté à nouveau à la seconde suivante.
  bool get canRemoveCorrectedSet {
    final e = correctingEntry, w = _workout;
    return e == null || w == null || !(e.isInterval && w.clockEntryId == e.id);
  }

  Future<Result<void>> _startClock() async {
    final e = entry;
    if (_locked || e == null || !(e.isInterval || e.isAmrap)) return const Result.ok(null);
    final d = _intervalDraftOf(e);
    final result = e.isAmrap
        ? await _repository.startAmrap(
            e.id,
            drafts: {
              for (final m in amrap!.members)
                if (_intervalDraftOf(m) case final d) m.id: (weightKg: d.weightKg, reps: d.reps),
            },
          )
        : await _repository.startClock(e.id, weightKg: d.weightKg, reps: d.reps);
    switch (result) {
      case Ok(value: final endsAt):
        _lock();
        _message = null;
        if (clockWasStopped) _stoppedClockId = null;
        // Le repos en cours s'arrête avec le lancement du chrono : son bip aussi.
        await _quietly(_alarm.cancel);
        _beepsFor = null;
        await _scheduleBeeps(e, endsAt);
        return const Result.ok(null);
      case Error(:final error):
        _message = error is WorkoutException && error.failure == WorkoutFailure.clockRunning
            ? En.clockRunningError
            : En.saveError;
        return Result.error(error);
    }
  }

  Future<Result<void>> _stopClock() async {
    final w = _workout;
    if (w == null || w.clockEntryId == null) return const Result.ok(null);
    // Les rounds finis jusqu'ici restent notés ; le round en cours ne l'est pas (E07-REQ-10). S'ils ne s'écrivent pas,
    // le chrono continue : l'arrêter les perdrait (INV-3).
    if (await _catchUp(force: true) case Error(:final error)) return Result.error(error);
    final result = await _repository.stopClock();
    if (result is Ok) {
      _lock();
      _stoppedClockId = w.clockEntryId;
      // _beepsFor garde l'heure de fin arrêtée : une relecture encore en route ne reprogramme pas ses bips.
      await _cancelAlarm(keepRest: true);
    } else {
      _message = En.saveError;
    }
    return result;
  }

  /// Réglage changé pendant le chrono : gardé tout de suite, pour les rounds finis pendant que l'app est fermée (INV-3).
  void _keepClockDraft(SetDraft d) {
    final e = entry, isAmrap = mode == WorkoutMode.amrap;
    if (e == null || !(isAmrap || mode == WorkoutMode.interval) || !clockRunsHere) return;
    unawaited(
      (isAmrap
              ? _repository.updateAmrapDraft(e.id, weightKg: d.weightKg, reps: d.reps)
              : _repository.updateClockDraft(weightKg: d.weightKg, reps: d.reps))
          .then((result) {
            if (result is! Error || _disposed) return;
            _message = En.saveError;
            notifyListeners();
          }),
    );
  }

  /// Note les rounds finis du chrono en cours, ou arrête l'AMRAP dont le temps est fini (idempotent). Une écriture
  /// ratée laisse un message ; la seconde suivante réessaie (E07-REQ-08.1).
  Future<Result<void>> _catchUp({bool force = false}) async {
    if (_catchingUp && !force) return const Result.ok(null);
    final w = _workout, e = w?.clockEntry, end = w?.clockEndsAt, plan = e?.intervalPlan;
    if (e != null && e.isAmrap && end != null) return end.isAfter(_now()) ? const Result.ok(null) : _closeAmrap();
    if (e == null || end == null || plan == null) return const Result.ok(null);
    final st = intervalStateAt(plan, end, _now());
    // Par round : un round retiré au milieu ne fait pas rappeler le dépôt à chaque seconde.
    if (st.roundsDone <= e.lastNotedRound && !st.isFinished) return const Result.ok(null);
    _catchingUp = true;
    try {
      final d = _intervalDraftOf(e);
      final result = await _repository.noteRounds(e.id, upTo: st.roundsDone, weightKg: d.weightKg, reps: d.reps);
      if (result is Error) {
        _message = En.roundsError;
        if (!_disposed) notifyListeners();
      } else if (_message == En.roundsError) {
        _message = null;
      }
      return result;
    } finally {
      _catchingUp = false;
    }
  }

  Future<Result<void>> _closeAmrap() async {
    _catchingUp = true;
    try {
      final result = await _repository.closeEndedAmrap();
      if (result is Error) {
        _message = En.amrapEndError;
        if (!_disposed) notifyListeners();
      } else if (_message == En.amrapEndError) {
        _message = null;
      }
      return result;
    } finally {
      _catchingUp = false;
    }
  }

  /// À chaque relecture : rounds écoulés notés, bips reprogrammés pour un chrono qui n'en a pas encore (reprise).
  Future<void> _resumeClock() async {
    final w = _workout, e = w?.clockEntry, end = w?.clockEndsAt;
    if (e == null || end == null) {
      if (w != null && w.clockEndsAt == null) _beepsFor = null;
      return;
    }
    if (end != _beepsFor && end.isAfter(_now())) await _scheduleBeeps(e, end);
    await _catchUp();
  }

  /// Programme les bips qui restent du chrono de [e] qui finit à [endsAt] : fin de chaque effort et de chaque repos,
  /// puis la fin (E07-REQ-07) ; la fin seule pour un AMRAP (E07-REQ-13.2). Sans notification, le chrono s'affiche quand
  /// même.
  Future<void> _scheduleBeeps(WorkoutEntry e, DateTime endsAt) async {
    final plan = e.intervalPlan;
    if ((plan == null && !e.isAmrap) || endsAt == _beepsFor) return;
    _beepsFor = endsAt;
    final now = _now();
    final beeps = [
      if (plan == null)
        Beep(at: endsAt, title: En.amrapOverTitle, body: En.amrapOverBody, isEnd: true)
      else
        for (final p in plan.phaseEnds(endsAt))
          if (p.at.isAfter(now)) _beepOf(e, plan, p),
    ];
    await _quietly(() => _alarm.scheduleBeeps(beeps));
  }

  Beep _beepOf(WorkoutEntry e, IntervalPlan plan, PhaseEnd p) => switch (p.next) {
    null => Beep(at: p.at, title: En.clockOverTitle, body: En.clockOverBody(e.name, plan.rounds), isEnd: true),
    IntervalPhase.rest when p.isBlockRest => Beep(
      at: p.at,
      title: En.restPhase,
      body: En.blockRestBeepBody(plan.blockOf(p.round), plan.blocks, e.moveOf(p.round + 1)),
    ),
    IntervalPhase.rest => Beep(
      at: p.at,
      title: En.restPhase,
      body: En.restBeepBody(p.round, plan.rounds, e.moveOf(p.round + 1)),
    ),
    IntervalPhase.effort => Beep(
      at: p.at,
      title: En.effortPhase,
      body: En.effortBeepBody(p.round + 1, plan.rounds, e.moveOf(p.round + 1) ?? e.name),
    ),
  };

  /// Annule les bips ; garde celui du repos en cours ([keepRest]) ou ceux du chrono en cours ([keepClock]).
  Future<void> _cancelAlarm({bool keepRest = false, bool keepClock = false}) async {
    await _quietly(_alarm.cancel);
    final w = _workout, now = _now();
    if (keepRest && w?.restEndsAt != null && w!.restEndsAt!.isAfter(now)) {
      await _quietly(() => _alarm.schedule(w.restEndsAt!));
    }
    if (keepClock) {
      _beepsFor = null;
      final e = w?.clockEntry, end = w?.clockEndsAt;
      if (e != null && end != null && end.isAfter(now)) await _scheduleBeeps(e, end);
    }
  }

  SetDraft _proposed(WorkoutEntry e) {
    final last = e.lastSet, planned = e.plannedWeightKg;
    return SetDraft(
      weightKg: last?.weightKg ?? (planned == null ? 0 : nearestWeight(e.equipment, planned, stack: e.stack)),
      reps: last?.reps ?? e.plannedReps ?? e.repsMax ?? e.repsMin ?? defaultReps,
    );
  }

  // ——— Superset (E07-REQ-15, 16)

  /// Le superset de la série à faire ; null hors superset, ou quand cet exercice a déjà toutes ses séries.
  Superset? get superset {
    final e = entry;
    return e == null || e.isComplete ? null : _workout!.supersetOf(e);
  }

  /// La bande du tour : une case par exercice du superset. Pendant le repos, le tour suivant est à venir.
  List<RoundTile> get roundTiles {
    final s = superset, e = entry, d = draft;
    if (s == null || e == null || d == null) return const [];
    final resting = mode == WorkoutMode.rest;
    return [
      for (final SupersetMember(entry: member, :doneRounds) in s.members)
        () {
          final state = member.id == e.id
              ? (resting ? RoundTileState.upcoming : RoundTileState.now)
              : doneRounds >= s.round && member.lastSet != null
              ? RoundTileState.done
              : member.isComplete
              ? RoundTileState.finished
              : RoundTileState.upcoming;
          final value = member.id == e.id ? d : _proposed(member);
          return RoundTile(entry: member, state: state, weightKg: value.weightKg, reps: value.reps);
        }(),
    ];
  }

  // ——— Brouillon : charge, reps, RPE (série à faire ou correction)

  SetDraft? get _editing => switch (mode) {
    WorkoutMode.correct => _correction,
    WorkoutMode.prepare => _preparing,
    _ => draft,
  };

  WorkoutEntry? get _editingEntry => mode == WorkoutMode.correct ? correctingEntry : entry;

  void heavier() => _changeWeight(nextWeight);
  void lighter() => _changeWeight(previousWeight);

  void _changeWeight(double Function(Equipment, double, {StackSetting? stack}) step) {
    final d = _editing, e = _editingEntry;
    if (d == null || e == null) return;
    final before = d.weightKg;
    d.weightKg = step(e.equipment, d.weightKg, stack: e.stack);
    // Au bout du matériel, ± ne change rien : pas de vibration.
    if (d.weightKg != before) _vibrate(_haptics.light);
    _keepClockDraft(d);
    notifyListeners();
  }

  /// Les charges proches de celle en cours, sur l'échelle du matériel : dix pas en dessous, la plus proche, dix pas
  /// au-dessus, coupées aux bouts de l'échelle ; rien d'inventé, rien de lu ailleurs (E02-REQ-70.1, INV-5).
  List<double> get nearbyWeights {
    final d = _editing, e = _editingEntry;
    if (d == null || e == null) return const [];
    final scale = weightScale(e.equipment, stack: e.stack);
    final i = scale.indexOf(nearestWeight(e.equipment, d.weightKg, stack: e.stack));
    return scale.sublist(max(0, i - 10), min(scale.length, i + 11));
  }

  /// Une charge choisie parmi les proches, calée sur le matériel ; vibre si elle change (E02-REQ-61.1, 70.1).
  void setWeight(double kg) {
    final d = _editing, e = _editingEntry;
    if (d == null || e == null) return;
    final before = d.weightKg;
    d.weightKg = nearestWeight(e.equipment, kg, stack: e.stack);
    if (d.weightKg != before) _vibrate(_haptics.light);
    _keepClockDraft(d);
    notifyListeners();
  }

  void moreReps() => _changeReps(1);
  void fewerReps() => _changeReps(-1);

  void _changeReps(int delta) {
    final d = _editing;
    if (d == null) return;
    final reps = d.reps + delta;
    if (reps < 0) return;
    d.reps = reps;
    _vibrate(_haptics.light);
    _keepClockDraft(d);
    notifyListeners();
  }

  /// Un tap choisit le RPE, un second tap sur le même le retire.
  void toggleRpe(int rpe) {
    final d = _editing;
    if (d == null) return;
    d.rpe = d.rpe == rpe ? null : rpe.toDouble();
    notifyListeners();
  }

  // ——— Préparer la série à venir, ou les prochains rounds d'un chrono (E02-REQ-44.2)

  /// La copie réglée par l'écran Préparer ; null ailleurs.
  SetDraft? get preparing => mode == WorkoutMode.prepare ? _preparing : null;

  String _setKey(WorkoutEntry e) => '${e.id}:${e.exerciseId}:${e.sets.length}';

  // La rangée tombe sous le doigt juste après « Série faite » : ignorée pendant le verrou (E02-REQ-07).
  void startPreparing() {
    final d = draft;
    if (_locked || d == null) return;
    _preparing = SetDraft(weightKg: d.weightKg, reps: d.reps);
    _preparingFor = (entryId: entry!.id, clockId: clockRunsHere ? _workout!.clockEntryId : null);
    notifyListeners();
  }

  /// Garde les valeurs réglées : la série s'ouvrira avec elles, les prochains rounds se noteront avec elles.
  void keepPrepared() {
    _closeEndedPreparation();
    final p = _preparing, d = draft, e = entry;
    _preparing = null;
    if (p != null && d != null && e != null) {
      d
        ..weightKg = p.weightKg
        ..reps = p.reps;
      if (!e.isTimed) _prepared = (key: _setKey(e), weightKg: p.weightKg, reps: p.reps);
      _keepClockDraft(d);
      _lock();
    }
    notifyListeners();
  }

  // Sans verrou : ‹ est en haut, rien de l'écran suivant ne tombe sous le doigt.
  void cancelPreparing() {
    _preparing = null;
    notifyListeners();
  }

  /// Le chrono fini (ou l'exercice changé) sous l'écran Préparer : il n'y a plus de prochains rounds, il se ferme.
  void _closeEndedPreparation() {
    final p = _preparingFor, w = _workout;
    if (_preparing == null || p == null) return;
    final clockEnded =
        p.clockId != null && (w?.clockEntryId != p.clockId || !(w?.clockEndsAt?.isAfter(_now()) ?? false));
    if (entry?.id == p.entryId && !clockEnded) return;
    _preparing = null;
    _lock();
  }

  // ——— Noter une série (E02-REQ-05, 06, 07, 09, 10)

  bool get _locked {
    final until = _lockedUntil;
    return until != null && _now().isBefore(until);
  }

  void _lock({bool byArrow = false}) {
    _lockedUntil = _now().add(tapLock);
    _lockedByArrow = byArrow;
  }

  /// Avant chaque redessin : ce que le temps a changé tout seul à l'écran pose aussi le verrou.
  @override
  void notifyListeners() {
    _closeEndedPreparation();
    _lockEndedRest();
    _lockEndedClock();
    super.notifyListeners();
  }

  /// Le repos s'est fini sous les yeux (0:00, ou −15) : « Lancer la série », −15 et +15 laissent la place à d'autres
  /// boutons. Fini depuis longtemps (app rouverte ou revenue au premier plan), rien n'a changé sous le doigt.
  void _lockEndedRest() {
    final isResting = mode == WorkoutMode.rest, end = _workout?.restEndsAt;
    if (_wasResting && !isResting && end != null && _now().difference(end) < const Duration(seconds: 2)) _lock();
    _wasResting = isResting;
  }

  /// Pareil pour un chrono fini à l'écran : « Exercice suivant » prend la place du bouton d'avant.
  void _lockEndedClock() {
    final shown = _shownClockEnd, late = shown == null ? null : _now().difference(shown);
    _shownClockEnd = clockRunsHere ? _workout!.clockEndsAt : null;
    if (_shownClockEnd != null || late == null || late.isNegative) return;
    if (late < const Duration(seconds: 2)) _lock();
  }

  Future<Result<void>> _noteSet() async {
    final e = entry, d = draft;
    if (_locked || e == null || d == null) return const Result.ok(null);
    if (e.isAmrap) return _noteAmrapSet(e, d);
    final result = await _repository.noteSet(
      entryId: e.id,
      weightKg: d.weightKg,
      reps: d.reps,
      pulleyRatio: e.pulleyRatio,
      rpe: d.rpe,
    );
    switch (result) {
      case Error(:final error):
        _message = En.noteError;
        return Result.error(error);
      case Ok(:final value):
        _lock();
        _vibrate(_haptics.medium);
        _message = null;
        _lastNotedEntryId = e.id;
        if (value.restEndsAt case final endsAt?) {
          // Superset : le dépôt a écrit le repos avec la série (INV-3), il reste à programmer le bip.
          await _quietly(() => _alarm.schedule(endsAt));
        } else if (value.restSeconds case final seconds?) {
          if (await _repository.startRest(seconds) case Ok(value: final endsAt)) {
            await _quietly(() => _alarm.schedule(endsAt));
          }
        }
        return const Result.ok(null);
    }
  }

  // ——— Repos (E02-REQ-10, 11, 12)

  /// Secondes restantes du repos, recalculées sur son heure de fin (AD-10).
  int get restRemaining {
    final end = _workout?.restEndsAt;
    return end == null ? 0 : remainingSeconds(end, _now());
  }

  /// Le repos noté est écoulé : l'écran de la série à faire l'annonce (« À toi ») jusqu'à la série suivante, jamais
  /// quand toutes les séries sont faites (E08-REQ-04.2).
  bool get restOver => _workout?.restEndsAt != null && restRemaining == 0 && !_workout!.allSetsDone;

  /// Part du repos qui reste, de 1 à 0.
  double get restProgress {
    final total = _workout?.restSeconds ?? 0;
    return total <= 0 ? 0 : (restRemaining / total).clamp(0, 1);
  }

  /// L'exercice dont la dernière série vient d'être notée : ses séries restent corrigeables pendant le repos. App
  /// rouverte pendant ce repos : l'exercice à faire, ou s'il n'a pas de série, celui d'avant qui en a.
  WorkoutEntry? get restedEntry {
    final w = _workout;
    if (w == null) return null;
    final noted = w.entries.where((e) => e.id == _lastNotedEntryId).firstOrNull, next = entry;
    if (noted != null || next == null || next.sets.isNotEmpty) return noted ?? next;
    final before = w.entries.take(w.entries.indexOf(next));
    return before.where((e) => !e.isTimed && e.sets.isNotEmpty).lastOrNull ?? next;
  }

  // « Lancer la série » et « Passer » tombent sous le doigt juste après « Série faite » : ignorés pendant le verrou.
  Future<Result<void>> _startSet() async {
    if (_locked) return const Result.ok(null);
    return _endRest();
  }

  Future<Result<void>> _skipRest() async {
    if (_locked) return const Result.ok(null);
    return _endRest();
  }

  Future<Result<void>> _endRest() async {
    final result = await _repository.clearRest();
    if (result is Ok) {
      _lock();
      await _cancelAlarm(keepClock: true);
    } else {
      _message = En.saveError;
    }
    return result;
  }

  Future<Result<void>> _adjustRest(int deltaSeconds) async {
    if (_locked) return const Result.ok(null);
    final result = await _repository.adjustRest(deltaSeconds);
    switch (result) {
      case Ok(value: final endsAt):
        if (endsAt.isAfter(_now())) {
          await _quietly(() => _alarm.schedule(endsAt));
        } else {
          await _cancelAlarm(keepClock: true);
        }
        return const Result.ok(null);
      case Error(:final error):
        _message = En.saveError;
        return Result.error(error);
    }
  }

  /// Sans notification (refusée, plateforme en panne), le repos s'affiche quand même.
  Future<void> _quietly(Future<void> Function() action, [String failure = 'bip indisponible']) async {
    try {
      await action();
    } on Object catch (e) {
      debugPrint('WorkoutViewModel: $failure ($e)');
    }
  }

  // ——— Le téléphone : vibrations et écran allumé (E02-REQ-60, 61)

  /// Une vibration de [_haptics], sans attendre : une erreur de la plateforme n'empêche ni une série ni un repos.
  void _vibrate(Future<void> Function() vibration) => unawaited(_quietly(vibration, 'vibration indisponible'));

  /// L'écran reste allumé tant que la route vit et que la séance n'est ni enregistrée ni abandonnée : de la lecture au
  /// bilan, qui rend la veille. [force] le réapplique au retour au premier plan.
  void _syncWake({bool force = false}) {
    final on = !_disposed && _summary == null && (_loading || _workout != null);
    if (on == _awake && !force) return;
    _awake = on;
    unawaited(_quietly(on ? _screenWake.keepOn : _screenWake.release, 'garde-écran indisponible'));
  }

  // ——— Changer d'exercice

  Future<Result<void>> _goToEntry(int delta) async {
    final w = _workout, span = _span;
    if (w == null || span == null || (_locked && !_lockedByArrow)) return const Result.ok(null);
    final target = (delta < 0 ? span.$1 : span.$2) + delta;
    if (target < 0 || target >= w.entries.length) return const Result.ok(null);
    // Un AMRAP s'ouvre sur le premier exercice de son circuit, d'où qu'on vienne.
    return _moveTo((w.amrapOf(w.entries[target])?.lead ?? w.entries[target]).id, byArrow: true);
  }

  // Les cases du repos tombent sous le doigt juste après « Série faite » : ignorées pendant le verrou (E02-REQ-07).
  Future<Result<void>> _openTile(String entryId) async => _locked ? const Result.ok(null) : _moveTo(entryId);

  Future<Result<void>> _moveTo(String entryId, {bool byArrow = false}) async {
    final result = await _repository.moveCursor(entryId);
    if (result is Ok) {
      _lock(byArrow: byArrow);
    } else {
      _message = En.saveError;
    }
    return result;
  }

  Future<Result<void>> _passTimed() async {
    final e = entry;
    if (_locked || e == null) return const Result.ok(null);
    final next = await _repository.nextEntryAfter(e.id);
    if (next case Ok(:final value)) {
      final result = await _repository.moveCursor(value);
      if (result is Ok) _lock();
      return result;
    }
    _message = En.saveError;
    return next;
  }

  // ——— Remplacer et favori (E02-REQ-13 à 20)

  /// Remplacer et l'étoile se montrent sur la série à faire d'un exercice en séries pas encore terminé.
  bool get canReplace {
    final e = entry;
    return mode == WorkoutMode.toDo && e != null && e.exerciseId != null && !e.isTimed && !e.isComplete;
  }

  Future<Result<ReplacementChoices?>> _loadReplacements() async {
    final e = entry;
    if (_locked || e == null || !canReplace) return const Result.ok(null);
    final result = await _repository.replacements(e.id);
    switch (result) {
      case Ok(:final value):
        _message = null;
        return Result.ok(value);
      case Error(:final error):
        _message = En.replacementsError;
        return Result.error(error);
    }
  }

  Future<Result<void>> _replace(ReplaceChoice choice) async {
    final e = entry, w = _workout;
    if (_locked || e == null || w == null) return const Result.ok(null);
    final result = await _repository.replaceExercise(e.id, choice.exerciseId, choice.reason);
    switch (result) {
      case Ok():
        _lock();
        _message = null;
        // Retour à l'exercice de la séance type, ou au remplaçant déjà préféré (E08-REQ-03.2).
        final isBack =
            choice.exerciseId == e.originExerciseId || choice.exerciseId == preferredReplacementOf(w.entries, e);
        _confirmation = isBack
            ? En.replacedBack(choice.name)
            : switch (choice.reason) {
                // « Lieu » est posé au lancement, jamais choisi ici : pour cette séance seulement, comme « machine
                // prise ».
                SwapReason.machineTaken || SwapReason.place => En.replacedForSession(choice.name),
                SwapReason.preferred => En.replacedInTemplate(
                  choice.name,
                  choice.originName,
                  e.originTemplateName ?? w.name,
                ),
              };
        return const Result.ok(null);
      case Error(:final error):
        _message = En.replaceError;
        return Result.error(error);
    }
  }

  Future<Result<void>> _toggleFavorite() async {
    final e = entry, w = _workout;
    if (_locked || e == null || w == null || e.exerciseId == null) return const Result.ok(null);
    final favorite = !e.isFavorite;
    // Sans ce favori, un autre remplaçant préféré prendrait la place : la séance type ne garde pas son exercice.
    final otherPreferred =
        e.pendingExerciseId ?? preferredReplacementOf(w.entries.where((other) => other.id != e.id), e);
    final result = await _repository.setFavorite(e.id, favorite);
    switch (result) {
      case Ok():
        _message = null;
        _confirmation = favorite
            ? (e.isReplacement ? En.favoriteKept(e.name, e.originTemplateName ?? w.name) : En.favoriteOn(e.name))
            : (e.isReplacement && e.swapReason != SwapReason.preferred && otherPreferred == null
                  ? En.favoriteOffNotKept(e.name, e.originTemplateName ?? w.name)
                  : En.favoriteOff(e.name));
        return const Result.ok(null);
      case Error(:final error):
        _message = En.saveError;
        return Result.error(error);
    }
  }

  // ——— Corriger une série (E02-REQ-08)

  NotedSet? get correctingSet {
    final id = _correctingSetId;
    if (id == null) return null;
    for (final e in _workout?.entries ?? const <WorkoutEntry>[]) {
      for (final s in e.sets) {
        if (s.id == id) return s;
      }
    }
    return null;
  }

  WorkoutEntry? get correctingEntry {
    final id = _correctingSetId;
    return _workout?.entries.where((e) => e.sets.any((s) => s.id == id)).firstOrNull;
  }

  SetDraft? get correction => mode == WorkoutMode.correct ? _correction : null;

  void startCorrection(String setId) {
    _correctingSetId = setId;
    final s = correctingSet;
    _correction = s == null ? null : SetDraft(weightKg: s.weightKg, reps: s.reps, rpe: s.rpe);
    if (s == null) _correctingSetId = null;
    notifyListeners();
  }

  void cancelCorrection() {
    _correctingSetId = null;
    _correction = null;
    notifyListeners();
  }

  Future<Result<void>> _saveCorrection() async {
    final id = _correctingSetId, c = _correction;
    if (id == null || c == null) return const Result.ok(null);
    final result = await _repository.updateSet(id, weightKg: c.weightKg, reps: c.reps, rpe: c.rpe);
    _afterCorrection(result);
    return result;
  }

  Future<Result<void>> _removeCorrectedSet() async {
    final id = _correctingSetId;
    if (id == null) return const Result.ok(null);
    // Un tour d'AMRAP se retire en entier : une série par exercice du circuit.
    final result = (correctingEntry?.isAmrap ?? false)
        ? await _repository.removeAmrapRound(id)
        : await _repository.removeSet(id);
    _afterCorrection(result);
    return result;
  }

  void _afterCorrection(Result<void> result) {
    if (result is Ok) {
      _correctingSetId = null;
      _correction = null;
      _message = null;
      _lock();
    } else {
      _message = En.saveError;
    }
  }

  // ——— Fin (E02-REQ-21 à 24)

  /// Minutes passées depuis le début de la séance en cours.
  int get elapsedMinutes => _workout == null ? 0 : _now().difference(_workout!.startedAt).inMinutes;

  /// Séries que « Terminer » enregistre : un tour d'AMRAP commencé et pas fini ne compte pas.
  int get savedSetCount => [
    for (final e in _workout?.entries ?? const <WorkoutEntry>[])
      min(e.sets.length, _workout!.amrapOf(e)?.roundsDone ?? e.sets.length),
  ].fold(0, (sum, n) => sum + n);

  /// Exercices dont « Terminer » n'enregistrera rien (E02-REQ-72.1).
  int get notStartedCount => _workout?.notStarted.length ?? 0;

  /// Toutes les séries écrites, que « Abandonner » supprime.
  int get loggedSetCount => (_workout?.entries ?? const <WorkoutEntry>[]).fold(0, (sum, e) => sum + e.sets.length);

  /// « Enregistrer » de « Toutes les séries faites » : il arrive sous le doigt juste après la dernière série, ignoré
  /// pendant le verrou. Celui de la feuille « Finish » appelle [finish].
  void saveAllDone() {
    if (!_locked) unawaited(finish.execute());
  }

  Future<Result<void>> _finish() async {
    // Terminer pendant un chrono : les rounds finis jusqu'ici comptent, sans attendre la seconde suivante.
    // S'ils ne s'écrivent pas, la séance reste ouverte (INV-3).
    if (await _catchUp(force: true) case Error(:final error)) return Result.error(error);
    final result = await _repository.finish();
    switch (result) {
      case Ok(:final value):
        _summary = value;
        _message = null;
        _syncWake();
        await _quietly(_alarm.cancel);
        return const Result.ok(null);
      case Error(:final error):
        _message = En.finishError;
        return Result.error(error);
    }
  }

  Future<Result<void>> _abandon() async {
    final result = await _repository.abandon();
    if (result is Ok) {
      await _quietly(_alarm.cancel);
    } else {
      _message = En.abandonError;
    }
    return result;
  }

  // ——— Lecture

  void _onWorkout(Result<CurrentWorkout?> result) {
    final isFirst = _loading;
    _loading = false;
    switch (result) {
      case Ok(:final value):
        _workout = value;
      case Error():
        _message = En.saveError;
    }
    _syncTicker();
    _syncWake();
    notifyListeners();
    // Reprise (app rouverte, séance relue) : les rounds écoulés sont notés, les bips qui restent reprogrammés.
    unawaited(_resumeClock());
    // App relancée : l'alarme ne connaît plus le repos en cours.
    if (_workout?.restEndsAt case final endsAt? when isFirst && endsAt.isAfter(_now())) {
      unawaited(_quietly(() => _alarm.schedule(endsAt)));
    }
  }

  /// Redessine tout de suite, au retour au premier plan : le verrou d'un repos juste fini part de ce redessin. L'écran
  /// allumé est réappliqué, au cas où le téléphone l'aurait rendu.
  void refresh() {
    _syncWake(force: true);
    notifyListeners();
  }

  /// Une seconde du ticker : l'écran se redessine et les rounds finis sont notés. Les tests l'appellent à la main.
  @visibleForTesting
  Future<void> tickNow() async {
    if (_disposed) return;
    notifyListeners();
    await _catchUp();
  }

  /// Le temps restant se redessine chaque seconde pendant un repos ou un chrono, et seulement là ; pendant un chrono,
  /// chaque seconde note aussi les rounds finis.
  void _syncTicker() {
    final w = _workout;
    final running = w != null && (w.restEndsAt != null || w.clockEndsAt != null) && _summary == null;
    if (running && _ticker == null) {
      _ticker = Timer.periodic(tick, (_) => unawaited(tickNow()));
    } else if (!running) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _syncWake();
    _ticker?.cancel();
    _subscription.cancel();
    for (final c in [
      noteSet,
      startSet,
      skipRest,
      adjustRest,
      goToEntry,
      openEntry,
      passTimed,
      saveCorrection,
      removeCorrectedSet,
      finish,
      abandon,
      loadReplacements,
      replace,
      toggleFavorite,
      startClock,
      stopClock,
    ]) {
      c.removeListener(notifyListeners);
    }
    super.dispose();
  }
}
