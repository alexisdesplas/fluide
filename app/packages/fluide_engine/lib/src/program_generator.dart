// Génération du programme (E01-REQ-08, 12) : un programme par type au choix, autant de séances types que Ta semaine,
// chacune dans le temps par séance. Porté de la PWA (`generateProgram`, `fitTime`, `recommend`, `SPREAD`
// dans js/store.js), sans corde ni charges de départ (E03), avec une répartition exacte de la cible.
// Formats au choix (E08-REQ-05, story 5 d'E08) : séries seules, supersets, ou le mélange de Fluide, qui donne à chaque
// muscle le format de son objectif ; les séries par muscle restent les mêmes, comptées par le compteur de volume.
// Une fois la séance dans son temps, les séries qui restent à un muscle sont regroupées sur le moins d'exercices.

import 'dart:math' as math;

import 'amrap.dart';
import 'enums.dart';
import 'focus.dart';
import 'intervals.dart';
import 'profile.dart';
import 'volume.dart';

/// Bornes de Ta semaine (E01-REQ-01.2, 01.3).
const minSessionsPerWeek = 2;
const maxSessionsPerWeek = 6;
const minMinutesPerSession = 30;
const maxMinutesPerSession = 90;
const minutesStep = 15;

/// Pas plus de 4 séries par exercice : 12 séries deviennent 3 exercices de 4.
const maxSetsPerExercise = 4;

/// Formats du programme proposé (E08-REQ-05.10), dans l'ordre où l'aperçu les montre.
enum FormatStyle implements KeyedEnum {
  /// Tout en séries classiques, chaque exercice seul.
  sets('sets'),

  /// Séries classiques, liées en supersets partout où c'est possible ; aucun format chronométré.
  supersets('supersets'),

  /// Le mélange de Fluide : le format de l'objectif de chaque muscle (E08-REQ-05.1 à 05.3).
  mix('mix');

  const FormatStyle(this.key);
  @override
  final String key;
}

/// Petits muscles : en endurance, ils passent en Tabata ; les autres en EMOM (E08-REQ-05.3).
const smallMuscles = {Muscle.shoulders, Muscle.biceps, Muscle.triceps, Muscle.calves, Muscle.abs};

/// Paires d'antagonistes, liées d'abord dans un superset (E08-REQ-05.4).
const antagonists = {
  Muscle.chest: Muscle.back,
  Muscle.back: Muscle.chest,
  Muscle.biceps: Muscle.triceps,
  Muscle.triceps: Muscle.biceps,
  Muscle.quads: Muscle.hamstrings,
  Muscle.hamstrings: Muscle.quads,
};

/// Tabata généré (E08-REQ-05.5) : 20 s d'effort, 10 s de pause, 4 rounds par série prévue (80 s d'effort = 1 série).
const generatedTabataWorkSeconds = 20;
const generatedTabataOffSeconds = 10;
const tabataRoundsPerSet = 4;

/// EMOM généré (E08-REQ-05.6) : un round par minute, 3 rounds par série prévue.
const generatedEmomEverySeconds = 60;
const emomRoundsPerSet = 3;

/// Reps visées par round d'un Tabata ou d'un EMOM généré.
const generatedRoundReps = 10;

/// Exercices liés dans un superset généré : deux, jamais trois (les trisets restent un choix en séance, au plus
/// `maxSupersetSize`).
const generatedSupersetSize = 2;

/// Type d'une séance type : il dit les muscles qu'elle travaille. L'UI le nomme (« Haut », « Jambes »…).
enum SessionKind {
  fullBody([...Muscle.tracked]),
  upper([Muscle.chest, Muscle.back, Muscle.shoulders, Muscle.biceps, Muscle.triceps]),
  lower([Muscle.quads, Muscle.hamstrings, Muscle.glutes, Muscle.calves, Muscle.abs]),
  push([Muscle.chest, Muscle.shoulders, Muscle.triceps]),
  pull([Muscle.back, Muscle.biceps]),
  chestAbs([Muscle.chest, Muscle.abs]),
  back([Muscle.back]),
  legs([Muscle.quads, Muscle.hamstrings, Muscle.glutes, Muscle.calves]),
  shoulders([Muscle.shoulders]),
  arms([Muscle.biceps, Muscle.triceps]);

  const SessionKind(this.muscles);
  final List<Muscle> muscles;
}

/// Façon de répartir les muscles sur la semaine.
enum SplitKind implements KeyedEnum {
  fullBody('full_body'),
  pushPullLegs('push_pull_legs'),
  upperLower('upper_lower'),
  upperLowerPushPullLegs('upper_lower_push_pull_legs'),
  musclePerSession('muscle_per_session'),
  pushPullLegsTwice('push_pull_legs_twice');

  const SplitKind(this.key);
  @override
  final String key;

  /// Séances du split pour [sessionsPerWeek] séances. Le full body, Haut / Jambes et Push / Pull / Legs tournent sur
  /// n'importe quelle semaine (Push, Pull, Jambes, Push…) ; les autres ont leur longueur, voir [availableSplits].
  List<SessionKind> sessionsFor(int sessionsPerWeek) => switch (this) {
    fullBody => List.filled(sessionsPerWeek, SessionKind.fullBody),
    pushPullLegs => _cycle(const [SessionKind.push, SessionKind.pull, SessionKind.lower], sessionsPerWeek),
    upperLower => _cycle(const [SessionKind.upper, SessionKind.lower], sessionsPerWeek),
    upperLowerPushPullLegs => const [
      SessionKind.upper,
      SessionKind.lower,
      SessionKind.push,
      SessionKind.pull,
      SessionKind.lower,
    ],
    musclePerSession => const [
      SessionKind.chestAbs,
      SessionKind.back,
      SessionKind.legs,
      SessionKind.shoulders,
      SessionKind.arms,
    ],
    pushPullLegsTwice => const [
      SessionKind.push,
      SessionKind.pull,
      SessionKind.lower,
      SessionKind.push,
      SessionKind.pull,
      SessionKind.lower,
    ],
  };
}

