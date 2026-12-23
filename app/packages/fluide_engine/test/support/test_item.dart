// Un exercice de séance type pour les tests de l'adaptation et du bilan de bloc.

import 'package:fluide_engine/fluide_engine.dart';

class TestItem implements AdaptableItem {
  const TestItem(
    this.id,
    this.muscle,
    this.sets, {
    this.format = ExerciseFormat.series,
    this.restSeconds = 90,
    this.groupKey,
    this.isCircuit = false,
    this.isFocus = false,
    this.isDiscarded = false,
    this.rounds,
    this.everySeconds,
    this.workSeconds,
    this.offSeconds,
    this._exerciseId,
  });

  @override
  final String id;
  final String? _exerciseId;
  @override
  String? get exerciseId => isCircuit ? null : _exerciseId ?? id;
  @override
  final Muscle? muscle;
  @override
  final int sets;
  @override
  final ExerciseFormat format;
  @override
  final int restSeconds;
  @override
  final String? groupKey;
  @override
  final bool isCircuit;
  @override
  final bool isFocus;
  @override
  final bool isDiscarded;
  @override
  final int? rounds;
  @override
  final int? everySeconds;
  @override
  final int? workSeconds;
  @override
  final int? offSeconds;
  @override
  int? get timeSeconds => null;
  @override
  int get volumeSets => rounds ?? sets;
}
