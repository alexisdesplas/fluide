// Les mesures écrites des badges (E06-REQ-61, 66 ; AD-18) : le début du décompte, et le maintien de chaque bloc fini.
// Les niveaux eux-mêmes se calculent à la lecture de Progress (AD-15) ; rien ne part du téléphone (INV-5, INV-6).

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import 'block_repository.dart';
import 'progress_repository.dart' show readLiftSets;
import 'settings_repository.dart' show plannedWeekKey;

/// Le décompte des badges commence le lundi de [now], s'il n'a pas commencé (E06-REQ-66.1) : les séances de la semaine
/// de la mise en service comptent, celles d'avant non. Écrit une fois ; un import ne l'efface pas.
Future<void> ensureBadgesStarted(AppDatabase db, DateTime now) => db
    .into(db.badgeSettings)
    .insert(
      BadgeSettingsCompanion.insert(id: const Value(1), sinceWeek: plannedWeekKey(now)),
      mode: InsertMode.insertOrIgnore,
    );

/// Le lundi du début du décompte ; null avant la première ouverture du schéma 16.
Future<DateTime?> readBadgesSince(AppDatabase db) async {
  final row = await db.select(db.badgeSettings).getSingleOrNull();
  return row == null ? null : DateTime.parse(row.sinceWeek);
}

/// Mesure le maintien des blocs finis depuis le début du décompte (E06-REQ-43.16, 43.17, W1) : ceux dont le deload est
/// passé et qui n'ont pas encore de mesure, et ceux qui contiennent un jour de [changed] (une séance corrigée ou
/// supprimée, E06-REQ-43.9), aux statuts d'aujourd'hui. Sans bloc fini à mesurer, seules trois petites tables sont lues.
/// À appeler dans la transaction qui change les séances.
Future<void> recordBlockResults(
  AppDatabase db,
  Catalogue catalogue,
  DateTime now, {
  Iterable<DateTime> changed = const [],
}) async {
  final since = await readBadgesSince(db);
  if (since == null) return;
  final blocks = await readTrainingBlocks(db);
  if (blocks.isEmpty) return;
  final current = weekStart(now);
  final measured = {for (final r in await db.select(db.blockResults).get()) r.startWeek};
  final changedWeeks = {for (final day in changed) weekStart(day)};

  // Les blocs finis : leur deload est une semaine passée, depuis le début du décompte.
  final due = <({DateTime start, DateTime deload})>[];
  for (
    var monday = weekStart(since);
    monday.isBefore(current);
    monday = DateTime(monday.year, monday.month, monday.day + 7)
  ) {
    final position = blockAt(blocks, monday);
    if (position == null || !position.isDeload) continue;
    final key = plannedWeekKey(position.start);
    final isChanged = changedWeeks.any((w) => !w.isBefore(position.start) && !w.isAfter(monday));
    if (!measured.contains(key) || isChanged) due.add((start: position.start, deload: monday));
  }
  if (due.isEmpty) return;

  final maintained = {
    for (final m in await db.select(db.muscleSettings).get())
      if (m.status == MuscleStatus.maintain) m.muscle,
  };
  final exerciseIds = {
    for (final e in catalogue.exercises)
      if (maintained.contains(e.muscle)) e.id,
  };
  final sets = exerciseIds.isEmpty
      ? const <String, List<LiftSet>>{}
      : (await readLiftSets(db, catalogue, exerciseIds: exerciseIds)).sets;
  for (final block in due) {
    await db
        .into(db.blockResults)
        .insertOnConflictUpdate(
          BlockResultsCompanion.insert(
            startWeek: plannedWeekKey(block.start),
            isMaintainHeld: Value(isMaintainHeld(sets, start: block.start, deloadWeek: block.deload)),
            measuredAt: now.millisecondsSinceEpoch,
          ),
        );
  }
}
