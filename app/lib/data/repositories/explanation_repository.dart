// Phrases d'explication montrées la première fois seulement (E04-REQ-20.1). Ce qui a été vu part dans la sauvegarde.

import 'package:drift/drift.dart';

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../database/app_database.dart';

/// Une explication à ne montrer qu'une fois, et sa clé en base.
enum Explanation {
  /// Comment la séance du jour est choisie.
  sessionProposal('session_proposal'),

  /// Pourquoi la séance change au lieu du jour, et que la séance type reste la même (E05-REQ-24.1).
  placeAdaptation('place_adaptation');

  const Explanation(this.key);
  final String key;
}

class ExplanationRepository {
  ExplanationRepository(this._db, {Now? now}) : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final Now _now;

  Future<Result<bool>> isSeen(Explanation explanation) async {
    try {
      final row = await (_db.select(
        _db.seenExplanations,
      )..where((e) => e.key.equals(explanation.key))).getSingleOrNull();
      return Result.ok(row != null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Marquée vue ; déjà vue, elle garde sa première date.
  Future<Result<void>> markSeen(Explanation explanation) async {
    try {
      await _db
          .into(_db.seenExplanations)
          .insert(
            SeenExplanationsCompanion.insert(key: explanation.key, seenAt: _now().millisecondsSinceEpoch),
            mode: InsertMode.insertOrIgnore,
          );
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }
}