List<SessionKind> _cycle(List<SessionKind> kinds, int n) => [for (var i = 0; i < n; i++) kinds[i % kinds.length]];

/// Types de programme que l'utilisateur peut choisir pour Ta semaine, dans l'ordre où l'aperçu les montre (décision
/// d'Alexis du 2026-12-22) : le full body et Haut / Jambes à toute semaine, Push / Pull / Legs dès 3 séances (le
/// « × 2 » à 6), les deux splits de 5 séances seulement à 5.
List<SplitKind> availableSplits(int sessionsPerWeek) => [
  SplitKind.fullBody,
  SplitKind.upperLower,
  if (sessionsPerWeek >= 3) sessionsPerWeek == 6 ? SplitKind.pushPullLegsTwice : SplitKind.pushPullLegs,
  if (sessionsPerWeek == 5) ...[SplitKind.upperLowerPushPullLegs, SplitKind.musclePerSession],
];

/// Splits parmi lesquels Fluide choisit sa recommandation : ceux dont le nombre de séances égale Ta semaine, dans l'ordre où ils sont départagés à égalité.
List<SplitKind> candidateSplits(int sessionsPerWeek) => switch (sessionsPerWeek) {
  2 => const [SplitKind.fullBody],
  3 => const [SplitKind.fullBody, SplitKind.pushPullLegs],
  4 => const [SplitKind.upperLower],
  5 => const [SplitKind.upperLowerPushPullLegs, SplitKind.musclePerSession],
  6 => const [SplitKind.pushPullLegsTwice],
  _ => throw RangeError.range(sessionsPerWeek, minSessionsPerWeek, maxSessionsPerWeek, 'sessionsPerWeek'),
};

/// Jours de la semaine type (0 = lundi) où tombent les séances, dans l'ordre du programme (`SPREAD` de la PWA).
List<int> weekdaysFor(int sessionsPerWeek) => switch (sessionsPerWeek) {
  1 => const [0],
  2 => const [0, 3],
  3 => const [0, 2, 4],
  4 => const [0, 1, 3, 4],
  5 => const [0, 1, 2, 4, 5],
  6 => const [0, 1, 2, 3, 4, 5],
  7 => const [0, 1, 2, 3, 4, 5, 6],
  _ => throw RangeError.range(sessionsPerWeek, 1, 7, 'sessionsPerWeek'),
};

/// Réglage Fluide d'un muscle, tel que le générateur le lit.
class MuscleTarget {
  const MuscleTarget({required this.status, required this.targetSets, this.goal = TrainingGoal.hypertrophy});

  final MuscleStatus status;
  final int targetSets;
  final TrainingGoal goal;
}

/// Exercice du catalogue que le générateur peut choisir (AD-9 : cité par son id).
class ExerciseOption {
  const ExerciseOption({
    required this.id,
    required this.muscle,
    required this.equipment,
    required this.rank,
    this.preference = Preference.neutral,
    this.isIsolation = false,
  });

  final String id;
  final Muscle muscle;
  final Equipment equipment;

  /// Popularité dans son muscle : 0 est le plus courant.
  final int rank;
  final Preference preference;

  /// Petit mouvement ([isIsolationName]) : favori, il peut ouvrir une séance, mais jamais en lourd (E01-REQ-14.16).
  final bool isIsolation;
}

class ProgramInput {
  ProgramInput({
    required this.sessionsPerWeek,
    required this.minutesPerSession,
    required this.muscles,
    required this.exercises,
    this.focus = const [],
    this.goal = GlobalGoal.muscleGain,
    this.formats = FormatStyle.sets,
  }) {
    RangeError.checkValueInInterval(sessionsPerWeek, minSessionsPerWeek, maxSessionsPerWeek, 'sessionsPerWeek');
    RangeError.checkValueInInterval(minutesPerSession, minMinutesPerSession, maxMinutesPerSession, 'minutesPerSession');
  }

  final int sessionsPerWeek;

  /// Temps par séance, échauffement compris.
  final int minutesPerSession;

  /// Réglages Fluide des muscles suivis ; un muscle absent n'est pas travaillé.
  final Map<Muscle, MuscleTarget> muscles;
  final List<ExerciseOption> exercises;

  /// Mouvements à faire progresser (E03-REQ-16), du plus ancien choix au plus récent. Une regénération les passe
  /// (E03-REQ-19, décision d'Alexis du 2026-12-22) ; vide pour l'onboarding.
  final List<(String id, Muscle muscle)> focus;

  /// Objectif global : en perte de poids, le mélange lie l'hypertrophie en supersets (E08-REQ-05.2).
  final GlobalGoal goal;

  /// Formats choisis (E08-REQ-05.10).
  final FormatStyle formats;

  /// Les mêmes réglages, en [formats].
  ProgramInput withFormats(FormatStyle formats) => ProgramInput(
    sessionsPerWeek: sessionsPerWeek,
    minutesPerSession: minutesPerSession,
    muscles: muscles,
    exercises: exercises,
    focus: focus,
    goal: goal,
    formats: formats,
  );
}

/// Ce que l'estimation de durée lit d'un exercice ([estimateMinutes]) : une séance proposée ([GeneratedItem]) ou une
/// séance type enregistrée, formats compris.
abstract interface class EstimatedItem {
  ExerciseFormat get format;

  /// Séries prévues (séries, AMRAP sans durée).
  int get sets;

  /// Repos après chaque série, ou après le format.
  int get restSeconds;

  /// Superset : les éléments qui se suivent avec la même clé s'enchaînent sans repos.
  String? get groupKey;

  /// Rounds d'un Tabata ou d'un EMOM.
  int? get rounds;

  /// EMOM : durée d'un round.
  int? get everySeconds;

