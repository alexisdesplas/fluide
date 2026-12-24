// Vue en lecture du programme en cours : ses séances types et la charge de référence de chaque exercice.

import 'package:fluide_engine/fluide_engine.dart';

import 'workout.dart' show defaultPlannedSets, defaultRestSeconds;

class ProgramOverview {
  const ProgramOverview({required this.name, required this.templates, required this.otherProgramCount});

  final String name;
  final List<TemplateOverview> templates;

  /// Programmes enregistrés en plus de celui-ci.
  final int otherProgramCount;

  /// Ce qu'un nouveau programme, tout en séries, retirerait de celui-ci (E01-REQ-14.15), dans l'ordre de
  /// [RetiredFormat]. Un circuit chronométré compte pour le circuit et pour son format.
  List<RetiredFormat> get retiredFormats {
    final items = [for (final t in templates) ...t.items];
    bool has(ExerciseFormat format) => items.any((i) => i.format == format);
    return [
      if (templates.any((t) => t.hasSuperset)) RetiredFormat.superset,
      if (has(ExerciseFormat.emom)) RetiredFormat.emom,
      if (has(ExerciseFormat.tabata)) RetiredFormat.tabata,
      if (has(ExerciseFormat.amrap)) RetiredFormat.amrap,
      if (items.any((i) => i.isCircuit)) RetiredFormat.circuit,
    ];
  }
}

/// Ce que la regénération ne garde pas.
enum RetiredFormat { superset, emom, tabata, amrap, circuit }

class TemplateOverview {
  const TemplateOverview({required this.id, required this.name, required this.weekdays, required this.items});

  final String id;
  final String name;

  /// Jours de la semaine type (0 = lundi) où tombe cette séance.
  final List<int> weekdays;
  final List<TemplateItemOverview> items;

  /// Au moins deux exercices en séries liés, selon la règle du moteur (E07-REQ-15).
  bool get hasSuperset => [for (final (index, _) in items.indexed) index].any((i) => supersetAt(i) != null);

  /// Les exercices du superset de l'exercice [index], selon la règle du moteur (E07-REQ-15) ; null hors superset.
  List<int>? supersetAt(int index) => supersetMembers([
    for (final i in items)
      SupersetSlot(groupKey: i.groupKey, isTimed: i.isCircuit || i.format != ExerciseFormat.series),
  ], index);

  /// La même séance avec d'autres séries pour les lignes de [setsById] (E06-REQ-25).
  TemplateOverview withSets(Map<String, int> setsById) => TemplateOverview(
    id: id,
    name: name,
    weekdays: weekdays,
    items: [
      for (final i in items)
        if (setsById[i.id] case final sets?) i.withSets(sets) else i,
    ],
  );

  /// La séance telle que son lancement la copierait pendant un deload (E06-REQ-04, 05).
  TemplateOverview inDeload() {
    final deload = deloadExercises([
      for (final i in items)
        plannedExercise(
          format: i.format,
          sets: i.sets,
          rounds: i.rounds,
          timeSeconds: i.timeSeconds,
          groupKey: i.groupKey,
        ),
    ]);
    return TemplateOverview(
      id: id,
      name: name,
      weekdays: weekdays,
      items: [for (final (index, i) in items.indexed) i._withVolume(deload[index])],
    );
  }

  /// Séries prévues de la séance : les séries, ou les rounds d'un EMOM ou d'un Tabata (E02-REQ-48).
  int get plannedSets => items.fold(0, (sum, i) => sum + i.plannedSets);

  /// Séries que compte le volume (AD-4) : 3 rounds d'EMOM font une série, 80 s d'effort de Tabata aussi. C'est ce que
  /// compare un format proposé, à séries égales (E07-REQ-25.1).
  int get volumeSets =>
      items.fold(0, (sum, i) => sum + countedSets(i.format, i.plannedSets, workSeconds: i.workSeconds));

  /// Durée estimée en minutes, comme pour un programme proposé, formats compris (E02-REQ-48).
  int get estimatedMinutes => estimateMinutes([for (final i in items) _EstimatedTemplateItem(i)]);

  /// La même séance avec d'autres exercices : la copie du jour, jamais enregistrée (INV-2).
  TemplateOverview withItems(List<TemplateItemOverview> items) =>
      TemplateOverview(id: id, name: name, weekdays: weekdays, items: items);
}

