// La séance à lancer face à la semaine (E04, story 2) : lit le programme en cours et la semaine, et laisse le moteur
// adapter la séance (AD-3), puis proposer un format (E07, story 4). N'écrit rien : c'est le lancement qui copie la version choisie (INV-1, INV-2, INV-5).
//
// Pendant un deload, les cibles de la semaine sont déjà divisées (E06-REQ-08) : le moteur les compare aux séries que la
// séance fera vraiment. La séance rendue, elle, reste entière, car le lancement la divise (E06-REQ-09).

import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/result.dart';
import '../models/program_overview.dart';
import '../models/session_plan.dart';
import '../models/week_overview.dart';
import 'format_history_repository.dart';
import 'program_repository.dart';
import 'week_repository.dart';

class SessionPlanRepository {
  const SessionPlanRepository(this._programRepository, this._weekRepository, this._formatHistoryRepository);
  final ProgramRepository _programRepository;
  final WeekRepository _weekRepository;
  final FormatHistoryRepository _formatHistoryRepository;

  /// La séance type [templateId] du programme en cours, et sa version adaptée à la semaine et au format proposé s'il y a
  /// lieu. Une lecture en échec, une séance type introuvable : une erreur, jamais une séance « sans adaptation ».
  Future<Result<SessionPlan>> load(String templateId) async {
    final program = await _programRepository.loadActiveProgram();
    if (program is Error<ProgramOverview?>) return Result.error(program.error);
    final week = await _weekRepository.load();
    if (week is Error<WeekOverview>) return Result.error(week.error);
    final history = await _formatHistoryRepository.load();
    if (history is Error<FormatHistory>) return Result.error(history.error);
    try {
      return Result.ok(
        _plan(
          templateId,
          (program as Ok<ProgramOverview?>).value,
          (week as Ok<WeekOverview>).value,
          (history as Ok<FormatHistory>).value,
        ),
      );
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  SessionPlan _plan(String templateId, ProgramOverview? program, WeekOverview week, FormatHistory history) {
    final templates = program?.templates ?? const <TemplateOverview>[];
    final planned = templates.where((t) => t.id == templateId).firstOrNull;
    if (planned == null) throw StateError('séance type introuvable : $templateId');
    final others = [
      for (final t in templates)
        if (t.id != templateId) t,
    ];
    TemplateOverview asDone(TemplateOverview t) => week.isDeload ? t.inDeload() : t;
    // Le temps se juge avec les supersets du format : des séries ne partent que s'ils ne suffisent pas (E07-REQ-33).
    final adaptation = adaptToWeek(
      session: [for (final i in asDone(planned).items) i.adaptable],
      known: [
        for (final t in others)
          for (final i in asDone(t).items) i.adaptable,
      ],
      gaps: week.gaps,
      remaining: week.remainingSessions,
      minutes: week.minutesPerSession,
      pairsToFit: true,
    );

    // Les séries à écrire dans la séance entière : la plus petite valeur que le deload ramène à [sets].
    int whole(int sets) => week.isDeload ? 2 * sets - 1 : sets;
    final changed = {for (final c in adaptation?.changes ?? const <AdaptedItem>[]) c.id: c};
    final added = {for (final a in adaptation?.added ?? const <AdaptedItem>[]) a.id};
    final known = {
      for (final t in others)
        for (final i in t.items) i.id: (item: i, template: t.name),
    };
    final weekAdapted = adaptation == null
        ? null
        : TemplateOverview(
            id: planned.id,
            name: planned.name,
            weekdays: planned.weekdays,
            items: [
              for (final i in planned.items)
                if (changed[i.id] case final change?) i.withSets(whole(change.sets)) else i,
              for (final a in adaptation.added) known[a.id]!.item.withSets(whole(a.sets), isAdded: true),
            ],
          );

    // Puis le format, sur la séance telle qu'elle sera faite (E07-REQ-32.1). Pas de variété pendant un deload.
    final base = weekAdapted ?? planned;
    final done = asDone(base);
    final proposal = proposeFormat(
      session: [
        for (final i in done.items)
          i.formattable(isAdded: added.contains(i.id), isChanged: changed.containsKey(i.id) && !added.contains(i.id)),
      ],
      minutes: week.minutesPerSession,
      lastDone: history.lastDone,
      firstSession: history.firstSession,
      today: history.today,
      allowVariety: !week.isDeload,
    );
    final adapted = proposal == null ? weekAdapted : _withFormat(base, proposal);
    final shown = {for (final i in asDone(adapted ?? planned).items) i.id: i};
    final doneById = {for (final i in done.items) i.id: i};
    return SessionPlan(
      planned: planned,
      adapted: adapted,
      changes: [
        for (final c in adaptation?.changes ?? const <AdaptedItem>[])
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
      format: proposal == null
          ? null
          : SessionFormat(proposal: proposal, before: {for (final c in proposal.changed) c.id: doneById[c.id]!}),
    );
  }

  /// [base] dans le format proposé : ses exercices dans le nouvel ordre, ceux qui changent avec leur format du jour.
  TemplateOverview _withFormat(TemplateOverview base, FormatProposal proposal) {
    final items = {for (final i in base.items) i.id: i};
    final changes = {for (final c in proposal.changed) c.id: c};
    return TemplateOverview(
      id: base.id,
      name: base.name,
      weekdays: base.weekdays,
      items: [
        for (final id in proposal.order)
          if (changes[id] case final change?) items[id]!.withFormat(change) else items[id]!,
      ],
    );
  }
}
