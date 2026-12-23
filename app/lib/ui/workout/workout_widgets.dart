// Pièces communes aux écrans de la Séance : le cadre (Haut, contenu, actions en bas), le titre, la valeur en très
// grand, les tuiles de réglage, le chrono, la bande du tour, les séries notées, les photos du mouvement.

import 'dart:async';

import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';
import 'workout_progress.dart';
import 'workout_view_model.dart';

/// Le cadre de tous les écrans : un en-tête fixe, un contenu qui défile s'il le faut, des actions toujours visibles en
/// bas, dans la zone sûre (E02-REQ-37). La barre du bas porte seulement l'action du moment, sur toute la largeur ou
/// entre deux boutons de même taille : son centre est au même endroit sur tous les écrans (E02-REQ-58).
class WorkoutFrame extends StatelessWidget {
  const WorkoutFrame({
    super.key,
    required this.vm,
    required this.header,
    required this.children,
    required this.actions,
    this.scrollId,
    this.gap = 20,
    this.swipes = false,
    this.pinned,
    this.pinnedHeight = 0,
  });

  final WorkoutViewModel vm;
  final Widget header;
  final List<Widget> children;
  final Widget actions;

  /// Le contenu revient en haut quand cette valeur change (autre exercice, autre étape).
  final Object? scrollId;

  /// Écart entre l'en-tête et le contenu.
  final double gap;

  /// Un balayage du contenu change d'exercice, et la rangée ‹ n / N › se fixe juste au-dessus de la barre (E02-REQ-59).
  final bool swipes;

  /// Sous le contenu qui défile, fixé en bas de la zone de l'exercice, sous le pouce : la charge et les reps de la série
  /// (E02-REQ-71). Texte agrandi, ou zone plus courte que [pinnedHeight] : il rejoint la fin du contenu qui défile, rien
  /// ne déborde.
  final Widget? pinned;

  /// Hauteur prévue de [pinned], écart de 8 au-dessus compris.
  final double pinnedHeight;

  static const _pinnedGap = 8.0;

  @override
  Widget build(BuildContext context) {
    Widget scroll({required bool withPinned}) => SingleChildScrollView(
      key: ValueKey(scrollId),
      padding: EdgeInsets.fromLTRB(20, gap, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...children,
          if (withPinned) ...[const SizedBox(height: _pinnedGap), pinned!],
        ],
      ),
    );
    final Widget content = switch (pinned) {
      null => scroll(withPinned: false),
      final pinned => LayoutBuilder(
        builder: (context, constraints) {
          final pins = !usesLargeText(context) && constraints.maxHeight >= pinnedHeight;
          if (!pins) return scroll(withPinned: true);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Le contenu reste le premier à défiler, le bloc ne prend que ce qui lui manque.
              Expanded(child: scroll(withPinned: false)),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, _pinnedGap, 20, 0),
                // [pinnedHeight] n'est qu'une estimation : plus haut que prévu, le bloc défile en lui-même (inerte tant
                // qu'il tient), jamais il ne déborde.
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: constraints.maxHeight - _pinnedGap),
                  child: SingleChildScrollView(physics: const ClampingScrollPhysics(), child: pinned),
                ),
              ),
            ],
          );
        },
      ),
    };
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 0), child: header),
            if (vm.message case final message?) MessageBanner(message: message, onClose: vm.clearMessage),
            Expanded(
              child: swipes ? _ExerciseZone(vm: vm, child: content) : content,
            ),
            // Collée au contenu : la rangée coûte 44 + 4, l'écart de 8 avec la barre est celui de la barre.
            if (swipes)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: ExercisePager(vm: vm),
              ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: SizedBox(width: double.infinity, child: actions),
        ),
      ),
    );
  }
}

/// La zone de l'exercice : un balayage vers la gauche mène à l'exercice suivant, vers la droite au précédent
/// (E02-REQ-59.1). Le défilement vertical du contenu garde la main sur les gestes verticaux ; sur iPhone, le geste
/// retour du bord gauche passe devant.
class _ExerciseZone extends StatefulWidget {
  const _ExerciseZone({required this.vm, required this.child});
  final WorkoutViewModel vm;
  final Widget child;

  @override
  State<_ExerciseZone> createState() => _ExerciseZoneState();
}

class _ExerciseZoneState extends State<_ExerciseZone> {
  static const _distance = 48.0, _speed = 400.0;
  double _dragged = 0;

  void _end(DragEndDetails details) {
    final speed = details.velocity.pixelsPerSecond.dx, vm = widget.vm;
    final direction = _dragged.abs() > _distance
        ? _dragged.sign
        : speed.abs() > _speed
        ? speed.sign
        : 0;
    if (direction < 0 && vm.hasNext) vm.goToEntry.execute(1);
    if (direction > 0 && vm.hasPrevious) vm.goToEntry.execute(-1);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: const ValueKey('exercise-zone'),
    behavior: HitTestBehavior.translucent,
    // Le lecteur d'écran passe par les boutons ‹ › de la rangée du bas (E02-REQ-59.3).
    excludeFromSemantics: true,
    onHorizontalDragStart: (_) => _dragged = 0,
    onHorizontalDragUpdate: (d) => _dragged += d.delta.dx,
    onHorizontalDragEnd: _end,
    child: widget.child,
  );
}

/// ‹ « 2 / 5 » › : l'équivalent visible du balayage, et celui du lecteur d'écran (E02-REQ-59.2, 59.3). Le rang suit
/// les segments du Haut : un circuit AMRAP compte une fois.
class ExercisePager extends StatelessWidget {
  const ExercisePager({super.key, required this.vm});
  final WorkoutViewModel vm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = WorkoutProgress.of(vm.workout!, vm.entry);
    final total = progress.stages.length, position = progress.position ?? total;
    return Row(
      key: const ValueKey('exercise-pager'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        RoundButton(
          icon: FluideIcons.caretLeft,
          size: roundButtonSmall,
          tooltip: En.previousExercise,
          onPressed: vm.hasPrevious ? () => vm.goToEntry.execute(-1) : null,
        ),
        const SizedBox(width: 8),
        Semantics(
          key: const ValueKey('exercise-position'),
          container: true,
          label: En.exercisePositionLabel(position, total),
          excludeSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minWidth: 80, minHeight: 32),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: const BorderRadius.all(Radius.circular(16)),
            ),
            child: DisplayText(En.exercisePosition(position, total), size: 20, lineHeight: 24, maxLines: 1),
          ),
        ),
        const SizedBox(width: 8),
        // Après un chrono, la barre mène déjà à la suite : pas de second « Next exercise », la place reste pour centrer.
        if (vm.intervalStage == IntervalStage.after)
          const SizedBox.square(dimension: roundButtonSmall)
        else
          RoundButton(
            icon: FluideIcons.caretRight,
            size: roundButtonSmall,
            tooltip: En.nextExercise,
            onPressed: vm.hasNext ? () => vm.goToEntry.execute(1) : null,
          ),
      ],
    );
  }
}