class TemplateItemOverview {
  const TemplateItemOverview({
    this.id,
    this.exerciseId,
    required this.name,
    required this.equipment,
    required this.format,
    required this.isCircuit,
    this.muscle,
    this.sets,
    this.repsMin,
    this.repsMax,
    this.referenceReps,
    this.referenceWeightKg,
    this.pulleyRatio,
    this.groupKey,
    this.rounds,
    this.everySeconds,
    this.workSeconds,
    this.offSeconds,
    this.timeSeconds,
    this.restSeconds,
    this.isFocus = false,
    this.isDiscarded = false,
    this.isTempo = false,
  });

  /// Ligne de la séance type en base ; null dans l'aperçu d'un programme proposé.
  final String? id;

  /// Exercice du catalogue (AD-9) ; null pour un circuit et dans l'aperçu d'un programme proposé.
  final String? exerciseId;

  /// Nom affiché : fiche du catalogue, ou nom du circuit.
  final String name;
  final Equipment equipment;
  final ExerciseFormat format;
  final bool isCircuit;

  /// Muscle de l'exercice dans le catalogue, ou celui du circuit ; null pour un exercice inconnu.
  final Muscle? muscle;
  final int? sets;
  final int? repsMin;
  final int? repsMax;

  /// Reps visées la prochaine fois ; pour un EMOM ou un Tabata, elles montent d'une par round (E07-REQ-19).
  final int? referenceReps;

  /// Charge affichée en kg (valeur de la pile pour une poulie).
  final double? referenceWeightKg;
  final double? pulleyRatio;
  final String? groupKey;
  final int? rounds;
  final int? everySeconds;
  final int? workSeconds;
  final int? offSeconds;
  final int? timeSeconds;

  /// Repos après chaque série, ou après le format ; null : la séance type n'en dit rien.
  final int? restSeconds;

  /// Mouvement à faire progresser (E03-REQ-16).
  final bool isFocus;

  /// Écarté par l'utilisateur : en douleur, ou absent de la salle.
  final bool isDiscarded;

  /// En tempo lent au lieu du jour (E05-REQ-10) : la copie du jour seulement, jamais une séance type.
  final bool isTempo;

  /// La même ligne avec [sets] séries (E04-REQ-08) ; [isAdded] : prise dans une autre séance type, hors de son superset.
  TemplateItemOverview withSets(int sets, {bool isAdded = false}) =>
      _copy(sets: sets, rounds: rounds, timeSeconds: timeSeconds, groupKey: isAdded ? null : groupKey);

  /// La même ligne, à qui l'adaptation à la semaine n'ajoute rien : le lieu du jour ne permet pas de la faire.
  TemplateItemOverview withoutMoreSets() =>
      _copy(sets: sets, rounds: rounds, timeSeconds: timeSeconds, groupKey: groupKey, isDiscarded: true);

  /// Vue par l'adaptation à la semaine ; pour une ligne enregistrée en base seulement ([id]).
  AdaptableItem get adaptable => _EstimatedTemplateItem(this);

  /// Vue par la proposition de format (E07, story 4) ; pour une ligne enregistrée en base seulement ([id]). [isAdded] :
  /// prise dans une autre séance type par la semaine ; [isChanged] : ses séries changées par la semaine.
  FormatItem formattable({bool isAdded = false, bool isChanged = false}) =>
      _FormatTemplateItem(this, isAdded: isAdded, isChanged: isChanged);

  /// La même ligne dans le format proposé (E07-REQ-27.1) : en EMOM ou en Tabata, ses rounds, son chrono et ses reps par
  /// round, sans séries ni reps visées de séries ; en superset ou en circuit AMRAP, son groupe, et les tours visés d'un
  /// AMRAP de la maison. Séries, charge et repos ne changent pas. L'exercice qui prend sa place
  /// ([FormattedItem.exerciseId], un burpee à la maison) se pose avec [withExercise].
  TemplateItemOverview withFormat(FormattedItem change) {
    final timed = change.isTimed;
    return TemplateItemOverview(
      id: id,
      exerciseId: exerciseId,
      name: name,
      equipment: equipment,
      format: change.format,
      isCircuit: isCircuit,
      sets: timed ? null : sets,
      repsMin: change.reps ?? repsMin,
      repsMax: change.reps ?? repsMax,
      referenceReps: timed ? null : referenceReps,
      referenceWeightKg: referenceWeightKg,
      pulleyRatio: pulleyRatio,
      groupKey: change.groupKey,
      rounds: timed ? change.rounds : change.rounds ?? rounds,
      everySeconds: timed ? change.everySeconds : everySeconds,
      workSeconds: timed ? change.workSeconds : workSeconds,
      offSeconds: timed ? change.offSeconds : offSeconds,
      timeSeconds: timeSeconds,
      restSeconds: restSeconds,
      muscle: muscle,
      isFocus: isFocus,
      isDiscarded: isDiscarded,
    );
  }

