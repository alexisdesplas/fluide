// Les blocs (propriétaire : E06) : 4 semaines faites, puis un deload. Les règles sont dans le moteur (`blockAt`,
// `settleBlocks`, `deloadExercises`) ; ici, le départ d'un bloc, le bloc mérité écrit à chaque ouverture et après une
// correction (E06-REQ-76), et les exercices d'une séance type vus en deload.

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/program_overview.dart' show plannedExercise;
import 'block_review_repository.dart';
import 'settings_repository.dart';
import 'week_repository.dart' show assumePlannedWeeks;

class BlockRepository {
  BlockRepository(this._db, this._catalogue, {Now? now}) : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final Catalogue _catalogue;
  final Now _now;

  /// À chaque ouverture, avant les mesures de la semaine : une base d'avant les blocs reçoit le sien, le bloc en cours
  /// suit les semaines faites (E06-REQ-76), et les ajustements acceptés au dernier bilan entrent dans les séances types
  /// s'ils sont dus (E06-REQ-28).
  Future<Result<void>> ensureStarted() async {
    try {
      await _db.transaction(() async {
        final now = _now();
        await ensureBlockStarted(_db, now);
        await settleEarnedBlocks(_db, now);
        await applyDueAdjustments(_db, _catalogue, now);
      });
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }
}

/// La semaine de [day] dans son bloc ; null avant tout bloc.
Future<BlockPosition?> readBlock(AppDatabase db, DateTime day) async => blockAt(await readTrainingBlocks(db), day);

/// Les blocs enregistrés, à passer à `blockAt` pour plusieurs semaines d'une seule lecture.
Future<List<TrainingBlock>> readTrainingBlocks(AppDatabase db) async => [
  for (final b in await db.select(db.blocks).get())
    TrainingBlock(
      startWeek: DateTime.parse(b.startWeek),
      deloadWeek: b.deloadWeek == null ? null : DateTime.parse(b.deloadWeek!),
    ),
];

/// Un programme actif et aucun bloc commencé : un bloc commence la semaine de [now] (E06-REQ-02). Regénérer le programme
/// ne relance donc pas le bloc. À appeler dans la transaction qui met le programme en place.
Future<void> ensureBlockStarted(AppDatabase db, DateTime now) async {
  final active = await (db.select(db.programs)..where((p) => p.isActive.equals(true))).get();
  if (active.isEmpty || await readBlock(db, now) != null) return;
  await db.into(db.blocks).insert(BlocksCompanion.insert(startWeek: plannedWeekKey(now)));
}

/// Le bloc mérité (E06-REQ-76) à la date [now] : le moteur relit le bloc en cours depuis son départ, avec les semaines
/// faites (E06-REQ-33), et ses lignes s'écrivent, redémarrages et deload commencé compris. Seules les semaines depuis ce
/// départ sont lues : le reste de l'historique ne change rien. Une semaine passée avec une séance et sans séances prévues
/// (l'historique de la PWA) reçoit d'abord Ta semaine supposée, comme au calendrier ; une semaine dont une séance est
/// encore en cours n'est jugée qu'une fois la séance finie ou abandonnée. À la bascule, les blocs acquis (PWA, deloads
/// avancés) restent, et le bloc en cours est relu (76.7). À appeler dans une transaction, avant de mesurer les semaines :
/// à l'ouverture, au lancement, à la fin ou à l'abandon d'une séance, et après une correction ou une suppression d'une
/// séance passée (76.8). Pas à l'import ni à la restauration : la base restaurée reste celle de la sauvegarde, et la
/// première ouverture qui suit relit le bloc.
Future<void> settleEarnedBlocks(AppDatabase db, DateTime now) async {
  final blocks = await readTrainingBlocks(db);
  final from = earnedBlockFrom(blocks, now);
  if (from == null) return;
  await assumePlannedWeeks(db, now);
  final (:done, :open) = await _weeksSince(db, from, now);
  for (final b in settleBlocks(blocks, day: now, doneWeeks: done, openWeeks: open)) {
    await db
        .into(db.blocks)
        .insertOnConflictUpdate(
          BlocksCompanion.insert(
            startWeek: plannedWeekKey(b.startWeek),
            deloadWeek: Value(b.deloadWeek == null ? null : plannedWeekKey(b.deloadWeek!)),
          ),
        );
  }
}

/// Depuis la semaine de [from], avant celle de [now] : les lundis des semaines faites (E06-REQ-33), dont les séances
/// prévues (`planned_weeks`) sont toutes faites, une séance faite ayant au moins une série et n'étant pas en cours, et
/// ceux des semaines dont une séance est en cours. Une semaine sans ligne n'est pas faite (AD-19).
Future<({Set<DateTime> done, Set<DateTime> open})> _weeksSince(AppDatabase db, DateTime from, DateTime now) async {
  final first = weekStart(from);
  final planned = {
    for (final w in await (db.select(
      db.plannedWeeks,
    )..where((w) => w.weekStart.isBiggerOrEqualValue(plannedWeekKey(first)))).get())
      DateTime.parse(w.weekStart): w.plannedSessions,
  };
  final hasSets = existsQuery(
    db.select(db.workoutSets).join([
      innerJoin(db.sessionEntries, db.sessionEntries.id.equalsExp(db.workoutSets.entryId), useColumns: false),
    ])..where(db.sessionEntries.sessionId.equalsExp(db.sessions.id)),
  );
  final running = {
    for (final row in await (db.selectOnly(db.activeWorkouts)..addColumns([db.activeWorkouts.sessionId])).get())
      row.read(db.activeWorkouts.sessionId)!,
  };
  final query = db.selectOnly(db.sessions)
    ..addColumns([db.sessions.id, db.sessions.startedAt])
    ..where(db.sessions.startedAt.isBiggerOrEqualValue(first.millisecondsSinceEpoch) & hasSets);
  final sessions = <DateTime>[];
  final open = <DateTime>{};
  for (final row in await query.get()) {
    final at = DateTime.fromMillisecondsSinceEpoch(row.read(db.sessions.startedAt)!);
    running.contains(row.read(db.sessions.id)) ? open.add(weekStart(at)) : sessions.add(at);
  }
  // Une séance en cours sans série encore notée laisse aussi sa semaine ouverte.
  for (final row in await (db.select(db.sessions)..where((s) => s.id.isIn(running))).get()) {
    open.add(weekStart(DateTime.fromMillisecondsSinceEpoch(row.startedAt)));
  }
  return (
    done: {
      for (final w in weekRecords(sessions: sessions, day: now, plannedSessions: planned))
        if (w.isDone && !w.isCurrent) w.monday,
    },
    open: open,
  );
}

/// Un import de la PWA qui reprend ses blocs (E06-REQ-71) : un bloc commence la semaine de [now] si aucun bloc
/// enregistré ne la couvre. La PWA n'enchaînait pas ses blocs (semaines « over ») : les blocs que `blockAt` calcule après
/// un bloc repris ne comptent pas ici, et celui qui commence les coupe (W4). Sans programme actif, rien n'est écrit.
Future<void> ensureImportedBlockStarted(AppDatabase db, DateTime now) async {
  final active = await (db.select(db.programs)..where((p) => p.isActive.equals(true))).get();
  if (active.isEmpty || (await readTrainingBlocks(db)).any((b) => b.covers(now))) return;
  await db
      .into(db.blocks)
      .insert(BlocksCompanion.insert(startWeek: plannedWeekKey(now)), mode: InsertMode.insertOrIgnore);
}

/// Les éléments d'une séance type, dans l'ordre de la séance, avec leurs séries, leurs rounds et leur durée de deload
/// (E06-REQ-05, 06). Une copie : la séance type en base ne change pas. Un réglage absent est d'abord résolu comme la
/// séance le ferait : celui du circuit, puis le défaut du format.
List<TemplateItem> deloadItems(List<TemplateItem> items, Map<String?, Circuit> circuits) {
  final deload = deloadExercises([
    for (final i in items)
      plannedExercise(
        format: i.format,
        sets: i.sets,
        rounds: i.rounds ?? (i.format == ExerciseFormat.amrap ? null : circuits[i.circuitId]?.rounds),
        timeSeconds: i.timeSeconds,
        groupKey: i.groupKey,
      ),
  ]);
  return [
    for (final (index, i) in items.indexed)
      i.copyWith(
        sets: Value(deload[index].sets),
        rounds: Value(deload[index].rounds),
        timeSeconds: Value(deload[index].timeSeconds),
      ),
  ];
}