/// Le Haut : où on en est, « Finish », et un segment par exercice (E02-REQ-39, 46). Sur la série à faire, [below] porte
/// le rang et le nom de l'exercice sous les segments, fixes eux aussi (E02-REQ-65) : la ligne du haut ne dit plus que
/// le nom de la séance, à côté de « Finish » et du [menu] « ⋯ » (E02-REQ-45.2).
class WorkoutHeader extends StatelessWidget {
  const WorkoutHeader({
    super.key,
    required this.vm,
    required this.onFinish,
    this.restedRound,
    this.menu,
    this.below = const [],
  });
  final WorkoutViewModel vm;
  final VoidCallback onFinish;

  /// Le tour de superset qui vient de finir, pendant son repos.
  final int? restedRound;

  /// Après « Finish » : le menu « ⋯ » des actions rares.
  final Widget? menu;

  /// Sous les segments : le rang et le nom de l'exercice à l'écran.
  final List<Widget> below;

  @override
  Widget build(BuildContext context) {
    final isAllDone = vm.mode == WorkoutMode.allDone;
    final progress = WorkoutProgress.of(vm.workout!, isAllDone ? null : vm.entry, restedRound: restedRound);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                below.isEmpty ? progress.label : vm.workout!.name,
                key: const ValueKey('workout-progress'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              // Un libellé plus long rétrécit : la ligne d'avancement garde sa place.
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width / 2),
              child: OutlineActionButton(
                key: const ValueKey('finish'),
                label: En.finish,
                onPressed: vm.finish.running || vm.abandon.running ? null : onFinish,
              ),
            ),
            if (menu case final menu?) ...[const SizedBox(width: 4), menu],
          ],
        ),
        const SizedBox(height: 12),
        ProgressSegments(stages: progress.stages, semanticsLabel: En.progress(progress.done, progress.stages.length)),
        ...below,
      ],
    );
  }
}

/// La ligne du rang au-dessus du nom : « EXERCISE 2 / 5 · SET 1 / 3 · 6–10 REPS », précédée de « Your turn » en vert
/// quand le repos vient de finir (E02-REQ-43.2, 65.1).
class RankLine extends StatelessWidget {
  const RankLine(this.text, {super.key, this.ready = false});
  final String text;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w600);
    if (!ready) return Text(text.toUpperCase(), key: const ValueKey('set-label'), semanticsLabel: text, style: style);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: En.restOver.toUpperCase(),
            style: TextStyle(color: FluideAccents.of(context).done),
          ),
          TextSpan(text: ' · ${text.toUpperCase()}'),
        ],
      ),
      key: const ValueKey('rest-over'),
      semanticsLabel: En.rankLine([En.restOver, text]),
      style: style,
    );
  }
}

enum _MenuAction { favorite, replace }

/// « ⋯ » en haut de la série : le favori et « Replace », aux mêmes effets qu'à côté du nom (E02-REQ-13 à 20, 45.2). Un
/// menu, pas un écran. null quand il n'y a rien à y mettre (circuit).
Widget? workoutMenu(BuildContext context, WorkoutViewModel vm, {required VoidCallback onReplace}) {
  final entry = vm.entry;
  final canFavorite = entry?.exerciseId != null, canReplace = vm.canReplace;
  if (!canFavorite && !canReplace) return null;
  final scheme = Theme.of(context).colorScheme;
  Widget item(FluideIcons icon, String label, {bool filled = false, Color? color}) => Row(
    children: [
      FluideIcon(icon, size: 20, filled: filled, color: color ?? scheme.onSurface),
      const SizedBox(width: 12),
      Flexible(child: Text(label)),
    ],
  );
  return PopupMenuButton<_MenuAction>(
    key: const ValueKey('workout-menu'),
    tooltip: En.moreActions,
    padding: EdgeInsets.zero,
    position: PopupMenuPosition.under,
    color: scheme.surfaceContainerHighest,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    style: IconButton.styleFrom(
      fixedSize: const Size.square(44),
      minimumSize: const Size.square(44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
    ),
    icon: FluideIcon(FluideIcons.more, color: scheme.onSurface),
    onSelected: (action) => switch (action) {
      _MenuAction.favorite => toggleFavorite(context, vm),
      _MenuAction.replace => onReplace(),
    },
    itemBuilder: (context) {
      final isFavorite = vm.entry?.isFavorite ?? false;
      return [
        if (canFavorite)
          PopupMenuItem(
            key: const ValueKey('favorite'),
            value: _MenuAction.favorite,
            enabled: !vm.toggleFavorite.running,
            child: item(
              FluideIcons.star,
              isFavorite ? En.removeFavorite : En.addFavorite,
              filled: isFavorite,
              color: isFavorite ? scheme.primary : null,
            ),
          ),
        if (canReplace)
          PopupMenuItem(
            key: const ValueKey('replace'),
            value: _MenuAction.replace,
            enabled: !vm.loadReplacements.running && !vm.replace.running,
            child: item(FluideIcons.swap, En.replaceExercise),
          ),
      ];
    },
  );
}

/// Nom de l'exercice en 40, ou en 32 quand il dépasse deux lignes ([compact] : une ligne), avec une action à droite.
class WorkoutTitle extends StatelessWidget {
  const WorkoutTitle(
    this.name, {
    super.key,
    this.overline,
    this.subtitle,
    this.subtitleGap = 8,
    this.trailing,
    this.compact = false,
  });
  final String name;
  final String? overline;
  final InlineSpan? subtitle;
  final double subtitleGap;
  final Widget? trailing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (overline case final overline?) ...[NoteText(overline), const SizedBox(height: 4)],
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final fits = _fits(context, constraints.maxWidth, lines: compact ? 1 : 2);
                      return DisplayTitle(name, size: fits ? 40 : 32);
                    },
                  ),
                ],
              ),
            ),
            if (trailing case final trailing?) ...[const SizedBox(width: 8), trailing],
          ],
        ),
        if (subtitle case final subtitle?) ...[
          SizedBox(height: subtitleGap),
          Text.rich(subtitle, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }

  bool _fits(BuildContext context, double width, {required int lines}) {
    final painter = TextPainter(
      text: TextSpan(
        text: name.toUpperCase(),
        style: DefaultTextStyle.of(context).style.merge(displayStyle(40, height: 1)),
      ),
      maxLines: lines,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: DisplayTitle.maxTextScale),
    )..layout(maxWidth: width);
    final fits = !painter.didExceedMaxLines;
    painter.dispose();
    return fits;
  }
}