  /// Tabata : effort et pause d'un round.
  int? get workSeconds;
  int? get offSeconds;

  /// AMRAP : sa durée ; null tant qu'elle n'est pas fixée.
  int? get timeSeconds;
}

/// Exercice d'une séance type proposée : en séries, lié dans un superset ([groupKey]), ou en Tabata ou EMOM.
class GeneratedItem implements EstimatedItem {
  const GeneratedItem({
    required this.exerciseId,
    required this.muscle,
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.restSeconds,
    this.format = ExerciseFormat.series,
    this.groupKey,
    this.rounds,
    this.everySeconds,
    this.workSeconds,
    this.offSeconds,
  });

  final String exerciseId;
  final Muscle muscle;
  @override
  final ExerciseFormat format;

  /// Séries prévues ; pour un Tabata ou un EMOM, les séries que valent ses rounds (E08-REQ-05.7).
  @override
  final int sets;

  /// Reps visées : la fourchette des séries, ou les reps par round d'un format (min = max).
  final int repsMin;
  final int repsMax;

  /// Repos après chaque série ; dans un superset, celui du dernier exercice tombe après le tour ; après un format.
  @override
  final int restSeconds;

  /// Superset : les éléments qui se suivent avec la même clé s'enchaînent sans repos ; null hors superset.
  @override
  final String? groupKey;

  /// Rounds d'un Tabata ou d'un EMOM ; null en séries.
  @override
  final int? rounds;

  /// EMOM : durée d'un round.
  @override
  final int? everySeconds;

  /// Tabata : effort et pause d'un round.
  @override
  final int? workSeconds;
  @override
  final int? offSeconds;

  /// Le générateur ne propose pas d'AMRAP.
  @override
  int? get timeSeconds => null;

  bool get isTimed => format == ExerciseFormat.tabata || format == ExerciseFormat.emom;

  /// Ce qu'il prévoit pour le compteur de volume (AD-4) : ses séries, ou les rounds de son format.
  VolumeItem get volumeItem =>
      VolumeItem(muscle: muscle, format: format, sets: rounds ?? sets, workSeconds: workSeconds);
}

class GeneratedSession {
  const GeneratedSession({required this.kind, required this.letter, required this.weekday, required this.items});

  final SessionKind kind;

  /// A, B, C quand le même type revient dans la semaine ; null sinon.
  final String? letter;

  /// Jour de la semaine type (0 = lundi).
  final int weekday;
  final List<GeneratedItem> items;

  int get estimatedMinutes => estimateMinutes(items);
}

class GeneratedProgram {
  const GeneratedProgram({
    required this.split,
    required this.sessions,
    required this.targets,
    required this.planned,
    required this.lowered,
    required this.belowRange,
    required this.score,
  });

  final SplitKind split;
  final List<GeneratedSession> sessions;

  /// Cible de chaque muscle travaillé.
  final Map<Muscle, int> targets;

  /// Séries prévues par muscle sur la semaine (E08-REQ-01.3), comptées par le compteur de volume.
  final Map<Muscle, int> planned;

  /// Muscles descendus sous leur cible pour tenir le temps (E01-REQ-08.4).
  final List<Muscle> lowered;

  /// Muscles passés sous le bas de leur fourchette : à nommer avant la validation (E01-REQ-12.1).
  final List<Muscle> belowRange;

  /// Score de `recommend` : couverture de la cible, +15 si chaque muscle revient 2 fois, −20 par muscle sous sa fourchette.
  final int score;
}

/// Durée estimée en minutes, plus 5 min d'échauffement (décision 1). Une série : 45 s d'effort et son repos ; dans un
/// superset, les exercices qui s'enchaînent n'ont pas de repos, celui du dernier tombe une fois par tour (le nombre de
/// séries de l'exercice qui en a le plus). Un Tabata ou un EMOM : son chrono, puis son repos (E08-REQ-05.9). Un circuit
/// AMRAP : son chrono, une fois pour tout le circuit, puis son repos.
int estimateMinutes(Iterable<EstimatedItem> items) => (_estimateSeconds(items) / 60).round();

/// La même durée, en secondes : elle départage deux séances de la même minute.
int _estimateSeconds(Iterable<EstimatedItem> items) {
  final list = items.toList();
  var seconds = 300;
  for (final (i, it) in list.indexed) {
    switch (it.format) {
      case ExerciseFormat.tabata:
        // Seul le Tabata de la maison se mène en groupe ; un Tabata groupé d'un import reste un Tabata seul.
        final key = it.groupKey;
        if (!isHomeTabataKey(key)) {
          final rounds = it.rounds ?? 0;
          seconds += rounds * (it.workSeconds ?? 0) + math.max(0, rounds - 1) * (it.offSeconds ?? 0) + it.restSeconds;
          continue;
        }
        // Le Tabata de la maison est un seul chrono, porté par son dernier exercice : tous les rounds du groupe, en
        // blocs de 8 avec une minute de repos entre deux (E07-REQ-35.3), puis son repos.
        if (i + 1 < list.length && list[i + 1].groupKey == key) continue;
        final rounds = _groupAround(list, i).fold(0, (sum, c) => sum + (c.rounds ?? 0));
        if (rounds > 0) {
          seconds += IntervalPlan.tabata(
            rounds: rounds,
            workSeconds: it.workSeconds ?? 0,
            offSeconds: it.offSeconds ?? 0,
            blockRounds: homeTabataBlockRounds,
          ).totalSeconds;
        }
        seconds += it.restSeconds;
      case ExerciseFormat.emom:
        seconds += (it.rounds ?? 0) * (it.everySeconds ?? 0) + it.restSeconds;
      case ExerciseFormat.amrap:
        // Un circuit AMRAP est un seul chrono, porté par son dernier exercice : comme en séance (`Amrap.seconds`), la
        // durée fixée d'un de ses exercices, sinon celle de ses séries prévues (E07-REQ-14), puis son repos.
        final key = it.groupKey;
        if (key != null && i + 1 < list.length && list[i + 1].groupKey == key) continue;
        final circuit = key == null ? [it] : _groupAround(list, i);
        seconds +=
            (circuit.map((c) => c.timeSeconds ?? 0).where((s) => s > 0).firstOrNull ??
                amrapSeconds(circuit.fold(0, (sum, c) => sum + c.sets))) +
            it.restSeconds;
      case ExerciseFormat.series:
        seconds += it.sets * 45;
        final key = it.groupKey;
        final chained = key != null && i + 1 < list.length && list[i + 1].groupKey == key;
        if (chained) continue;
        final group = key == null ? null : _groupAround(list, i);
        final rounds = group == null || group.length < 2 ? it.sets : group.map((g) => g.sets).reduce(math.max);
        seconds += rounds * it.restSeconds;
    }
  }
  return seconds;
}

