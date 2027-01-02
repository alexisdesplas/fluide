// Aujourd'hui (E02, story 5) : la séance proposée en très grand, son retard sur une ligne rose (détail au tap), ses
// chiffres, ses exercices numérotés, et « Start » fixé au-dessus de la barre d'onglets, sous le pouce (E02-REQ-47 à 50,
// 75). Les autres séances types attendent derrière « Change » (E02-REQ-51). Les lignes d'exercice ne réagissent qu'en
// mode « Edit » : un défilement fini sur l'une d'elles n'ouvre rien (E02-REQ-76). Rien de ce que l'app ne sait pas
// encore faire n'y est montré : ni Progrès, ni échauffement (E02-REQ-53).
// Le lieu du jour se choisit sous le retard (E05-REQ-06). Les chiffres et les exercices restent ceux prévus : ce que le
// lieu change est annoncé, et se voit avant de lancer.
// Face à la date, la pastille du bloc ouvre sa feuille ; pendant un deload, les séries montrées sont celles que le
// lancement copiera (E06-REQ-04).
// La séance proposée suit les règles d'E04 story 1 : séance déjà faite, dimanche, aucun retard, phrase la première fois.
// Sous le retard, la semaine qui ne peut plus être complète : le message une fois par semaine, puis la jauge (E04-REQ-17).

