// Icônes des maquettes, dessinées au trait : bouts et angles ronds. Les tracés viennent de Figma, dans une boîte de
// 16, 20 ou 24 px ; ils suivent la taille demandée.

import 'package:material_ui/material_ui.dart';

enum FluideIcons {
  swap(
    box: 20,
    offset: Offset(3.75, 2.5),
    stroke: 2.1875,
    path:
        'M 10 0 L 12.5 2.5 M 12.5 2.5 L 10 5 M 12.5 2.5 L 0 2.5 M 2.5 15 L 0 12.5 M 0 12.5 L 2.5 10 '
        'M 0 12.5 L 12.5 12.5',
  ),
  caretLeft(box: 20, offset: Offset(6.25, 3.75), path: 'M 6.25 12.5 L 0 6.25 L 6.25 0'),
  caretRight(box: 20, offset: Offset(7.5, 3.75), path: 'M 0 0 L 6.25 6.25 L 0 12.5'),
  close(box: 20, offset: Offset(4.375, 4.375), path: 'M 11.25 0 L 0 11.25 M 11.25 11.25 L 0 0'),
  check(box: 16, offset: Offset(2.5, 4.5), stroke: 2.25, path: 'M 0 4.5 L 3.5 8 L 11.5 0'),
  star(
    box: 24,
    offset: Offset(2.813, 2.625),
    stroke: 2.625,
    path:
        'M 9.1875 0 L 11.90625 5.90625 L 18.375 6.5625 L 13.5 10.96875 L 14.90625 17.34375 L 9.1875 14.0625 '
        'L 3.46875 17.34375 L 4.875 10.96875 L 0 6.5625 L 6.46875 5.90625 Z',
  ),

  /// La série de semaines faites (E06-REQ-35) : une flamme, et sa flamme intérieure.
  flame(
    box: 24,
    offset: Offset.zero,
    stroke: 2,
    path:
        'M 12 2.5 C 12 2.5 18.5 7.5 18.5 14 C 18.5 18.142 15.59 21.5 12 21.5 C 8.41 21.5 5.5 18.142 5.5 14 '
        'C 5.5 11 7 9 8.5 7.5 C 8.5 10 9.5 11.5 10.5 11.5 C 10.5 8 11 5 12 2.5 Z '
        'M 12 21.5 C 10.067 21.5 8.5 19.933 8.5 18 C 8.5 15.5 12 13 12 13 C 12 13 15.5 15.5 15.5 18 '
        'C 15.5 19.933 13.933 21.5 12 21.5 Z',
  ),
  play(box: 20, offset: Offset(6.875, 4.375), path: 'M 0 0 L 8.75 5.625 L 0 11.25 Z'),
  skip(box: 20, offset: Offset(5.625, 3.75), path: 'M 10 0 L 10 12.5 M 0 0 L 7.5 6.25 L 0 12.5 Z'),
  // Trois points ronds : des traits presque nuls, aux bouts ronds.
  more(box: 20, offset: Offset(4, 10), stroke: 3, path: 'M 0 0 L 0.01 0 M 6 0 L 6.01 0 M 12 0 L 12.01 0'),
  minus(box: 20, offset: Offset(3.125, 10), path: 'M 0 0 L 13.75 0'),
  plus(box: 20, offset: Offset(3.125, 3.125), path: 'M 0 6.875 L 13.75 6.875 M 6.875 0 L 6.875 13.75'),
  trend(
    box: 16,
    offset: Offset(1.5, 3.5),
    stroke: 1.75,
    path: 'M 13 0 L 7 6 L 4.5 3.5 L 0 8 M 13 0 L 13 4 M 13 0 L 9 0',
  ),

  /// Une tendance qui baisse (E06-REQ-45) : la flèche de [trend], vers le bas.
  trendDown(
    box: 16,
    offset: Offset(1.5, 4.5),
    stroke: 1.75,
    path: 'M 13 8 L 7 2 L 4.5 4.5 L 0 0 M 13 8 L 13 4 M 13 8 L 9 8',
  ),

  /// Une tendance stable : une flèche vers la droite.
  arrowRight(box: 16, offset: Offset(2, 3.5), stroke: 1.75, path: 'M 0 4.5 L 11.5 4.5 M 7 0 L 11.5 4.5 L 7 9'),
  pencil(
    box: 20,
    offset: Offset(3.75, 4.063),
    stroke: 2.1875,
    path: 'M 6.875 2.5 L 10.3125 5.9375 M 3.4375 12.8125 L 0 12.8125 L 0 9.375 L 9.375 0 L 12.8125 3.4375 Z',
  ),

