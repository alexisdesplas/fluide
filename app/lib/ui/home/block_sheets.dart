// La pastille du bloc, sur Aujourd'hui et sur Progress, et la feuille qu'elle ouvre (E06, maquettes 9.2 et 9.5) : la
// semaine dans son bloc. Le deload se mérite et ne s'avance plus (E06-REQ-76, 77).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import 'block_controller.dart';

/// « Week 3 / 4 » ou « Deload », en violet : 44 de haut, 48 au toucher. Avec [number], sur Progress : « Block 2 · Week
/// 1/4 » ou « Block 2 · Deload » (E06-REQ-32.5), les semaines du bloc comptées de son départ à son deload.
class BlockBadge extends StatelessWidget {
  const BlockBadge({super.key, required this.controller, required this.block, this.number});
  final BlockController controller;
  final BlockPosition block;

  /// Le numéro du bloc ; null : Aujourd'hui, la semaine seule.
  final int? number;

  @override
  Widget build(BuildContext context) {
    final accents = FluideAccents.of(context);
    return Semantics(
      hint: En.openBlock,
      child: FilledButton(
        key: const ValueKey('block'),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
          backgroundColor: accents.blockSoft,
          foregroundColor: accents.block,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
          tapTargetSize: MaterialTapTargetSize.padded,
          visualDensity: VisualDensity.standard,
        ),
        onPressed: () => showBlockSheet(context, controller),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: DisplayText(
                  switch (number) {
                    null => block.isDeload ? En.deload : En.blockWeek(block.week, blockTrainingWeeks),
                    final n =>
                      block.isDeload
                          ? En.numberedBlockDeload(n)
                          : En.numberedBlockWeek(n, block.week, block.trainingWeeks),
                  },
                  size: 20,
                  color: accents.block,
                  maxLines: 1,
                ),
              ),
            ),
            const SizedBox(width: 4),
            FluideIcon(FluideIcons.caretRight, size: 16, color: accents.block),
          ],
        ),
      ),
    );
  }
}

/// La feuille du bloc ; « See the block review » ouvre le bilan (E06-REQ-18).
Future<void> showBlockSheet(BuildContext context, BlockController controller) async {
  final router = GoRouter.of(context);
  final isReview = await showFluideSheet<bool>(
    context,
    builder: (context) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) => switch (controller.block) {
        final block? => _BlockSheet(block: block),
        null => const SizedBox.shrink(),
      },
    ),
  );
  if (isReview != true) return;
  controller.reviewOpened();
  router.push(Routes.blockReview);
}

/// Où en est le bloc (9.2), ou la semaine de deload (9.5).
class _BlockSheet extends StatelessWidget {
  const _BlockSheet({required this.block});
  final BlockPosition block;

  @override
  Widget build(BuildContext context) => FluideSheet(
    title: block.isDeload ? En.deloadWeek : En.blockWeek(block.week, blockTrainingWeeks),
    subtitle: En.weekDates(block.monday, block.sunday),
    gap: 20,
    listKey: const ValueKey('block-sheet'),
    actions: [
      if (block.isDeload && block.weeksDone >= 1)
        FlatActionButton(
          key: const ValueKey('see-review'),
          label: En.seeBlockReview,
          onPressed: () => Navigator.of(context).pop(true),
        ),
    ],
    children: [
      _BlockBar(block: block),
      const SizedBox(height: 20),
      _Paragraph(
        block.isDeload
            ? En.deloadExplained(block.nextStart, isAdvanced: block.isDeloadAdvanced)
            : En.blockExplained(block.deloadStart),
      ),
    ],
  );
}

/// Les semaines du bloc : vertes une fois faites, violette pour celle-ci, éteintes à venir ou sautées.
class _BlockBar extends StatelessWidget {
  const _BlockBar({required this.block});
  final BlockPosition block;

  @override
  Widget build(BuildContext context) => Semantics(
    label: En.blockWeeksDone(block.weeksDone, blockTrainingWeeks),
    excludeSemantics: true,
    child: Row(
      children: [
        for (var week = 1; week <= blockTrainingWeeks; week++) ...[
          Expanded(
            child: _WeekSegment(
              label: '$week',
              stage: week <= block.weeksDone
                  ? StepStage.done
                  : week == block.week && !block.isDeload
                  ? StepStage.current
                  : StepStage.upcoming,
            ),
          ),
          const SizedBox(width: 4),
        ],
        Expanded(
          child: _WeekSegment(label: En.deload, stage: block.isDeload ? StepStage.current : StepStage.upcoming),
        ),
      ],
    ),
  );
}

class _WeekSegment extends StatelessWidget {
  const _WeekSegment({required this.label, required this.stage});
  final String label;
  final StepStage stage;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme, accents = FluideAccents.of(context);
    final (line, text) = switch (stage) {
      StepStage.done => (accents.done, accents.done),
      StepStage.current => (accents.block, accents.block),
      StepStage.upcoming => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    };
    final thickness = stage == StepStage.current ? 12.0 : 8.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: thickness,
          decoration: BoxDecoration(color: line, borderRadius: BorderRadius.circular(thickness)),
        ),
        const SizedBox(height: 8),
        // Même hauteur pour tous : « Deload », réduit quand le texte est agrandi, ne décale pas son trait.
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(20),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: DisplayText(label, size: 20, color: text, maxLines: 1),
          ),
        ),
      ],
    );
  }
}

/// Texte de 16 d'une feuille.
class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: Theme.of(context).textTheme.bodyMedium);
}
