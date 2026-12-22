// Le bilan de bloc et ses ajustements (E06, story 3) : un seul ViewModel pour les deux écrans. Les choix restent à
// l'écran jusqu'à « Done », qui les enregistre tous ou aucun (E06-REQ-27).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/block_review.dart';
import '../../data/repositories/block_review_repository.dart';
import '../../data/repositories/explanation_repository.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

class BlockReviewViewModel extends ChangeNotifier {
  BlockReviewViewModel({required this._blockReviewRepository, required this._explanationRepository}) {
    load = Command0(_load)..addListener(_notify);
    save = Command0(_save)..addListener(_notify);
    load.execute();
  }

  final BlockReviewRepository _blockReviewRepository;
  final ExplanationRepository _explanationRepository;
  bool _disposed = false;
  BlockReview? _review;
  bool _isOver = false;
  bool? _isExplained;
  BlockReview? _shown;
  Map<Muscle, bool> _choices = const {};

  /// Lit le bilan ; au retour dans l'app, le relit à la date du moment, sans perdre les choix.
  late final Command0<void> load;

  /// « Done » : enregistre toutes les décisions.
  late final Command0<void> save;

  /// null : pas encore lu, ou illisible.
  BlockReview? get review => _review;

  /// Rien à montrer : la lecture a échoué. Un bilan déjà lu reste affiché si la relecture échoue.
  bool get failed => _review == null && load.error;

  /// Le deload est fini : le bilan se ferme.
  bool get isOver => _isOver;

  /// La phrase sur le rôle du bilan, au premier seulement (E06-REQ-29).
  bool get showExplanation => _isExplained == false;

  /// Les ajustements encore à décider.
  int get remaining => (_review?.adjustments ?? const []).where((a) => !_choices.containsKey(a.muscle)).length;

  /// true accepté, false refusé, null à décider.
  bool? choiceOf(Muscle muscle) => _choices[muscle];

  void accept(Muscle muscle) => _choose(muscle, true);
  void decline(Muscle muscle) => _choose(muscle, false);

  /// « Change » : remet l'ajustement à décider.
  void change(Muscle muscle) => _choose(muscle, null);

  void _choose(Muscle muscle, bool? isAccepted) {
    if (save.running) return;
    _choices = {
      for (final MapEntry(:key, :value) in _choices.entries)
        if (key != muscle) key: value,
      muscle: ?isAccepted,
    };
    // Le message d'un enregistrement raté ne parle plus de ces choix.
    save.clearResult();
  }

  /// Le contenu vient de s'afficher, à l'ouverture ou après une relecture : le bilan ne s'ouvrira plus seul, les choix
  /// qu'il ne propose plus s'effacent, et la phrase est vue. Un échec ici ne gêne pas l'écran.
  Future<void> contentShown() async {
    final review = _review;
    if (review == null || identical(review, _shown)) return;
    _shown = review;
    await _blockReviewRepository.markOpened(review);
    if (showExplanation) await _explanationRepository.markSeen(Explanation.blockReview);
  }

  Future<Result<void>> _load() async {
    // Illisible : la phrase n'est pas montrée.
    if (_isExplained == null) {
      final seen = await _explanationRepository.isSeen(Explanation.blockReview);
      _isExplained = seen is Ok<bool> ? seen.value : true;
    }
    switch (await _blockReviewRepository.load()) {
      case Ok(value: final review?):
        _choices = _choicesFor(review);
        _review = review;
        return const Result.ok(null);
      case Ok():
        _isOver = true;
        return const Result.ok(null);
      case Error(:final error):
        return Result.error(error);
    }
  }

  /// Les choix à l'écran, « Change » compris, tant que la proposition est la même ; sinon ceux enregistrés.
  Map<Muscle, bool> _choicesFor(BlockReview review) {
    final shown = {for (final a in _review?.adjustments ?? const <ProposedAdjustment>[]) a.muscle: a};
    return {
      for (final a in review.adjustments)
        a.muscle: ?(shown[a.muscle]?.isSameAs(a) ?? false) ? _choices[a.muscle] : a.isAccepted,
    };
  }

  Future<Result<void>> _save() => _blockReviewRepository.saveDecisions(_review!, Map.of(_choices));

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
