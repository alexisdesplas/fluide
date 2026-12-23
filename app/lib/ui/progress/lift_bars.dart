// Les barres d'un exercice (E06-REQ-14.2, 48, maquette 18.3, forme C) : une barre par semaine, de sa première semaine à
// celle en cours, calées à droite et à faire défiler vers le passé. La hauteur suit la meilleure série (AD-14), sans
// chiffre de score : au-dessus, la série elle-même. Chaque repère a une forme ou un mot, pas seulement une couleur
// (E06-REQ-74) : deload en jaune et « Deload », trou en pointillé vide, semaine en cours en pointillé et « Now »,
// meilleure semaine en bleu et « Best », nouveau bloc en trait plein, nouveau programme en trait pointillé et son nom.

import 'dart:math' as math;

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_theme.dart';
import 'lift_format.dart';

/// Les barres de [lift] ; à placer dans une carte.
class LiftBars extends StatelessWidget {
  const LiftBars({super.key, required this.lift});
  final LiftOverview lift;

  static const _barWidth = 40.0, _gap = 4.0, _barArea = 96.0, _gapBox = 24.0;

  @override
  Widget build(BuildContext context) {
    final bars = lift.bars;
    // Les textes grandissent jusqu'à × 1,3 : au-delà, ils déborderaient de leur barre.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Builder(
        builder: (context) {
          final scaler = MediaQuery.textScalerOf(context);
          final line = scaler.scale(16);
          final hasPrograms = bars.any((b) => b.programId != null);
          final subLines = bars.fold(0, (n, b) => math.max(n, _subLabels(b).length));
          final height = (hasPrograms ? line + 4 : 0) + line + 4 + _barArea + 8 + line + subLines * line;
          return SizedBox(
            key: const ValueKey('lift-bars'),
            height: height,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              // Calées à droite : la semaine en cours se voit d'abord.
              reverse: true,
              itemCount: bars.length,
              itemExtent: _barWidth + 2 * _gap,
              itemBuilder: (context, i) {
                final bar = bars[bars.length - 1 - i];
                return _Bar(bar: bar, lift: lift, programLine: hasPrograms ? line + 4 : 0, labelLine: line);
              },
            ),
          );
        },
      ),
    );
  }

  static List<String> _subLabels(LiftBar bar) => [
    if (bar.isDeload) En.deload,
    if (bar.isCurrent) En.now,
    if (bar.isBest) En.bestWeek,
  ];
}

class _Bar extends StatelessWidget {
  const _Bar({required this.bar, required this.lift, required this.programLine, required this.labelLine});
  final LiftBar bar;
  final LiftOverview lift;
  final double programLine, labelLine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme, accents = FluideAccents.of(context);
    final small = theme.textTheme.bodySmall!.copyWith(fontSize: 12, height: 16 / 12);
    final week = bar.week;
    final program = bar.programId == null ? null : lift.programNames[bar.programId] ?? En.previousProgram;
    final set = week == null ? null : formatLiftSet(week, lift.equipment);
    final barHeight = week == null ? LiftBars._gapBox : math.max(8.0, LiftBars._barArea * bar.height);
    final fill = bar.isDeload
        ? scheme.tertiaryContainer
        : bar.isBest
        ? FluideColors.blueVivid
        : scheme.onSurfaceVariant;

    Widget body = week == null
        ? CustomPaint(
            painter: _DashedBox(color: bar.isCurrent ? scheme.primary : scheme.outline),
            child: const SizedBox(width: LiftBars._barWidth, height: LiftBars._gapBox),
          )
        : Container(
            width: LiftBars._barWidth,
            height: barHeight,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              border: bar.isDeload ? Border.all(color: scheme.tertiary, width: 2) : null,
            ),
          );
    if (week != null && bar.isCurrent) {
      body = CustomPaint(
        foregroundPainter: _DashedBox(color: scheme.primary, inset: -4),
        child: body,
      );
    }

    final labels = LiftBars._subLabels(bar);
    return Semantics(
      key: ValueKey('lift-bar-${mondayKey(bar.monday)}'),
      container: true,
      label: En.liftBarLabel(
        bar.monday,
        set,
        isDeload: bar.isDeload,
        isCurrent: bar.isCurrent,
        isBest: bar.isBest,
        isBlockStart: bar.isBlockStart,
        program: program,
      ),
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: EdgeInsets.only(top: programLine),
            child: Column(
              children: [
                SizedBox(
                  height: labelLine + 4,
                  child: week == null
                      ? null
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            formatBarValue(week.best, lift.equipment),
                            style: small.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                ),
                SizedBox(
                  height: LiftBars._barArea,
                  child: Align(alignment: Alignment.bottomCenter, child: body),
                ),
                const SizedBox(height: 8),
                // Chaque ligne à sa hauteur, au pixel près : le texte arrondi ne la dépasse pas.
                SizedBox(
                  height: labelLine,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      En.shortDate(bar.monday),
                      style: small.copyWith(color: bar.isCurrent ? scheme.onSurface : accents.textMuted),
                    ),
                  ),
                ),
                for (final label in labels)
                  SizedBox(
                    height: labelLine,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: small.copyWith(color: label == En.deload ? scheme.tertiary : scheme.primary),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Un nouveau bloc : un trait plein avant la barre ; un nouveau programme : un trait pointillé et son nom.
          if (bar.isBlockStart || program != null)
            Positioned(
              left: -1,
              top: program == null ? programLine : labelLine + 4,
              bottom: 0,
              child: CustomPaint(
                painter: _VerticalLine(color: accents.block, isDashed: !bar.isBlockStart),
                child: const SizedBox(width: 2),
              ),
            ),
          // Son nom part à droite du trait ; cette semaine, la dernière barre, il finit à gauche du trait pour rester
          // dans la carte.
          if (program != null)
            Positioned(
              left: bar.isCurrent ? null : 4,
              right: bar.isCurrent ? LiftBars._barWidth + 2 * LiftBars._gap + 4 : null,
              top: 0,
              child: Text(program, style: small.copyWith(color: accents.block), maxLines: 1, softWrap: false),
            ),
        ],
      ),
    );
  }
}

/// Un rectangle arrondi en pointillé : un trou, ou la semaine en cours.
class _DashedBox extends CustomPainter {
  const _DashedBox({required this.color, this.inset = 1});
  final Color color;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(inset);
    final path = Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)));
    _dash(
      canvas,
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_DashedBox old) => old.color != color || old.inset != inset;
}

/// Le trait vertical avant une barre : plein pour un bloc, pointillé pour un programme.
class _VerticalLine extends CustomPainter {
  const _VerticalLine({required this.color, required this.isDashed});
  final Color color;
  final bool isDashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width / 2, size.height);
    if (isDashed) {
      _dash(canvas, path, paint..style = PaintingStyle.stroke);
    } else {
      canvas.drawPath(path, paint..style = PaintingStyle.stroke);
    }
  }

  @override
  bool shouldRepaint(_VerticalLine old) => old.color != color || old.isDashed != isDashed;
}

/// Trace [path] en tirets de 4, espacés de 4.
void _dash(Canvas canvas, Path path, Paint paint) {
  for (final metric in path.computeMetrics()) {
    for (var d = 0.0; d < metric.length; d += 8) {
      canvas.drawPath(metric.extractPath(d, math.min(d + 4, metric.length)), paint);
    }
  }
}