/// Les éléments contigus du groupe de l'élément [i].
List<EstimatedItem> _groupAround(List<EstimatedItem> items, int i) {
  final key = items[i].groupKey;
  var first = i;
  while (first > 0 && items[first - 1].groupKey == key) {
    first--;
  }
  var last = i;
  while (last + 1 < items.length && items[last + 1].groupKey == key) {
    last++;
  }
  return items.sublist(first, last + 1);
}

/// Volume prévu d'une liste de séances, par le compteur de volume (AD-4).
Map<Muscle, int> plannedVolume(Iterable<GeneratedSession> sessions) => volumeOf([
  for (final s in sessions)
    for (final it in s.items) it.volumeItem,
]);

/// Formats au choix pour un type de programme (E08-REQ-05.10 à 05.12) : [programs], le même split généré dans chaque
/// format. Le mélange est recommandé ; s'il donne le même programme que Séries seules ou Supersets, c'est ce choix qui
/// est recommandé et le mélange n'est pas montré ; Supersets n'est pas montré s'il ne lie rien.
({List<FormatStyle> styles, FormatStyle recommended}) formatChoices(Map<FormatStyle, GeneratedProgram> programs) {
  final sets = programs[FormatStyle.sets]!, supersets = programs[FormatStyle.supersets]!;
  final mix = programs[FormatStyle.mix]!;
  final showSupersets = !sameProgram(supersets, sets);
  final recommended = sameProgram(mix, sets)
      ? FormatStyle.sets
      : sameProgram(mix, supersets)
      ? FormatStyle.supersets
      : FormatStyle.mix;
  return (
    styles: [
      FormatStyle.sets,
      if (showSupersets) FormatStyle.supersets,
      if (recommended == FormatStyle.mix) FormatStyle.mix,
    ],
    recommended: recommended,
  );
}

/// Deux programmes identiques : mêmes séances, mêmes exercices, dans le même ordre et les mêmes formats.
bool sameProgram(GeneratedProgram a, GeneratedProgram b) {
  if (a.split != b.split || a.sessions.length != b.sessions.length) return false;
  for (final (i, s) in a.sessions.indexed) {
    final other = b.sessions[i].items;
    if (s.items.length != other.length) return false;
    for (final (j, x) in s.items.indexed) {
      final y = other[j];
      if (x.exerciseId != y.exerciseId ||
          x.format != y.format ||
          x.sets != y.sets ||
          x.rounds != y.rounds ||
          x.restSeconds != y.restSeconds ||
          x.groupKey != y.groupKey) {
        return false;
      }
    }
  }
  return true;
}

/// Le programme proposé : chaque split qui a autant de séances que Ta semaine est généré, puis le meilleur
/// score l'emporte (à égalité, le premier de [candidateSplits]).
GeneratedProgram generateProgram(ProgramInput input) =>
    _bestOf([for (final split in candidateSplits(input.sessionsPerWeek)) generateSplit(split, input)]);

/// Une séance sans exercice : tous ceux de ses muscles sont écartés (E01-REQ-14.13).
bool _hasEmptySession(GeneratedProgram program) => program.sessions.any((s) => s.items.isEmpty);

/// Le meilleur score, le premier à égalité ; un programme avec une séance vide seulement si tous en ont une.
GeneratedProgram _bestOf(List<GeneratedProgram> programs) {
  final full = [
    for (final p in programs)
      if (!_hasEmptySession(p)) p,
  ];
  return (full.isEmpty ? programs : full).reduce((best, p) => p.score > best.score ? p : best);
}

/// Les types de programme au choix (E01-REQ-08, 14.5) : un programme par split de [availableSplits]. Le premier est
/// celui de [generateProgram], la recommandation de Fluide ; les suivants viennent par score décroissant (à égalité,
/// dans l'ordre des candidats). Un split qui laisse une séance vide n'est jamais proposé ; si tous ceux de
/// [candidateSplits] en laissent une, la recommandation est choisie parmi tous les splits, full body compris
/// (E01-REQ-14.13).
List<GeneratedProgram> programOptions(ProgramInput input) {
  final splits = candidateSplits(input.sessionsPerWeek);
  final programs = [
    for (final split in [...splits, ...availableSplits(input.sessionsPerWeek).where((s) => !splits.contains(s))])
      generateSplit(split, input),
  ];
  // Même choix que generateProgram : le meilleur score parmi les candidats de la story 1, le premier à égalité ; les
  // autres splits n'entrent en jeu que si chacun d'eux a une séance vide.
  final candidates = programs.take(splits.length).toList();
  final first = _bestOf(candidates.every(_hasEmptySession) ? programs : candidates);
  // À égalité de score, l'ordre des candidats est gardé (List.sort n'est pas stable).
  final rest =
      [
        for (final (i, p) in programs.indexed)
          if (p != first && !_hasEmptySession(p)) (i, p),
      ]..sort(
        (a, b) => switch (b.$2.score.compareTo(a.$2.score)) {
          0 => a.$1.compareTo(b.$1),
          final c => c,
        },
      );
  return List.unmodifiable([first, for (final (_, p) in rest) p]);
}

