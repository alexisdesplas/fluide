// Composants des maquettes « Fluide Bleu », communs à la Séance et aux écrans qui la suivront : textes en capitales,
// boutons, tuiles, feuille, segments d'avancement, règle graduée. Aucun n'est dimensionné sur un texte : un libellé
// plus long passe à la ligne ou rétrécit.

import 'dart:math';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import 'fluide_icon.dart';
import 'fluide_theme.dart';

/// Côté d'un bouton rond : tuiles, charge, actions du bas.
const roundButtonSmall = 44.0, roundButtonMedium = 48.0, roundButtonLarge = 56.0;

/// Texte agrandi au point que les rangées passent en colonnes.
bool usesLargeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(16) > 21;

/// Titre ou chiffre en Barlow Condensed, affiché en capitales ; le lecteur d'écran lit le texte d'origine.
class DisplayText extends StatelessWidget {
  const DisplayText(
    this.text, {
    super.key,
    required this.size,
    double? lineHeight,
    this.color,
    this.align,
    this.maxLines,
    this.semanticsLabel,
  }) : lineHeight = lineHeight ?? size;

  final String text;
  final double size;

  /// Interligne en px.
  final double lineHeight;
  final Color? color;
  final TextAlign? align;
  final int? maxLines;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    semanticsLabel: semanticsLabel ?? text,
    textAlign: align,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: displayStyle(size, height: lineHeight / size, color: color ?? Theme.of(context).colorScheme.onSurface),
  );
}

/// Titre de 32 à 56 : déjà grand, il suit la taille de texte du téléphone jusqu'à × 1,3 seulement, sinon ses mots se
/// coupent. Texte agrandi, il prend autant de lignes qu'il faut.
class DisplayTitle extends StatelessWidget {
  const DisplayTitle(this.text, {super.key, required this.size, this.color});
  final String text;
  final double size;
  final Color? color;

  static const maxTextScale = 1.3;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: maxTextScale,
      child: DisplayText(text, size: size, color: color, maxLines: usesLargeText(context) ? null : 3),
    ),
  );
}

/// Libellé d'un bouton : en capitales, sur une ligne, il rétrécit si la place manque.
class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text.toUpperCase(), semanticsLabel: text, maxLines: 1, softWrap: false),
  );
}

ButtonStyle _buttonStyle({
  required Size minimumSize,
  required double textSize,
  required OutlinedBorder shape,
  Color? background,
  Color? foreground,
  BorderSide? side,
}) => FilledButton.styleFrom(
  minimumSize: minimumSize,
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  textStyle: displayStyle(textSize, height: 1),
  shape: shape,
  backgroundColor: background,
  foregroundColor: foreground,
  side: side,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  visualDensity: VisualDensity.standard,
);

OutlinedBorder _rounded(double radius) => RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));

/// L'action principale de l'écran : bleue, coin plié. Une seule par écran.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: _buttonStyle(minimumSize: const Size(0, 64), textSize: 24, shape: const FoldedCornerBorder()),
    onPressed: onPressed,
    child: _ButtonLabel(label),
  );
}

/// Petite action secondaire, avec son icône (« Remplacer », « Mouvement »).
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.label, required this.icon, required this.onPressed, this.tooltip});
  final String label;
  final FluideIcons icon;
  final VoidCallback? onPressed;

  /// Nom complet de l'action quand le libellé est court.
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final button = FilledButton(
      style: _buttonStyle(
        minimumSize: const Size(44, 44),
        textSize: 20,
        shape: _rounded(12),
        background: scheme.surfaceContainerHighest,
        foreground: scheme.onSurface,
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FluideIcon(icon, size: 20),
          const SizedBox(width: 8),
          Flexible(child: _ButtonLabel(label)),
        ],
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

/// Action secondaire d'une feuille, sur toute la largeur.
class FlatActionButton extends StatelessWidget {
  const FlatActionButton({super.key, required this.label, required this.onPressed, this.icon, this.height = 48});
  final String label;
  final FluideIcons? icon;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilledButton(
      style: _buttonStyle(
        minimumSize: Size(0, height),
        textSize: 20,
        shape: _rounded(12),
        background: scheme.surfaceContainerHighest,
        foreground: scheme.onSurface,
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon case final icon?) ...[FluideIcon(icon, size: 20), const SizedBox(width: 8)],
          Flexible(child: _ButtonLabel(label)),
        ],
      ),
    );
  }
}

