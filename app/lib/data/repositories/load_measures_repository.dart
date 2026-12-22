// Mesures de la progression (E03-REQ-20 à 22 ; OKR-4, OKR-5), lues sur les séries déjà stockées des séances
// terminées, sans nouvelle donnée ni réseau (INV-5, INV-6). Les règles vivent dans le moteur (AD-3) ; l'écran qui les
// montre viendra avec E06.
//
// - Charge proposée d'une série : la charge prévue de son entrée (`planned_weight_kg`), celle que la fin de séance a
//   écrite dans la séance type ou celle du remplaçant. Une séance importée n'en a pas : hors du taux.
// - Semaine d'une série : celle du début de sa séance, heure locale (AD-5).

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart' hide weightAcceptance;
import 'package:fluide_engine/fluide_engine.dart' as engine show weightAcceptance;

import '../../utils/result.dart';
import '../database/app_database.dart';

/// Du début de [from] à [to], exclu : les séances commencées entre les deux.
typedef MeasureWindow = ({DateTime from, DateTime to});

class LoadMeasuresRepository {
  LoadMeasuresRepository(this._db);
  final AppDatabase _db;

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Séries des séances terminées, avec leur entrée et leur séance, dans l'ordre des séances.
  Future<List<({WorkoutSet set, SessionEntry entry, Session session})>> _finishedSets({
    String? exerciseId,
    MeasureWindow? window,
  }) async {
    final query = _db.select(_db.workoutSets).join([
      innerJoin(_db.sessionEntries, _db.sessionEntries.id.equalsExp(_db.workoutSets.entryId)),
      innerJoin(_db.sessions, _db.sessions.id.equalsExp(_db.sessionEntries.sessionId)),
    ]);
    var where = _db.sessions.endedAt.isNotNull();
    if (exerciseId != null) where = where & _db.sessionEntries.exerciseId.equals(exerciseId);
    if (window != null) {
      where =
          where &
          _db.sessions.startedAt.isBiggerOrEqualValue(window.from.millisecondsSinceEpoch) &
          _db.sessions.startedAt.isSmallerThanValue(window.to.millisecondsSinceEpoch);
    }
    query
      ..where(where)
      ..orderBy([
        OrderingTerm(expression: _db.sessions.startedAt),
        OrderingTerm(expression: _db.sessionEntries.position),
        OrderingTerm(expression: _db.workoutSets.position),
      ]);
    return [
      for (final row in await query.get())
        (
          set: row.readTable(_db.workoutSets),
          entry: row.readTable(_db.sessionEntries),
          session: row.readTable(_db.sessions),
        ),
    ];
  }

  /// Un exercice fait en séries, hors tempo lent : ni circuit ni format chronométré.
  static bool _isSeries(SessionEntry e) => e.exerciseId != null && e.format == ExerciseFormat.series && !e.isTempo;

  static DatedSet _dated(({WorkoutSet set, SessionEntry entry, Session session}) row) => DatedSet(
    performedAt: DateTime.fromMillisecondsSinceEpoch(row.session.startedAt),
    set: DoneSet(weightKg: row.set.weightKg, reps: row.set.reps, pulleyRatio: row.set.pulleyRatio, rpe: row.set.rpe),
  );

  /// Charges proposées acceptées telles quelles, sur toutes les séances terminées (E03-REQ-20, OKR-5), ou celles de
  /// [window].
  Future<Result<WeightAcceptance>> weightAcceptance({MeasureWindow? window}) => _guard(() async {
    final rows = await _finishedSets(window: window);
    return engine.weightAcceptance([
      for (final r in rows)
        if (_isSeries(r.entry)) (proposedKg: r.entry.plannedWeightKg, doneKg: r.set.weightKg),
    ]);
  });

  /// Meilleure série de l'exercice [exerciseId] pour chaque semaine (lundi 00:00 local) : la charge réelle la plus
  /// lourde, puis le plus de reps (E03-REQ-21, OKR-4).
  Future<Result<Map<DateTime, DatedSet>>> bestByWeek(String exerciseId) => _guard(() async {
    final rows = await _finishedSets(exerciseId: exerciseId);
    return bestSetByWeek([
      for (final r in rows)
        if (_isSeries(r.entry)) _dated(r),
    ]);
  });

  /// Séries notées RPE 10 de chaque semaine où une série a été notée (E03-REQ-22, garde-fou Pas de forçage), ou des
  /// seules semaines de [window].
  Future<Result<Map<DateTime, int>>> rpe10ByWeek({MeasureWindow? window}) => _guard(() async {
    final rows = await _finishedSets(window: window);
    return rpe10SetsByWeek([for (final r in rows) _dated(r)]);
  });
}