/// Génère les séances types d'un split pour Ta semaine.
GeneratedProgram generateSplit(SplitKind split, ProgramInput input) {
  final kinds = split.sessionsFor(input.sessionsPerWeek);
  final target = {
    for (final MapEntry(:key, :value) in input.muscles.entries)
      if (key.isTracked && value.targetSets > 0) key: value.targetSets,
  };
  final freq = <Muscle, int>{};
  for (final k in kinds) {
    for (final m in k.muscles) {
      freq[m] = (freq[m] ?? 0) + 1;
    }
  }

  // Exercices par muscle, du plus utile au moins utile ; jamais un exercice en douleur.
  const preferenceRank = {Preference.favorite: 0, Preference.neutral: 1, Preference.dislike: 2};
  final pools = <Muscle, List<ExerciseOption>>{};
  List<ExerciseOption> pool(Muscle m) => pools[m] ??=
      [
        for (final e in input.exercises)
          if (e.muscle == m && e.preference != Preference.pain) e,
      ]..sort(
        (a, b) => switch (preferenceRank[a.preference]!.compareTo(preferenceRank[b.preference]!)) {
          0 => switch (a.rank.compareTo(b.rank)) {
            0 => a.id.compareTo(b.id),
            final c => c,
          },
          final c => c,
        },
      );

  // Un exercice différent à chaque passage. Le goût d'abord (E01-REQ-14.14) : favoris, puis neutres, et les évités
  // seulement quand il ne reste qu'eux ; prefer choisit parmi ceux du même goût.
  final taken = <String>{};
  ExerciseOption? pick(Muscle m, bool Function(ExerciseOption) prefer) {
    final p = pool(m);
    if (p.isEmpty) return null;
    ExerciseOption? best(List<ExerciseOption> from) {
      final sameTaste = from.where((e) => e.preference == from.first.preference);
      return sameTaste.where(prefer).firstOrNull ?? sameTaste.firstOrNull;
    }

    var ex = best([
      for (final e in p)
        if (!taken.contains(e.id)) e,
    ]);
    if (ex == null) {
      taken.removeAll(p.map((e) => e.id));
      ex = best(p)!;
    }
    taken.add(ex.id);
    return ex;
  }

  // Premier exercice d'un gros muscle pris à la barre ou à la Smith.
  bool free(ExerciseOption e) => e.equipment == Equipment.barbell || e.equipment == Equipment.smith;

  // Mouvements à faire progresser : jamais liés ni chronométrés, même placés par le générateur (E08-REQ-05.1).
  final focusIds = {for (final (id, _) in input.focus) id};
  final seen = <Muscle, int>{};
  final sessions = <List<_Item>>[];
  for (final kind in kinds) {
    final items = <_Item>[];
    final order = [...kind.muscles.where(bigMuscles.contains), ...kind.muscles.where((m) => !bigMuscles.contains(m))];
    for (final m in order) {
      final t = target[m];
      if (t == null) continue;
      // Répartition exacte de la cible : 16 séries sur 3 séances → 6, 5, 5.
      final k = seen[m] = (seen[m] ?? -1) + 1;
      final sets = t ~/ freq[m]! + (k < t % freq[m]! ? 1 : 0);
      if (sets == 0) continue;
      final count = (sets / maxSetsPerExercise).ceil();
      for (var j = 0; j < count; j++) {
        final n = sets ~/ count + (j < sets % count ? 1 : 0);
        final big = bigMuscles.contains(m);
        final ex = pick(m, j == 0 && big ? free : (_) => true);
        if (ex == null) continue;
        // Un favori d'isolation peut ouvrir la séance, mais avec la fourchette et le repos habituels (E01-REQ-14.16).
        final light = ex.isIsolation && ex.preference == Preference.favorite;
        final heavy = items.isEmpty && big && !light;
        final goal = input.muscles[m]!.goal;
        final p = prescription(m, goal, heavy: heavy);
        // Mélange : un muscle en endurance passe en Tabata (petit muscle) ou en EMOM, sauf l'ouverture lourde
        // (E08-REQ-05.1, 05.3).
        final format =
            input.formats == FormatStyle.mix && goal == TrainingGoal.endurance && !heavy && !focusIds.contains(ex.id)
            ? (smallMuscles.contains(m) ? ExerciseFormat.tabata : ExerciseFormat.emom)
            : ExerciseFormat.series;
        items.add(_Item(ex.id, m, n, p.repsMin, p.repsMax, p.restSeconds, format: format, heavy: heavy));
      }
    }
    sessions.add(items);
  }

  // Plancher de la semaine : le bas de la fourchette du muscle (ou sa cible si elle est plus basse),
  // réparti sur ses séances pour qu'une séance ne prenne pas toute la marge.
  int low(Muscle m) =>
      target[m]! < statusRange(input.muscles[m]!.status).min ? target[m]! : statusRange(input.muscles[m]!.status).min;
  // Séries comptées par le compteur de volume (AD-4), comme le volume prévu.
  int setsIn(List<_Item> s, Muscle m) => s.where((it) => it.muscle == m).fold(0, (a, it) => a + it.counted);
  int total(Muscle m) => sessions.fold(0, (a, s) => a + setsIn(s, m));
  bool canCut(Muscle m, List<_Item> s) => total(m) > low(m) && setsIn(s, m) > low(m) ~/ freq[m]!;
  // Séances dont les repos ont déjà été raccourcis : un second ajustement ne les raccourcit pas deux fois.
  final shortened = <int>{};
  for (var i = 0; i < sessions.length; i++) {
    // Supersets d'emblée : tout ce qui peut l'être, ou l'hypertrophie du mélange en perte de poids (E08-REQ-05.2).
    // Un mouvement à faire progresser déjà placé par le générateur reste seul (E08-REQ-05.1) ; ses séries, elles, se
    // coupent comme avant à ce premier ajustement (Séries seules identique).
    if (input.formats == FormatStyle.supersets) _pair(sessions[i], input, focusIds, endurance: true);
    if (input.formats == FormatStyle.mix && input.goal == GlobalGoal.weightLoss) _pair(sessions[i], input, focusIds);
    if (_fitTime(sessions[i], input, canCut, const {}, keepAlone: focusIds)) shortened.add(i);
  }

  // Mouvements à faire progresser (E03-REQ-19, décision d'Alexis du 2026-12-22) : chacun qui manque entre en tête de
  // la séance qui travaille le plus son muscle (la première à égalité), avec les séries, la fourchette et le repos du
  // premier élément de ce muscle dans cette séance une fois ajustée au temps, sinon 3 × 8-12, 90 s. Du plus ancien
  // choix au plus récent : le plus récent finit en tête. La séance qui le reçoit est réajustée au temps ; les autres
  // exercices cèdent d'abord, un mouvement à faire progresser ne perd de séries qu'en dernier.
  final hosts = <int>{};
  for (final (id, muscle) in input.focus) {
    if (sessions.isEmpty || sessions.any((items) => items.any((it) => it.exerciseId == id))) continue;
    final index = templateForMuscle([
      for (final items in sessions) [for (final it in items) it.muscle],
    ], muscle)!;
    // Le modèle : un élément en séries du muscle ; un mouvement à faire progresser reste en séries, seul (E08-REQ-05.1).
    final model = sessions[index].where((it) => it.muscle == muscle && it.format == ExerciseFormat.series).firstOrNull;
    sessions[index].insert(
      0,
      _Item(
        id,
        muscle,
        model?.sets ?? focusDefaultSets,
        model?.repsMin ?? focusDefaultRepsMin,
        model?.repsMax ?? focusDefaultRepsMax,
        model?.rest ?? focusDefaultRestSeconds,
      ),
    );
    hosts.add(index);
  }
  for (final i in hosts) {
    _fitTime(sessions[i], input, canCut, focusIds, shortenRests: !shortened.contains(i));
  }
  // En dernier : les séries ne bougent plus, ni la séance d'accueil des mouvements à faire progresser.
  for (final items in sessions) {
    _groupSets(items, input, focusIds);
  }

  final letters = <SessionKind, int>{};
  final weekdays = weekdaysFor(kinds.length);
  final generated = [
    for (final (i, kind) in kinds.indexed)
      GeneratedSession(
        kind: kind,
        letter: kinds.where((k) => k == kind).length > 1
            ? String.fromCharCode('A'.codeUnitAt(0) + (letters[kind] = (letters[kind] ?? -1) + 1))
            : null,
        weekday: weekdays[i],
        items: _freeze(sessions[i]),
      ),
  ];

  final planned = plannedVolume(generated);
  final lowered = [
    for (final m in Muscle.tracked)
      if (target[m] != null && planned[m]! < target[m]!) m,
  ];
  final belowRange = [
    for (final m in lowered)
      if (planned[m]! < low(m)) m,
  ];
  final totalTarget = target.values.fold(0, (a, b) => a + b);
  final coverage = totalTarget == 0
      ? 100
      : (target.entries.fold(0, (a, e) => a + (planned[e.key]! < e.value ? planned[e.key]! : e.value)) /
                totalTarget *
                100)
            .round();
  final frequencies = [for (final m in target.keys) generated.where((s) => s.items.any((it) => it.muscle == m)).length];
  final minFrequency = frequencies.isEmpty ? 0 : frequencies.reduce((a, b) => a < b ? a : b);
  final score = coverage + (minFrequency >= 2 ? 15 : 0) - belowRange.length * 20;

  return GeneratedProgram(
    split: split,
    sessions: generated,
    targets: Map.unmodifiable(target),
    planned: Map.unmodifiable(planned),
    lowered: List.unmodifiable(lowered),
    belowRange: List.unmodifiable(belowRange),
    score: score,
  );
}