/// Bouton au contour, sans fond : « Terminer », « Arrêter le chrono », et en rouge ce qui supprime.
class OutlineActionButton extends StatelessWidget {
  const OutlineActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 44,
    this.radius = 12,
    this.isDanger = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double radius;
  final bool isDanger;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final button = OutlinedButton(
      style: _buttonStyle(
        minimumSize: Size(44, height),
        textSize: 20,
        shape: _rounded(radius),
        background: Colors.transparent,
        foreground: isDanger ? FluideAccents.of(context).danger : scheme.onSurface,
        side: BorderSide(color: scheme.outline, width: 2),
      ),
      onPressed: onPressed,
      child: _ButtonLabel(label),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

/// Bouton rond : une icône, ou un texte très court (« +15 »). [tooltip] nomme l'action pour le lecteur d'écran.
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    this.icon,
    this.label,
    required this.tooltip,
    required this.onPressed,
    this.size = roundButtonMedium,
    this.iconSize = 20,
    this.radius,
  }) : assert((icon == null) != (label == null), 'une icône ou un texte');

  final FluideIcons? icon;
  final String? label;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;

  /// Coins arrondis au lieu d'un rond.
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        backgroundColor: scheme.surfaceContainerHighest,
        foregroundColor: scheme.onSurface,
        disabledBackgroundColor: scheme.surfaceContainerLow,
        disabledForegroundColor: scheme.outline,
        shape: radius == null ? const CircleBorder() : _rounded(radius!),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      icon: switch (icon) {
        final icon? => FluideIcon(icon, size: iconSize),
        null => ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label!, style: displayStyle(20, height: 1, color: scheme.onSurface)),
            ),
          ),
        ),
      },
    );
  }
}

/// Fond de carte arrondi : tuiles, listes, explications.
class FluideTile extends StatelessWidget {
  const FluideTile({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.radius = 16,
    this.color,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? Theme.of(context).colorScheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(radius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Un échec à lire tout de suite, en rouge : lancement raté, lecture impossible. [onClose] : une croix le ferme.
class ErrorTile extends StatelessWidget {
  const ErrorTile(this.message, {super.key, this.onClose, this.icon});
  final String message;

  /// Devant le message, à hauteur de sa première ligne : elle porte le rouge, et le texte reste clair (maquette 9.7).
  final FluideIcons? icon;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final accents = FluideAccents.of(context);
    return Semantics(
      liveRegion: true,
      child: FluideTile(
        color: accents.dangerSoft,
        padding: EdgeInsets.fromLTRB(
          icon == null ? 16 : 12,
          onClose == null ? 12 : 4,
          onClose == null ? 16 : 4,
          onClose == null ? 12 : 4,
        ),
        child: Row(
          crossAxisAlignment: icon == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            if (icon case final icon?) ...[FluideIcon(icon, color: accents.danger), const SizedBox(width: 8)],
            Expanded(
              child: icon == null
                  ? Text(message, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: accents.danger))
                  : NoteText(message),
            ),
            if (onClose case final onClose?)
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: FluideIcon(FluideIcons.close, color: accents.danger),
                onPressed: onClose,
              ),
          ],
        ),
      ),
    );
  }
}

/// Tuile d'un réglage : son nom, puis − valeur +.
class StepperTile extends StatelessWidget {
  const StepperTile({
    super.key,
    required this.label,
    this.caption,
    required this.value,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String label;
  final String? caption;
  final String value;
  final String decreaseLabel;
  final String increaseLabel;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: theme.textTheme.titleMedium),
        if (caption case final caption?) Text(caption, style: theme.textTheme.bodySmall),
      ],
    );
    final stepper = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RoundButton(icon: FluideIcons.minus, tooltip: decreaseLabel, onPressed: onDecrease, size: roundButtonSmall),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: DisplayText(value, size: 44, semanticsLabel: '$label: $value'),
            ),
          ),
        ),
        RoundButton(icon: FluideIcons.plus, tooltip: increaseLabel, onPressed: onIncrease, size: roundButtonSmall),
      ],
    );
    return FluideTile(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: usesLargeText(context)
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [name, const SizedBox(height: 8), stepper])
          : Row(
              children: [
                Expanded(child: name),
                stepper,
              ],
            ),
    );
  }
}

