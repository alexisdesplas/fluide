// Progress (E06, stories 2, 4 et 6) : la régularité, la semaine, le bloc et la progression des exercices, lus d'un seul
// tenant dans la base du téléphone, sans réseau (INV-5, INV-6). Rien n'est écrit. Les règles de calcul sont dans le
// moteur (`weekRecords`, `currentStreak`, `liftProgress`, `liftCurve`, `muscleGaps`, `goalPercentOf`).
//
// Une lecture (O6.1, AD-15) : une transaction, une requête par table, aucune par semaine. L'historique d'un exercice
// couvre toutes les séances faites, tous programmes et reprise PWA compris (E06-REQ-57.2), chaque série jugée avec le
// matériel copié dans sa séance (E06-REQ-51.3).

import 'dart:async';

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/progress_overview.dart';
import '../models/week_overview.dart';
import 'block_repository.dart';
import 'explanation_repository.dart' show Explanation;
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
        final tables = [..._weeks.tables, _db.exerciseSettings, _db.seenExplanations];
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

  /// Les mouvements à faire progresser, vus à la fin de [block] : le point de départ d'OKR-4 (E06-REQ-24), avec les mêmes
  /// règles que le bloc en cours. À lire dans une transaction.
  Future<List<LiftOverview>> focusLiftsIn(BlockPosition block) async => (await _lifts(block.monday, block)).focus;

  /// Progress à la date [day], à lire dans une transaction. Le bilan de bloc y prend l'objectif de ses semaines et ses
  /// mouvements : les deux écrans disent la même chose (E06-REQ-21).
  Future<ProgressOverview> read(DateTime day) async {
    readCount++;
    final week = await _weeks.read(day);
    final lifts = await _lifts(day, week.block);
    final regularity = await _regularity(day, week);
    return ProgressOverview(
      day: day,
      week: week,
      blockWeeks: await _blockWeeks(week.block, week.goal),
      focusLifts: lifts.focus,
      otherLifts: lifts.others,
      regularity: regularity.regularity,
      blockNumber: regularity.blockNumber,
      importedHistory: regularity.importedHistory,
    );
  }

  /// La série et le calendrier sur tout l'historique (E06-REQ-32 à 38), le numéro du bloc (E06-REQ-32.5) et le bandeau
  /// de l'historique repris (E06-REQ-32.7) : cinq requêtes, aucune par semaine (O6). Chaque semaine porte ses séances,
  /// à rouvrir depuis le calendrier (E06-REQ-40.1). Une semaine passée lit sa mesure
  /// (`planned_weeks`) ; la semaine en cours, celle de [week].
  Future<({Regularity regularity, int? blockNumber, ImportedHistory? importedHistory})> _regularity(
    DateTime day,
    WeekOverview week,
  ) async {
    final done = await readDoneSessions(_db);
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
    final blocks = await readTrainingBlocks(_db);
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
      blockNumber: blockNumber(blocks, firstWeek: firstWeek, day: day),
      importedHistory: imported.isEmpty || isSeen
          ? null
          : ImportedHistory(workouts: imported.length, first: imported.first, last: imported.last),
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

  /// Chaque exercice du catalogue déjà fait, et les mouvements à faire progresser, faits ou non. Une séance en cours
  /// n'est pas encore faite. Le matériel d'une série est celui copié dans sa séance (E06-REQ-51.2), sinon celui de la
  /// PWA, sinon celui du catalogue : jamais le réglage d'aujourd'hui, qui réinterpréterait le passé. Une série faite à
  /// une autre clé que la dernière n'est pas comparée (AD-17) : le moteur la compte à part.
  Future<({List<LiftOverview> focus, List<LiftOverview> others})> _lifts(DateTime day, BlockPosition? block) async {
    final settings = {for (final s in await _db.select(_db.exerciseSettings).get()) s.exerciseId: s};
    final running = _db.selectOnly(_db.activeWorkouts)..addColumns([_db.activeWorkouts.sessionId]);
    final rows =
        await (_db.select(_db.workoutSets).join([
                innerJoin(_db.sessionEntries, _db.sessionEntries.id.equalsExp(_db.workoutSets.entryId)),
                innerJoin(_db.sessions, _db.sessions.id.equalsExp(_db.sessionEntries.sessionId)),
              ])
              ..where(_db.sessionEntries.exerciseId.isNotNull() & _db.sessions.id.isNotInQuery(running))
              ..orderBy([
                OrderingTerm(expression: _db.sessions.startedAt),
                OrderingTerm(expression: _db.sessionEntries.position),
                OrderingTerm(expression: _db.workoutSets.position),
              ]))
            .get();

    final sets = <String, List<LiftSet>>{};
    for (final row in rows) {
      final entry = row.readTable(_db.sessionEntries), session = row.readTable(_db.sessions);
      final exercise = _catalogue.byId(entry.exerciseId!);
      if (exercise == null) continue;
      final set = row.readTable(_db.workoutSets);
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
            ),
          );
    }

    LiftOverview overview(CatalogueExercise e) {
      final progress = liftProgress(sets[e.id] ?? const [], day: day, block: block);
      return LiftOverview(
        exerciseId: e.id,
        name: e.name,
        muscle: e.muscle,
        equipment: progress?.key.equipment ?? settings[e.id]?.equipment ?? e.equipment,
        progress: progress,
        curve: progress == null ? null : liftCurve(progress, day: day, block: block),
      );
    }

    final chosen = settings.values.where((s) => s.focusedAt != null).toList()
      ..sort((a, b) {
        final byChoice = a.focusedAt!.compareTo(b.focusedAt!);
        return byChoice != 0 ? byChoice : a.exerciseId.compareTo(b.exerciseId);
      });
    final focusIds = {for (final s in chosen) s.exerciseId};
    DateTime lastDone(String id) => sets[id]!.where((s) => s.isCounted).last.performedAt;
    final others = [
      for (final id in sets.keys)
        if (!focusIds.contains(id))
          if (overview(_catalogue.byId(id)!) case final lift when lift.progress != null) lift,
    ];
    // Même jour : l'ordre de la séance, que le tri garde par le rang.
    final rank = {for (final (i, l) in others.indexed) l.exerciseId: i};
    others.sort((a, b) {
      final byDate = lastDone(b.exerciseId).compareTo(lastDone(a.exerciseId));
      return byDate != 0 ? byDate : rank[a.exerciseId]!.compareTo(rank[b.exerciseId]!);
    });
    return (
      focus: [
        for (final id in focusIds)
          if (_catalogue.byId(id) case final exercise?) overview(exercise),
      ],
      others: others,
    );
  }
}
