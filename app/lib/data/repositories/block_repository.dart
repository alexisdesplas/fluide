// Les blocs (propriétaire : E06) : 4 semaines, puis un deload. Les règles sont dans le moteur (`blockAt`,
// `deloadExercises`) ; ici, le départ d'un bloc, le deload avancé, et les exercices d'une séance type vus en deload.

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/program_overview.dart' show plannedExercise;
import 'block_review_repository.dart';
import 'settings_repository.dart';
import 'week_repository.dart';

class BlockRepository {
  BlockRepository(this._db, this._catalogue, {Now? now}) : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final Catalogue _catalogue;
  final Now _now;

  /// À chaque ouverture, avant les mesures de la semaine : une base d'avant les blocs reçoit le sien, et les ajustements
  /// acceptés au dernier bilan entrent dans les séances types s'ils sont dus (E06-REQ-28).
  Future<Result<void>> ensureStarted() async {
    try {
      await _db.transaction(() async {
        final now = _now();
        await ensureBlockStarted(_db, now);
        await applyDueAdjustments(_db, _catalogue, now);
      });
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Fait de la semaine en cours le deload du bloc (E06-REQ-30) ; un nouveau bloc commence le lundi suivant. Les cibles
  /// changent, la mesure de la semaine suit, dans la même transaction ; les séances faites ou en cours ne changent pas.
  /// Déjà en deload : rien n'est écrit.
  Future<Result<void>> advanceDeload() async {
    try {
      await _db.transaction(() async {
        final now = _now();
        final block = await readBlock(_db, now);
        if (block == null) throw StateError('aucun bloc commencé');
        if (block.isDeload) return;
        // Un bloc qui n'était que calculé est enregistré à son début.
        await _db
            .into(_db.blocks)
            .insertOnConflictUpdate(
              BlocksCompanion.insert(
                startWeek: plannedWeekKey(block.start),
                deloadWeek: Value(plannedWeekKey(block.monday)),
              ),
            );
        await recordWeekMeasure(_db, _catalogue, now);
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