/// Séance trop longue, ajustée sur place : dans le mélange, supersets d'abord (E08-REQ-05.8) ; puis repos raccourcis,
/// puis une série en moins sur les exercices les moins prioritaires
/// (maintenir avant progresser avant point faible, isolation avant gros muscles). On reste d'abord dans la
/// fourchette de chaque muscle ([canCut]) ; on n'en sort que si le temps ne suffit vraiment pas. Les mouvements à
/// faire progresser ([focus]) ne perdent de séries qu'en dernier, et jamais leur dernière. [shortenRests] : faux
/// quand les repos de la séance ont déjà été raccourcis. [keepAlone] : exercices jamais liés, sans être protégés de
/// la coupe. Vrai si les repos ont été raccourcis ici.
bool _fitTime(
  List<_Item> items,
  ProgramInput input,
  bool Function(Muscle, List<_Item>) canCut,
  Set<String> focus, {
  bool shortenRests = true,
  Set<String> keepAlone = const {},
}) {
  final minutes = input.minutesPerSession;
  int estimate() => estimateMinutes(_freeze(items));
  if (estimate() <= minutes) return false;
  if (input.formats == FormatStyle.mix) {
    _pair(items, input, {...focus, ...keepAlone});
    if (estimate() <= minutes) return false;
  }
  if (shortenRests) {
    int shorter(int rest) => math.max(rest - 30, math.min(rest, 60));
    for (final it in items) {
      it.rest = shorter(it.rest);
      it.ownRest = shorter(it.ownRest);
    }
  }
  const priority = {MuscleStatus.maintain: 0, MuscleStatus.progress: 1, MuscleStatus.weakPoint: 2};
  int score(_Item it) =>
      // Un mouvement à faire progresser d'un muscle non suivi compte comme Progresser.
      priority[input.muscles[it.muscle]?.status ?? MuscleStatus.progress]! * 10 +
      (bigMuscles.contains(it.muscle) ? 5 : 0) -
      it.sets;
  void trim(bool Function(_Item) ok) {
    while (estimate() > minutes) {
      final cut = items.where(ok).toList();
      if (cut.isEmpty) return;
      final it = cut.reduce((a, b) => score(b) < score(a) ? b : a);
      if (--it.sets == 0) items.remove(it);
    }
  }

  bool kept(_Item it) => focus.contains(it.exerciseId);
  trim((it) => !kept(it) && it.sets > 1 && canCut(it.muscle, items));
  trim((it) => !kept(it) && it.sets > 1);
  trim((it) => !kept(it));
  trim((it) => it.sets > 1);
  // Un exercice retiré laisse son partenaire seul : il quitte le superset.
  for (final it in items) {
    if (it.group != null && items.where((o) => o.group == it.group).length < 2) it.group = null;
  }
  return shortenRests;
}