/// « Barbell · hamstrings · rest 2:00 », le repos en jaune.
InlineSpan subtitleSpan(BuildContext context, List<String> parts, {String? rest}) => TextSpan(
  children: [
    TextSpan(text: [...parts, if (rest != null) ''].join(' · ')),
    if (rest != null)
      TextSpan(
        text: rest,
        style: TextStyle(color: Theme.of(context).colorScheme.tertiary),
      ),
  ],
);

/// Matériel et muscle d'un exercice.
List<String> entryDetails(WorkoutEntry entry) => [
  En.equipmentName(entry.equipment),
  if (entry.muscle case final muscle?) En.musclePhrase(muscle),
];

/// L'étoile à côté du nom (E02-REQ-45.1) ; rien pour un circuit, qui n'est pas un exercice du catalogue.
Widget? favoriteButton(BuildContext context, WorkoutViewModel vm) {
  final entry = vm.entry;
  if (entry?.exerciseId == null) return null;
  return FavoriteButton(vm: vm, isFavorite: entry!.isFavorite);
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.vm, required this.isFavorite});
  final WorkoutViewModel vm;
  final bool isFavorite;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      key: const ValueKey('favorite'),
      tooltip: isFavorite ? En.removeFavorite : En.addFavorite,
      isSelected: isFavorite,
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(44),
        minimumSize: const Size.square(44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      icon: FluideIcon(
        FluideIcons.star,
        color: isFavorite ? scheme.primary : scheme.onSurfaceVariant,
        filled: isFavorite,
      ),
      onPressed: vm.toggleFavorite.running ? null : () => toggleFavorite(context, vm),
    );
  }
}

/// Met l'exercice en favori, ou l'en retire, puis dit ce que ça change.
Future<void> toggleFavorite(BuildContext context, WorkoutViewModel vm) async {
  final messenger = ScaffoldMessenger.of(context);
  await vm.toggleFavorite.execute();
  showConfirmation(messenger, vm);
}

/// Dit une fois ce qu'un remplacement ou un favori vient de faire.
void showConfirmation(ScaffoldMessengerState messenger, WorkoutViewModel vm) {
  final text = vm.confirmation;
  if (text == null || !messenger.mounted) return;
  vm.clearConfirmation();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

// ——— Photos du mouvement (E02-REQ-41)

/// L'exercice a des photos, ou une liste de mouvements, à montrer.
bool hasMovement(WorkoutEntry entry) => entry.photoAssets.isNotEmpty || entry.moves.isNotEmpty;

/// « Movement », ou « Movements » pour un circuit ; null sans rien à montrer (E02-REQ-28).
Widget? movementButton(BuildContext context, WorkoutEntry entry) => hasMovement(entry)
    ? SecondaryButton(
        key: const ValueKey('movement'),
        label: entry.moves.isEmpty ? En.movement : En.movements,
        icon: FluideIcons.play,
        tooltip: entry.moves.isEmpty ? En.showMovement : En.showMovements,
        onPressed: () => showMovementSheet(context, entry),
      )
    : null;

/// Le même accès, en bouton carré à côté du mouvement en cours d'un chrono.
Widget? movementIconButton(BuildContext context, WorkoutEntry entry) => hasMovement(entry)
    ? RoundButton(
        key: const ValueKey('movement'),
        icon: FluideIcons.play,
        tooltip: entry.moves.isEmpty ? En.showMovement : En.showMovements,
        size: roundButtonSmall,
        radius: 12,
        onPressed: () => showMovementSheet(context, entry),
      )
    : null;

Future<void> showMovementSheet(BuildContext context, WorkoutEntry entry) => showFluideSheet<void>(
  context,
  builder: (context) {
    final assets = entry.photoAssets;
    return FluideSheet(
      title: entry.name,
      children: [
        for (final (i, path) in assets.indexed) ...[
          if (i > 0) const SizedBox(height: 16),
          if (assets.length == 2) ...[
            NoteText(i == 0 ? En.startPosition : En.finishPosition),
            const SizedBox(height: 8),
          ],
          _MovementPhoto(path),
        ],
        // Le Tabata de la maison : chaque exercice avec sa première photo (E02-REQ-28), une fois chacun.
        if (entry.tabataMembers.isNotEmpty)
          for (final (i, member) in {for (final m in entry.tabataMembers) m.name: m}.values.indexed) ...[
            if (i > 0) const SizedBox(height: 16),
            Row(
              key: ValueKey('move-member:${member.id}'),
              children: [
                StepBadge(stage: StepStage.upcoming, number: i + 1),
                const SizedBox(width: 12),
                Expanded(child: Text(member.name, style: Theme.of(context).textTheme.titleMedium)),
              ],
            ),
            if (member.photoAssets.isNotEmpty) ...[const SizedBox(height: 8), _MovementPhoto(member.photoAssets.first)],
          ]
        else
          for (final (i, move) in entry.moves.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 && assets.isEmpty ? 0 : 8),
              child: Row(
                children: [
                  StepBadge(stage: StepStage.upcoming, number: i + 1),
                  const SizedBox(width: 12),
                  Expanded(child: Text(move, style: Theme.of(context).textTheme.titleMedium)),
                ],
              ),
            ),
      ],
    );
  },
);

/// Une photo du mouvement, lue dans les assets de l'app : rien ne passe par le réseau (INV-5). Les photos de
/// free-exercise-db sont en 3/2 : montrées entières, sans recadrage.
class _MovementPhoto extends StatelessWidget {
  const _MovementPhoto(this.path);
  final String path;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: AspectRatio(
      aspectRatio: 3 / 2,
      child: Image(
        key: ValueKey('photo:$path'),
        // Asset exact : pas de variantes de résolution à chercher dans le manifeste.
        image: ExactAssetImage(path),
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    ),
  );
}

/// Le mouvement de la série à faire (E02-REQ-66) : replié, une tuile avec la vignette de la première photo, qui ouvre la
/// feuille du mouvement ; ouvert (première série d'un exercice jamais fait), les photos côte à côte, qu'un tap replie.
/// Toujours plus basses que la charge (E02-REQ-64.2). L'appelant ne la montre que si `hasMovement(entry)` (E02-REQ-28).
class MovementTile extends StatefulWidget {
  const MovementTile({super.key, required this.entry, this.isOpen = false, this.photoHeight = 88});
  final WorkoutEntry entry;

