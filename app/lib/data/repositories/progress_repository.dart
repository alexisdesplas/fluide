// Progress (E06, stories 2, 4, 6, 8, 9, 10 et 11) : la régularité, la semaine, le bloc, les semaines de chaque muscle, la
// progression des exercices, leurs records et le physique visé, lus d'un seul tenant dans la base du téléphone, sans réseau (INV-5,
// INV-6). Rien n'est écrit. Les règles de calcul sont dans le moteur (`weekRecords`, `currentStreak`, `liftProgress`,
// `liftBars`, `programBoundaries`, `muscleGaps`, `muscleWeeks`, `goalPercentOf`, `physiqueRatios`).
//
// Une lecture (O6.1, AD-15) : une transaction, une requête par table, aucune par semaine. L'historique d'un exercice
// couvre toutes les séances faites, tous programmes et reprise PWA compris (E06-REQ-57.2), chaque série jugée avec le
// matériel copié dans sa séance (E06-REQ-51.3).

import 'dart:async';

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../utils/clock.dart';
import '../../utils/features.dart';
import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/progress_overview.dart';
import '../models/week_overview.dart';
import 'badge_repository.dart';
import 'block_repository.dart';
import 'explanation_repository.dart' show Explanation;
import 'physique_reader.dart';
import 'settings_repository.dart' show plannedWeekKey;
import 'week_repository.dart';

class ProgressRepository {
  ProgressRepository(
    this._db,
    this._catalogue,
    this._weeks, {
    Now? now,
    this.settle = const Duration(milliseconds: 300),
  }) : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final Catalogue _catalogue;
  final WeekRepository _weeks;
  final Now _now;

  /// Calme attendu après un changement avant de relire (O6.3) : une série notée, puis la suivante, ne relisent qu'une
  /// fois tout l'historique.
  final Duration settle;

  /// Lectures de Progress faites depuis la création du dépôt (O6.3, O6.4).
  @visibleForTesting
  int readCount = 0;

