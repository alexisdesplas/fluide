// La séance à lancer face à la semaine (E04, story 2), puis au lieu du jour (E05, story 2) : lit le programme en cours,
// la semaine et le lieu, et laisse le moteur adapter la séance (AD-3), la semaine d'abord, puis proposer un format
// (E07, story 4), celui du lieu d'abord : la maison (E07, story 5) ou le street (E07, story 6). N'écrit rien : c'est le
// lancement qui copie la version choisie (INV-1, INV-2, INV-5).
//
// Pendant un deload, les cibles de la semaine sont déjà divisées (E06-REQ-08) : le moteur les compare aux séries que la
// séance fera vraiment. La séance rendue, elle, reste entière, car le lancement la divise (E06-REQ-09).

import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../models/place_adaptation.dart';
import '../models/program_overview.dart';
import '../models/session_plan.dart';
import '../models/week_overview.dart';
import 'format_history_repository.dart';
import 'place_adaptation_repository.dart';
import 'places_repository.dart';
import 'program_repository.dart';
import 'week_repository.dart';

class SessionPlanRepository {
  const SessionPlanRepository(
    this._programRepository,
    this._weekRepository,
    this._placesRepository,
    this._adaptationRepository,
    this._formatHistoryRepository,
    this._catalogue,
  );
  final ProgramRepository _programRepository;
  final WeekRepository _weekRepository;
  final PlacesRepository _placesRepository;
  final PlaceAdaptationRepository _adaptationRepository;
  final FormatHistoryRepository _formatHistoryRepository;
  final Catalogue _catalogue;

  /// Le lieu choisi sur Aujourd'hui ; illisible, la salle, comme Aujourd'hui l'annonce (maquette 7.7).
  Future<PlaceKind> placeOfTheDay() async => switch (await _placesRepository.loadChosen()) {
    Ok(:final value) => value,
    Error() => PlaceKind.gym,
  };

