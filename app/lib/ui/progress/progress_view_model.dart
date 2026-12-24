// Progress, son calendrier et ses écrans d'exercice (E06, stories 2 et 6) : la même lecture, relue à chaque changement
// de la base tant que l'écran se voit. Caché, il ne lit rien : pendant une séance, chaque série notée relirait tout
// l'historique.

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/progress_overview.dart';
import '../../data/repositories/block_repository.dart';
import '../../data/repositories/explanation_repository.dart';
import '../../data/repositories/progress_repository.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';
import '../home/block_controller.dart';

class ProgressViewModel extends ChangeNotifier implements BlockController {
  ProgressViewModel({
    required this._progressRepository,
    required BlockRepository blockRepository,
    required this._explanationRepository,
  }) {
    advanceDeload = Command0(blockRepository.advanceDeload);
  }

  final ProgressRepository _progressRepository;
  final ExplanationRepository _explanationRepository;
  bool _isHistoryInRead = false;
  StreamSubscription<Result<ProgressOverview>>? _subscription;
  bool _disposed = false;
  Result<ProgressOverview>? _result;

  void _show(Result<ProgressOverview> result) {
    if (_disposed) return;
    _result = result;
    // Le bandeau lu est relu sans historique à montrer : un nouvel import pourra le remettre.
    if (result case Ok(value: ProgressOverview(importedHistory: null))) _isHistoryInRead = false;
    notifyListeners();
  }

  /// L'écran se montre ou se cache. Au retour, tout est relu ; l'ancienne lecture reste affichée en attendant.
  void setVisible(bool isVisible) {
    if (isVisible == (_subscription != null)) return;
    if (isVisible) {
      _subscription = _progressRepository.watch().listen(_show);
    } else {
      _subscription!.cancel();
      _subscription = null;
    }
  }

  bool get loading => _result == null;
  bool get failed => _result is Error;

  /// null pendant la première lecture, ou si elle a échoué.
  ProgressOverview? get overview => switch (_result) {
    Ok(:final value) => value,
    _ => null,
  };

  /// L'historique repris de la PWA, tant que « Your history is in » n'est pas lu (E06-REQ-32.7).
  ImportedHistory? get importedHistory => _isHistoryInRead ? null : overview?.importedHistory;

  /// « Got it » : le bandeau disparaît aussitôt, puis pour de bon (E06-REQ-32.11). L'écriture ratée, il reviendra à la
  /// prochaine ouverture.
  Future<void> dismissHistoryIn() async {
    _isHistoryInRead = true;
    notifyListeners();
    await _explanationRepository.markSeen(Explanation.historyIn);
  }

  /// Les records d'un exercice à sa clé retenue (E06-REQ-60), lus à l'ouverture de son écran.
  Future<Result<LiftRecords?>> readRecords(String exerciseId, LiftKey key) =>
      _progressRepository.readRecords(exerciseId, key);

  /// Relit tout à la date du moment : « Try again », ou l'app qui revient au premier plan un autre jour.
  /// Caché, rien n'est lu : il le sera en se montrant.
  Future<void> refresh() async {
    if (_subscription != null) _show(await _progressRepository.load());
  }

  @override
  BlockPosition? get block => overview?.week.block;

  @override
  bool get isWeekFinished => overview?.week.isWeekOver ?? false;

  @override
  int get doneSessions => overview?.week.doneSessions ?? 0;

  @override
  late final Command0<void> advanceDeload;

  /// Seul Aujourd'hui ouvre le bilan de lui-même, et il relit la base avant.
  @override
  void reviewOpened() {}

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
