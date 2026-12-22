// Génération du programme (E01-REQ-08, 12) : un programme par type au choix, autant de séances types que Ta semaine,
// chacune dans le temps par séance. Porté de la PWA (`generateProgram`, `fitTime`, `recommend`, `SPREAD`
// dans js/store.js), sans corde ni charges de départ (E03), avec une répartition exacte de la cible.

import 'enums.dart';
import 'focus.dart';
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
}

/// Exercice d'une séance type proposée, en séries classiques.
class GeneratedItem {
  const GeneratedItem({
    required this.exerciseId,
    required this.muscle,
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.restSeconds,
  });

  final String exerciseId;
  final Muscle muscle;
  ExerciseFormat get format => ExerciseFormat.series;
  final int sets;
  final int repsMin;
  final int repsMax;
  final int restSeconds;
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

/// Durée estimée en minutes : 45 s d'effort par série + le repos prévu, plus 5 min d'échauffement (décision 1).
int estimateMinutes(Iterable<GeneratedItem> items) =>
    ((items.fold(0, (a, it) => a + it.sets * (45 + it.restSeconds)) + 300) / 60).round();

/// Volume prévu d'une liste de séances, par le compteur de volume (AD-4).
Map<Muscle, int> plannedVolume(Iterable<GeneratedSession> sessions) => volumeOf([
  for (final s in sessions)
    for (final it in s.items) VolumeItem(muscle: it.muscle, format: it.format, sets: it.sets),
]);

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
        final p = prescription(m, input.muscles[m]!.goal, heavy: items.isEmpty && big && !light);
        items.add(_Item(ex.id, m, n, p.repsMin, p.repsMax, p.restSeconds));
      }
    }
    sessions.add(items);
  }

  // Plancher de la semaine : le bas de la fourchette du muscle (ou sa cible si elle est plus basse),
  // réparti sur ses séances pour qu'une séance ne prenne pas toute la marge.
  int low(Muscle m) =>
      target[m]! < statusRange(input.muscles[m]!.status).min ? target[m]! : statusRange(input.muscles[m]!.status).min;
  // Séries comptées par le compteur de volume (AD-4), comme le volume prévu.
  int setsIn(List<_Item> s, Muscle m) =>
      s.where((it) => it.muscle == m).fold(0, (a, it) => a + countedSets(ExerciseFormat.series, it.sets));
  int total(Muscle m) => sessions.fold(0, (a, s) => a + setsIn(s, m));
  bool canCut(Muscle m, List<_Item> s) => total(m) > low(m) && setsIn(s, m) > low(m) ~/ freq[m]!;
  // Séances dont les repos ont déjà été raccourcis : un second ajustement ne les raccourcit pas deux fois.
  final shortened = <int>{};
  for (var i = 0; i < sessions.length; i++) {
    if (estimateMinutes(sessions[i].map((it) => it.freeze())) > input.minutesPerSession) shortened.add(i);
    sessions[i] = _fitTime(sessions[i], input, canCut, const {});
  }

  // Mouvements à faire progresser (E03-REQ-19, décision d'Alexis du 2026-12-22) : chacun qui manque entre en tête de
  // la séance qui travaille le plus son muscle (la première à égalité), avec les séries, la fourchette et le repos du
  // premier élément de ce muscle dans cette séance une fois ajustée au temps, sinon 3 × 8-12, 90 s. Du plus ancien
  // choix au plus récent : le plus récent finit en tête. La séance qui le reçoit est réajustée au temps ; les autres
  // exercices cèdent d'abord, un mouvement à faire progresser ne perd de séries qu'en dernier.
  final focusIds = {for (final (id, _) in input.focus) id};
  final hosts = <int>{};
  for (final (id, muscle) in input.focus) {
    if (sessions.isEmpty || sessions.any((items) => items.any((it) => it.exerciseId == id))) continue;
    final index = templateForMuscle([
      for (final items in sessions) [for (final it in items) it.muscle],
    ], muscle)!;
    final model = sessions[index].where((it) => it.muscle == muscle).firstOrNull;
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
    sessions[i] = _fitTime(sessions[i], input, canCut, focusIds, shortenRests: !shortened.contains(i));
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
        items: [for (final it in sessions[i]) it.freeze()],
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

/// Séance trop longue : repos raccourcis d'abord, puis une série en moins sur les exercices les moins prioritaires
/// (maintenir avant progresser avant point faible, isolation avant gros muscles). On reste d'abord dans la
/// fourchette de chaque muscle ([canCut]) ; on n'en sort que si le temps ne suffit vraiment pas. Les mouvements à
/// faire progresser ([focus]) ne perdent de séries qu'en dernier, et jamais leur dernière. [shortenRests] : faux
/// quand les repos de la séance ont déjà été raccourcis.
List<_Item> _fitTime(
  List<_Item> items,
  ProgramInput input,
  bool Function(Muscle, List<_Item>) canCut,
  Set<String> focus, {
  bool shortenRests = true,
}) {
  final minutes = input.minutesPerSession;
  int estimate() => estimateMinutes(items.map((it) => it.freeze()));
  if (estimate() <= minutes) return items;
  if (shortenRests) {
    for (final it in items) {
      final shorter = it.rest - 30;
      final floor = it.rest < 60 ? it.rest : 60;
      it.rest = shorter > floor ? shorter : floor;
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
  return items;
}

class _Item {
  _Item(this.exerciseId, this.muscle, this.sets, this.repsMin, this.repsMax, this.rest);

  final String exerciseId;
  final Muscle muscle;
  int sets;
  final int repsMin;
  final int repsMax;
  int rest;

  GeneratedItem freeze() => GeneratedItem(
    exerciseId: exerciseId,
    muscle: muscle,
    sets: sets,
    repsMin: repsMin,
    repsMax: repsMax,
    restSeconds: rest,
  );
}
