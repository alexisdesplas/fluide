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
  play(box: 20, offset: Offset(6.875, 4.375), path: 'M 0 0 L 8.75 5.625 L 0 11.25 Z'),
  skip(box: 20, offset: Offset(5.625, 3.75), path: 'M 10 0 L 10 12.5 M 0 0 L 7.5 6.25 L 0 12.5 Z'),
  minus(box: 20, offset: Offset(3.125, 10), path: 'M 0 0 L 13.75 0'),
  plus(box: 20, offset: Offset(3.125, 3.125), path: 'M 0 6.875 L 13.75 6.875 M 6.875 0 L 6.875 13.75'),
  trend(
    box: 16,
    offset: Offset(1.5, 3.5),
    stroke: 1.75,
    path: 'M 13 0 L 7 6 L 4.5 3.5 L 0 8 M 13 0 L 13 4 M 13 0 L 9 0',
  ),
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
  ),

  /// Un échec à lire : triangle et point d'exclamation.
  warning(
    box: 20,
    offset: Offset.zero,
    stroke: 2.1875,
    path:
        'M 10 8.125 L 10 11.25 M 10 14.0625 L 10 14.375 M 8.90625 3.125 L 1.71875 15.625 '
        'C 1.609 15.816 1.551 16.032 1.551 16.253 C 1.552 16.473 1.61 16.69 1.722 16.88 '
        'C 1.833 17.07 1.992 17.228 2.184 17.337 C 2.375 17.446 2.592 17.502 2.8125 17.5 L 17.1875 17.5 '
        'C 17.408 17.502 17.625 17.446 17.816 17.337 C 18.008 17.228 18.167 17.07 18.279 16.88 '
        'C 18.39 16.69 18.448 16.473 18.449 16.253 C 18.449 16.032 18.391 15.816 18.281 15.625 L 11.0938 3.125 '
        'C 10.986 2.93 10.827 2.767 10.635 2.653 C 10.443 2.54 10.223 2.48 10 2.48 '
        'C 9.777 2.48 9.558 2.54 9.365 2.653 C 9.173 2.767 9.014 2.93 8.90625 3.125 Z',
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