/// Une jauge à repère (maquettes 10.2, 15.1) : le fait en vert sur la piste en `outline`, et un repère blanc de 4 × 16,
/// rayon 4, qui dépasse de la piste de 4 en haut et en bas, centré sur le visé et gardé dans la barre. [done] et [aim] :
/// des parts de la largeur, de 0 à 1. [aimKey] : la clé du repère.
class AimBar extends StatelessWidget {
  const AimBar({super.key, required this.done, required this.aim, this.aimKey});
  final double done;
  final double aim;
  final Key? aimKey;

  /// La piste, et le repère du visé (grille 4/8).
  static const trackHeight = 8.0, aimMarkWidth = 4.0, aimMarkHeight = 16.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    return SizedBox(
      height: trackHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final left = (width * aim - aimMarkWidth / 2).clamp(0.0, width - aimMarkWidth);
          return Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              _AimSegment(1, theme.colorScheme.outline),
              _AimSegment(done, accents.done),
              Positioned(
                key: aimKey,
                left: left,
                top: (trackHeight - aimMarkHeight) / 2,
                width: aimMarkWidth,
                height: aimMarkHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface,
                    borderRadius: const BorderRadius.all(Radius.circular(4)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Une part de la piste d'[AimBar], depuis la gauche.
class _AimSegment extends StatelessWidget {
  const _AimSegment(this.share, this.color);
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: Alignment.centerLeft,
    widthFactor: share.clamp(0, 1),
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
    ),
  );
}

/// État d'une étape : segments d'avancement, pastilles.
enum StepStage { done, current, upcoming }

/// L'avancement : un segment par étape, vert fait, bleu en cours, sombre à venir (E02-REQ-39).
class ProgressSegments extends StatelessWidget {
  const ProgressSegments({super.key, required this.stages, required this.semanticsLabel});
  final List<StepStage> stages;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel,
    child: Row(
      children: [
        for (final (i, stage) in stages.indexed) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: _stageColor(context, stage),
                borderRadius: const BorderRadius.all(Radius.circular(4)),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

Color _stageColor(BuildContext context, StepStage stage) {
  final scheme = Theme.of(context).colorScheme;
  return switch (stage) {
    StepStage.done => FluideAccents.of(context).done,
    StepStage.current => scheme.primary,
    StepStage.upcoming => scheme.surfaceContainerHighest,
  };
}

/// Pastille d'une étape : verte et cochée (faite), bleue et numérotée (en cours), au contour (à venir).
class StepBadge extends StatelessWidget {
  const StepBadge({super.key, required this.stage, this.number});
  final StepStage stage;
  final int? number;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUpcoming = stage == StepStage.upcoming;
    return ExcludeSemantics(
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isUpcoming ? null : _stageColor(context, stage),
          border: isUpcoming ? Border.all(color: scheme.outline, width: 2) : null,
        ),
        child: stage == StepStage.done
            ? FluideIcon(FluideIcons.check, color: scheme.surface)
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: DisplayText('$number', size: 16, color: isUpcoming ? scheme.onSurface : scheme.surface),
              ),
      ),
    );
  }
}

/// Règle graduée d'un temps : ce qui reste en couleur depuis 0:00, un curseur blanc au temps restant, puis ce qui est
/// écoulé (E02-REQ-43.1).
class GraduatedRuler extends StatelessWidget {
  const GraduatedRuler({
    super.key,
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.color,
    required this.formatLabel,
  });

  final int totalSeconds;
  final int remainingSeconds;
  final Color color;

  /// Écrit un temps en secondes sous la règle.
  final String Function(int seconds) formatLabel;

