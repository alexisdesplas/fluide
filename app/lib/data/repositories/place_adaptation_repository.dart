// La séance adaptée au lieu du jour (E05-REQ-07 à 18) : lit d'un coup ce que le moteur attend (lieu, réglages,
// dernières charges), lui laisse décider (`adaptToPlace`, AD-3) et rend la copie du jour avec ses changements. N'écrit
// rien (INV-2), sans réseau (INV-5).

import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../catalogue/replacements.dart';
import '../database/app_database.dart';
import '../models/place_adaptation.dart';
import '../models/program_overview.dart';
import '../models/week_overview.dart';
import 'focus_repository.dart' show lastHeaviestInSets;
import 'places_repository.dart';
import 'week_repository.dart';

class PlaceAdaptationRepository {
  PlaceAdaptationRepository(
    this._db,
    this._catalogue, {
    required PlacesRepository placesRepository,
    required WeekRepository weekRepository,
  }) : _places = placesRepository,
       _week = weekRepository;

  final AppDatabase _db;
  final Catalogue _catalogue;
  final PlacesRepository _places;
  final WeekRepository _week;

  /// [template] au lieu [kind] : la copie à lancer et ce qui y change. À la salle, rien ne change et rien n'est lu
  /// (E05-REQ-07.1). Un lieu jamais décrit est une erreur ([PlaceNotDescribed]).
  ///
  /// [template] est entière, et la copie rendue aussi, même pendant un deload : le lancement la divise (E06-REQ-09).
  /// Seuls les changements à montrer portent les séries que la séance fera. [week] : la semaine déjà lue, sinon elle
  /// l'est ici.
  Future<Result<PlaceAdaptation>> adapt(TemplateOverview template, PlaceKind kind, {WeekOverview? week}) async {
    if (kind == PlaceKind.gym) return Result.ok(PlaceAdaptation.unchanged(template));
    try {
      final place = switch (await _places.load(kind)) {
        Ok(value: final place?) => place,
        Ok() => throw PlaceNotDescribed(kind),
        Error(:final error) => throw error,
      };
      final settings = {for (final s in await _db.select(_db.exerciseSettings).get()) s.exerciseId: s};
      final decisions = await _decide(template, place, settings);
      // Semaine illisible : l'écran n'annonce pas de séries manquantes.
      final read =
          week ??
          switch (await _week.load()) {
            Ok(:final value) => value,
            Error() => null,
          };
      return Result.ok(_describe(template, place, decisions, settings, read));
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  Future<List<PlaceDecision>> _decide(
    TemplateOverview template,
    PlaceDescription place,
    Map<String, ExerciseSetting> settings,
  ) async {
    final heaviest = await lastHeaviestInSets(_db);
    Set<String> withPreference(Preference preference) => {
      for (final s in settings.values)
        if (s.preference == preference) s.exerciseId,
    };
    final pain = withPreference(Preference.pain);
    final order = byUsefulness(
      favorites: withPreference(Preference.favorite),
      disliked: withPreference(Preference.dislike),
      history: await _lastDates(),
    );

    PlaceExercise exerciseOf(CatalogueExercise e) {
      final setting = settings[e.id], last = heaviest[e.id];
      final equipment = setting?.equipment ?? e.equipment;
      final from = setting?.stackFromLbs, step = setting?.stackStepLbs;
      return PlaceExercise(
        id: e.id,
        pwaName: e.pwaName,
        muscle: e.muscle,
        equipment: equipment,
        stack: from != null && step != null ? StackSetting(fromLbs: from, stepLbs: step) : null,
        lastLoadKg: equipment == Equipment.bodyweight ? last?.anyKg : last?.loadedKg ?? last?.anyKg,
      );
    }

    final candidates = <Muscle, List<PlaceExercise>>{};
    return adaptToPlace(
      place,
      [
        for (final (index, item) in template.items.indexed)
          PlaceLine(
            // L'aperçu d'une séance type a toujours ses ids ; l'index garde l'ordre lisible sinon.
            id: item.id ?? '$index',
            exercise: switch (item.exerciseId == null ? null : _catalogue.byId(item.exerciseId!)) {
              final e? => exerciseOf(e),
              null => null,
            },
            muscle: item.muscle,
            isCircuit: item.isCircuit,
            format: item.format,
            referenceKg: item.referenceWeightKg,
            restSeconds: item.rest,
            groupKey: item.groupKey,
            timeSeconds: item.timeSeconds,
          ),
      ],
      candidatesOf: (muscle) => candidates[muscle] ??= [
        for (final e in [
          for (final e in _catalogue.exercises)
            if (e.muscle == muscle && !pain.contains(e.id)) e,
        ]..sort(order))
          exerciseOf(e),
      ],
    );
  }

  /// La dernière fois que chaque exercice a été fait en séries, hors tempo lent, dans une séance terminée : comme la
  /// feuille Remplacer (`WorkoutRepository._lastPerformances`).
  Future<Map<String, DateTime>> _lastDates() async {
    final entries = _db.sessionEntries, latest = _db.sessions.startedAt.max();
    final query =
        _db.selectOnly(entries).join([
            innerJoin(_db.sessions, _db.sessions.id.equalsExp(entries.sessionId), useColumns: false),
            innerJoin(_db.workoutSets, _db.workoutSets.entryId.equalsExp(entries.id), useColumns: false),
          ])
          ..addColumns([entries.exerciseId, latest])
          ..where(
            _db.sessions.endedAt.isNotNull() &
                entries.exerciseId.isNotNull() &
                entries.format.equalsValue(ExerciseFormat.series) &
                entries.isTempo.equals(false),
          )
          ..groupBy([entries.exerciseId]);
    return {
      for (final row in await query.get())
        row.read(entries.exerciseId)!: DateTime.fromMillisecondsSinceEpoch(row.read(latest)!),
    };
  }

  /// Les décisions du moteur, en séance à lancer et en changements à montrer.
  PlaceAdaptation _describe(
    TemplateOverview template,
    PlaceDescription place,
    List<PlaceDecision> decisions,
    Map<String, ExerciseSetting> settings,
    WeekOverview? week,
  ) {
    final adapted = template.withItems(
      List.unmodifiable([
        for (final (index, decision) in decisions.indexed)
          if (!decision.isRemoved) _itemOf(template.items[index], decision, settings),
      ]),
    );
    // À montrer : les séries que le lancement copiera.
    TemplateOverview shown(TemplateOverview t) => week?.isDeload ?? false ? t.inDeload() : t;
    final before = shown(template).items, after = shown(adapted).items.iterator;

    final removed = <TemplateItemOverview>[];
    // Les changements dans l'ordre de la séance ; un retrait garde sa place jusqu'à ce qu'on sache s'il reste du
    // muscle.
    final inOrder = <Object>[];
    final changedIds = <String?>{};
    for (final (index, decision) in decisions.indexed) {
      final planned = before[index];
      if (decision.isRemoved) {
        removed.add(planned);
        inOrder.add(planned);
        changedIds.add(planned.id);
        continue;
      }
      after.moveNext();
      if (decision.isReplaced) {
        inOrder.add(
          ExerciseSwapped(
            planned: planned,
            item: after.current,
            obstacle: decision.obstacle!,
            isSameMovement: decision.outcome == PlaceOutcome.sameMovement,
            hasLoads: _hasLoads(place),
          ),
        );
        changedIds.add(planned.id);
      } else if (decision.outcome == PlaceOutcome.load) {
        inOrder.add(LoadChanged(item: after.current, plannedKg: decision.targetKg!));
        changedIds.add(planned.id);
      } else if (decision.isSlowTempo) {
        inOrder.add(SlowTempo(item: after.current, plannedKg: decision.targetKg!));
        changedIds.add(planned.id);
      }
    }

    final changes = <PlaceChange>[];
    final gone = musclesGone(decisions);
    final missing = removed.isEmpty ? const <Muscle, int>{} : _missingAfter(shown(adapted).items, week);
    for (final muscle in gone) {
      final sets = removed.where((i) => i.muscle == muscle).fold(0, (sum, i) => sum + i.countedVolume);
      changes.add(MuscleRemoved(muscle: muscle, sets: sets, missingSets: math.min(sets, missing[muscle] ?? 0)));
    }
    final left = {...missing};
    for (final change in inOrder) {
      switch (change) {
        case PlaceChange():
          changes.add(change);
        case TemplateItemOverview(:final muscle) when !gone.contains(muscle):
          final stay = math.min(change.countedVolume, left[muscle] ?? 0);
          if (muscle != null) left[muscle] = (left[muscle] ?? 0) - stay;
          changes.add(ExerciseRemoved(item: change, sets: change.countedVolume, missingSets: stay));
      }
    }
    return PlaceAdaptation(
      place: place.kind,
      planned: template,
      adapted: adapted,
      changes: List.unmodifiable(changes),
      changedIds: Set.unmodifiable(changedIds),
    );
  }

  /// La ligne [planned] telle que le lieu la laisse faire ; ses séries ne changent pas.
  TemplateItemOverview _itemOf(
    TemplateItemOverview planned,
    PlaceDecision decision,
    Map<String, ExerciseSetting> settings,
  ) {
    var item = planned;
    if (decision.isReplaced) {
      final exercise = decision.exercise!;
      item = planned.withExercise(
        exerciseId: exercise.id,
        name: _catalogue.byId(exercise.id)!.name,
        equipment: exercise.equipment,
        weightKg: decision.weightKg,
        pulleyRatio: settings[exercise.id]?.pulleyRatio,
      );
    } else if (decision.outcome == PlaceOutcome.load) {
      item = planned.withLoad(decision.weightKg!);
    } else if (decision.isSlowTempo) {
      item = planned.withSlowTempo(decision.weightKg!);
    }
    return decision.restSeconds != decision.line.restSeconds || decision.timeSeconds != decision.line.timeSeconds
        ? item.withTimes(restSeconds: decision.restSeconds, timeSeconds: decision.timeSeconds)
        : item;
  }

  static bool _hasLoads(PlaceDescription place) =>
      place.families.any((f) => f != EquipmentFamily.bodyweight && f != EquipmentFamily.band);

  /// Les séries qui manqueront encore à chaque muscle cette semaine après la séance [items] (E05-REQ-15), telle qu'elle
  /// sera faite : pendant un deload, les cibles de la semaine sont déjà divisées.
  static Map<Muscle, int> _missingAfter(List<TemplateItemOverview> items, WeekOverview? week) => {
    for (final gap in week?.gaps ?? const <MuscleGap>[])
      gap.muscle: math.max(
        0,
        gap.missing - items.where((i) => i.muscle == gap.muscle).fold(0, (sum, i) => sum + i.countedVolume),
      ),
  };
}