  /// Ouvert à l'arrivée ; seulement avec des photos.
  final bool isOpen;
  final double photoHeight;

  @override
  State<MovementTile> createState() => _MovementTileState();
}

class _MovementTileState extends State<MovementTile> {
  late bool _isOpen = widget.isOpen && widget.entry.photoAssets.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry, scheme = Theme.of(context).colorScheme;
    if (_isOpen) {
      return Semantics(
        button: true,
        label: En.hideTheMove,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _isOpen = false),
          child: Row(
            children: [
              for (final (i, path) in entry.photoAssets.take(2).indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: widget.photoHeight,
                    width: widget.photoHeight * 3 / 2,
                    child: _photo(path, key: ValueKey('inline-photo:$path')),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    final first = entry.photoAssets.firstOrNull;
    return FluideTile(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      onTap: () => showMovementSheet(context, entry),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 64,
              height: 40,
              color: scheme.surfaceContainerHighest,
              alignment: Alignment.center,
              child: first == null
                  ? FluideIcon(FluideIcons.play, color: scheme.primary)
                  : _photo(first, key: ValueKey('move-thumb:$first')),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              En.showTheMove,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: scheme.primary),
            ),
          ),
          const SizedBox(width: 8),
          FluideIcon(FluideIcons.caretRight, color: scheme.primary),
        ],
      ),
    );
  }

  /// Lue dans les assets de l'app, rien ne passe par le réseau (INV-5) ; entière, sans recadrage.
  Widget _photo(String path, {required Key key}) =>
      Image(key: key, image: ExactAssetImage(path), fit: BoxFit.contain, excludeFromSemantics: true);
}

// ——— La valeur en très grand (E02-REQ-36)

/// Étiquette centrée au-dessus d'une valeur ou d'un chrono ; [ready] la fait précéder de « Your turn » en vert quand le
/// repos vient de finir (E02-REQ-43.2).
class ValueLabel extends StatelessWidget {
  const ValueLabel(this.text, {super.key, this.color, this.ready = false});
  final String text;
  final Color? color;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    if (!ready) return DisplayText(text, size: 20, lineHeight: 24, color: color, align: TextAlign.center);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: En.restOver.toUpperCase(),
            style: TextStyle(color: FluideAccents.of(context).done),
          ),
          TextSpan(text: ' · ${text.toUpperCase()}'),
        ],
      ),
      key: const ValueKey('rest-over'),
      semanticsLabel: '${En.restOver} · $text',
      textAlign: TextAlign.center,
      style: displayStyle(20, height: 1.2, color: color ?? Theme.of(context).colorScheme.onSurface),
    );
  }
}

/// La valeur principale d'une série entre − et + : la charge, ou les reps au poids du corps (E02-REQ-36.2).
class MainValue extends StatelessWidget {
  const MainValue({
    super.key,
    required this.vm,
    required this.entry,
    required this.draft,
    this.label,
    this.pulleyRatio,
    this.size = 136,
  });

  final WorkoutViewModel vm;
  final WorkoutEntry entry;
  final SetDraft draft;

  /// Au-dessus de la valeur ; la série à faire le porte dans son en-tête.
  final Widget? label;
  final double? pulleyRatio;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isReps = entry.equipment.isBodyweight;
    final value = isReps ? '${draft.reps}' : formatLoadValue(draft.weightKg, entry.equipment);
    final unit = isReps ? En.repsUnit(draft.reps) : formatLoadUnit(entry.equipment, pulleyRatio);
    return Column(
      children: [
        ?label,
        Row(
          children: [
            RoundButton(
              icon: FluideIcons.minus,
              tooltip: isReps ? En.fewerReps : En.lighter,
              onPressed: isReps ? vm.fewerReps : vm.lighter,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _LargeValue(
                  value,
                  key: const ValueKey('main-value'),
                  size: size,
                  lineHeight: size - 16,
                  color: Theme.of(context).colorScheme.primary,
                  semanticsLabel: '${isReps ? En.repsLabel : En.load}: $value $unit',
                ),
              ),
            ),
            RoundButton(
              icon: FluideIcons.plus,
              tooltip: isReps ? En.moreReps : En.heavier,
              onPressed: isReps ? vm.moreReps : vm.heavier,
            ),
          ],
        ),
        ExcludeSemantics(child: DisplayText(unit, size: 20, lineHeight: 24, align: TextAlign.center)),
      ],
    );
  }
}

/// Une valeur sur une ligne, qui rétrécit si la place manque ; sa hauteur ne change pas avec sa largeur.
class _LargeValue extends StatelessWidget {
  const _LargeValue(
    this.text, {
    super.key,
    required this.size,
    required this.lineHeight,
    required this.color,
    this.semanticsLabel,
    this.textKey,
  });

  final String text;
  final double size, lineHeight;
  final Color color;
  final String? semanticsLabel;
  final Key? textKey;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: lineHeight),
    // Déjà lisible de loin : la taille de texte du téléphone ne l'agrandit pas, la place va au reste.
    child: MediaQuery.withNoTextScaling(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: DisplayText(
          text,
          key: textKey,
          size: size,
          lineHeight: lineHeight,
          color: color,
          maxLines: 1,
          semanticsLabel: semanticsLabel,
        ),
      ),
    ),
  );
}

/// Résultat en très grand, sans réglage : « 8 / 8 », « 6 rounds », « All done ».
class ResultValue extends StatelessWidget {
  const ResultValue(this.text, {super.key, this.textKey});
  final String text;
  final Key? textKey;

  @override
  Widget build(BuildContext context) => Padding(
    // L'italique dépasse un peu de sa boîte à droite.
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: _LargeValue(text, textKey: textKey, size: 112, lineHeight: 96, color: FluideAccents.of(context).done),
  );
}

/// La tuile sous la valeur principale : les reps, ou le lest au poids du corps.
class SecondValueTile extends StatelessWidget {
  const SecondValueTile({
    super.key,
    required this.vm,
    required this.entry,
    required this.draft,
    required this.repsLabel,
  });
  final WorkoutViewModel vm;
  final WorkoutEntry entry;
  final SetDraft draft;
  final String repsLabel;