  /// La séance type [templateId] du programme en cours, et sa version adaptée à la semaine s'il y a lieu, toutes deux
  /// au lieu du jour, la suggérée dans le format proposé s'il y en a un. Une lecture en échec, une séance type
  /// introuvable : une erreur, jamais une séance « sans adaptation ».
  Future<Result<SessionPlan>> load(String templateId) async {
    final program = await _programRepository.loadActiveProgram();
    if (program is Error<ProgramOverview?>) return Result.error(program.error);
    final week = await _weekRepository.load();
    if (week is Error<WeekOverview>) return Result.error(week.error);
    final history = await _formatHistoryRepository.load();
    if (history is Error<FormatHistory>) return Result.error(history.error);
    try {
      final w = (week as Ok<WeekOverview>).value;
      final plan = await _plan(templateId, (program as Ok<ProgramOverview?>).value, w, await placeOfTheDay());
      return Result.ok(_withFormat(plan, w, (history as Ok<FormatHistory>).value));
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  Future<SessionPlan> _plan(String templateId, ProgramOverview? program, WeekOverview week, PlaceKind place) async {
    final templates = program?.templates ?? const <TemplateOverview>[];
    final planned = templates.where((t) => t.id == templateId).firstOrNull;
    if (planned == null) throw StateError('séance type introuvable : $templateId');
    final others = [
      for (final t in templates)
        if (t.id != templateId) t,
    ];
    final known = {
      for (final t in others)
        for (final i in t.items) i.id: (item: i, template: t.name),
    };
    Future<PlaceAdaptation> atPlace(TemplateOverview t) async =>
        switch (await _adaptationRepository.adapt(t, place, week: week)) {
          Ok(:final value) => value,
          Error(:final error) => throw error,
        };

    final plannedAtPlace = await atPlace(planned);
    // Un exercice que le lieu retire ne rattrape rien : la semaine est alors refaite sans lui ajouter de séries, plutôt
    // que d'en retirer à d'autres pour rien (E05-REQ-15.1).
    final impossible = <String?>{};
    // Le temps se juge avec les supersets du format : des séries ne partent que s'ils ne suffisent pas (E07-REQ-33).
    // À la maison, pas de supersets : ses formats passent avant (E07-REQ-34.2). Au street de même, si la règle du street
    // prend la séance prévue au lieu (E07-REQ-37.2) ; sinon, comme à la salle (règles de la story 4).
    final pairsToFit = switch (place) {
      PlaceKind.gym => true,
      PlaceKind.home => false,
      PlaceKind.street => !_streetApplies(plannedAtPlace, week),
    };
    while (true) {
      final adaptation = _adaptToWeek(planned, others, week, impossible, pairsToFit: pairsToFit);
      if (adaptation == null) {
        return SessionPlan(
          plannedAtPlace: plannedAtPlace,
          remainingSessions: week.remainingSessions,
          minutesPerSession: week.minutesPerSession,
          isDeload: week.isDeload,
        );
      }
      final adapted = _adaptedTo(planned, adaptation, known, isDeload: week.isDeload);
      final adaptedAtPlace = await atPlace(adapted);
      final kept = {for (final i in adaptedAtPlace.adapted.items) i.id};
      final lost = [
        for (final c in [...adaptation.increased, ...adaptation.added])
          if (!kept.contains(c.id)) c.id,
      ];
      if (lost.isNotEmpty) {
        impossible.addAll(lost);
        continue;
      }
      final shown = {for (final i in _asDone(adapted, week).items) i.id: i};
      return SessionPlan(
        plannedAtPlace: plannedAtPlace,
        adaptedAtPlace: adaptedAtPlace,
        changes: [
          for (final c in adaptation.changes)
            SessionChange(
              item: shown[c.id]!,
              plannedSets: c.plannedSets,
              gap: c.gap,
              originTemplateName: c.isAdded ? known[c.id]!.template : null,
            ),
        ],
        remainingSessions: week.remainingSessions,
        minutesPerSession: week.minutesPerSession,
        isDeload: week.isDeload,
      );
    }
  }

  /// Les séries que la séance fera vraiment : la moitié pendant un deload.
  static TemplateOverview _asDone(TemplateOverview t, WeekOverview week) => week.isDeload ? t.inDeload() : t;

  /// Ce que la semaine change à [planned] ; les lignes [impossible] ne reçoivent aucune série.
  static WeekAdaptation? _adaptToWeek(
    TemplateOverview planned,
    List<TemplateOverview> others,
    WeekOverview week,
    Set<String?> impossible, {
    required bool pairsToFit,
  }) {
    AdaptableItem adaptable(TemplateItemOverview i) => (impossible.contains(i.id) ? i.withoutMoreSets() : i).adaptable;
    return adaptToWeek(
      session: [for (final i in _asDone(planned, week).items) adaptable(i)],
      known: [
        for (final t in others)
          for (final i in _asDone(t, week).items) adaptable(i),
      ],
      gaps: week.gaps,
      remaining: week.remainingSessions,
      minutes: week.minutesPerSession,
      pairsToFit: pairsToFit,
    );
  }

  /// La règle du street propose un format pour la séance prévue, au lieu : un exercice au moins s'y prête.
  static bool _streetApplies(PlaceAdaptation plannedAtPlace, WeekOverview week) =>
      proposeFormat(
        place: PlaceKind.street,
        session: [
          for (final i in plannedAtPlace.adapted.items)
            i.formattable(isChanged: plannedAtPlace.changedIds.contains(i.id)),
        ],
        // La règle du lieu ne lit pas la date : sans variété ni temps, seule la règle du street joue.
        today: DateTime.utc(2000),
        allowVariety: false,
        goals: week.goals,
      ) !=
      null;

  /// [plan] avec le format proposé sur sa version suggérée, telle qu'elle sera faite (E07-REQ-32.1) : la semaine et le
  /// lieu d'abord. Un exercice que la semaine ou le lieu changent garde son format ; un exercice ajouté reste seul. Pas
  /// de variété pendant un deload.
  ///
  /// À la maison, le format de la maison passe avant (E07-REQ-34) : il prend aussi les exercices changés ou ajoutés, et
  /// se calcule sur la séance entière, que le lancement divise pendant un deload. Un exercice de quadriceps pris
  /// devient un burpee du catalogue, au poids du corps (E07-REQ-36.4). Au street, le format du street passe avant de
  /// même (E07-REQ-37) ; sans lui, les règles de la story 4, le temps compris.
  SessionPlan _withFormat(SessionPlan plan, WeekOverview week, FormatHistory history) {
    final base = (plan.adaptedAtPlace ?? plan.plannedAtPlace).adapted;
    final done = _asDone(base, week);
    final added = {
      for (final c in plan.changes)
        if (c.isAdded) c.item.id,
    };
    final changed = {
      for (final c in plan.changes) c.item.id,
      ...(plan.adaptedAtPlace ?? plan.plannedAtPlace).changedIds,
    };
    List<FormatItem> formattable(TemplateOverview t) => [
      for (final i in t.items) i.formattable(isAdded: added.contains(i.id), isChanged: changed.contains(i.id)),
    ];
    final atPlace = plan.place == PlaceKind.gym
        ? null
        : proposeFormat(
            session: formattable(base),
            today: history.today,
            allowVariety: false,
            place: plan.place,
            goals: week.goals,
          );
    final proposal =
        atPlace ??
        proposeFormat(
          session: formattable(done),
          // À la maison, la semaine a déjà jugé le temps sans supersets (E07-REQ-33.1) : pas de supersets.
          minutes: plan.place == PlaceKind.home ? null : week.minutesPerSession,
          lastDone: history.lastDone,
          firstSession: history.firstSession,
          today: history.today,
          allowVariety: !week.isDeload,
        );
    if (proposal == null) return plan;
    final items = {for (final i in base.items) i.id: i};
    final changes = {for (final c in proposal.changed) c.id: c};
    final doneById = {for (final i in done.items) i.id: i};
    return SessionPlan(
      plannedAtPlace: plan.plannedAtPlace,
      adaptedAtPlace: plan.adaptedAtPlace,
      changes: plan.changes,
      remainingSessions: plan.remainingSessions,
      minutesPerSession: plan.minutesPerSession,
      isDeload: plan.isDeload,
      format: SessionFormat(proposal: proposal, before: {for (final c in proposal.changed) c.id: doneById[c.id]!}),
      formatted: base.withItems([
        for (final id in proposal.order)
          if (changes[id] case final change?) _formatted(items[id]!, change) else items[id]!,
      ]),
    );
  }

  /// [item] dans le format [change], avec l'exercice qui prend sa place : un burpee, sans charge (E07-REQ-36.4).
  TemplateItemOverview _formatted(TemplateItemOverview item, FormattedItem change) {
    final formatted = item.withFormat(change);
    final exercise = change.exerciseId == null ? null : _catalogue.byId(change.exerciseId!);
    if (exercise == null) return formatted;
    return formatted.withExercise(
      exerciseId: exercise.id,
      name: exercise.name,
      equipment: exercise.equipment,
      // Au poids du corps, sans lest : 0, pas la charge de départ du catalogue.
      weightKg: 0,
    );
  }

  /// [planned] avec les séries d'[adaptation], entière même pendant un deload.
  static TemplateOverview _adaptedTo(
    TemplateOverview planned,
    WeekAdaptation adaptation,
    Map<String?, ({TemplateItemOverview item, String template})> known, {
    required bool isDeload,
  }) {
    // Les séries à écrire dans la séance entière : la plus petite valeur que le deload ramène à [sets].
    int whole(int sets) => isDeload ? 2 * sets - 1 : sets;
    final changed = {for (final c in adaptation.changes) c.id: c};
    return planned.withItems([
      for (final i in planned.items)
        if (changed[i.id] case final change?) i.withSets(whole(change.sets)) else i,
      for (final a in adaptation.added) known[a.id]!.item.withSets(whole(a.sets), isAdded: true),
    ]);
  }
}
