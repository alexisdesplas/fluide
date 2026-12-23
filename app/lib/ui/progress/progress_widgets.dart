// Ce que les écrans de Progress partagent : relire au retour dans l'app, l'échec de lecture, les étiquettes de tendance,
// la ligne d'un exercice et l'en-tête des écrans ouverts depuis Progress.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import 'lift_format.dart';
import 'progress_view_model.dart';

/// Montre [builder] une fois Progress lu ; avant, une attente ; en échec, le message et « Try again » (13.8).
class ProgressReader extends StatefulWidget {
  const ProgressReader({super.key, required this.viewModel, required this.padding, required this.builder, this.title});
  final ProgressViewModel viewModel;
  final EdgeInsets padding;

  /// Au-dessus du message d'échec.
  final Widget? title;
  final List<Widget> Function(BuildContext context, ProgressOverview overview) builder;

  @override
  State<ProgressReader> createState() => _ProgressReaderState();
}

class _ProgressReaderState extends State<ProgressReader> {
  // L'app reste ouverte d'un jour à l'autre : au retour, tout est relu à la bonne date.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => widget.viewModel.refresh());
  }

  /// Un onglet caché ou un écran posé dessus coupent les tickers : l'écran ne se voit plus.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.viewModel.setVisible(TickerMode.valuesOf(context).enabled);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.viewModel,
    builder: (context, _) {
      if (widget.viewModel.loading) return const Center(child: CircularProgressIndicator());
      final overview = widget.viewModel.overview;
      return ListView(
        key: const ValueKey('progress-list'),
        padding: widget.padding,
        children: overview != null
            ? widget.builder(context, overview)
            : [
                if (widget.title case final title?) ...[title, const SizedBox(height: 16)],
                ReadErrorTile(name: 'progress', message: En.progressReadError, onRetry: widget.viewModel.refresh),
              ],
      );
    },
  );
}

/// Une lecture impossible et « Try again », partagés avec le bilan de bloc. [name] : début des clés.
class ReadErrorTile extends StatelessWidget {
  const ReadErrorTile({super.key, required this.name, required this.message, required this.onRetry});
  final String name, message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final accents = FluideAccents.of(context);
    return Semantics(
      liveRegion: true,
      child: FluideTile(
        key: ValueKey('$name-error'),
        color: accents.dangerSoft,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FluideIcon(FluideIcons.warning, color: accents.danger),
                const SizedBox(width: 8),
                Expanded(child: NoteText(message)),
              ],
            ),
            const SizedBox(height: 12),
            FlatActionButton(
              key: ValueKey('$name-retry'),
              label: En.tryAgain,
              height: roundButtonSmall,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// « Up » : le mouvement a monté depuis la semaine 1 du bloc, dans son bilan (E06-REQ-21.2).
class LiftUpTag extends StatelessWidget {
  const LiftUpTag(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final accents = FluideAccents.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(color: accents.doneSoft, borderRadius: const BorderRadius.all(Radius.circular(8))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FluideIcon(FluideIcons.trend, color: accents.done),
          const SizedBox(width: 4),
          Flexible(child: DisplayText(label, size: 16, color: accents.done)),
        ],
      ),
    );
  }
}

/// Une tendance (15.1, 18.1, 18.3) : une flèche et un mot, jamais la couleur seule (E06-REQ-74.4). Up et Holding en
/// vert, Flat en neutre, Down en orange, sans reproche (E06-REQ-46.2). [label] : « Up +15 kg », « Holding », « Up 12 ».
class TrendTag extends StatelessWidget {
  const TrendTag({super.key, required this.trend, required this.label, this.semanticsLabel});
  final LiftTrend trend;
  final String label;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final accents = FluideAccents.of(context), scheme = Theme.of(context).colorScheme;
    final (icon, color, background) = switch (trend) {
      LiftTrend.up => (FluideIcons.trend, accents.done, accents.doneSoft),
      LiftTrend.holding => (FluideIcons.check, accents.done, accents.doneSoft),
      LiftTrend.flat => (FluideIcons.arrowRight, scheme.onSurface, scheme.surfaceContainerHighest),
      LiftTrend.down => (FluideIcons.trendDown, accents.effort, accents.effortSoft),
    };
    return _Tag(icon: icon, color: color, background: background, label: label, semanticsLabel: semanticsLabel);
  }
}

/// Un état sans tendance, en neutre : « One week so far », « Deload only » (18.5).
class NeutralTag extends StatelessWidget {
  const NeutralTag(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => _Tag(
    color: Theme.of(context).colorScheme.onSurfaceVariant,
    background: Theme.of(context).colorScheme.surfaceContainerHighest,
    label: label,
  );
}

class _Tag extends StatelessWidget {
  const _Tag({required this.color, required this.background, required this.label, this.icon, this.semanticsLabel});
  final FluideIcons? icon;
  final Color color, background;
  final String label;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 24),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: background, borderRadius: const BorderRadius.all(Radius.circular(8))),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon case final icon?) ...[FluideIcon(icon, color: color), const SizedBox(width: 4)],
        Flexible(
          child: DisplayText(label, size: 16, color: color, semanticsLabel: semanticsLabel),
        ),
      ],
    ),
  );
}