  @override
  Widget build(BuildContext context) => entry.equipment.isBodyweight
      ? StepperTile(
          key: const ValueKey('second-value'),
          label: En.addedWeight,
          caption: En.addedWeightHint,
          value: formatLoadValue(draft.weightKg, entry.equipment),
          decreaseLabel: En.lighter,
          increaseLabel: En.heavier,
          onDecrease: vm.lighter,
          onIncrease: vm.heavier,
        )
      : StepperTile(
          key: const ValueKey('second-value'),
          label: repsLabel,
          value: '${draft.reps}',
          decreaseLabel: En.fewerReps,
          increaseLabel: En.moreReps,
          onDecrease: vm.fewerReps,
          onIncrease: vm.moreReps,
        );
}

// ——— Charge et reps sous le pouce (E02-REQ-68 à 71)

/// Un − ou un + de 64 (E02-REQ-68.1) : un tap fait un pas ; tenu, il répète son pas, toutes les 250 ms dès que l'appui
/// long est reconnu, puis toutes les 100 ms passée une seconde (E02-REQ-69). Le lâcher arrête tout. Au bout de
/// l'échelle, le pas ne change rien et le ViewModel ne vibre pas.
class HoldButton extends StatefulWidget {
  const HoldButton({super.key, required this.icon, required this.tooltip, required this.onStep});
  final FluideIcons icon;
  final String tooltip;
  final VoidCallback onStep;

  static const size = 64.0;
  static const slowInterval = Duration(milliseconds: 250), fastInterval = Duration(milliseconds: 100);

  /// Tenu depuis cette durée, appui compris, le pas s'accélère.
  static const fastAfter = Duration(seconds: 1);

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> {
  Timer? _timer;

  /// Durée de l'appui, comptée en additionnant les intervalles : pas d'horloge à lire.
  Duration _held = Duration.zero;

  void _start() {
    _stop();
    _held = kLongPressTimeout;
    widget.onStep();
    _next();
  }

  void _next() {
    final interval = _held >= HoldButton.fastAfter ? HoldButton.fastInterval : HoldButton.slowInterval;
    _timer = Timer(interval, () {
      if (!mounted) return;
      _held += interval;
      widget.onStep();
      _next();
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    // L'appui long gagne contre le tap du bouton : pas de pas en plus au lâcher. Le lecteur d'écran garde le tap.
    excludeFromSemantics: true,
    onLongPressStart: (_) => _start(),
    onLongPressEnd: (_) => _stop(),
    onLongPressCancel: _stop,
    child: TooltipTheme(
      // Pas de bulle à l'appui long : il répète le pas. La bulle garde le nom de l'action pour le lecteur d'écran.
      data: TooltipTheme.of(context).copyWith(triggerMode: TooltipTriggerMode.manual),
      child: RoundButton(
        icon: widget.icon,
        tooltip: widget.tooltip,
        size: HoldButton.size,
        iconSize: 24,
        radius: 16,
        onPressed: widget.onStep,
      ),
    ),
  );
}

/// Une valeur de la série et ses − + côte à côte à droite, côté pouce (E02-REQ-71.2). [ThumbValue.large] : la valeur
/// principale en très grand, puis son unité, le tout touchable s'il y a [onValueTap] ; sinon une tuile de 72 : le nom à
/// gauche, puis la valeur en 44. Texte agrandi, la tuile passe le nom au-dessus de la valeur.
class ThumbValue extends StatelessWidget {
  const ThumbValue({
    super.key,
    required this.label,
    this.caption,
    required this.value,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onDecrease,
    required this.onIncrease,
    this.onValueTap,
  }) : unit = null,
       size = null,
       lineHeight = null,
       valueKey = null;

  const ThumbValue.large({
    super.key,
    required this.label,
    required this.value,
    required String this.unit,
    required double this.size,
    required double this.lineHeight,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onDecrease,
    required this.onIncrease,
    this.onValueTap,
    this.valueKey,
  }) : caption = null;

  /// Le nom de la valeur : à l'écran dans la tuile, lu par le lecteur d'écran sur la valeur en grand.
  final String label;
  final String? caption;
  final String value;
  final String? unit;
  final double? size, lineHeight;
  final String decreaseLabel, increaseLabel;
  final VoidCallback onDecrease, onIncrease;

  /// Un tap sur la valeur : les charges proches (E02-REQ-70.1).
  final VoidCallback? onValueTap;
  final Key? valueKey;

  /// Hauteur de la ligne d'unité sous la valeur en grand.
  static const unitLine = 20.0;

  /// Hauteur de la tuile : 64 et 4 de chaque côté.
  static const tileHeight = HoldButton.size + 8;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      HoldButton(icon: FluideIcons.minus, tooltip: decreaseLabel, onStep: onDecrease),
      const SizedBox(width: 8),
      HoldButton(icon: FluideIcons.plus, tooltip: increaseLabel, onStep: onIncrease),
    ];
    return size == null ? _tile(context, buttons) : _large(context, buttons);
  }

  /// La valeur, touchable s'il y a [onValueTap], avec l'indication du choix rapide.
  Widget _tappable(Widget child, {required double radius}) => switch (onValueTap) {
    null => child,
    final onTap => Semantics(
      button: true,
      hint: En.nearbyWeightsHint,
      child: InkWell(
        key: const ValueKey('pick-load'),
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: child,
      ),
    ),
  };

  Widget _large(BuildContext context, List<Widget> buttons) {
    final value = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            // L'italique dépasse un peu de sa boîte à droite.
            padding: const EdgeInsets.only(right: 8),
            child: _LargeValue(
              this.value,
              key: valueKey,
              size: size!,
              lineHeight: lineHeight!,
              color: Theme.of(context).colorScheme.primary,
              semanticsLabel: '$label: ${this.value} $unit',
            ),
          ),
        ),
        ExcludeSemantics(child: DisplayText(unit!, size: 20, lineHeight: unitLine, maxLines: 1)),
      ],
    );
    return Row(
      children: [
        Expanded(child: _tappable(value, radius: 16)),
        const SizedBox(width: 8),
        ...buttons,
      ],
    );
  }

  Widget _tile(BuildContext context, List<Widget> buttons) {
    final theme = Theme.of(context), isLarge = usesLargeText(context);
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.textTheme.titleMedium),
        if (caption case final caption?) Text(caption, style: theme.textTheme.bodySmall),
      ],
    );
    final number = _tappable(
      ConstrainedBox(
        // Une valeur trop longue rétrécit : les − + gardent leurs 64.
        constraints: const BoxConstraints(minWidth: 44, maxWidth: 112, minHeight: HoldButton.size),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: DisplayText(value, size: 44, maxLines: 1, semanticsLabel: '$label: $value'),
            ),
          ),
        ),
      ),
      radius: 12,
    );
    final row = Row(
      children: [
        if (isLarge)
          Expanded(
            child: Align(alignment: Alignment.centerLeft, child: number),
          )
        else ...[
          Expanded(
            child: Padding(padding: const EdgeInsets.only(right: 8), child: name),
          ),
          number,
        ],
        const SizedBox(width: 4),
        ...buttons,
      ],
    );
    return FluideTile(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: isLarge
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(padding: const EdgeInsets.only(top: 8, right: 12), child: name),
                const SizedBox(height: 4),
                row,
              ],
            )
          : row,
    );
  }
}

