// Phrases d'explication montrées la première fois seulement (E04-REQ-20.1), ou une fois par semaine (E04-REQ-17.3). Ce
// qui a été vu part dans la sauvegarde.

import 'package:drift/drift.dart';

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../database/app_database.dart';
import 'settings_repository.dart' show plannedWeekKey;

/// Une explication à ne montrer qu'une fois, et sa clé en base.
enum Explanation {
  /// Comment la séance du jour est choisie.
  sessionProposal('session_proposal'),

  /// Pourquoi la séance change au lieu du jour, et que la séance type reste la même (E05-REQ-24.1).
  placeAdaptation('place_adaptation'),

  /// La semaine ne peut plus être complète : une fois par semaine, sous la clé `week_incomplete:<lundi>`.
  weekIncomplete('week_incomplete'),

  /// À quoi sert le bilan de bloc (E06-REQ-29).
  blockReview('block_review'),

  /// Le bandeau « Your history is in » de Progress, après un import de la PWA (E06-REQ-32.7, 32.11). Chaque import,
  /// neuf ou complété, l'efface : le bandeau revient.
  historyIn('history_in');

  const Explanation(this.key);
  final String key;
}

class ExplanationRepository {
  ExplanationRepository(this._db, {Now? now}) : _now = now ?? DateTime.now;
  final AppDatabase _db;
  final Now _now;

  Future<Result<bool>> isSeen(Explanation explanation) => _isSeen(explanation.key);

  /// Marquée vue ; déjà vue, elle garde sa première date.
  Future<Result<void>> markSeen(Explanation explanation) => _markSeen(explanation.key);

  /// Vue dans la semaine d'aujourd'hui (AD-5).
  Future<Result<bool>> isSeenThisWeek(Explanation explanation) => _isSeen(_weekKey(explanation));

  /// Marquée vue pour la semaine d'aujourd'hui ; la semaine suivante, elle peut revenir.
  Future<Result<void>> markSeenThisWeek(Explanation explanation) => _markSeen(_weekKey(explanation));

  String _weekKey(Explanation explanation) => '${explanation.key}:${plannedWeekKey(_now())}';

  Future<Result<bool>> _isSeen(String key) async {
    try {
      final row = await (_db.select(_db.seenExplanations)..where((e) => e.key.equals(key))).getSingleOrNull();
      return Result.ok(row != null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  Future<Result<void>> _markSeen(String key) async {
    try {
      await _db
          .into(_db.seenExplanations)
          .insert(
            SeenExplanationsCompanion.insert(key: key, seenAt: _now().millisecondsSinceEpoch),
            mode: InsertMode.insertOrIgnore,
          );
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }
}