import 'package:fluide_engine/fluide_engine.dart' show PlaceKind;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/block_review.dart' show DroppedAdjustments;
import '../../data/models/program_overview.dart';
import '../../l10n/en.dart';
import '../../utils/features.dart';
import '../../utils/result.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/template_list.dart';
import '../places/ensure_place_described.dart';
import '../workout/workout_widgets.dart' show FactTile;
import 'block_sheets.dart';
import 'home_view_model.dart';
import 'late_reasons.dart';
import 'place_picker.dart';
import 'plan_failure.dart';
import 'session_start.dart';
import 'week_aim_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.viewModel});
  final HomeViewModel viewModel;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeViewModel get viewModel => widget.viewModel;

  // L'app reste ouverte d'un jour à l'autre : au retour, la séance du jour est relue à la bonne date.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => viewModel.refresh());
    _scroll.addListener(() => _checkDropped(_isVisible(context)));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Un lieu jamais décrit se décrit d'abord ; sans « Save », celui d'avant reste (maquette 7.6).
  Future<void> _pickPlace(PlaceKind current, PlaceKind kind) async {
    if (kind == current) return;
    final described = await viewModel.isPlaceDescribed(kind);
    if (described == null || !mounted) return;
    if (!described) {
      if (!await askToSetUpPlace(context, kind, current: current) || !mounted) return;
      if (!await ensurePlaceDescribed(context, kind)) return;
    }
    await viewModel.choosePlace.execute(kind);
  }

  final _scroll = ScrollController();
  final _planFailure = GlobalKey();

  /// « Start » et « Try again » (E04-REQ-13.1).
  Future<void> _start(String templateId) async {
    await viewModel.start.execute(templateId);
    if (!mounted) return;
    switch (viewModel.start.result) {
      case Ok(value: StartStep.launched):
        context.go(Routes.workout);
      case Ok(value: StartStep.showChanges):
        context.push(Routes.sessionChanges(templateId));
      case _:
        if (viewModel.failedTemplateId == templateId) await _revealPlanFailure();
    }
  }

  /// Calcul impossible : la liste revient en haut, puis descend juste assez si l'erreur dépasse encore (petit écran,
  /// texte agrandi).
  Future<void> _revealPlanFailure() async {
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_scroll.hasClients) return;
    const duration = Duration(milliseconds: 200);
    await _scroll.animateTo(0, duration: duration, curve: Curves.easeOut);
    // La liste ne construit que ce qui est proche de l'écran : on descend jusqu'à ce que l'erreur existe.
    while (mounted &&
        viewModel.failedTemplateId != null &&
        _planFailure.currentContext == null &&
        _scroll.hasClients &&
        _scroll.position.extentAfter > 0) {
      final next = _scroll.offset + _scroll.position.viewportDimension;
      await _scroll.animateTo(
        next.clamp(0, _scroll.position.maxScrollExtent),
        duration: duration,
        curve: Curves.easeOut,
      );
    }
    final tile = _planFailure.currentContext;
    if (tile == null || !tile.mounted) return;
    await Scrollable.ensureVisible(
      tile,
      duration: duration,
      curve: Curves.easeOut,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  /// « As planned », quand l'adaptation n'a pas pu être calculée.
  Future<void> _launchAsPlanned(String templateId) async {
    await viewModel.launch.execute(templateId);
    if (viewModel.launch.completed && mounted) context.go(Routes.workout);
  }

  void _change() => context.push(Routes.change);

  /// Le bilan de bloc s'ouvre de lui-même, une fois (E06-REQ-18.1).
  Future<void> _openReview() async {
    if (await viewModel.takeReview(() => mounted && _isVisible(context)) && mounted) context.push(Routes.blockReview);
  }

  /// Les séries abandonnées sont dites en haut de la liste : vues seulement si Aujourd'hui se voit, liste en haut.
  void _checkDropped(bool visible) {
    if (!mounted || viewModel.dropped == null) return;
    if (!visible) return viewModel.droppedLeft();
    if (_scroll.hasClients && _scroll.offset < 16) viewModel.droppedShown();
  }

  /// Aujourd'hui se voit : sa route est en tête et son onglet est devant (un onglet caché ou un écran posé dessus
  /// coupent ses tickers). La phrase d'explication n'est marquée vue qu'à ce moment (E04-REQ-20.1).
  bool _isVisible(BuildContext context) =>
      (ModalRoute.isCurrentOf(context) ?? false) && TickerMode.valuesOf(context).enabled;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      if (viewModel.isReviewDue && _isVisible(context)) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _openReview());
      }
      final ({List<Widget> children, Widget? action}) page;
      final program = viewModel.program;
      if (viewModel.loading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      } else if (viewModel.failed) {
        page = _failed(context);
      } else if (program == null) {
        page = _empty(context);
      } else if (viewModel.proposedTemplate case final proposed?) {
        page = _proposal(context, proposed);
      } else if (viewModel.isWeekFinished) {
        page = _weekFinished(context);
      } else {
        page = _noProposal(context, program.name);
      }
      final dropped = program == null || viewModel.failed ? null : viewModel.dropped;
      if (dropped != null) {
        final visible = _isVisible(context);
        WidgetsBinding.instance.addPostFrameCallback((_) => _checkDropped(visible));
      }
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListView(
            key: const ValueKey('today-list'),
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              if (dropped != null) ...[
                PlaceAlert(
                  En.droppedAdjustments(isPartial: dropped == DroppedAdjustments.some),
                  key: const ValueKey('dropped-adjustments'),
                ),
                const SizedBox(height: 16),
              ],
              ...page.children,
            ],
          ),
        ),
        // La barre de « Start » : 8 au-dessus, 64 de bouton, 8 avant la barre d'onglets (E02-REQ-50.1).
        bottomNavigationBar: switch (page.action) {
          final action? => Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // L'échec d'un lancement, juste au-dessus de « Start », reste en vue même liste défilée.
                if (viewModel.message case final message?) ...[
                  ErrorTile(message, key: const ValueKey('launch-error'), onClose: viewModel.clearMessage),
                  const SizedBox(height: 8),
                ],
                action,
              ],
            ),
          ),
          null => null,
        },
      );
    },
  );

  /// Le lieu du jour, et ce qu'il change à la séance proposée s'il y en a une. Rien quand les lieux sont éteints
  /// (E05-REQ-26) : la séance est celle de la salle.
  List<Widget> _place({TemplateOverview? proposed}) {
    if (!placesEnabled) return const [];
    final place = viewModel.place, adaptation = viewModel.adaptation;
    if (place == null) {
      return [PlaceAlert(En.placesUnreadable(proposed?.name), key: const ValueKey('places-unreadable'), isError: true)];
    }
    return [
      PlacePicker(selected: place, onSelect: (kind) => _pickPlace(place, kind)),
      if (adaptation != null && adaptation.isNothingFeasible) ...[
        const SizedBox(height: 8),
        PlaceAlert(
          En.nothingFeasible(adaptation.planned.name, place, hasOthers: viewModel.canChange),
          key: const ValueKey('nothing-feasible'),
        ),
      ] else if (adaptation != null && adaptation.isChanged) ...[
        const SizedBox(height: 12),
        PlaceChangesNote(key: const ValueKey('place-changes'), count: adaptation.changedCount, place: place),
      ],
    ];
  }

  // ——— États

  ({List<Widget> children, Widget? action}) _proposal(BuildContext context, TemplateOverview proposed) {
    final explain = viewModel.lateMuscles.isNotEmpty && viewModel.showExplanation;
    if (explain && _isVisible(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => viewModel.explanationShown());
    }
    // Marqué vu seulement quand Aujourd'hui se voit ; une fois montré, il part quand on quitte Aujourd'hui (E04-REQ-17.3).
    if (viewModel.showWeekNotice) {
      final visible = _isVisible(context);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => visible ? viewModel.weekNoticeShown() : viewModel.weekNoticeLeft(),
      );
    }
    final accents = FluideAccents.of(context);
    // Rien de faisable au lieu : l'adaptation est connue, il n'y a rien à réessayer.
    final isNothingFeasible = viewModel.adaptation?.isNothingFeasible ?? false;
    final planFailed = !isNothingFeasible && viewModel.failedTemplateId == proposed.id;
    final aim = viewModel.weekAim;
    final shown = viewModel.shownTemplate ?? proposed;
    final place = _place(proposed: proposed);
    return (
      children: [
        if (viewModel.isDoneToday) ...[
          FluideTile(
            key: const ValueKey('done-today'),
            color: accents.doneSoft,
            child: Row(
              children: [
                FluideIcon(FluideIcons.check, color: accents.done),
                const SizedBox(width: 8),
                Expanded(child: Text(En.todayDone, style: Theme.of(context).textTheme.bodySmall)),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        _DayLine(viewModel: viewModel),
        const SizedBox(height: 8),
        _Overline(
          viewModel.isDoneToday ? En.nextSession : En.todaySession,
          trailing: viewModel.canChange
              ? SecondaryButton(
                  key: const ValueKey('change'),
                  label: En.change,
                  icon: FluideIcons.swap,
                  onPressed: _change,
                )
              : null,
        ),
        const SizedBox(height: 8),
        DisplayTitle(proposed.name, size: 72, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        LateReasons(lateMuscles: viewModel.lateMuscles, explain: explain),
        const SizedBox(height: 16),
        if (aim != null && viewModel.showWeekNotice) ...[
          WeekNoticeTile(
            aim: aim,
            doneSessions: viewModel.doneSessions,
            plannedSessions: viewModel.plannedSessions ?? 0,
            onGotIt: viewModel.dismissWeekNotice,
          ),
          const SizedBox(height: 16),
        ] else if (aim != null && viewModel.showWeekGauge) ...[
          WeekGauge(aim: aim, goal: viewModel.weekGoal),
          const SizedBox(height: 16),
        ],
        if (planFailed) ...[
          KeyedSubtree(key: _planFailure, child: const PlanFailureTile()),
          const SizedBox(height: 16),
        ],
        if (place.isNotEmpty) ...[...place, const SizedBox(height: 16)],
        if (viewModel.isDeload) ...[const _DeloadNote(), const SizedBox(height: 16)],
        // Telle que « Start » la lancera au lieu du jour ; en mode « Edit », la séance type, que l'on modifie.
        _Facts(template: shown),
        const SizedBox(height: 24),
        _Overline(
          En.onTheProgram,
          trailing: TextButton(
            key: const ValueKey('edit'),
            onPressed: viewModel.toggleEditing,
            child: Text(viewModel.editing ? En.done : En.edit),
          ),
        ),
        if (viewModel.editing) NoteText(En.tapExerciseHint),
        const SizedBox(height: 8),
        ExerciseList(
          key: ValueKey('program:${viewModel.editing ? 'template' : 'shown'}'),
          template: viewModel.editing ? proposed : shown,
          onItemTap: viewModel.editing ? (item) => context.push(Routes.replaceExercise(item.id!)) : null,
        ),
      ],
      action: switch (planFailed) {
        // Rien ne se fait au lieu : une autre séance type, s'il y en a une (maquette 7.5).
        _ when isNothingFeasible =>
          viewModel.canChange
              ? FlatActionButton(
                  key: const ValueKey('choose-another'),
                  label: En.chooseAnotherWorkout,
                  icon: FluideIcons.swap,
                  onPressed: _change,
                )
              : null,
        true => PlanFailureActions(
          onAsPlanned: viewModel.starting ? null : () => _launchAsPlanned(proposed.id),
          onTryAgain: viewModel.starting ? null : () => _start(proposed.id),
        ),
        false => PrimaryButton(
          key: const ValueKey('start-today'),
          label: En.launchTemplate(proposed.name),
          onPressed: viewModel.starting || proposed.items.isEmpty ? null : () => _start(proposed.id),
        ),
      },
    );
  }

  /// Dimanche, séance faite : la semaine est finie (E04-REQ-06.3). Une séance se choisit quand même.
  ({List<Widget> children, Widget? action}) _weekFinished(BuildContext context) => (
    children: [
      _DayLine(viewModel: viewModel),
      const SizedBox(height: 8),
      const _Overline(En.weekDone),
      const SizedBox(height: 8),
      DisplayTitle(En.restDay, size: 72, color: Theme.of(context).colorScheme.tertiary),
      const SizedBox(height: 4),
      DisplayText(En.sundayDone, size: 20, color: FluideAccents.of(context).done),
      const SizedBox(height: 4),
      NoteText(En.nextTomorrow),
      // « Change » suit le lieu : il se choisit ici aussi, sinon une séance de plus partirait au dernier lieu.
      if (viewModel.canChange && placesEnabled) ...[const SizedBox(height: 16), ..._place()],
    ],
    action: viewModel.canChange
        ? FlatActionButton(
            key: const ValueKey('choose-anyway'),
            label: En.chooseAnyway,
            icon: FluideIcons.swap,
            onPressed: _change,
          )
        : null,
  );

  /// Ni proposition ni semaine finie : semaine illisible, ou aucune séance type à lancer.
  ({List<Widget> children, Widget? action}) _noProposal(BuildContext context, String programName) => (
    children: [
      _DayLine(viewModel: viewModel),
      const SizedBox(height: 8),
      const _Overline(En.today),
      const SizedBox(height: 8),
      DisplayTitle(programName, size: 56, color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 8),
      NoteText(En.noWorkoutToday),
      if (viewModel.canChange && placesEnabled) ...[const SizedBox(height: 16), ..._place()],
    ],
    action: viewModel.canChange
        ? PrimaryButton(key: const ValueKey('choose-workout'), label: En.chooseWorkout, onPressed: _change)
        : null,
  );

  /// Lecture en échec : les données existent peut-être, on ne propose pas l'import comme pour une app vide, mais Mes
  /// données, d'où une sauvegarde reste possible.
  ({List<Widget> children, Widget? action}) _failed(BuildContext context) => (
    children: [
      _Date(viewModel.today),
      const SizedBox(height: 8),
      const _Overline(En.readErrorOverline),
      const SizedBox(height: 8),
      const DisplayTitle(En.errorTitle, size: 72),
      const SizedBox(height: 16),
      const ErrorTile(En.homeLoadError),
      const SizedBox(height: 16),
      Text(En.homeLoadErrorBody, style: Theme.of(context).textTheme.bodyMedium),
    ],
    action: FlatActionButton(
      key: const ValueKey('open-data'),
      label: En.openMyData,
      onPressed: () => context.push(Routes.data),
    ),
  );

  /// Sans programme, le routeur ouvre Bienvenue ; ce cas ne se voit que si le programme disparaît sous les yeux.
  ({List<Widget> children, Widget? action}) _empty(BuildContext context) => (
    children: [
      const DisplayTitle(En.homeEmptyTitle, size: 40),
      const SizedBox(height: 8),
      Text(En.homeEmptyBody, style: Theme.of(context).textTheme.bodyLarge),
    ],
    action: PrimaryButton(label: En.importMyData, onPressed: () => context.push(Routes.pwaImportAndPick)),
  );
}

/// La date du jour, discrète, en tête.
class _Date extends StatelessWidget {
  const _Date(this.day);
  final DateTime day;

  @override
  Widget build(BuildContext context) => Text(En.todayDate(day), style: Theme.of(context).textTheme.bodySmall);
}

/// La date et, à droite, la pastille du bloc ; texte agrandi, la pastille passe dessous. Avant tout bloc, la date seule.
class _DayLine extends StatelessWidget {
  const _DayLine({required this.viewModel});
  final HomeViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final date = _Date(viewModel.today), block = viewModel.block;
    if (block == null) return date;
    final badge = BlockBadge(controller: viewModel, block: block);
    if (usesLargeText(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [date, badge]);
    }
    return Row(
      children: [
        Expanded(child: date),
        const SizedBox(width: 8),
        badge,
      ],
    );
  }
}

/// Pourquoi les chiffres sont plus bas cette semaine (E06-REQ-04).
class _DeloadNote extends StatelessWidget {
  const _DeloadNote();

  @override
  Widget build(BuildContext context) => Row(
    key: const ValueKey('deload-note'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FluideIcon(FluideIcons.trend, size: 20, color: FluideAccents.of(context).block),
      const SizedBox(width: 8),
      const Expanded(child: NoteText(En.deloadNote)),
    ],
  );
}

/// Titre de section en capitales, avec son action à droite.
class _Overline extends StatelessWidget {
  const _Overline(this.text, {this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Semantics(header: true, child: DisplayText(text, size: 20))),
      if (trailing case final trailing?) ...[const SizedBox(width: 8), trailing],
    ],
  );
}

/// Séries, exercices et durée estimée de la séance (E02-REQ-48.1). Texte agrandi : une tuile par ligne.
class _Facts extends StatelessWidget {
  const _Facts({required this.template});
  final TemplateOverview template;

  @override
  Widget build(BuildContext context) {
    final sets = template.plannedSets, exercises = template.items.length, minutes = template.estimatedMinutes;
    final isLarge = usesLargeText(context);
    final facts = [
      FactTile(key: const ValueKey('fact-sets'), value: '$sets', caption: En.setsUnit(sets), size: 40),
      FactTile(
        key: const ValueKey('fact-exercises'),
        value: '$exercises',
        caption: En.exercisesUnit(exercises),
        size: 40,
      ),
      FactTile(key: const ValueKey('fact-minutes'), value: '$minutes', caption: En.minutesUnit(minutes), size: 40),
    ];
    return Flex(
      direction: isLarge ? Axis.vertical : Axis.horizontal,
      crossAxisAlignment: isLarge ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, fact) in facts.indexed) ...[
          if (i > 0) const SizedBox(width: 8, height: 8),
          if (isLarge) fact else Expanded(child: fact),
        ],
      ],
    );
  }
}
