// La semaine lue pour proposer la séance du jour, et sa mesure (E04, story 1 ; OKR-2). Lit les séances, les Réglages
// Fluide et le programme en cours, sans réseau (INV-5, INV-6) ; n'écrit que la mesure dans `planned_weeks`.
//
// - Séance faite : elle n'est pas en cours et a au moins une série. `ended_at` ne suffit pas : une séance importée de
//   la PWA peut ne pas en avoir.
// - Une séance et ses séries comptent dans la semaine où la séance a commencé (AD-5).

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/week_overview.dart';
import '../models/workout.dart';
import 'badge_repository.dart';
import 'block_repository.dart';
import 'physique_reader.dart';
import 'settings_repository.dart';

class WeekRepository {
  WeekRepository(this._db, this._catalogue, {Now? now}) : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final Catalogue _catalogue;
  final Now _now;

  /// La semaine d'aujourd'hui et la séance type proposée.
  Future<Result<WeekOverview>> load() async {
    try {
      return Result.ok(await _db.transaction(() => read(_now())));
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// La semaine d'aujourd'hui, relue à chaque changement des tables qui la composent (AD-1).
  Stream<Result<WeekOverview>> watch() async* {
    yield await load();
    await for (final _ in _db.tableUpdates(TableUpdateQuery.onAllTables(tables))) {
      yield await load();
    }
  }

  /// Les tables qui composent la semaine.
  List<TableInfo> get tables => [
    _db.sessions,
    _db.sessionEntries,
    _db.workoutSets,
    _db.activeWorkouts,
    _db.muscleSettings,
    _db.weekSettings,
    _db.plannedWeeks,
    _db.blocks,
    _db.programs,
    _db.sessionTemplates,
    _db.templateItems,
    _db.circuits,
  ];

  /// À l'ouverture : mesure la semaine en cours et les semaines prévues jamais mesurées (E04-REQ-19). Une semaine
  /// passée déjà mesurée ne change plus : ses cibles étaient celles d'alors.
  Future<Result<void>> recordMeasures() async {
    try {
      await _db.transaction(() => recordDueMeasures(_db, _catalogue, _now()));
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// La semaine de [day], à lire dans une transaction.
  Future<WeekOverview> read(DateTime day) async {
    final progress = await readWeekProgress(_db, _catalogue, day);
    final settings = await _db.select(_db.weekSettings).getSingleOrNull();
    final planned = await _plannedSessions(_db, day) ?? settings?.sessionsPerWeek;
    // Dimanche, séance faite : la prochaine est pour lundi, où tout repart de zéro. Le retard de cette semaine ne la
    // choisit pas.
    final isWeekOver = trainingDaysLeft(sessions: progress.sessions, day: day) == 0;
    final block = await readBlock(_db, day);
    final volumes = await _templateVolumes(isDeload: block?.isDeload ?? false);
    final goal = fluideGoalSets(progress.gaps);
    return WeekOverview(
      gaps: progress.gaps,
      goal: goal.target == 0 ? null : goal,
      isPerfect: isPerfectWeek(progress.guardedGoal),
      plannedSessions: planned,
      doneSessions: progress.sessions.length,
      remainingSessions: remainingSessions(planned: planned ?? 0, sessions: progress.sessions, day: day),
      isDoneToday: progress.sessions.any((s) => isSameDay(s, day)),
      isWeekOver: isWeekOver,
      minutesPerSession: settings?.minutesPerSession,
      proposal: isWeekOver ? null : proposeSession(volumes, progress.gaps),
      block: block,
      lastDoneAt: {for (final v in volumes) v.id: ?v.lastDoneAt},
      goals: {for (final m in await _db.select(_db.muscleSettings).get()) m.muscle: m.goal},
    );
  }

  /// Séries prévues et dernière fois de chaque séance type du programme en cours qui a au moins un exercice, dans
  /// l'ordre du programme. [isDeload] : les séries que la séance ferait en deload (E06-REQ-05).
  Future<List<TemplateVolume>> _templateVolumes({required bool isDeload}) async {
    final templates =
        await (_db.select(_db.sessionTemplates).join([
                innerJoin(_db.programs, _db.programs.id.equalsExp(_db.sessionTemplates.programId)),
              ])
              ..where(_db.programs.isActive.equals(true))
              ..orderBy([OrderingTerm(expression: _db.sessionTemplates.position)]))
            .map((row) => row.readTable(_db.sessionTemplates))
            .get();
    final items =
        await (_db.select(_db.templateItems)
              ..where((i) => i.templateId.isIn([for (final t in templates) t.id]))
              ..orderBy([(i) => OrderingTerm(expression: i.position)]))
            .get();
    final circuits = await _circuits(_db);
    List<TemplateItem> itemsOf(SessionTemplate t) {
      final own = [
        for (final i in items)
          if (i.templateId == t.id) i,
      ];
      return isDeload ? deloadItems(own, circuits) : own;
    }

    final lastDone = <String, DateTime>{};
    for (final s in await _doneSessions(_db)) {
      final id = s.templateId;
      if (id == null) continue;
      final at = DateTime.fromMillisecondsSinceEpoch(s.startedAt);
      if (lastDone[id]?.isBefore(at) ?? true) lastDone[id] = at;
    }
    return [
      for (final t in templates)
        if (items.any((i) => i.templateId == t.id))
          TemplateVolume(
            id: t.id,
            lastDoneAt: lastDone[t.id],
            sets: volumeOf([for (final i in itemsOf(t)) ?_plannedItem(i, circuits[i.circuitId])]),
          ),
    ];
  }

  /// Ce qu'un élément de séance type prévoit : ses séries, ou les rounds de son format (réglages absents : ceux du
  /// circuit, puis les défauts du format). Un AMRAP prévoit ses tours visés, ses séries tant qu'il n'a pas été fait.
  /// null : exercice inconnu.
  VolumeItem? _plannedItem(TemplateItem item, Circuit? circuit) {
    final muscle = _muscleOf(_catalogue, item.exerciseId, circuit);
    if (muscle == null) return null;
    final plan = IntervalPlan.of(
      item.format,
      rounds: item.rounds ?? circuit?.rounds,
      everySeconds: item.everySeconds,
      workSeconds: item.workSeconds ?? circuit?.workSeconds,
      offSeconds: item.offSeconds ?? circuit?.restSeconds,
    );
    final amrapRounds = item.format == ExerciseFormat.amrap && (item.rounds ?? 0) > 0 ? item.rounds : null;
    return VolumeItem(
      muscle: muscle,
      format: item.format,
      sets: plan?.rounds ?? amrapRounds ?? item.sets ?? defaultPlannedSets,
      workSeconds: plan?.workSeconds,
    );
  }
}

/// Mesure la semaine de [now] et les semaines prévues jamais mesurées, aux cibles en place. À appeler aussi avant de
/// changer les cibles : une semaine reprise d'une sauvegarde sans mesure garde ainsi celles d'alors.
/// Les semaines passées de la PWA y entrent une seule fois, avec des séances prévues supposées (E04-REQ-19.2, 19.3).
/// Le décompte des badges commence ici à la première ouverture (E06-REQ-66.1), et les blocs finis depuis reçoivent leur
/// mesure de maintien (E06-REQ-43.16).
Future<void> recordDueMeasures(AppDatabase db, Catalogue catalogue, DateTime now) async {
  await ensureBadgesStarted(db, now);
  await assumePlannedWeeks(db, now);
  final current = plannedWeekKey(now);
  for (final week in await db.select(db.plannedWeeks).get()) {
    if (week.weekStart != current && week.isComplete != null) continue;
    await recordWeekMeasure(db, catalogue, DateTime.parse(week.weekStart));
  }
  await recordBlockResults(db, catalogue, now);
}

/// Semaines passées avec au moins une séance faite et sans séances prévues enregistrées : l'historique de la PWA.
/// Fluide y suppose Ta semaine actuelle et le marque. Une semaine sans séance n'est pas ajoutée : rien ne dit qu'une
/// séance y était prévue. Sans Ta semaine, rien n'est écrit. Le bloc mérité les lit aussi (`settleEarnedBlocks`).
Future<void> assumePlannedWeeks(AppDatabase db, DateTime now) async {
  final settings = await db.select(db.weekSettings).getSingleOrNull();
  if (settings == null) return;
  final current = plannedWeekKey(now);
  final trained = {
    for (final s in await _doneSessions(db)) plannedWeekKey(DateTime.fromMillisecondsSinceEpoch(s.startedAt)),
  };
  for (final week in trained.where((w) => w.compareTo(current) < 0)) {
    await db
        .into(db.plannedWeeks)
        .insert(
          PlannedWeeksCompanion.insert(
            weekStart: week,
            plannedSessions: settings.sessionsPerWeek,
            isAssumed: const Value(true),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }
}

/// Écrit la mesure de la semaine de [day] (E04-REQ-19, OKR-2) : objectif Fluide aux cibles en place, ses séries
/// (E06-REQ-39.5, AD-16), si toutes ses séances prévues sont faites, et si elle est parfaite : le volume gardé, seul à
/// le juger, ne change ni l'objectif ni ses séries (E06-REQ-34.4, OKR-2). Une semaine sans séances prévues enregistrées
/// n'est pas mesurée. À appeler dans la transaction qui change la semaine : fin de séance, nouveau programme.
/// [targets] : d'autres cibles que celles en place, divisées de même en deload (E06-REQ-73.4).
Future<void> recordWeekMeasure(AppDatabase db, Catalogue catalogue, DateTime day, {Map<Muscle, int>? targets}) async {
  final planned = await _plannedSessions(db, day);
  if (planned == null) return;
  final progress = await readWeekProgress(db, catalogue, day, targets: targets);
  final sets = fluideGoalSets(progress.gaps);
  final hasTarget = sets.target > 0;
  final badges = await _badgeMeasure(db, catalogue, weekStart(day), progress.guardedGaps);
  await (db.update(db.plannedWeeks)..where((w) => w.weekStart.equals(plannedWeekKey(day)))).write(
    PlannedWeeksCompanion(
      fluideGoal: Value(fluideGoal(progress.gaps)),
      goalDoneSets: Value(hasTarget ? sets.done : null),
      goalTargetSets: Value(hasTarget ? sets.target : null),
      isComplete: Value(isWeekComplete(planned: planned, done: progress.sessions.length)),
      isPerfect: Value(isPerfectWeek(progress.guardedGoal)),
      weakSpotReached: Value(badges.weakSpot),
      physiqueInBand: Value(badges.physique),
    ),
  );
}

/// La mesure des badges d'une semaine (E06-REQ-43.7, W1) : un point faible à 90 % de sa cible en volume gardé, aux
/// statuts d'aujourd'hui, et les groupes du physique dans leur cible au dimanche soir. Rien avant le début du décompte
/// (D18).
Future<({bool? weakSpot, String? physique})> _badgeMeasure(
  AppDatabase db,
  Catalogue catalogue,
  DateTime monday,
  List<MuscleGap> guardedGaps,
) async {
  final since = await readBadgesSince(db);
  if (since == null || monday.isBefore(since)) return (weakSpot: null, physique: null);
  final statuses = {for (final m in await db.select(db.muscleSettings).get()) m.muscle: m.status};
  final sunday = DateTime(monday.year, monday.month, monday.day + 7).subtract(const Duration(milliseconds: 1));
  final physique = await readPhysiqueAt(db, catalogue, sunday);
  final inBand = physiqueInBand(physiqueRatios(physique.target, physique.loads));
  return (
    weakSpot: weakSpotReached(guardedGaps, statuses),
    physique: inBand == null ? null : ([for (final g in inBand) g.name]..sort()).join(','),
  );
}

/// L'objectif atteint d'une semaine : la part de ses séries cibles faites, et son pourcentage (AD-16).
typedef MeasuredGoal = ({double share, int percent});

/// L'objectif atteint de chaque semaine de [mondays] : celui mesuré à l'époque, en séries, ou en part seule pour une
/// mesure d'avant le schéma 13 ; sinon calculé aux cibles en place. Absent : sans cible. Une requête pour les mesures,
/// puis [readWeeksProgress] pour les semaines jamais mesurées : aucune requête par semaine (O6.1).
Future<Map<DateTime, MeasuredGoal>> readWeekGoals(AppDatabase db, Catalogue catalogue, List<DateTime> mondays) async {
  if (mondays.isEmpty) return const {};
  final keys = {for (final monday in mondays) plannedWeekKey(monday): weekStart(monday)};
  final measured = {
    for (final w in await (db.select(db.plannedWeeks)..where((w) => w.weekStart.isIn(keys.keys))).get())
      keys[w.weekStart]!: w,
  };
  final goals = <DateTime, MeasuredGoal>{};
  final unmeasured = <DateTime>[];
  for (final monday in keys.values) {
    final week = measured[monday];
    if ((week?.goalDoneSets, week?.goalTargetSets) case (final done?, final target?) when target > 0) {
      goals[monday] = (share: done / target, percent: goalPercentOf(done, target)!);
    } else if (week?.fluideGoal case final share?) {
      goals[monday] = (share: share, percent: goalPercent(share));
    } else {
      unmeasured.add(monday);
    }
  }
  for (final MapEntry(key: monday, value: progress) in (await readWeeksProgress(db, catalogue, unmeasured)).entries) {
    final sets = fluideGoalSets(progress.gaps);
    if (goalPercentOf(sets.done, sets.target) case final percent?) {
      goals[monday] = (share: sets.done / sets.target, percent: percent);
    }
  }
  return goals;
}

/// Séances prévues enregistrées pour la semaine de [day] ; null si elles ne le sont pas.
Future<int?> _plannedSessions(AppDatabase db, DateTime day) async => (await (db.select(
  db.plannedWeeks,
)..where((w) => w.weekStart.equals(plannedWeekKey(day)))).getSingleOrNull())?.plannedSessions;

/// Une semaine face à ses cibles : chaque muscle avec ses séries comptées (AD-4), l'heure des séances faites, et
/// l'objectif en volume gardé, chaque muscle arrêté à 10 séries par séance puis à sa cible : il ne juge que la semaine
/// parfaite (E06-REQ-34.2).
typedef WeekProgress = ({
  List<MuscleGap> gaps,
  List<DateTime> sessions,
  ({int done, int target}) guardedGoal,
  List<MuscleGap> guardedGaps,
});

/// Les muscles face à leur cible et l'heure des séances faites, dans la semaine de [day]. Une semaine de deload a la
/// moitié des cibles (E06-REQ-08). [targets] : d'autres cibles que celles en place (E06-REQ-24).
Future<WeekProgress> readWeekProgress(
  AppDatabase db,
  Catalogue catalogue,
  DateTime day, {
  Map<Muscle, int>? targets,
}) async => (await readWeeksProgress(db, catalogue, [day], targets: targets))[weekStart(day)]!;

/// [readWeekProgress] de chaque semaine de [days], par son lundi, avec les mêmes règles : une requête par table pour
/// toutes les semaines, jamais une par semaine (O6.1).
Future<Map<DateTime, WeekProgress>> readWeeksProgress(
  AppDatabase db,
  Catalogue catalogue,
  Iterable<DateTime> days, {
  Map<Muscle, int>? targets,
}) async {
  final mondays = {for (final day in days) weekStart(day)};
  if (mondays.isEmpty) return const {};
  final sessions = {
    for (final s in await _doneSessions(db, weeks: mondays)) s.id: DateTime.fromMillisecondsSinceEpoch(s.startedAt),
  };
  final itemsByWeek = {for (final monday in mondays) monday: <VolumeItem>[]};
  for (final item in await _volumeItemsOf(db, catalogue, sessions)) {
    itemsByWeek[weekStart(item.at!)]?.add(item);
  }
  final blocks = await readTrainingBlocks(db);
  final whole = targets ?? {for (final m in await db.select(db.muscleSettings).get()) m.muscle: m.targetSets};
  WeekProgress progressOf(DateTime monday) {
    final weekTargets = (blockAt(blocks, monday)?.isDeload ?? false)
        ? whole.map((m, sets) => MapEntry(m, deloadTarget(sets)))
        : whole;
    final items = itemsByWeek[monday]!;
    final guardedGaps = muscleGaps(targets: weekTargets, done: guardedWeeklyVolume(items, monday));
    return (
      gaps: muscleGaps(targets: weekTargets, done: weeklyVolume(items, monday)),
      sessions: [
        for (final at in sessions.values)
          if (weekStart(at) == monday) at,
      ],
      guardedGoal: fluideGoalSets(guardedGaps),
      guardedGaps: guardedGaps,
    );
  }

  return {for (final monday in mondays) monday: progressOf(monday)};
}

/// Les séries de chaque séance faite, tout l'historique, par muscle travaillé et datées de leur séance : ce que compte le
/// compteur de volume (AD-4), avec les règles de la semaine (le burpee remplacé pour le lieu, le muscle du circuit, la
/// séance en cours exclue). Les semaines d'un muscle s'en tirent (E06-REQ-53). [sessions] : les séances faites (id :
/// heure de début), si elles sont déjà lues (`readDoneSessions`). Trois requêtes au plus, aucune par semaine (O6).
Future<List<VolumeItem>> readVolumeItems(
  AppDatabase db,
  Catalogue catalogue, {
  Map<String, DateTime>? sessions,
}) async => _volumeItemsOf(
  db,
  catalogue,
  sessions ?? {for (final s in await _doneSessions(db)) s.id: DateTime.fromMillisecondsSinceEpoch(s.startedAt)},
  isWhole: true,
);

/// Un élément de séance, et ses séries notées.
typedef _CountedEntry = ({
  String sessionId,
  String? exerciseId,
  String? circuitId,
  ExerciseFormat format,
  SwapReason? swapReason,
  int? workSeconds,
  int sets,
});

/// Les séries des séances [sessions] (id : heure de début), une par élément de séance d'un muscle connu. [isWhole] :
/// [sessions] est tout l'historique, lu d'une requête sans liste d'ids (O6).
Future<List<VolumeItem>> _volumeItemsOf(
  AppDatabase db,
  Catalogue catalogue,
  Map<String, DateTime> sessions, {
  bool isWhole = false,
}) async {
  if (sessions.isEmpty) return const [];
  final List<_CountedEntry> entries;
  if (isWhole) {
    // Tout l'historique : chaque élément et ses séries comptées en une requête, lue par nom de colonne. Des milliers de
    // lignes lues en objets drift coûteraient le tiers de la lecture de Progress (O6.2).
    final e = db.sessionEntries, sets = db.workoutSets;
    entries = [
      for (final row
          in await db
              .customSelect(
                'SELECT e.session_id, e.exercise_id, e.circuit_id, e.format, e.swap_reason, e.work_seconds, '
                'COUNT(s.id) AS n FROM ${e.actualTableName} e LEFT JOIN ${sets.actualTableName} s ON s.entry_id = e.id '
                'GROUP BY e.id',
                readsFrom: {e, sets},
              )
              .get())
        if (sessions.containsKey(row.read<String>('session_id')))
          (
            sessionId: row.read<String>('session_id'),
            exerciseId: row.read<String?>('exercise_id'),
            circuitId: row.read<String?>('circuit_id'),
            format: ExerciseFormat.fromKey(row.read<String>('format'))!,
            swapReason: SwapReason.fromKey(row.read<String?>('swap_reason')),
            workSeconds: row.read<int?>('work_seconds'),
            sets: row.read<int>('n'),
          ),
    ];
  } else {
    // Quelques semaines : les éléments de leurs séances, puis leurs séries comptées, par l'index des séries.
    final rows = await (db.select(db.sessionEntries)..where((e) => e.sessionId.isIn(sessions.keys))).get();
    final count = db.workoutSets.id.count();
    final counts = {
      for (final row
          in await (db.selectOnly(db.workoutSets)
                ..addColumns([db.workoutSets.entryId, count])
                ..where(db.workoutSets.entryId.isIn([for (final e in rows) e.id]))
                ..groupBy([db.workoutSets.entryId]))
              .get())
        row.read(db.workoutSets.entryId)!: row.read(count)!,
    };
    entries = [
      for (final e in rows)
        (
          sessionId: e.sessionId,
          exerciseId: e.exerciseId,
          circuitId: e.circuitId,
          format: e.format,
          swapReason: e.swapReason,
          workSeconds: e.workSeconds,
          sets: counts[e.id] ?? 0,
        ),
    ];
  }
  final circuits = await _circuits(db);
  return [
    for (final e in entries)
      // Seul le burpee de la maison, remplacé pour le lieu, compte pour les quadriceps (E07-REQ-36.1).
      if ((e.swapReason == SwapReason.place
              ? countedMuscle(e.exerciseId, _muscleOf(catalogue, e.exerciseId, circuits[e.circuitId]), e.format)
              : _muscleOf(catalogue, e.exerciseId, circuits[e.circuitId]))
          case final muscle?)
        VolumeItem(
          muscle: muscle,
          format: e.format,
          sets: e.sets,
          at: sessions[e.sessionId],
          workSeconds: e.workSeconds ?? circuits[e.circuitId]?.workSeconds,
        ),
  ];
}

/// L'heure de début de chaque séance faite, tout l'historique, la plus ancienne d'abord : le calendrier et la série
/// (E06-REQ-32, 35). Une séance en cours n'est pas faite (E06-REQ-33.2).
Future<List<DateTime>> readDoneSessionStarts(AppDatabase db) async =>
    [for (final s in await _doneSessions(db)) DateTime.fromMillisecondsSinceEpoch(s.startedAt)]..sort();

/// Une séance faite, telle que le calendrier l'ouvre (E06-REQ-40) : son nom, son heure de début, son lieu, ses séries
/// notées en séries, ses rounds et les formats faits (Tabata, EMOM, AMRAP).
typedef DoneSession = ({
  String id,
  String name,
  DateTime startedAt,
  PlaceKind place,
  int sets,
  int rounds,
  Set<ExerciseFormat> formats,
});

/// Chaque séance faite, tout l'historique, la plus ancienne d'abord (E06-REQ-32, 40) : deux requêtes, les séances avec
/// leur lieu, puis les séries comptées par séance et par format ; aucune par semaine (O6).
Future<List<DoneSession>> readDoneSessions(AppDatabase db) async {
  final hasSets = existsQuery(
    db.select(db.workoutSets).join([
      innerJoin(db.sessionEntries, db.sessionEntries.id.equalsExp(db.workoutSets.entryId), useColumns: false),
    ])..where(db.sessionEntries.sessionId.equalsExp(db.sessions.id)),
  );
  final running = db.selectOnly(db.activeWorkouts)..addColumns([db.activeWorkouts.sessionId]);
  final sessions =
      await (db.select(db.sessions).join([innerJoin(db.places, db.places.id.equalsExp(db.sessions.placeId))])
            ..where(db.sessions.id.isNotInQuery(running) & hasSets)
            ..orderBy([OrderingTerm(expression: db.sessions.startedAt)]))
          .get();
  final count = db.workoutSets.id.count();
  final format = db.sessionEntries.format, sessionId = db.sessionEntries.sessionId;
  final counts = <String, Map<ExerciseFormat, int>>{};
  for (final row
      in await (db.selectOnly(db.workoutSets).join([
              innerJoin(db.sessionEntries, db.sessionEntries.id.equalsExp(db.workoutSets.entryId), useColumns: false),
            ])
            ..addColumns([sessionId, format, count])
            ..groupBy([sessionId, format]))
          .get()) {
    final of = row.readWithConverter<ExerciseFormat?, String>(format);
    if (of == null) continue;
    counts.putIfAbsent(row.read(sessionId)!, () => {})[of] = row.read(count)!;
  }
  return [
    for (final row in sessions)
      if (row.readTable(db.sessions) case final s)
        (
          id: s.id,
          name: s.name,
          startedAt: DateTime.fromMillisecondsSinceEpoch(s.startedAt),
          place: row.readTable(db.places).kind,
          sets: counts[s.id]?[ExerciseFormat.series] ?? 0,
          rounds: [
            for (final MapEntry(:key, :value) in counts[s.id]?.entries ?? const <MapEntry<ExerciseFormat, int>>[])
              if (key != ExerciseFormat.series) value,
          ].fold(0, (a, b) => a + b),
          formats: {
            for (final key in counts[s.id]?.keys ?? const <ExerciseFormat>[])
              if (key != ExerciseFormat.series) key,
          },
        ),
  ];
}

/// Séances faites : pas celle en cours, et au moins une série notée. [weeks] : celles des semaines de ces lundis.
Future<List<Session>> _doneSessions(AppDatabase db, {Set<DateTime>? weeks}) {
  final hasSets = existsQuery(
    db.select(db.workoutSets).join([
      innerJoin(db.sessionEntries, db.sessionEntries.id.equalsExp(db.workoutSets.entryId), useColumns: false),
    ])..where(db.sessionEntries.sessionId.equalsExp(db.sessions.id)),
  );
  final running = db.selectOnly(db.activeWorkouts)..addColumns([db.activeWorkouts.sessionId]);
  final query = db.select(db.sessions)..where((s) => s.id.isNotInQuery(running) & hasSets);
  if (weeks != null) {
    query.where(
      (s) => Expression.or([
        for (final from in weeks)
          s.startedAt.isBiggerOrEqualValue(from.millisecondsSinceEpoch) &
              s.startedAt.isSmallerThanValue(DateTime(from.year, from.month, from.day + 7).millisecondsSinceEpoch),
      ], ifEmpty: const Constant(false)),
    );
  }
  return query.get();
}

Future<Map<String?, Circuit>> _circuits(AppDatabase db) async => {
  for (final c in await db.select(db.circuits).get()) c.id: c,
};

/// Le muscle travaillé : celui de l'exercice au catalogue, ou celui du circuit ; null pour un exercice inconnu.
Muscle? _muscleOf(Catalogue catalogue, String? exerciseId, Circuit? circuit) =>
    exerciseId == null ? circuit?.muscle : catalogue.byId(exerciseId)?.muscle;