/// Effort facultatif, de 7 à 10 (E02-REQ-42), en contrôle segmenté sur une ligne (E02-REQ-67.1) : un tap choisit, un
/// second tap sur le même segment retire. À gauche, deux lignes fixes : « Effort », puis une indication courte ; la
/// tuile garde sa hauteur quand on choisit ou retire un effort. Texte agrandi ou tuile étroite (moins de 320, un écran
/// de moins de 360 de large) : le libellé passe au-dessus des segments.
class EffortTile extends StatelessWidget {
  const EffortTile({super.key, required this.selected, required this.onToggle});
  final double? selected;
  final ValueChanged<int> onToggle;

  static const _narrow = 320.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = Column(
      key: const ValueKey('effort-hint'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(En.rpeLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
        Text(
          En.effortHint(selected),
          semanticsLabel: selected == null ? En.optional : En.effortLeft(selected!),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = usesLargeText(context) || constraints.maxWidth < _narrow;
        final segments = Row(
          mainAxisSize: isStacked ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (final (i, rpe) in rpeChoices.indexed) ...[
              if (i > 0) const SizedBox(width: 4),
              if (isStacked) Expanded(child: _chip(context, rpe)) else SizedBox(width: 48, child: _chip(context, rpe)),
            ],
          ],
        );
        return FluideTile(
          // Le libellé aligné sur « Reps », à 16 du bord ; les segments à 4.
          padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
          child: isStacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(padding: const EdgeInsets.only(top: 8, right: 12), child: label),
                    const SizedBox(height: 8),
                    segments,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: label),
                    const SizedBox(width: 8),
                    segments,
                  ],
                ),
        );
      },
    );
  }

  Widget _chip(BuildContext context, int rpe) {
    final scheme = Theme.of(context).colorScheme;
    final isSelected = selected == rpe;
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: En.rpeChip(rpe),
      excludeSemantics: true,
      onTap: () => onToggle(rpe),
      child: ValueChip(
        key: ValueKey('rpe:$rpe'),
        text: '$rpe',
        color: isSelected ? FluideAccents.of(context).effort : scheme.surfaceContainerHighest,
        textColor: isSelected ? scheme.surface : scheme.onSurfaceVariant,
        onTap: () => onToggle(rpe),
      ),
    );
  }
}

/// Puce de 44 : un effort, un round, une série.
class ValueChip extends StatelessWidget {
  const ValueChip({
    super.key,
    required this.text,
    required this.color,
    required this.textColor,
    this.hasCheck = false,
    this.outline,
    this.onTap,
  });

  final String text;
  final Color color;
  final Color textColor;
  final bool hasCheck;
  final Color? outline;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: outline == null ? BorderSide.none : BorderSide(color: outline!, width: 2),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasCheck) ...[FluideIcon(FluideIcons.check, color: textColor), const SizedBox(width: 4)],
              DisplayText(text, size: 20, color: textColor, maxLines: 1),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Puces en grille, [columns] par ligne, de largeur égale.
class ChipGrid extends StatelessWidget {
  const ChipGrid({super.key, required this.columns, required this.chips});
  final int columns;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var start = 0; start < chips.length; start += columns) ...[
        if (start > 0) const SizedBox(height: 8),
        Row(
          children: [
            for (var i = start; i < start + columns; i++) ...[
              if (i > start) const SizedBox(width: 8),
              Expanded(child: i < chips.length ? chips[i] : const SizedBox.shrink()),
            ],
          ],
        ),
      ],
    ],
  );
}

/// Une phrase centrée avec son icône : ce qui s'enchaîne, la série d'avant.
class IconLine extends StatelessWidget {
  const IconLine({super.key, required this.icon, required this.color, required this.text, this.textKey, this.trailing});
  final FluideIcons icon;
  final Color color;
  final String text;
  final Key? textKey;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      FluideIcon(icon, color: color),
      const SizedBox(width: 8),
      Flexible(child: NoteText(text, key: textKey)),
      if (trailing case final trailing?) ...[const SizedBox(width: 8), trailing],
    ],
  );
}

/// La même phrase dans une carte, sous un chrono : « Next: Bicycle crunch ».
class NextCard extends StatelessWidget {
  const NextCard({super.key, required this.text, this.textKey});
  final String text;
  final Key? textKey;

  @override
  Widget build(BuildContext context) => FluideTile(
    radius: 12,
    child: Row(
      children: [
        FluideIcon(FluideIcons.link, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(child: NoteText(text, key: textKey)),
      ],
    ),
  );
}

/// La série à venir sous le chrono du repos : l'exercice, son rang, sa charge × reps en grand et en bleu, pour préparer
/// ses disques d'un coup d'œil (E02-REQ-62). Un tap la prépare, sauf pour un format chronométré, réglé sur son écran.
class UpNextCard extends StatelessWidget {
  const UpNextCard({super.key, required this.name, this.rank, this.value, this.onTap, this.compact = false});

  final String name;

  /// « Set 2 / 3 », « Round 2 / 3 », ou le format d'un chrono.
  final String? rank;

  /// « 62.5 kg × 10 » ; rien pour un format chronométré.
  final String? value;
  final VoidCallback? onTap;

  /// La valeur en 32 au lieu de 40, sur un écran court.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme, valueSize = compact ? 32.0 : 40.0;
    final overline = En.upNextOverline(rank);
    return Semantics(
      container: true,
      button: onTap != null,
      label: En.upNextLabel(name, rank: rank, value: value),
      child: FluideTile(
        radius: 20,
        padding: const EdgeInsets.all(16),
        onTap: onTap,
        child: ExcludeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      overline.toUpperCase(),
                      key: const ValueKey('up-next-rank'),
                      style: theme.textTheme.bodySmall?.copyWith(color: scheme.primary, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      key: const ValueKey('up-next-name'),
                      // Texte agrandi : le nom passe à la ligne, comme dans les rangées de séries.
                      maxLines: usesLargeText(context) ? 4 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (value case final value?) ...[
                      const SizedBox(height: 8),
                      MediaQuery.withClampedTextScaling(
                        maxScaleFactor: DisplayTitle.maxTextScale,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: DisplayText(
                            value,
                            key: const ValueKey('up-next-value'),
                            size: valueSize,
                            lineHeight: valueSize,
                            color: scheme.primary,
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onTap != null) ...[const SizedBox(width: 8), FluideIcon(FluideIcons.pencil, color: scheme.onSurface)],
            ],
          ),
        ),
      ),
    );
  }
}

