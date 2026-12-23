// Ce que les trois écrans de Progress partagent : relire au retour dans l'app, l'échec de lecture, l'étiquette « Up » et
// l'en-tête des écrans ouverts depuis Progress.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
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

/// « Up », « Going up » : l'exercice a monté depuis la semaine 1 du bloc (E06-REQ-16).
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
