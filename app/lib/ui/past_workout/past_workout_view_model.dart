// Une séance passée (E06, story 7) : la séance rouverte depuis le calendrier (16.2), la suppression après confirmation
// (16.4), et la série en cours de correction (16.3). La séance est relue à chaque changement de la base (AD-1) : une
// correction enregistrée se voit aussitôt sur l'écran de la séance. Tout est local (INV-5, INV-6).

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/past_workout.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/workout_repository.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';
import '../workout/workout_view_model.dart' show rpeChoices;

/// Les efforts proposés à la correction, dans l'ordre des − et + : aucun, puis 7 à 10 (E02-REQ-22).
const List<double?> effortSteps = [null, 7, 8, 9, 10];

class PastWorkoutViewModel extends ChangeNotifier {
  PastWorkoutViewModel({required this.sessionId, this.setId, required WorkoutRepository workoutRepository})
    : _repository = workoutRepository {
    delete = Command0(() => _repository.deletePastWorkout(sessionId));
    save = Command0(_save);
    _subscription = _repository.watchPastWorkout(sessionId).listen(_show);
  }

  final String sessionId;

  /// La série à corriger (16.3) ; null sur l'écran de la séance.
  final String? setId;
  final WorkoutRepository _repository;
  late final StreamSubscription<Result<PastWorkout?>> _subscription;
  Result<PastWorkout?>? _result;
  bool _disposed = false;

  /// Supprime la séance (E06-REQ-42.2).
  late final Command0<void> delete;

  /// Enregistre la série corrigée (E06-REQ-41.2).
  late final Command0<void> save;

  void _show(Result<PastWorkout?> result) {
    if (_disposed) return;
    _result = result;
    if (_draft == null && setId != null) {
      if (workout?.setOf(setId!) case final found?) {
        _draft = (weightKg: found.set.weightKg, reps: found.set.reps, rpe: found.set.rpe);
      }
    }
    notifyListeners();
  }

  bool get loading => _result == null;
  bool get failed => _result is Error;

  /// La séance n'existe plus : supprimée, ou jamais faite (E06-REQ-40.1, erreur « séance disparue »).
  bool get isGone => switch (_result) {
    Ok(value: null) => true,
    _ => false,
  };

  PastWorkout? get workout => switch (_result) {
    Ok(:final value) => value,
    _ => null,
  };

  /// Relit la séance : « Try again ».
  Future<void> retry() async => _show(await _repository.readPastWorkout(sessionId));

  // ——— La série à corriger (16.3)

  ({double weightKg, int reps, double? rpe})? _draft;

  /// La série corrigée, son exercice et son numéro ; null si elle n'est plus dans la séance.
  ({WorkoutEntry entry, NotedSet set, int number})? get editing => setId == null ? null : workout?.setOf(setId!);

  /// Charge, reps et effort tels qu'ils seront enregistrés ; null tant que la série n'est pas lue.
  ({double weightKg, int reps, double? rpe})? get draft => _draft;

  /// Un champ tapé vide, illisible ou sous le minimum : Save attend une valeur lisible, ou un − ou un +.
  bool get isWeightValid => _isWeightValid;
  bool get isRepsValid => _isRepsValid;
  bool _isWeightValid = true, _isRepsValid = true;

  /// La série peut s'enregistrer : lue, et chaque champ lisible.
  bool get canSave => _draft != null && _isWeightValid && _isRepsValid;

  void _setValid({bool? weight, bool? reps}) {
    if ((weight ?? _isWeightValid) == _isWeightValid && (reps ?? _isRepsValid) == _isRepsValid) return;
    _isWeightValid = weight ?? _isWeightValid;
    _isRepsValid = reps ?? _isRepsValid;
    notifyListeners();
  }

  void _change({double? weightKg, int? reps, double? Function()? rpe}) {
    final draft = _draft;
    if (draft == null) return;
    _draft = (weightKg: weightKg ?? draft.weightKg, reps: reps ?? draft.reps, rpe: rpe == null ? draft.rpe : rpe());
    notifyListeners();
  }

  /// Le pas de charge au-dessus ou en dessous, sur le matériel copié dans la séance (E06-REQ-41.3).
  void heavier() {
    _setValid(weight: true);
    if ((editing?.entry, _draft) case (final entry?, final draft?)) {
      _change(weightKg: nextWeight(entry.equipment, draft.weightKg, stack: entry.stack));
    }
  }

  void lighter() {
    _setValid(weight: true);
    if ((editing?.entry, _draft) case (final entry?, final draft?)) {
      _change(weightKg: previousWeight(entry.equipment, draft.weightKg, stack: entry.stack));
    }
  }

  /// La charge tapée au clavier, dans l'unité du matériel : lbs pour les machines et les poulies, stockée en kg
  /// (E06-REQ-41.3). Vide, illisible ou négative : la charge ne change pas et Save attend.
  void typeWeight(String text) {
    final entry = editing?.entry;
    final value = double.tryParse(text.trim().replaceAll(',', '.'));
    if (entry == null) return;
    _setValid(weight: value != null && value >= 0);
    if (value == null || value < 0) return;
    final kg = entry.equipment.readsInLbs ? lbsToKg(value) : (value * 100).round() / 100;
    if (kg != _draft?.weightKg) _change(weightKg: kg);
  }

  void moreReps() {
    _setValid(reps: true);
    _change(reps: (_draft?.reps ?? 0) + 1);
  }

  /// Une rep de moins, jamais sous 1.
  void fewerReps() {
    _setValid(reps: true);
    final reps = _draft?.reps;
    if (reps != null && reps > 1) _change(reps: reps - 1);
  }

  /// Les reps tapées au clavier ; vides, illisibles ou sous 1 : les reps ne changent pas et Save attend.
  void typeReps(String text) {
    final value = int.tryParse(text.trim());
    _setValid(reps: value != null && value >= 1);
    if (value == null || value < 1) return;
    if (value != _draft?.reps) _change(reps: value);
  }

  /// L'effort suivant ou précédent parmi aucun, 7, 8, 9, 10 ; un effort noté entre deux (8,5) passe au voisin.
  void moreEffort() {
    final rpe = _draft?.rpe;
    final next = rpe == null
        ? rpeChoices.first.toDouble()
        : effortSteps.whereType<double>().where((r) => r > rpe).firstOrNull;
    if (next != null) _change(rpe: () => next);
  }

  void lessEffort() {
    final rpe = _draft?.rpe;
    if (rpe == null) return;
    final lower = effortSteps.whereType<double>().where((r) => r < rpe).lastOrNull;
    _change(rpe: () => lower);
  }

  Future<Result<void>> _save() async {
    final draft = _draft, setId = this.setId;
    if (draft == null || setId == null) return const Result.error(WorkoutException(WorkoutFailure.setNotFound));
    if (!canSave) return Result.error(StateError('a field is not readable'));
    return _repository.correctPastSet(setId, weightKg: draft.weightKg, reps: draft.reps, rpe: draft.rpe);
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    delete.dispose();
    save.dispose();
    super.dispose();
  }
}
