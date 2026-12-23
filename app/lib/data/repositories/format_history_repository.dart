// Ce que la variété du lancement doit savoir (E07-REQ-24.1) : depuis quand l'historique existe, et le dernier jour où
// chaque format a été fait. Séances reprises de la PWA comprises ; n'écrit rien.

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../database/app_database.dart';

class FormatHistory {
  const FormatHistory({required this.today, this.firstSession, this.lastDone = const {}});

  /// Le jour du calcul.
  final DateTime today;

  /// Début de la première séance faite ; null : aucune.
  final DateTime? firstSession;

  /// Début de la dernière séance faite où chaque format a une série notée ; absent : jamais fait.
  final Map<TrainingFormat, DateTime> lastDone;
}

class FormatHistoryRepository {
  FormatHistoryRepository(this._db, {Now? now}) : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final Now _now;

  /// Une séance faite, comme pour la semaine : pas celle en cours, et au moins une série notée. Un superset compte quand
  /// deux exercices en séries du même groupe ont une série notée dans la même séance.
  Future<Result<FormatHistory>> load() async {
    try {
      final entries = _db.sessionEntries, sessions = _db.sessions;
      final running = _db.selectOnly(_db.activeWorkouts)..addColumns([_db.activeWorkouts.sessionId]);
      final rows =
          await (_db.selectOnly(entries, distinct: true)
                ..addColumns([entries.id, entries.sessionId, entries.format, entries.groupKey, sessions.startedAt])
                ..join([
                  innerJoin(sessions, sessions.id.equalsExp(entries.sessionId), useColumns: false),
                  innerJoin(_db.workoutSets, _db.workoutSets.entryId.equalsExp(entries.id), useColumns: false),
                ])
                ..where(sessions.id.isNotInQuery(running)))
              .get();
      DateTime? first;
      final last = <TrainingFormat, DateTime>{};
      void done(TrainingFormat format, DateTime at) {
        if (last[format] == null || last[format]!.isBefore(at)) last[format] = at;
      }

      final groups = <(String, String), int>{};
      for (final row in rows) {
        final at = DateTime.fromMillisecondsSinceEpoch(row.read(sessions.startedAt)!);
        if (first == null || at.isBefore(first)) first = at;
        final format = entries.format.converter.fromSql(row.read(entries.format)!);
        switch (format) {
          case ExerciseFormat.emom:
            done(TrainingFormat.emom, at);
          case ExerciseFormat.tabata:
            done(TrainingFormat.tabata, at);
          case ExerciseFormat.amrap:
            done(TrainingFormat.amrap, at);
          case ExerciseFormat.series:
            final key = row.read(entries.groupKey);
            if (key == null) break;
            final group = (row.read(entries.sessionId)!, key);
            groups[group] = (groups[group] ?? 0) + 1;
            if (groups[group] == 2) done(TrainingFormat.superset, at);
        }
      }
      return Result.ok(FormatHistory(today: _now(), firstSession: first, lastDone: last));
    } on Object catch (e) {
      return Result.error(e);
    }
  }
}