  /// Aujourd'hui, dans la barre d'onglets : un haltère couché.
  dumbbell(
    box: 20,
    offset: Offset(1.25, 4),
    stroke: 2.1875,
    path: 'M 0 6 L 17.5 6 M 3 1.5 L 3 10.5 M 6 0 L 6 12 M 11.5 0 L 11.5 12 M 14.5 1.5 L 14.5 10.5',
  ),

  /// Réglages, dans la barre d'onglets : deux curseurs.
  sliders(
    box: 20,
    offset: Offset(2.5, 4.5),
    stroke: 2.1875,
    path: 'M 0 2 L 15 2 M 0 9 L 15 9 M 10 0 L 10 4 M 5 7 L 5 11',
  ),

  /// Le lieu du jour : une épingle.
  pin(
    box: 20,
    offset: Offset(3.75, 1.875),
    stroke: 1.875,
    path:
        'M 12.5 6.25 C 12.5 11.875 6.25 16.25 6.25 16.25 C 6.25 16.25 0 11.875 0 6.25 C 0 2.798 2.798 0 6.25 0 '
        'C 9.702 0 12.5 2.798 12.5 6.25 Z M 8.75 6.25 C 8.75 7.631 7.631 8.75 6.25 8.75 '
        'C 4.869 8.75 3.75 7.631 3.75 6.25 C 3.75 4.869 4.869 3.75 6.25 3.75 C 7.631 3.75 8.75 4.869 8.75 6.25 Z',
  ),

  /// Progress, dans la barre d'onglets : une courbe et ses axes.
  chart(box: 24, offset: Offset(3, 4.5), stroke: 2, path: 'M 18 15 L 0 15 L 0 0 M 18 4.5 L 12 9.75 L 6 5.25 L 0 10.5'),

  /// Avancer le deload à cette semaine.
  calendar(
    box: 20,
    offset: Offset.zero,
    stroke: 2.5,
    path:
        'M 13.75 1.875 L 13.75 5.625 M 6.25 1.875 L 6.25 5.625 M 3.125 6.875 L 16.875 6.875 '
        'M 3.125 3.75 L 16.875 3.75 L 16.875 16.875 L 3.125 16.875 L 3.125 3.75 Z',
  ),

  /// Un échec à lire : triangle et point d'exclamation.
  warning(
    box: 20,
    offset: Offset.zero,
    stroke: 2.1875,
    path:
        'M 10 8.125 L 10 11.25 M 10 14.0625 L 10 14.375 M 8.90625 3.125 L 1.71875 15.625 '
        'C 1.60855 15.8158 1.55077 16.0324 1.55126 16.2528 C 1.55174 16.4732 1.61049 16.6895 1.72153 16.8799 '
        'C 1.83257 17.0702 1.99197 17.2279 2.18356 17.3368 C 2.37515 17.4457 2.59213 17.502 2.8125 17.5 '
        'L 17.1875 17.5 '
        'C 17.4079 17.502 17.6248 17.4457 17.8164 17.3368 C 18.008 17.2279 18.1674 17.0702 18.2785 16.8799 '
        'C 18.3895 16.6895 18.4483 16.4732 18.4487 16.2528 C 18.4492 16.0324 18.3914 15.8158 18.2813 15.625 '
        'L 11.0938 3.125 '
        'C 10.9857 2.92962 10.8272 2.76677 10.6348 2.65337 C 10.4425 2.53996 10.2233 2.48015 10 2.48015 '
        'C 9.77671 2.48015 9.5575 2.53996 9.36515 2.65337 C 9.17281 2.76677 9.01435 2.92962 8.90625 3.125 Z',
  ),

  /// Le temps de la semaine, et le tempo lent : un chronomètre.
  timer(
    box: 20,
    offset: Offset.zero,
    stroke: 2.1875,
    path:
        'M 10 4.375 C 13.797 4.375 16.875 7.453 16.875 11.25 C 16.875 15.047 13.797 18.125 10 18.125 '
        'C 6.203 18.125 3.125 15.047 3.125 11.25 C 3.125 7.453 6.203 4.375 10 4.375 Z '
        'M 10 11.25 L 12.5 8.125 M 8.125 1.875 L 11.875 1.875',
  ),