/// Façon de regrouper. [shortRests] : quand le partage ne tombe pas juste, la série de plus va où le repos est le plus
/// court, au lieu du premier exercice. [keepPairs] : les supersets encore à deux restent, au lieu d'être tous refaits.
typedef _GroupingWay = ({bool shortRests, bool keepPairs});

/// Regroupe, sur place, les séries que l'ajustement au temps a dispersées (E08-REQ-06) : dans la séance, un muscle qui a
/// N séries en format séries tient sur ceil(N / [maxSetsPerExercise]) exercices, sans perdre une série. Les Tabata, les
/// EMOM et les mouvements à faire progresser ne changent pas et ne comptent pas (06.5, 06.6). La séance ne dépasse jamais
/// son temps (06.3, 06.11) : si tous les muscles regroupés la font dépasser, on en laisse de côté, un par un ; ceux-là
/// gardent ensuite un exercice de plus que nécessaire, puis deux, tant que le temps manque.
void _groupSets(List<_Item> items, ProgramInput input, Set<String> focus) {
  const ways = <_GroupingWay>[
    (shortRests: false, keepPairs: false),
    (shortRests: false, keepPairs: true),
    (shortRests: true, keepPairs: false),
    (shortRests: true, keepPairs: true),
  ];
  final options = {for (final e in input.exercises) e.id: e};
  var extra = 0;

  List<Muscle> scattered() => [
    for (final m in {for (final it in items) it.muscle})
      if (_spareExercises(items, m, focus) > extra) m,
  ];

  List<_Item> grouped(List<Muscle> muscles, _GroupingWay way) {
    final session = [for (final it in items) it.copy()];
    for (final m in muscles) {
      _groupMuscle(session, m, options, focus, extra: extra, shortRests: way.shortRests);
    }
    _pairAgain(session, input, focus, keepPairs: way.keepPairs);
    return session;
  }

  // Une séance qui tient dans son temps : tous les muscles regroupés, puis un de moins à chaque fois, celui qui fait
  // gagner le plus de temps. Une approximation : toutes les combinaisons ne sont pas essayées. Null si rien ne tient.
  List<_Item>? fitting(_GroupingWay way) {
    var muscles = scattered();
    while (muscles.isNotEmpty) {
      final session = grouped(muscles, way);
      if (estimateMinutes(_freeze(session)) <= input.minutesPerSession) return session;
      final without = [
        for (final m in muscles) [...muscles.where((o) => o != m)],
      ];
      final seconds = [for (final rest in without) _estimateSeconds(_freeze(grouped(rest, way)))];
      muscles = without[seconds.indexOf(seconds.reduce(math.min))];
    }
    return null;
  }

  while (scattered().isNotEmpty) {
    final sessions = [for (final way in ways) ?fitting(way)];
    if (sessions.isEmpty) {
      extra++;
      continue;
    }
    final fewest = sessions.reduce((a, b) => b.length < a.length ? b : a);
    items
      ..clear()
      ..addAll(fewest);
  }
}

/// Les exercices de [m] à regrouper, dans l'ordre de la séance : en séries, sans les mouvements à faire progresser
/// ([focus]).
List<_Item> _groupable(List<_Item> items, Muscle m, Set<String> focus) => [
  for (final it in items)
    if (it.muscle == m && it.format == ExerciseFormat.series && !focus.contains(it.exerciseId)) it,
];

/// Exercices de [m] en trop pour ses séries (06.1).
int _spareExercises(List<_Item> items, Muscle m, Set<String> focus) {
  final series = _groupable(items, m, focus);
  return series.length - (series.fold(0, (a, it) => a + it.sets) / maxSetsPerExercise).ceil();
}

/// Regroupe les séries de [m] sur ses premiers exercices, le goût d'abord (06.4, 06.10, E01-REQ-14.14), en gardant
/// [extra] exercices de plus que nécessaire. Les séries se partagent au plus égal (06.9) : 5 donnent 3 et 2.
/// [shortRests] : voir [_GroupingWay].
void _groupMuscle(
  List<_Item> items,
  Muscle m,
  Map<String, ExerciseOption> options,
  Set<String> focus, {
  required int extra,
  required bool shortRests,
}) {
  final series = _groupable(items, m, focus);
  final kept = [
    for (final taste in [Preference.favorite, Preference.neutral, Preference.dislike])
      ...series.where((it) => options[it.exerciseId]!.preference == taste),
  ].take(series.length - _spareExercises(items, m, focus) + extra).toSet();
  final gone = series.where((it) => !kept.contains(it)).toList();
  final receivers = series.where(kept.contains).toList();
  final sets = series.fold(0, (a, it) => a + it.sets);
  for (final it in receivers) {
    it.sets = 0;
  }
  for (var left = sets; left > 0; left--) {
    receivers
        .reduce((a, b) => b.sets < a.sets || (shortRests && b.sets == a.sets && b.ownRest < a.ownRest) ? b : a)
        .sets++;
  }
  // Un exercice préféré à l'ouverture lourde, mais placé après elle, la remplace : il ouvre à sa place, en lourd sauf si
  // c'est un petit mouvement favori (E01-REQ-14.16).
  final opener = gone.where((it) => it.heavy).firstOrNull;
  final heir = receivers.first;
  if (opener != null) {
    heir.group = null;
    items.remove(heir);
    final option = options[heir.exerciseId]!;
    final light = option.isIsolation && option.preference == Preference.favorite;
    items[items.indexOf(opener)] = light ? heir : heir.openingLike(opener);
  }
  items.removeWhere(gone.contains);
}