/// Chrono en très grand, sur une ligne : il rétrécit si la place manque (petit écran, grande taille de texte).
class BigClock extends StatelessWidget {
  const BigClock(this.text, {super.key, required this.textKey, required this.color, this.compact = false});
  final String text;
  final Key textKey;
  final Color color;

  /// Plus petit, sur un écran court : la suite tient dessous (E02-REQ-62.1).
  final bool compact;

  @override
  Widget build(BuildContext context) =>
      _LargeValue(text, textKey: textKey, size: compact ? 112 : 168, lineHeight: compact ? 96 : 140, color: color);
}

/// Le chrono et sa règle graduée : étiquette, temps restant, part qui reste.
class ClockBlock extends StatelessWidget {
  const ClockBlock({
    super.key,
    required this.label,
    this.labelKey,
    required this.clockKey,
    required this.remainingSeconds,
    required this.totalSeconds,
    required this.color,
    this.compact = false,
  });

  final String label;
  final Key? labelKey;
  final Key clockKey;
  final int remainingSeconds, totalSeconds;
  final Color color;

  /// Le chrono en plus petit, sur un écran court.
  final bool compact;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ValueLabel(label, key: labelKey, color: color),
      BigClock(formatClock(remainingSeconds), textKey: clockKey, color: color, compact: compact),
      const SizedBox(height: 12),
      GraduatedRuler(
        totalSeconds: totalSeconds,
        remainingSeconds: remainingSeconds,
        color: color,
        formatLabel: formatClock,
      ),
    ],
  );
}

// ——— Séries notées

/// Une série : sa pastille, sa charge et ses reps, un détail, et le crayon si elle se touche.
class SetRow extends StatelessWidget {
  const SetRow({
    super.key,
    required this.stage,
    this.number,
    required this.text,
    this.detail,
    this.trailing,
    this.onTap,
    this.isHighlighted = false,
    this.hasPencil = true,
    this.minHeight = 44,
  });

  final StepStage stage;
  final int? number;
  final String text;
  final String? detail;

  /// Détail calé à droite, jamais coupé : c'est [text] qui l'est.
  final String? trailing;
  final VoidCallback? onTap;
  final bool isHighlighted;