  bool get isTimed => format == ExerciseFormat.emom || format == ExerciseFormat.tabata;

  TemplateItemOverview _withVolume(PlannedExercise volume) =>
      _copy(sets: volume.sets, rounds: volume.rounds, timeSeconds: volume.timeSeconds, groupKey: groupKey);

  TemplateItemOverview _copy({
    required int? sets,
    required int? rounds,
    required int? timeSeconds,
    required String? groupKey,
    double? referenceWeightKg,
    int? restSeconds,
    bool? isDiscarded,
  }) => TemplateItemOverview(
    id: id,
    exerciseId: exerciseId,
    name: name,
    equipment: equipment,
    format: format,
    isCircuit: isCircuit,
    muscle: muscle,
    sets: sets,
    repsMin: repsMin,
    repsMax: repsMax,
    referenceReps: referenceReps,
    referenceWeightKg: referenceWeightKg ?? this.referenceWeightKg,
    pulleyRatio: pulleyRatio,
    groupKey: groupKey,
    rounds: rounds,
    everySeconds: everySeconds,
    workSeconds: workSeconds,
    offSeconds: offSeconds,
    timeSeconds: timeSeconds,
    restSeconds: restSeconds ?? this.restSeconds,
    isFocus: isFocus,
    isDiscarded: isDiscarded ?? this.isDiscarded,
    isTempo: isTempo,
  );

  /// Repos joué en séance : celui de la séance type, sinon le repos par défaut.
  int get rest => restSeconds ?? defaultRestSeconds;

  /// Ses séries prévues : les rounds d'un EMOM ou d'un Tabata (absents : ceux du format, comme la séance les joue ; ses
  /// séries n'y comptent pas), sinon ses séries.
  int get plannedSets => isTimed ? IntervalPlan.of(format, rounds: rounds)!.rounds : sets ?? defaultPlannedSets;

  /// Ce que la ligne compte pour l'objectif de la semaine (AD-4), comme `WeekRepository` : un format vaut moins de
  /// séries que de rounds, un AMRAP ses tours visés.
  int get countedVolume {
    final item = adaptable;
    return countedSets(format, item.volumeSets, workSeconds: item.workSeconds);
  }

  /// La même ligne en tempo lent à [weightKg], la charge du lieu (E05-REQ-10, 19) : mêmes séries et même repos, 15 à 20
  /// reps, 15 proposées.
  TemplateItemOverview withSlowTempo(double weightKg) => TemplateItemOverview(
    id: id,
    exerciseId: exerciseId,
    name: name,
    equipment: equipment,
    format: format,
    isCircuit: isCircuit,
    muscle: muscle,
    sets: sets,
    repsMin: slowTempoRepsMin,
    repsMax: slowTempoRepsMax,
    referenceReps: slowTempoRepsMin,
    referenceWeightKg: weightKg,
    pulleyRatio: pulleyRatio,
    groupKey: groupKey,
    rounds: rounds,
    everySeconds: everySeconds,
    workSeconds: workSeconds,
    offSeconds: offSeconds,
    timeSeconds: timeSeconds,
    restSeconds: restSeconds,
    isFocus: isFocus,
    isDiscarded: isDiscarded,
    isTempo: true,
  );

  /// La même ligne à une autre charge.
  TemplateItemOverview withLoad(double weightKg) =>
      _copy(sets: sets, rounds: rounds, timeSeconds: timeSeconds, groupKey: groupKey, referenceWeightKg: weightKg);

  /// La même ligne avec un autre repos ou une autre durée d'AMRAP, quand son groupe a perdu un exercice.
  TemplateItemOverview withTimes({required int? restSeconds, required int? timeSeconds}) => _copy(
    sets: sets,
    rounds: rounds,
    timeSeconds: timeSeconds ?? this.timeSeconds,
    groupKey: groupKey,
    restSeconds: restSeconds,
  );

  /// La même ligne avec un autre exercice, à sa charge : séries, reps, repos et format ne changent pas. Les reps visées
  /// étaient celles de l'exercice prévu. Le tempo lent ne suit pas un remplaçant (E05-REQ-11.1).
  TemplateItemOverview withExercise({
    required String exerciseId,
    required String name,
    required Equipment equipment,
    required double? weightKg,
    double? pulleyRatio,
  }) => TemplateItemOverview(
    id: id,
    exerciseId: exerciseId,
    name: name,
    equipment: equipment,
    format: format,
    isCircuit: isCircuit,
    muscle: muscle,
    sets: sets,
    repsMin: repsMin,
    repsMax: repsMax,
    referenceWeightKg: weightKg,
    pulleyRatio: pulleyRatio,
    groupKey: groupKey,
    rounds: rounds,
    everySeconds: everySeconds,
    workSeconds: workSeconds,
    offSeconds: offSeconds,
    timeSeconds: timeSeconds,
    restSeconds: restSeconds,
    isFocus: isFocus,
    isDiscarded: isDiscarded,
  );
}