  /// Part qui reste, de 1 à 0.
  double get remaining => totalSeconds <= 0 ? 0 : (remainingSeconds / totalSeconds).clamp(0, 1).toDouble();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Le temps restant est déjà lu en grand au-dessus.
    return ExcludeSemantics(
      child: Column(
        children: [
          CustomPaint(
            size: const Size(double.infinity, 44),
            painter: _RulerPainter(
              remaining: remaining,
              color: color,
              elapsedColor: theme.colorScheme.outline,
              cursorColor: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i <= 4; i++)
                Flexible(
                  child: FittedBox(fit: BoxFit.scaleDown, child: NoteText(formatLabel(totalSeconds * i ~/ 4))),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Phrase de 14 en couleur de base, plus lisible que le discret : consignes, rappels, explications.
class NoteText extends StatelessWidget {
  const NoteText(this.text, {super.key, this.align});
  final String text;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      textAlign: align,
      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
  }
}

class _RulerPainter extends CustomPainter {
  const _RulerPainter({
    required this.remaining,
    required this.color,
    required this.elapsedColor,
    required this.cursorColor,
  });

  static const _ticks = 25;
  final double remaining;
  final Color color, elapsedColor, cursorColor;

  @override
  void paint(Canvas canvas, Size size) {
    void bar(double x, double width, double top, double height, Color color) => canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, top, width, height), const Radius.circular(2)),
      Paint()..color = color,
    );
    for (var i = 0; i < _ticks; i++) {
      final at = i / (_ticks - 1), isLong = i % 6 == 0;
      bar(at * (size.width - 2), 2, isLong ? 12 : 24, isLong ? 28 : 16, at <= remaining ? color : elapsedColor);
    }
    bar(remaining * (size.width - 4), 4, 0, 44, cursorColor);
  }

  @override
  bool shouldRepaint(_RulerPainter old) =>
      old.remaining != remaining ||
      old.color != color ||
      old.elapsedColor != elapsedColor ||
      old.cursorColor != cursorColor;
}

/// Ouvre une feuille [FluideSheet], sur un voile de la couleur de la page, par-dessus la barre d'onglets.
Future<T?> showFluideSheet<T>(BuildContext context, {required WidgetBuilder builder}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  useRootNavigator: true,
  barrierColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.7),
  backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  clipBehavior: Clip.antiAlias,
  builder: builder,
);

/// Contenu d'une feuille : poignée, titre et fermer, un contenu qui défile, puis des actions toujours visibles.
class FluideSheet extends StatelessWidget {
  const FluideSheet({
    super.key,
    required this.title,
    this.subtitle,
    this.children = const [],
    this.actions = const [],
    this.gap = 16,
    this.listKey,
  });
  final String title;

  /// Sous le titre, en 14.
  final String? subtitle;

  /// Écart avant le contenu, et avant les actions.
  final double gap;
  final List<Widget> children;

  /// Empilées en bas, écart 8.
  final List<Widget> actions;
  final Key? listKey;

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.of(context).pop();
    final bottom = max(48.0, MediaQuery.viewPaddingOf(context).bottom);
    return EdgeBackGesture(
      onBack: close,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outline,
                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(padding: const EdgeInsets.only(top: 4), child: DisplayTitle(title, size: 32)),
                ),
                const SizedBox(width: 8),
                RoundButton(
                  icon: FluideIcons.close,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: close,
                  size: roundButtonSmall,
                ),
              ],
            ),
            if (subtitle case final subtitle?) ...[const SizedBox(height: 4), NoteText(subtitle)],
            if (children.isNotEmpty) ...[
              SizedBox(height: gap),
              Flexible(
                child: ListView(key: listKey, shrinkWrap: true, padding: EdgeInsets.zero, children: children),
              ),
            ],
            for (final (i, action) in actions.indexed) ...[SizedBox(height: i == 0 ? gap : 8), action],
          ],
        ),
      ),
    );
  }
}

/// Geste retour de l'iPhone sur un écran qui n'a pas de page derrière lui : un glissement vers la droite depuis le bord
/// gauche appelle [onBack]. Ailleurs, le bouton retour du téléphone passe par [PopScope].
class EdgeBackGesture extends StatelessWidget {
  const EdgeBackGesture({super.key, required this.onBack, required this.child});
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        Positioned(left: 0, top: 0, bottom: 0, width: 20, child: _BackEdge(onBack: onBack)),
      ],
    );
  }
}

class _BackEdge extends StatefulWidget {
  const _BackEdge({required this.onBack});
  final VoidCallback onBack;

  @override
  State<_BackEdge> createState() => _BackEdgeState();
}

class _BackEdgeState extends State<_BackEdge> {
  static const _distance = 48.0, _speed = 400.0;
  double _dragged = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    onHorizontalDragStart: (_) => _dragged = 0,
    onHorizontalDragUpdate: (d) => _dragged += d.delta.dx,
    onHorizontalDragEnd: (d) {
      if (_dragged > _distance || d.velocity.pixelsPerSecond.dx > _speed) widget.onBack();
    },
  );
}
