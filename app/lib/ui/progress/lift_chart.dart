// La courbe d'un exercice sur 6 semaines (E06-REQ-31, maquettes 13.4 et 13.5) : trois repères, un point vert par semaine
// faite, le début du bloc en violet. Les valeurs exactes sont dans la liste en dessous.

import 'dart:math' as math;
import 'dart:ui' as ui show PointMode;

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../core/fluide_theme.dart';

/// Les trois repères d'une courbe, de bas en haut, à égale distance.
typedef ChartScale = ({double bottom, double middle, double top});

/// Les repères qui encadrent les valeurs de [min] à [max] avec le plus petit écart rond : 35 à 40 kg, 30, 35 et 40 ;
/// 5 à 8 reps, 4, 6 et 8. [minStep] : le plus petit écart permis.
ChartScale chartScale(double min, double max, {required int minStep}) {
  for (var unit = 1; ; unit *= 10) {
    for (final factor in const [1, 2, 5]) {
      final step = (unit * factor).toDouble();
      if (step < minStep) continue;
      // Une charge en lbs relue en kg tombe à un cheveu de son repère.
      final top = math.max((max / step - 0.001).ceil() * step, 2 * step);
      if (top - 2 * step <= min + 0.001) return (bottom: top - 2 * step, middle: top - step, top: top);
    }
  }
}

class LiftChart extends StatelessWidget {
  const LiftChart({super.key, required this.curve, required this.equipment});
  final LiftCurve curve;
  final Equipment equipment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme, accents = FluideAccents.of(context);
    // Les machines et les poulies se lisent en lbs.
    final inLbs = !curve.isInReps && equipment.readsInLbs;
    final values = [for (final p in curve.points) inLbs ? kgToLbs(p.value).toDouble() : p.value];
    // Les textes de la courbe grandissent jusqu'à × 1,3 : au-delà, ils se recouvriraient.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final labels = theme.textTheme.bodySmall!;
    final painter = _LiftChartPainter(
      weeks: [for (final p in curve.points) p.week],
      values: values,
      scale: chartScale(values.reduce(math.min), values.reduce(math.max), minStep: curve.isInReps ? 1 : 5),
      dates: [for (final monday in curve.mondays) En.shortDate(monday)],
      blockStart: curve.blockStart,
      labelStyle: labels,
      blockStyle: labels.copyWith(color: accents.block),
      textScaler: scaler,
      line: accents.done,
      grid: scheme.outlineVariant,
      block: accents.block,
      background: scheme.surfaceContainerLow,
    );
    return Semantics(
      key: const ValueKey('lift-chart'),
      container: true,
      image: true,
      label: En.liftCurveLabel(
        curve.mondays.first,
        curve.mondays.last,
        isInReps: curve.isInReps,
        blockStart: curve.blockStart == null ? null : curve.mondays[curve.blockStart!],
      ),
      child: CustomPaint(size: Size(double.infinity, painter.height), painter: painter),
    );
  }
}

class _LiftChartPainter extends CustomPainter {
  _LiftChartPainter({
    required this.weeks,
    required this.values,
    required this.scale,
    required this.dates,
    required this.blockStart,
    required this.labelStyle,
    required this.blockStyle,
    required this.textScaler,
    required this.line,
    required this.grid,
    required this.block,
    required this.background,
  });

  /// Rang de la semaine de chaque point, et sa valeur.
  final List<int> weeks;
  final List<double> values;
  final ChartScale scale;

  /// Une date par semaine de la courbe.
  final List<String> dates;
  final int? blockStart;
  final TextStyle labelStyle, blockStyle;
  final TextScaler textScaler;
  final Color line, grid, block, background;

  static const _gridHeight = 124.0;
  double get _labelHeight => textScaler.scale(20);
  double get _top => _labelHeight + 4;
  double get _bottom => _top + _gridHeight;
  double get height => _bottom + 12 + _labelHeight + 4;

  TextPainter _text(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  )..layout();

  static String _number(double value) => value.toStringAsFixed(0);

  @override
  void paint(Canvas canvas, Size size) {
    // Les repères et leur valeur, à gauche.
    final rows = [
      (_text(_number(scale.top), labelStyle), _top),
      (_text(_number(scale.middle), labelStyle), _top + _gridHeight / 2),
      (_text(_number(scale.bottom), labelStyle), _bottom),
    ];
    final left = math.max(40.0, rows.map((r) => r.$1.width).reduce(math.max) + 12);
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final (label, y) in rows) {
      canvas.drawLine(Offset(left, y), Offset(size.width, y), gridPaint);
      label.paint(canvas, Offset(0, y - label.height / 2));
    }

    final first = left + 16, step = (size.width - 24 - first) / (dates.length - 1);
    double x(int week) => first + step * week;
    double y(double value) => _bottom - (value - scale.bottom) / (scale.top - scale.bottom) * _gridHeight;

    // Le début du bloc : son nom à gauche de la ligne, à droite si la place manque.
    if (blockStart case final week?) {
      final at = x(week), label = _text(En.blockStart, blockStyle);
      canvas.drawRect(Rect.fromLTRB(at - 1, _labelHeight - 4, at + 1, _bottom), Paint()..color = block);
      final onLeft = at - 8 - label.width;
      label.paint(canvas, Offset(onLeft >= 0 ? onLeft : at + 8, 0));
    }

    final points = [for (final (i, week) in weeks.indexed) Offset(x(week), y(values[i]))];
    canvas.drawPoints(
      ui.PointMode.polygon,
      points,
      Paint()
        ..color = line
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    for (final point in points) {
      canvas
        ..drawCircle(point, 6, Paint()..color = background)
        ..drawCircle(point, 4, Paint()..color = line);
    }

    // Les dates : la dernière, le début du bloc, puis la première ; une date qui en toucherait une autre n'est pas mise.
    final taken = <Rect>[];
    for (final week in {dates.length - 1, ?blockStart, 0}) {
      final label = _text(dates[week], labelStyle);
      final at = (x(week) - label.width / 2).clamp(0.0, size.width - label.width);
      final box = Rect.fromLTWH(at, _bottom + 12, label.width, label.height);
      if (taken.any((t) => t.overlaps(box.inflate(8)))) continue;
      taken.add(box);
      label.paint(canvas, box.topLeft);
    }
  }

  @override
  bool shouldRepaint(_LiftChartPainter old) => true;
}