/// Un exercice de séance type, prêt pour `deloadExercises` : les séries et les rounds absents sont ceux que la séance
/// prendrait. [rounds] : celui de l'élément, sinon celui de son circuit.
PlannedExercise plannedExercise({
  required ExerciseFormat format,
  required int? sets,
  required int? rounds,
  required int? timeSeconds,
  required String? groupKey,
}) {
  final plan = IntervalPlan.of(format, rounds: rounds);
  return PlannedExercise(
    format: format,
    sets: plan == null ? sets ?? defaultPlannedSets : sets,
    rounds: plan?.rounds ?? ((rounds ?? 0) > 0 ? rounds : null),
    timeSeconds: timeSeconds,
    groupKey: groupKey,
  );
}

/// Une ligne de séance type, vue par le moteur (durée, adaptation à la semaine) : réglages absents, ceux que la séance
/// prend au lancement.
class _EstimatedTemplateItem implements AdaptableItem {
  _EstimatedTemplateItem(this._item)
    : _plan = IntervalPlan.of(
        _item.format,
        rounds: _item.rounds,
        everySeconds: _item.everySeconds,
        workSeconds: _item.workSeconds,
        offSeconds: _item.offSeconds,
      );
  final TemplateItemOverview _item;
  final IntervalPlan? _plan;

  @override
  ExerciseFormat get format => _item.format;
  @override
  int get sets => _item.sets ?? defaultPlannedSets;
  @override
  int get restSeconds => _item.rest;
  @override
  String? get groupKey => _item.groupKey;
  @override
  int? get rounds => _plan?.rounds;
  @override
  int? get everySeconds => _plan?.everySeconds;
  @override
  int? get workSeconds => _plan?.workSeconds;
  @override
  int? get offSeconds => _plan?.offSeconds;
  @override
  int? get timeSeconds => _item.timeSeconds;

  @override
  String get id => _item.id!;
  @override
  String? get exerciseId => _item.exerciseId;
  @override
  Muscle? get muscle => _item.muscle;
  @override
  bool get isCircuit => _item.isCircuit;
  @override
  bool get isFocus => _item.isFocus;
  @override
  bool get isDiscarded => _item.isDiscarded;

  /// Comme la semaine compte une séance type : un AMRAP prévoit ses tours visés, ses séries tant qu'il n'a pas été fait.
  @override
  int get volumeSets {
    final amrapRounds = _item.format == ExerciseFormat.amrap ? _item.rounds ?? 0 : 0;
    return _plan?.rounds ?? (amrapRounds > 0 ? amrapRounds : sets);
  }
}

/// Une ligne de séance type vue par la proposition de format : seule, en séries, ni circuit ni mouvement à faire
/// progresser, ni écarté, ni en tempo lent (E05-REQ-10.1) ; un exercice ajouté par la semaine reste seul, un exercice
/// qu'elle a changé garde son format, sauf dans un format de lieu (maison, street).
class _FormatTemplateItem extends _EstimatedTemplateItem implements FormatItem {
  _FormatTemplateItem(super._item, {required this.isAdded, required this.isChanged});
  final bool isAdded, isChanged;

  @override
  int? get repsMin => _item.repsMin;
  @override
  int? get repsMax => _item.repsMax;
  @override
  bool get canPair =>
      !isAdded &&
      _item.format == ExerciseFormat.series &&
      !_item.isCircuit &&
      _item.exerciseId != null &&
      !_item.isFocus &&
      !_item.isDiscarded &&
      !_item.isTempo &&
      _item.groupKey == null;
  @override
  bool get canConvert => canPair && !isChanged;

  /// À la maison et au street, un exercice changé ou ajouté par la semaine ou le lieu entre aussi (E07-REQ-34.3, 34.4,
  /// 37.3, 37.4).
  @override
  bool get fitsPlaceFormat =>
      _item.format == ExerciseFormat.series &&
      !_item.isCircuit &&
      _item.exerciseId != null &&
      !_item.isFocus &&
      !_item.isDiscarded &&
      !_item.isTempo &&
      _item.groupKey == null;
}