  /// Un format pour varier : un éclair.
  bolt(
    box: 20,
    offset: Offset.zero,
    stroke: 2.1875,
    path: 'M 7.5 18.75 L 8.75 12.5 L 3.75 10.625 L 12.5 1.25 L 11.25 7.5 L 16.25 9.375 Z',
  ),

  /// Un record (E06-REQ-59, 60) : une coupe et ses anses.
  trophy(
    box: 16,
    offset: Offset.zero,
    stroke: 1.5,
    path:
        'M 3.5 3.5 L 12.5 3.5 L 12.5 7 C 12.5 9.485 10.485 11.5 8 11.5 C 5.515 11.5 3.5 9.485 3.5 7 Z '
        'M 6 14 L 10 14 M 8 11.5 L 8 14 M 12.5 8 L 13 8 C 14.105 8 15 7.105 15 6 L 15 5 '
        'C 15 4.724 14.776 4.5 14.5 4.5 L 12.5 4.5 M 3.5 8 L 3 8 C 1.895 8 1 7.105 1 6 L 1 5 '
        'C 1 4.724 1.224 4.5 1.5 4.5 L 3.5 4.5',
  ),
  link(
    box: 16,
    offset: Offset(3, 3),
    stroke: 1.75,
    path:
        'M 5.5 4.5 C 5.958 4.967 6.215 5.596 6.215 6.25 C 6.215 6.904 5.958 7.533 5.5 8 L 4 9.5 '
        'C 3.519 9.861 2.923 10.036 2.323 9.994 C 1.723 9.951 1.158 9.693 0.732 9.268 '
        'C 0.307 8.842 0.049 8.277 0.006 7.677 C -0.036 7.077 0.139 6.481 0.5 6 L 1.5 5 '
        'M 4.5 5.5 C 4.042 5.033 3.785 4.404 3.785 3.75 C 3.785 3.096 4.042 2.467 4.5 2 L 6 0.5 '
        'C 6.481 0.139 7.077 -0.036 7.677 0.006 C 8.277 0.049 8.842 0.307 9.268 0.732 '
        'C 9.693 1.158 9.951 1.723 9.994 2.323 C 10.036 2.923 9.861 3.519 9.5 4 L 8.5 5',
  );

  const FluideIcons({required this.box, required this.offset, required this.path, this.stroke = 2.344});

  /// Côté de la boîte de l'icône dans la maquette.
  final double box;

  /// Place du tracé dans sa boîte.
  final Offset offset;
  final double stroke;

  /// Commandes M, L, C et Z en coordonnées absolues, séparées par des espaces.
  final String path;
}

/// Une icône des maquettes. Couleur : [color], sinon celle du bouton ou du thème autour d'elle. Muette pour le lecteur
/// d'écran : le bouton ou le texte voisin porte le nom de l'action.
class FluideIcon extends StatelessWidget {
  const FluideIcon(this.icon, {super.key, this.size, this.color, this.filled = false});
  final FluideIcons icon;

  /// Côté ; null : celui de la maquette.
  final double? size;
  final Color? color;

  /// Pleine (favori).
  final bool filled;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size ?? icon.box),
      painter: _FluideIconPainter(
        icon,
        color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface,
        filled,
      ),
    ),
  );
}

class _FluideIconPainter extends CustomPainter {
  const _FluideIconPainter(this.icon, this.color, this.filled);
  final FluideIcons icon;
  final Color color;
  final bool filled;

  static final _paths = <FluideIcons, Path>{};

  @override
  void paint(Canvas canvas, Size size) {
    final path = _paths.putIfAbsent(icon, () => parseIconPath(icon.path));
    canvas
      ..scale(size.width / icon.box, size.height / icon.box)
      ..translate(icon.offset.dx, icon.offset.dy);
    if (filled) canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = icon.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_FluideIconPainter old) => old.icon != icon || old.color != color || old.filled != filled;
}

/// Lit un tracé fait de M, L, C et Z.
Path parseIconPath(String source) {
  final path = Path(), tokens = source.split(' ');
  var i = 0;
  double next() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    switch (tokens[i++]) {
      case 'M':
        path.moveTo(next(), next());
      case 'L':
        path.lineTo(next(), next());
      case 'C':
        path.cubicTo(next(), next(), next(), next(), next(), next());
      case 'Z':
        path.close();
      case final other:
        throw FormatException('Commande de tracé inconnue : $other');
    }
  }
  return path;
}