  Future<Result<ProgressOverview>> load() async {
    try {
      return Result.ok(await _db.transaction(() => read(_now())));
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Progress, lu à l'écoute puis relu après chaque changement des tables qui le composent (AD-1), une fois les
  /// changements calmés depuis [settle] (O6.3). Sans écoute, rien n'est lu : l'écran ne l'écoute que lorsqu'il se voit
  /// (O6.4). Un contrôleur plutôt qu'un `async*` : annulé, un `async*` attendrait le changement suivant, et le lirait.
  Stream<Result<ProgressOverview>> watch() {
    late final StreamController<Result<ProgressOverview>> results;
    late final StreamSubscription<void> updates;
    Timer? pending;
    Future<void> read() async {
      final result = await load();
      if (results.hasListener) results.add(result);
    }

    results = StreamController(
      onListen: () {
        final tables = [
          ..._weeks.tables,
          _db.exerciseSettings,
          _db.seenExplanations,
          _db.profiles,
          _db.blockResults,
          _db.badgeSettings,
        ];
        updates = _db.tableUpdates(TableUpdateQuery.onAllTables(tables)).listen((_) {
          pending?.cancel();
          pending = Timer(settle, read);
        });
        read();
      },
      onCancel: () {
        pending?.cancel();
        return updates.cancel();
      },
    );
    return results.stream;
  }

  /// Les records de l'exercice [exerciseId] à sa clé retenue [key] (E06-REQ-58, 60.1), sur tout son historique jusqu'à
  /// la semaine en cours : lus à l'ouverture de son écran, pas avec Progress, qui ne garde pas les séries de chaque
  /// exercice (O6.2). null s'il n'a aucune série qui compte à cette clé.
  Future<Result<LiftRecords?>> readRecords(String exerciseId, LiftKey key) async {
    try {
      final current = weekStart(_now());
      final (:sets, formats: _) = await _db.transaction(() => readLiftSets(_db, _catalogue, exerciseIds: {exerciseId}));
      return Result.ok(
        liftRecords([
          for (final s in sets[exerciseId] ?? const <LiftSet>[])
            if (s.key == key && !weekStart(s.performedAt).isAfter(current)) s,
        ], isBodyweight: key.equipment == Equipment.bodyweight),
      );
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Les mouvements à faire progresser, vus à la fin de [block] : le point de départ d'OKR-4 (E06-REQ-24), avec les mêmes
  /// règles que le bloc en cours (`blockTrend`, E06-REQ-21.2). À lire dans une transaction.
  Future<List<LiftOverview>> focusLiftsIn(BlockPosition block) async =>
      (await _lifts(block.monday, block, withBars: false)).focus;

  /// Progress à la date [day], à lire dans une transaction. Le bilan de bloc y prend l'objectif de ses semaines et ses
  /// mouvements : les deux écrans disent la même chose (E06-REQ-21).
  Future<ProgressOverview> read(DateTime day) async {
    readCount++;
    final week = await _weeks.read(day);
    final lifts = await _lifts(day, week.block);
    final blocks = await readTrainingBlocks(_db);
    final done = await readDoneSessions(_db);
    final regularity = await _regularity(day, week, blocks, done);
    final badges = await _badges(day, regularity.records, blocks, done, lifts.sets);
    // Le physique visé (E06-REQ-67, INV-8) : la lecture du refus de charge, à la même date. Une séance en cours n'est
    // pas terminée : elle n'y entre pas.
    final physique = await readPhysiqueAt(_db, _catalogue, day);
    return ProgressOverview(
      day: day,
      week: week,
      blockWeeks: await _blockWeeks(week.block, week.goal),
      focusLifts: lifts.focus,
      liftGroups: lifts.groups,
      muscles: await _muscles(day, week, blocks, {for (final s in done) s.id: s.startedAt}),
      regularity: regularity.regularity,
      blockNumber: regularity.blockNumber,
      importedHistory: regularity.importedHistory,
      physique: physique.target,
      physiqueLoads: physique.loads,
      physiqueRatios: physiqueRatios(physique.target, physique.loads),
      badges: badges,
    );
  }

  /// Les badges (E06-REQ-61 à 63, AD-18), calculés à la lecture depuis le début du décompte : les semaines déjà lues pour
  /// le calendrier, les séances faites, les séries des exercices déjà lues pour les records, et une requête pour la mesure
  /// des blocs. Avant la première ouverture du schéma 16, le décompte part de cette semaine. Sans Variety quand les lieux
  /// sont éteints ([placesEnabled]).
  Future<Badges> _badges(
    DateTime day,
    List<WeekRecord> weeks,
    List<TrainingBlock> blocks,
    List<DoneSession> done,
    Map<String, List<LiftSet>> sets,
  ) async {
    final since = await readBadgesSince(_db) ?? weekStart(day);
    final results = {for (final r in await _db.select(_db.blockResults).get()) r.startWeek: r.isMaintainHeld};
    final deloads = <BadgeBlock>[
      for (final w in weeks)
        if (!w.monday.isBefore(since))
          if (blockAt(blocks, w.monday) case final position? when position.isDeload)
            (deloadWeek: w.monday, isMaintainHeld: results[plannedWeekKey(position.start)]),
    ];
    final levels = badgeLevels(
      BadgeInputs(
        since: since,
        weeks: weeks,
        sessions: [for (final s in done) (at: s.startedAt, place: s.place, hasSets: s.sets > 0, formats: s.formats)],
        blocks: deloads,
        // Les séries de chaque exercice sont dans l'ordre : un exercice sans série depuis le début du décompte ne peut
        // battre aucun record compté, et n'est pas relu (O6.2).
        recordSessions: recordSessionCount([
          for (final list in sets.values)
            if (list.isNotEmpty && !list.last.performedAt.isBefore(since)) ...list,
        ], since: since),
      ),
    );
    // Lieux éteints : Variety se masque avec eux (E05-REQ-30). La grille, les plus proches et les niveaux gagnés suivent.
    return Badges(
      since: since,
      levels: [
        for (final level in levels)
          if (placesEnabled || level.family != BadgeFamily.variety) level,
      ],
    );
  }

  /// La série et le calendrier sur tout l'historique (E06-REQ-32 à 38), le numéro du bloc (E06-REQ-32.5) et le bandeau
  /// de l'historique repris (E06-REQ-32.7) : cinq requêtes, aucune par semaine (O6). Chaque semaine porte ses séances,
  /// à rouvrir depuis le calendrier (E06-REQ-40.1). Une semaine passée lit sa mesure
  /// (`planned_weeks`) ; la semaine en cours, celle de [week].
  Future<({Regularity regularity, int? blockNumber, ImportedHistory? importedHistory, List<WeekRecord> records})>
  _regularity(DateTime day, WeekOverview week, List<TrainingBlock> blocks, List<DoneSession> done) async {
    final sessions = [for (final s in done) s.startedAt];
    final workoutsByWeek = <DateTime, List<CalendarWorkout>>{};
    for (final s in done) {
      workoutsByWeek
          .putIfAbsent(weekStart(s.startedAt), () => [])
          .add(
            CalendarWorkout(
              id: s.id,
              name: s.name,
              startedAt: s.startedAt,
              place: s.place,
              sets: s.sets,
              rounds: s.rounds,
              formats: s.formats,
            ),
          );
    }
    final rows = {for (final w in await _db.select(_db.plannedWeeks).get()) DateTime.parse(w.weekStart): w};
    final current = weekStart(day);
    final records = weekRecords(
      sessions: sessions,
      day: day,
      // La semaine en cours compte ses séances prévues de Today, qu'elle ait sa ligne ou pas (E06-REQ-35.2).
      plannedSessions: {
        for (final MapEntry(:key, :value) in rows.entries)
          if (key != current) key: value.plannedSessions,
        current: ?week.plannedSessions,
      },
      perfectWeeks: {
        for (final MapEntry(:key, :value) in rows.entries)
          if (key != current && (value.isPerfect ?? false)) key,
        if (week.isPerfect) current,
      },
      // La mesure des badges de chaque semaine (E06-REQ-43.7, 43.15) ; vide avant leur décompte.
      weakSpotWeeks: {for (final MapEntry(:key, :value) in rows.entries) key: ?value.weakSpotReached},
      physiqueWeeks: {
        for (final MapEntry(:key, :value) in rows.entries)
          if (value.physiqueInBand case final groups?) key: _groupsOf(groups),
      },
      // Chaque semaine du calendrier, même sans ligne ni séance : un deload sauté reste libellé (E06-REQ-36.2).
      deloadWeeks: {
        for (
          var monday = sessions.isEmpty || weekStart(sessions.first).isAfter(current)
              ? current
              : weekStart(sessions.first);
          !monday.isAfter(current);
          monday = DateTime(monday.year, monday.month, monday.day + 7)
        )
          if (blockAt(blocks, monday)?.isDeload ?? false) monday,
      },
    );
    final sessionsPerWeek =
        week.plannedSessions ?? (await _db.select(_db.weekSettings).getSingleOrNull())?.sessionsPerWeek;
    final regularity = Regularity(
      streak: currentStreak(records),
      best: longestStreak(records),
      weeks: [
        for (final r in records)
          CalendarWeek(
            monday: r.monday,
            sessions: r.sessions,
            plannedSessions: r.isCurrent ? week.plannedSessions : r.plannedSessions ?? sessionsPerWeek,
            isDone: r.isDone,
            isPerfect: r.isPerfect,
            isDeload: r.isDeload,
            isCurrent: r.isCurrent,
            hasBlock: blockAt(blocks, r.monday) != null,
            workouts: workoutsByWeek[r.monday] ?? const [],
          ),
      ],
    );

    final firstWeek = [
      records.first.monday,
      for (final b in blocks) weekStart(b.startWeek),
    ].reduce((a, b) => a.isBefore(b) ? a : b);

    // L'historique repris : les séances des semaines supposées de la PWA, tant que le bandeau n'est pas lu.
    final assumed = {
      for (final MapEntry(:key, :value) in rows.entries)
        if (value.isAssumed) key,
    };
    final imported = [
      for (final s in sessions)
        if (assumed.contains(weekStart(s))) s,
    ];
    final isSeen =
        await (_db.select(
          _db.seenExplanations,
        )..where((e) => e.key.equals(Explanation.historyIn.key))).getSingleOrNull() !=
        null;
    return (
      regularity: regularity,
      records: records,
      blockNumber: blockNumber(blocks, firstWeek: firstWeek, day: day),
      importedHistory: imported.isEmpty || isSeen
          ? null
          : ImportedHistory(workouts: imported.length, first: imported.first, last: imported.last),
    );
  }

  /// Chaque muscle suivi (E06-REQ-12, 52, 53) : son statut et sa cible réglés, la semaine en cours face à sa cible, celle
  /// de Today (AD-16), et ses séries de chaque semaine sur tout l'historique, avec le même compteur (AD-4) : toutes les
  /// séances faites, tous programmes et reprise PWA compris (E06-REQ-57.4). Une semaine est un deload selon les blocs
  /// (`blockAt`), comme au calendrier. [sessions] : les séances faites du calendrier. Trois requêtes de plus, aucune par
  /// semaine (O6).
  Future<List<MuscleOverview>> _muscles(
    DateTime day,
    WeekOverview week,
    List<TrainingBlock> blocks,
    Map<String, DateTime> sessions,
  ) async {
    final settings = await _db.select(_db.muscleSettings).get();
    final items = await readVolumeItems(_db, _catalogue, sessions: sessions);
    final current = weekStart(day);
    final first = [for (final i in items) weekStart(i.at!)].fold<DateTime>(current, (a, b) => b.isBefore(a) ? b : a);
    return muscleOverviews(
      gaps: week.gaps,
      weeks: muscleWeeks(
        items,
        day: day,
        deloadWeeks: {
          for (
            var monday = first;
            !monday.isAfter(current);
            monday = DateTime(monday.year, monday.month, monday.day + 7)
          )
            if (blockAt(blocks, monday)?.isDeload ?? false) monday,
        },
      ),
      statuses: {for (final m in settings) m.muscle: m.status},
      targets: {for (final m in settings) m.muscle: m.targetSets},
    );
  }

  /// Les semaines d'entraînement du bloc, puis son deload. Une semaine passée garde l'objectif mesuré à l'époque, lu
  /// pour toutes en une fois ; [current] est celui de la semaine en cours, le même que Today (AD-16).
  Future<List<BlockWeek>> _blockWeeks(BlockPosition? block, ({int done, int target})? current) async {
    if (block == null) return const [];
    final currentShare = current == null ? null : current.done / current.target;
    final currentPercent = current == null ? null : goalPercentOf(current.done, current.target);
    DateTime mondayOf(int week) => DateTime(block.start.year, block.start.month, block.start.day + 7 * (week - 1));
    final past = await readWeekGoals(_db, _catalogue, [
      for (var week = 1; week <= block.weeksDone; week++) mondayOf(week),
    ]);
    return [
      for (var week = 1; week <= blockTrainingWeeks; week++)
        if (week <= block.weeksDone)
          BlockWeek(
            week: week,
            stage: BlockWeekStage.done,
            goal: past[mondayOf(week)]?.share,
            percent: past[mondayOf(week)]?.percent,
          )
        else if (week == block.week && !block.isDeload)
          BlockWeek(week: week, stage: BlockWeekStage.current, goal: currentShare, percent: currentPercent)
        else
          BlockWeek(week: week, stage: block.isDeload ? BlockWeekStage.skipped : BlockWeekStage.upcoming),
      BlockWeek(
        week: blockTrainingWeeks + 1,
        isDeload: true,
        stage: block.isDeload ? BlockWeekStage.current : BlockWeekStage.upcoming,
        goal: block.isDeload ? currentShare : null,
        percent: block.isDeload ? currentPercent : null,
      ),
    ];
  }

  /// Chaque exercice du catalogue déjà fait et chaque mouvement à faire progresser, groupés par muscle (E06-REQ-55), et
  /// les mouvements à faire progresser à part, faits ou non. Une séance en cours n'est pas encore faite. Le matériel
  /// d'une série est celui copié dans sa séance (E06-REQ-51.2), sinon celui de la PWA, sinon celui du catalogue : jamais
  /// le réglage d'aujourd'hui, qui réinterpréterait le passé. Une série faite à une autre clé que la dernière n'est pas
  /// comparée (AD-17) : le moteur la compte à part. Holding se décide au statut du muscle d'aujourd'hui (E06-REQ-46).
  /// [withBars] : les barres de chaque exercice (E06-REQ-14.2), inutiles au bilan de bloc.
  Future<({List<LiftOverview> focus, List<LiftGroup> groups, Map<String, List<LiftSet>> sets})> _lifts(
    DateTime day,
    BlockPosition? block, {
    bool withBars = true,
  }) async {
    final settings = {for (final s in await _db.select(_db.exerciseSettings).get()) s.exerciseId: s};
    final statuses = {for (final m in await _db.select(_db.muscleSettings).get()) m.muscle: m.status};
    final (:sets, :formats) = await readLiftSets(_db, _catalogue);
    final running = _db.selectOnly(_db.activeWorkouts)..addColumns([_db.activeWorkouts.sessionId]);

    // Les repères des barres (E06-REQ-48) : les blocs, et les programmes de toutes les séances faites, dans l'ordre.
    final blocks = withBars ? await readTrainingBlocks(_db) : const <TrainingBlock>[];
    final programStarts = <DateTime, String>{};
    final programNames = <String, String>{};
    if (withBars) {
      final sessions =
          await (_db.selectOnly(_db.sessions)
                ..addColumns([_db.sessions.startedAt, _db.sessions.programId])
                ..where(_db.sessions.id.isNotInQuery(running)))
              .get();
      programStarts.addAll(
        programBoundaries([
          for (final s in sessions)
            (
              startedAt: DateTime.fromMillisecondsSinceEpoch(s.read(_db.sessions.startedAt)!),
              programId: s.read(_db.sessions.programId),
            ),
        ]),
      );
      programNames.addAll({for (final p in await _db.select(_db.programs).get()) p.id: p.name});
    }

    final chosen = settings.values.where((s) => s.focusedAt != null).toList()
      ..sort((a, b) {
        final byChoice = a.focusedAt!.compareTo(b.focusedAt!);
        return byChoice != 0 ? byChoice : a.exerciseId.compareTo(b.exerciseId);
      });
    final focusOrder = {for (final (i, s) in chosen.indexed) s.exerciseId: i};

    LiftOverview overview(CatalogueExercise e) {
      final status = statuses[e.muscle];
      final progress = liftProgress(
        sets[e.id] ?? const [],
        day: day,
        block: block,
        isMaintain: status == MuscleStatus.maintain,
      );
      return LiftOverview(
        exerciseId: e.id,
        name: e.name,
        muscle: e.muscle,
        equipment: progress?.key.equipment ?? settings[e.id]?.equipment ?? e.equipment,
        status: status,
        focusOrder: focusOrder[e.id],
        progress: progress,
        bars: progress == null || !withBars
            ? const []
            : liftBars(progress, day: day, blocks: blocks, programStarts: programStarts),
        programNames: programNames,
      );
    }

    final done = [
      for (final id in sets.keys)
        if (overview(_catalogue.byId(id)!) case final lift when lift.progress != null) lift,
    ];
    // Le dernier fait d'abord ; même jour : l'ordre de la séance, que le tri garde par le rang.
    DateTime lastDone(LiftOverview l) => sets[l.exerciseId]!.where((s) => s.isCounted).last.performedAt;
    final rank = {for (final (i, l) in done.indexed) l.exerciseId: i};
    done.sort((a, b) {
      final byDate = lastDone(b).compareTo(lastDone(a));
      return byDate != 0 ? byDate : rank[a.exerciseId]!.compareTo(rank[b.exerciseId]!);
    });
    final byId = {for (final l in done) l.exerciseId: l};
    final focus = [
      for (final s in chosen)
        if (byId[s.exerciseId] case final lift?)
          lift
        else if (_catalogue.byId(s.exerciseId) case final exercise?)
          overview(exercise),
    ];
    return (
      focus: focus,
      sets: sets,
      groups: liftGroups(
        [
          ...done,
          for (final l in focus)
            if (l.progress == null) l,
        ],
        formats: formats,
        statuses: statuses,
      ),
    );
  }
}

/// Les groupes écrits dans `planned_weeks.physique_in_band` : clés séparées par des virgules, `''` aucun.
Set<MuscleGroup> _groupsOf(String keys) => {for (final key in keys.split(',')) ?MuscleGroup.values.asNameMap()[key]};

/// Les séries des exercices du catalogue, de toutes les séances faites, dans l'ordre où elles ont été faites, groupées
/// par exercice, et les formats faits par muscle (18.1) : une requête, la séance en cours exclue (E06-REQ-57.2). Chaque
/// série porte le matériel copié dans sa séance (E06-REQ-51.2), sinon celui de la PWA, sinon celui du catalogue : jamais
/// le réglage d'aujourd'hui, qui réinterpréterait le passé. [exerciseIds] : ces exercices seulement. Partagé par
/// Progress, le bilan de fin de séance et la séance passée, qui jugent ainsi les records sur les mêmes séries (AD-15).
Future<({Map<String, List<LiftSet>> sets, Map<Muscle, Set<ExerciseFormat>> formats})> readLiftSets(
  AppDatabase db,
  Catalogue catalogue, {
  Set<String>? exerciseIds,
}) async {
  final running = db.selectOnly(db.activeWorkouts)..addColumns([db.activeWorkouts.sessionId]);
  final rows =
      await (db.select(db.workoutSets).join([
              innerJoin(db.sessionEntries, db.sessionEntries.id.equalsExp(db.workoutSets.entryId)),
              innerJoin(db.sessions, db.sessions.id.equalsExp(db.sessionEntries.sessionId)),
            ])
            ..where(
              (exerciseIds == null
                      ? db.sessionEntries.exerciseId.isNotNull()
                      : db.sessionEntries.exerciseId.isIn(exerciseIds)) &
                  db.sessions.id.isNotInQuery(running),
            )
            ..orderBy([
              OrderingTerm(expression: db.sessions.startedAt),
              OrderingTerm(expression: db.sessionEntries.position),
              OrderingTerm(expression: db.workoutSets.position),
            ]))
          .get();

  final sets = <String, List<LiftSet>>{};
  final formats = <Muscle, Set<ExerciseFormat>>{};
  for (final row in rows) {
    final entry = row.readTable(db.sessionEntries), session = row.readTable(db.sessions);
    final exercise = catalogue.byId(entry.exerciseId!);
    if (exercise == null) continue;
    if (entry.format != ExerciseFormat.series) formats.putIfAbsent(exercise.muscle, () => {}).add(entry.format);
    final set = row.readTable(db.workoutSets);
    sets
        .putIfAbsent(exercise.id, () => [])
        .add(
          LiftSet(
            performedAt: DateTime.fromMillisecondsSinceEpoch(session.startedAt),
            set: DoneSet(weightKg: set.weightKg, reps: set.reps, pulleyRatio: set.pulleyRatio, rpe: set.rpe),
            exerciseId: exercise.id,
            equipment: entry.equipment ?? entry.equipmentOverride ?? exercise.equipment,
            format: entry.format,
            isTempo: entry.isTempo,
            isDeload: session.isDeload,
            sessionId: session.id,
            setId: set.id,
          ),
        );
  }
  return (sets: sets, formats: formats);
}