/// Un exercice dans une liste (15.1, 18.1) : son nom, sa dernière meilleure série et son jour, puis à droite sa tendance
/// ou son état. Un tap ouvre son écran ; un mouvement choisi jamais fait n'a rien à ouvrir (E06-REQ-15.2). Texte agrandi,
/// l'étiquette passe sous le nom.
class LiftRow extends StatelessWidget {
  const LiftRow({
    super.key,
    required this.lift,
    required this.day,
    this.hasChevron = false,
    this.padding,
    this.backLabel,
  });
  final LiftOverview lift;
  final DateTime day;
  final bool hasChevron;
  final EdgeInsets? padding;

  /// Le nom de cet écran, au retour de l'exercice ; null : « Lifts ».
  final String? backLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), isLarge = usesLargeText(context);
    final isOpen = lift.progress != null;
    final trend = lift.trend, tagText = formatTrendTag(lift), state = formatPeriodState(lift);
    final Widget? tag = trend != null && tagText != null
        ? TrendTag(trend: trend, label: tagText)
        : state == null
        ? null
        : Text(state, style: theme.textTheme.bodySmall?.copyWith(color: FluideAccents.of(context).textMuted));
    return Semantics(
      button: isOpen,
      child: InkWell(
        key: ValueKey('lift-${lift.exerciseId}'),
        onTap: isOpen ? () => context.push(Routes.progressLift(lift.exerciseId), extra: backLabel) : null,
        child: Padding(
          padding: padding ?? const EdgeInsets.symmetric(vertical: 8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(lift.name, style: theme.textTheme.titleMedium),
                      Text(formatLiftLine(lift, day: day), style: theme.textTheme.bodySmall),
                      if (tag != null && isLarge) ...[const SizedBox(height: 4), tag],
                    ],
                  ),
                ),
                if (tag != null && !isLarge) ...[const SizedBox(width: 8), tag],
                if (hasChevron && isOpen) ...[
                  const SizedBox(width: 8),
                  FluideIcon(FluideIcons.caretRight, color: theme.colorScheme.onSurfaceVariant),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Le statut d'un muscle, en petit (18.1) : « Weak point », « Maintain ».
class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});
  final MuscleStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    final isWeak = status == MuscleStatus.weakPoint;
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: isWeak ? accents.lateSoft : theme.colorScheme.surfaceContainerHighest,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      // Centré dans ses 24 px, comme LiftUpTag.
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              En.statusName(status),
              style: theme.textTheme.bodySmall?.copyWith(
                color: isWeak ? accents.late : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un écran ouvert depuis Progress : retour et nom de l'écran d'avant, puis son contenu qui défile.
class ProgressDetailScaffold extends StatelessWidget {
  const ProgressDetailScaffold({super.key, required this.backLabel, required this.viewModel, required this.builder});
  final String backLabel;
  final ProgressViewModel viewModel;
  final List<Widget> Function(BuildContext context, ProgressOverview overview) builder;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Row(
              children: [
                RoundButton(
                  icon: FluideIcons.caretLeft,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => context.pop(),
                  size: roundButtonMedium,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(backLabel, style: Theme.of(context).textTheme.bodySmall)),
              ],
            ),
          ),
          Expanded(
            child: ProgressReader(
              viewModel: viewModel,
              padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.viewPaddingOf(context).bottom),
              builder: builder,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Les exercices par tendance (15.1, 18.1) : « Up 12 », « Holding 1 »…
class TrendCounts extends StatelessWidget {
  const TrendCounts({super.key, required this.counts});
  final Map<LiftTrend, int> counts;

  @override
  Widget build(BuildContext context) => Wrap(
    key: const ValueKey('trend-counts'),
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final MapEntry(key: trend, value: n) in counts.entries)
        TrendTag(
          key: ValueKey('trend-count-${trend.name}'),
          trend: trend,
          label: En.trendCount(trend, n),
          semanticsLabel: En.trendCountLabel(trend, n),
        ),
    ],
  );
}

/// Les séries d'un muscle face à sa cible (15.1, 17.1, 17.3) : une piste à 3:1 (E06-REQ-74.2) et la part faite en vert,
/// à 3:1 sur la piste ; la cible atteinte se dit par une coche et un mot (E06-REQ-74).
class MuscleGauge extends StatelessWidget {
  const MuscleGauge({super.key, required this.done, required this.target});
  final int done, target;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    return ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(8)),
      child: SizedBox(
        height: 8,
        child: ColoredBox(
          color: theme.colorScheme.outline,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: target <= 0 ? 0 : (done / target).clamp(0, 1).toDouble(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                // Vert dans les deux cas : le bleu sur la piste ne fait que 2,3:1 (E06-REQ-74 demande 3:1). La cible
                // atteinte se lit par la coche et son mot.
                color: accents.done,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le statut et la cible réglés d'un muscle (17.1, 17.2) : « Weak point · aims for 18 sets a week », en rose pour un
/// point faible, en neutre sinon.
class MuscleAimTag extends StatelessWidget {
  const MuscleAimTag({super.key, required this.status, required this.target});
  final MuscleStatus status;
  final int target;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    final isWeak = status == MuscleStatus.weakPoint;
    return _Tag(
      color: isWeak ? accents.late : theme.colorScheme.onSurfaceVariant,
      background: isWeak ? accents.lateSoft : theme.colorScheme.surfaceContainerHighest,
      label: En.muscleAim(status, target),
    );
  }
}