  /// Le tap corrige ou règle ; sans crayon, il choisit la rangée.
  final bool hasPencil;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme, isLarge = usesLargeText(context);
    final detailStyle = theme.textTheme.bodySmall?.copyWith(color: isHighlighted ? scheme.onSurfaceVariant : null);
    // Texte agrandi : tout se suit et passe à la ligne.
    final details = [detail, if (isLarge) trailing].nonNulls.where((d) => d.isNotEmpty).join(' · ');
    return FluideTile(
      color: isHighlighted ? scheme.surfaceContainerHighest : Colors.transparent,
      padding: const EdgeInsets.only(left: 8, right: 12),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Row(
          children: [
            StepBadge(stage: stage, number: number),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: text),
                    if (details.isNotEmpty) TextSpan(text: '  $details', style: detailStyle),
                  ],
                ),
                maxLines: isLarge ? 4 : 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (trailing case final trailing? when !isLarge) ...[
              const SizedBox(width: 12),
              Text(trailing, style: detailStyle),
            ],
            if (onTap != null && hasPencil) ...[
              const SizedBox(width: 8),
              FluideIcon(FluideIcons.pencil, color: isHighlighted ? scheme.onSurface : scheme.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ouvre la correction d'une série notée de [entry] : tout de suite s'il n'y en a qu'une, sinon après l'avoir choisie
/// dans la liste (E02-REQ-08, E07-REQ-09).
Future<void> pickNotedSet(BuildContext context, WorkoutViewModel vm, WorkoutEntry entry) async {
  if (entry.sets.length == 1) return vm.startCorrection(entry.sets.single.id);
  final id = await showFluideSheet<String>(
    context,
    builder: (context) => FluideSheet(
      title: entry.isTimed ? En.roundsTitle : En.doneSetsTitle,
      children: [
        NoteText(entry.isTimed ? En.roundsFixLater : En.tapToCorrect),
        const SizedBox(height: 8),
        for (final s in entry.sets) notedSetRow(entry, s, onTap: () => Navigator.of(context).pop(s.id)),
      ],
    ),
  );
  if (id != null) vm.startCorrection(id);
}

/// La rangée d'une série notée ; [name] : l'exercice, quand la liste en mêle plusieurs.
SetRow notedSetRow(WorkoutEntry entry, NotedSet set, {required VoidCallback onTap, String? name}) => SetRow(
  key: ValueKey('set:${set.id}'),
  stage: StepStage.done,
  text: formatSet(set.weightKg, set.reps, entry.equipment, set.pulleyRatio),
  detail: [?name, if (set.rpe case final rpe?) En.rpeOf(rpe)].join(' · '),
  onTap: onTap,
);

// ——— Bande du tour (E07-REQ-16.1)

/// Une case par exercice d'un superset ou d'un AMRAP, dans l'ordre : fait, à toi, à venir. Un exercice fait se touche
/// pour corriger sa série, un exercice à venir pour y aller.
class RoundBand extends StatelessWidget {
  const RoundBand({super.key, required this.tiles, required this.onCorrect, this.onNow, this.onOpen});

  final List<RoundTile> tiles;

  /// Corriger les séries d'un exercice fait.
  final ValueChanged<WorkoutEntry> onCorrect;

  /// Tap sur l'exercice en cours ; null : rien à y faire.
  final VoidCallback? onNow;

  /// Reçoit l'id de l'exercice à venir ; null : l'ordre est fixé (AMRAP lancé), il ne s'ouvre pas.
  final ValueChanged<String>? onOpen;

  /// Au-delà, les cases sont trop étroites : elles passent à la ligne.
  static const _perRow = 3;

  @override
  Widget build(BuildContext context) {
    // Texte agrandi : une case par ligne.
    final perRow = usesLargeText(context) ? 1 : (tiles.length == 4 ? 2 : _perRow);
    final isVertical = tiles.length > 2 && perRow > 2;
    return FluideTile(
      radius: 20,
      padding: const EdgeInsets.all(4),
      child: Column(
        children: [
          for (var start = 0; start < tiles.length; start += perRow)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = start; i < start + perRow && (i < tiles.length || start > 0); i++)
                    Expanded(
                      child: i < tiles.length ? _tile(context, tiles[i], i + 1, isVertical) : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, RoundTile tile, int number, bool isVertical) {
    final theme = Theme.of(context), entry = tile.entry;
    // Case étroite : la charge sans le rapport de la poulie, lu sous la valeur en grand.
    final set = formatSet(tile.weightKg, tile.reps, entry.equipment, null);
    final (stage, text, state) = switch (tile.state) {
      RoundTileState.done => (StepStage.done, set, En.roundDone),
      RoundTileState.now => (StepStage.current, En.restOver, set),
      RoundTileState.upcoming => (StepStage.upcoming, set, En.roundUpcoming),
      RoundTileState.finished => (StepStage.done, En.roundFinished, En.summarySets(entry.sets.length)),
    };
    final onTap = switch (tile.state) {
      RoundTileState.now => onNow,
      RoundTileState.done || RoundTileState.finished => () => onCorrect(entry),
      RoundTileState.upcoming => onOpen == null ? null : () => onOpen!(entry.id),
    };
    final badge = StepBadge(stage: stage, number: number);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // La charge rétrécit plutôt que d'être coupée.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, maxLines: 1, style: theme.textTheme.titleMedium),
        ),
        Text(
          entry.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
    // Une case, un élément pour le lecteur d'écran : l'exercice, son état et sa charge.
    return Semantics(
      key: ValueKey('round:${tile.state.name}:${entry.id}'),
      container: true,
      button: onTap != null,
      label: '${entry.name}, $text, $state',
      onTap: onTap,
      excludeSemantics: true,
      child: FluideTile(
        color: tile.state == RoundTileState.now ? theme.colorScheme.surfaceContainerHighest : Colors.transparent,
        padding: const EdgeInsets.all(8),
        onTap: onTap,
        child: isVertical
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [badge, const SizedBox(height: 4), words])
            : Row(
                children: [
                  badge,
                  const SizedBox(width: 8),
                  Expanded(child: words),
                ],
              ),
      ),
    );
  }
}

/// Message d'erreur en tête d'écran, tiré de `en.dart`.
class MessageBanner extends StatelessWidget {
  const MessageBanner({super.key, required this.message, required this.onClose});
  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final accents = FluideAccents.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Semantics(
        liveRegion: true,
        child: FluideTile(
          color: accents.dangerSoft,
          padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(message, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: accents.danger)),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: FluideIcon(FluideIcons.close, color: accents.danger),
                onPressed: onClose,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ——— Formats chronométrés

/// « Skip » : passe le format sans le faire.
class SkipButton extends StatelessWidget {
  const SkipButton({super.key, required this.vm});
  final WorkoutViewModel vm;

  @override
  Widget build(BuildContext context) => SecondaryButton(
    key: const ValueKey('skip-format'),
    label: En.skipFormat,
    icon: FluideIcons.skip,
    onPressed: vm.passTimed.execute,
  );
}

/// Un réglage ou un résultat court : sa valeur, puis ce qu'elle mesure.
class FactTile extends StatelessWidget {
  const FactTile({super.key, required this.value, required this.caption, this.size = 24, this.color});
  final String value;
  final String caption;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => FluideTile(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: DisplayText(value, size: size, color: color, maxLines: 1),
        ),
        FittedBox(fit: BoxFit.scaleDown, child: NoteText(caption)),
      ],
    ),
  );
}

/// Un autre chrono tourne : il faut l'arrêter avant d'en lancer un.
class OtherClockNote extends StatelessWidget {
  const OtherClockNote(this.other, {super.key});
  final WorkoutEntry other;

  @override
  Widget build(BuildContext context) =>
      NoteText(En.clockRunningElsewhere(other.isAmrap ? En.formatName(other.format) : other.name));
}

/// Après un chrono : la suite, sur toute la largeur.
class ContinueActions extends StatelessWidget {
  const ContinueActions({super.key, required this.vm});
  final WorkoutViewModel vm;

  @override
  Widget build(BuildContext context) => PrimaryButton(
    key: const ValueKey('interval-next'),
    label: vm.hasNext ? En.nextExercise : En.continueClock,
    onPressed: vm.passTimed.execute,
  );
}

/// Une série ou un round noté, en puce verte ; un tap la corrige. [showsLoad] : « 80 × 10 » au lieu des reps seules.
class NotedSetChip extends StatelessWidget {
  const NotedSetChip({
    super.key,
    required this.vm,
    required this.entry,
    required this.set,
    required this.number,
    this.hasCheck = false,
    this.showsLoad = false,
  });

  final WorkoutViewModel vm;
  final WorkoutEntry entry;
  final NotedSet set;
  final int number;
  final bool hasCheck, showsLoad;

  @override
  Widget build(BuildContext context) {
    final accents = FluideAccents.of(context);
    final full = formatSet(set.weightKg, set.reps, entry.equipment, set.pulleyRatio);
    final hasLoad = showsLoad && (set.weightKg > 0 || !entry.equipment.isBodyweight);
    void correct() => vm.startCorrection(set.id);
    return Semantics(
      container: true,
      button: true,
      label: entry.isTimed ? En.roundChip(number, full, En.roundDone) : En.previousSet(number, full),
      hint: En.tapToCorrect,
      excludeSemantics: true,
      onTap: correct,
      child: ValueChip(
        key: ValueKey('set:${set.id}'),
        text: hasLoad ? '${formatLoadValue(set.weightKg, entry.equipment)} × ${set.reps}' : '${set.reps}',
        color: accents.doneSoft,
        textColor: accents.done,
        hasCheck: hasCheck,
        onTap: correct,
      ),
    );
  }
}

/// Arrêter un chrono, après confirmation (4.5).
Future<bool> showStopSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async =>
    await showFluideSheet<bool>(
      context,
      builder: (context) => FluideSheet(
        title: title,
        actions: [
          PrimaryButton(
            key: const ValueKey('confirm-stop'),
            label: confirmLabel,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          FlatActionButton(label: En.continueClock, onPressed: () => Navigator.of(context).pop(false)),
        ],
        children: [NoteText(message)],
      ),
    ) ??
    false;