/// Refait, sur place, les supersets d'une séance regroupée, comme à sa génération. [keepPairs] : ceux qui ont encore
/// leurs deux exercices restent, et seuls les autres exercices se lient.
void _pairAgain(List<_Item> items, ProgramInput input, Set<String> focus, {required bool keepPairs}) {
  for (final it in items) {
    if (keepPairs && it.group != null && items.where((o) => o.group == it.group).length > 1) continue;
    it.group = null;
    it.rest = it.ownRest;
  }
  switch (input.formats) {
    case FormatStyle.sets:
      break;
    case FormatStyle.supersets:
      _pair(items, input, focus, endurance: true);
    case FormatStyle.mix:
      final tooLong = estimateMinutes(_freeze(items)) > input.minutesPerSession;
      if (input.goal == GlobalGoal.weightLoss || tooLong) _pair(items, input, focus);
  }
}

/// Lie en supersets, sur place, les exercices de [items] qui le peuvent (E08-REQ-05.4) : en séries, seuls, ni
/// l'ouverture lourde, ni un mouvement à faire progresser ([focus]), ni un muscle en force ; en hypertrophie, et aussi
/// en endurance si [endurance]. Chacun, dans l'ordre, prend pour partenaire le premier exercice suivant d'un autre
/// muscle, un antagoniste d'abord, qui vient juste après lui ; le dernier des deux garde le plus long repos.
void _pair(List<_Item> items, ProgramInput input, Set<String> focus, {bool endurance = false}) {
  bool ok(_Item it) {
    if (it.format != ExerciseFormat.series || it.group != null || it.heavy || focus.contains(it.exerciseId)) {
      return false;
    }
    final goal = input.muscles[it.muscle]?.goal;
    return goal == TrainingGoal.hypertrophy || (endurance && goal == TrainingGoal.endurance);
  }

  var n = 0;
  String nextKey() {
    String key;
    do {
      key = 'superset-${++n}';
    } while (items.any((it) => it.group == key));
    return key;
  }

  for (var i = 0; i < items.length; i++) {
    final a = items[i];
    if (!ok(a)) continue;
    int? partner;
    for (var j = i + 1; j < items.length; j++) {
      final b = items[j];
      if (!ok(b) || b.muscle == a.muscle) continue;
      if (antagonists[a.muscle] == b.muscle) {
        partner = j;
        break;
      }
      partner ??= j;
    }
    if (partner == null) continue;
    final b = items.removeAt(partner);
    items.insert(i + 1, b);
    a.group = b.group = nextKey();
    b.rest = math.max(a.rest, b.rest);
    i++;
  }
}

List<GeneratedItem> _freeze(List<_Item> items) => [for (final it in items) it.freeze()];

class _Item {
  _Item(
    this.exerciseId,
    this.muscle,
    this.sets,
    this.repsMin,
    this.repsMax,
    this.rest, {
    this.format = ExerciseFormat.series,
    this.heavy = false,
  }) : ownRest = rest;

  _Item copy() => _Item(exerciseId, muscle, sets, repsMin, repsMax, rest, format: format, heavy: heavy)
    ..ownRest = ownRest
    ..group = group;

  /// Le même exercice, avec ses séries, à la place de l'ouverture lourde [opener].
  _Item openingLike(_Item opener) =>
      _Item(exerciseId, muscle, sets, opener.repsMin, opener.repsMax, opener.ownRest, heavy: true);

  final String exerciseId;
  final Muscle muscle;

  /// Séries prévues ; pour un format, les séries que valent ses rounds : le temps se coupe série par série.
  int sets;
  final int repsMin;
  final int repsMax;
  int rest;

  /// Son repos à lui, sans le plus long repos que [_pair] donne au dernier d'un superset.
  int ownRest;
  final ExerciseFormat format;

  /// Premier exercice lourd de la séance : jamais lié ni chronométré (E08-REQ-05.1).
  final bool heavy;

  /// Superset ; null hors superset.
  String? group;

  /// Séries comptées par le compteur de volume (AD-4), comme le volume prévu.
  int get counted {
    final g = freeze();
    return countedSets(g.format, g.rounds ?? g.sets, workSeconds: g.workSeconds);
  }

  GeneratedItem freeze() => switch (format) {
    ExerciseFormat.tabata => GeneratedItem(
      exerciseId: exerciseId,
      muscle: muscle,
      format: format,
      sets: sets,
      repsMin: generatedRoundReps,
      repsMax: generatedRoundReps,
      restSeconds: rest,
      rounds: sets * tabataRoundsPerSet,
      workSeconds: generatedTabataWorkSeconds,
      offSeconds: generatedTabataOffSeconds,
    ),
    ExerciseFormat.emom => GeneratedItem(
      exerciseId: exerciseId,
      muscle: muscle,
      format: format,
      sets: sets,
      repsMin: generatedRoundReps,
      repsMax: generatedRoundReps,
      restSeconds: rest,
      rounds: sets * emomRoundsPerSet,
      everySeconds: generatedEmomEverySeconds,
    ),
    _ => GeneratedItem(
      exerciseId: exerciseId,
      muscle: muscle,
      sets: sets,
      repsMin: repsMin,
      repsMax: repsMax,
      restSeconds: rest,
      groupKey: group,
    ),
  };
}
