// Les badges (E06, story 12 ; maquettes 15.1, 19.1, 19.2) : la médaille hexagonale, ses 6 traits et la tuile qui les
// réunit avec le nom, le niveau et ce qui mène au suivant. Une couleur par niveau, comme les ceintures ; jamais la
// couleur seule : les traits et « Level n · Name » disent le niveau (E06-REQ-62.3, 62.4, 74.6).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';

/// La couleur de chaque niveau, de 1 à 6, et son fond doux (code couleur des maquettes).
const badgeLevelColors = [
  (color: FluideColors.green, soft: FluideColors.greenSoft),
  (color: FluideColors.blueLight, soft: FluideColors.blueSoft),
  (color: FluideColors.violet, soft: FluideColors.violetSoft),
  (color: FluideColors.pink, soft: FluideColors.pinkSoft),
  (color: FluideColors.orange, soft: FluideColors.orangeSoft),
  (color: FluideColors.yellow, soft: FluideColors.yellowSoft),
];

/// La couleur du niveau [level] ; « Not yet » : le gris discret.
Color badgeColor(int level) => level == 0 ? FluideColors.textMuted : badgeLevelColors[level - 1].color;

/// Le tracé de l'icône de chaque famille, dans la boîte de 64 de la médaille (Figma, en M, L, C et Z).
String _iconPath(BadgeFamily family) => switch (family) {
  BadgeFamily.streak =>
    'M 36.175 35.062 C 35.963 35.734 35.592 36.345 35.093 36.843 C 34.595 37.342 33.984 37.713 33.312 37.925 '
        'M 30.25 28.5 L 33.123 20.625 C 35.485 22.585 40.75 27.641 40.75 33.75 C 40.75 36.071 39.828 38.296 38.187 '
        '39.937 C 36.546 41.578 34.321 42.5 32 42.5 C 29.679 42.5 27.454 41.578 25.813 39.937 C 24.172 38.296 23.25 '
        '36.071 23.25 33.75 C 23.25 30.406 24.827 27.378 26.641 25 L 30.25 28.5 Z',
  BadgeFamily.perfectWeeks =>
    'M 32 38.682 L 37.985 42.362 C 38.14 42.456 38.32 42.503 38.502 42.495 C 38.683 42.487 38.858 42.425 39.005 '
        '42.318 C 39.151 42.211 39.263 42.062 39.325 41.892 C 39.387 41.721 39.397 41.536 39.354 41.359 L 37.727 '
        '34.492 L 43.053 29.898 C 43.189 29.779 43.287 29.622 43.335 29.448 C 43.383 29.274 43.379 29.089 43.323 '
        '28.917 C 43.267 28.745 43.163 28.593 43.022 28.48 C 42.88 28.367 42.709 28.298 42.529 28.281 L 35.539 '
        '27.712 L 32.847 21.194 C 32.778 21.026 32.661 20.882 32.51 20.78 C 32.359 20.679 32.182 20.625 32 20.625 '
        'C 31.818 20.625 31.641 20.679 31.49 20.78 C 31.339 20.882 31.222 21.026 31.153 21.194 L 28.461 27.712 L '
        '21.471 28.281 C 21.289 28.297 21.117 28.366 20.975 28.48 C 20.832 28.593 20.727 28.746 20.671 28.919 C '
        '20.615 29.092 20.611 29.277 20.66 29.453 C 20.709 29.628 20.809 29.784 20.947 29.903 L 26.273 34.497 L '
        '24.646 41.359 C 24.603 41.536 24.613 41.721 24.675 41.892 C 24.737 42.062 24.849 42.211 24.995 42.318 C '
        '25.142 42.425 25.317 42.487 25.498 42.495 C 25.68 42.503 25.86 42.456 26.015 42.362 L 32 38.682 Z',
  BadgeFamily.workouts =>
    'M 25.438 24.125 L 28.062 24.125 C 28.546 24.125 28.938 24.517 28.938 25 L 28.938 39 C 28.938 39.483 28.546 '
        '39.875 28.062 39.875 L 25.438 39.875 C 24.954 39.875 24.562 39.483 24.562 39 L 24.562 25 C 24.562 24.517 '
        '24.954 24.125 25.438 24.125 Z M 35.938 24.125 L 38.562 24.125 C 39.046 24.125 39.438 24.517 39.438 25 L '
        '39.438 39 C 39.438 39.483 39.046 39.875 38.562 39.875 L 35.938 39.875 C 35.454 39.875 35.062 39.483 35.062 '
        '39 L 35.062 25 C 35.062 24.517 35.454 24.125 35.938 24.125 Z M 39.438 26.75 L 42.5 26.75 C 42.732 26.75 '
        '42.955 26.842 43.119 27.006 C 43.283 27.17 43.375 27.393 43.375 27.625 L 43.375 36.375 C 43.375 36.607 '
        '43.283 36.83 43.119 36.994 C 42.955 37.158 42.732 37.25 42.5 37.25 L 39.438 37.25 M 24.562 37.25 L 21.5 '
        '37.25 C 21.268 37.25 21.045 37.158 20.881 36.994 C 20.717 36.83 20.625 36.607 20.625 36.375 L 20.625 27.625 '
        'C 20.625 27.393 20.717 27.17 20.881 27.006 C 21.045 26.842 21.268 26.75 21.5 26.75 L 24.562 26.75 M 28.938 '
        '32 L 35.062 32 M 43.375 32 L 44.688 32 M 19.312 32 L 20.625 32',
  BadgeFamily.blocks =>
    'M 21.5 37.25 L 32 43.375 L 42.5 37.25 M 21.5 32 L 32 38.125 L 42.5 32 M 21.5 26.75 L 32 32.875 L 42.5 26.75 '
        'L 32 20.625 L 21.5 26.75 Z',
  BadgeFamily.records =>
    'M 28.5 42.5 L 35.5 42.5 M 32 38.125 L 32 42.5 M 24.344 32 L 23.25 32 C 22.322 32 21.431 31.631 20.775 30.975 '
        'C 20.119 30.319 19.75 29.428 19.75 28.5 L 19.75 26.75 C 19.75 26.518 19.842 26.295 20.006 26.131 C 20.17 '
        '25.967 20.393 25.875 20.625 25.875 L 24.125 25.875 M 39.656 32 L 40.75 32 C 41.678 32 42.569 31.631 43.225 '
        '30.975 C 43.881 30.319 44.25 29.428 44.25 28.5 L 44.25 26.75 C 44.25 26.518 44.158 26.295 43.994 26.131 C '
        '43.83 25.967 43.607 25.875 43.375 25.875 L 39.875 25.875 M 24.125 23.25 L 39.875 23.25 L 39.875 30.152 C '
        '39.875 34.494 36.402 38.092 32.06 38.125 C 31.021 38.133 29.99 37.935 29.028 37.543 C 28.066 37.151 27.19 '
        '36.572 26.453 35.84 C 25.715 35.108 25.13 34.237 24.73 33.278 C 24.331 32.318 24.125 31.289 24.125 30.25 L '
        '24.125 23.25 Z',
  BadgeFamily.weakSpots =>
    'M 32 32 L 42.5 21.5 M 39.424 24.576 C 37.594 22.747 35.152 21.659 32.568 21.522 C 29.984 21.384 27.441 '
        '22.206 25.426 23.83 C 23.411 25.454 22.068 27.765 21.654 30.319 C 21.24 32.873 21.784 35.49 23.183 37.668 '
        'C 24.581 39.845 26.735 41.428 29.23 42.114 C 31.725 42.8 34.385 42.539 36.7 41.383 C 39.014 40.226 40.82 '
        '38.255 41.769 35.848 C 42.719 33.441 42.745 30.768 41.844 28.343 M 35.712 28.288 C 34.885 27.461 33.805 '
        '26.934 32.645 26.79 C 31.484 26.647 30.308 26.895 29.305 27.495 C 28.301 28.096 27.526 29.015 27.104 30.105 '
        'C 26.682 31.196 26.636 32.397 26.974 33.517 C 27.312 34.637 28.014 35.611 28.969 36.287 C 29.924 36.962 '
        '31.077 37.299 32.245 37.245 C 33.414 37.19 34.531 36.747 35.418 35.985 C 36.306 35.224 36.914 34.188 37.146 '
        '33.041',
  BadgeFamily.maintain =>
    'M 32 43.375 L 32 26.75 M 34.625 24.125 C 34.625 25.575 33.45 26.75 32 26.75 C 30.55 26.75 29.375 25.575 '
        '29.375 24.125 C 29.375 22.675 30.55 21.5 32 21.5 C 33.45 21.5 34.625 22.675 34.625 24.125 Z M 27.625 31.125 '
        'L 36.375 31.125 M 41.625 33.75 C 41.625 40.75 32 36.375 32 43.375 C 32 36.375 22.375 40.75 22.375 33.75',
  BadgeFamily.physique =>
    'M 34.625 22.375 C 34.625 23.825 33.45 25 32 25 C 30.55 25 29.375 23.825 29.375 22.375 C 29.375 20.925 30.55 '
        '19.75 32 19.75 C 33.45 19.75 34.625 20.925 34.625 22.375 Z M 22.266 29.255 C 20.987 28.664 21.407 26.75 '
        '22.812 26.75 L 41.188 26.75 C 42.595 26.75 43.015 28.664 41.734 29.255 L 35.5 32 L 38.001 41.508 C 38.143 '
        '41.823 38.154 42.18 38.034 42.503 C 37.914 42.826 37.671 43.089 37.359 43.235 C 37.046 43.381 36.689 43.398 '
        '36.364 43.282 C 36.039 43.166 35.773 42.927 35.623 42.617 L 32 36.375 L 28.377 42.617 C 28.227 42.927 '
        '27.961 43.166 27.636 43.282 C 27.311 43.398 26.954 43.381 26.641 43.235 C 26.329 43.089 26.086 42.826 '
        '25.966 42.503 C 25.846 42.18 25.857 41.823 25.999 41.508 L 28.5 32 L 22.266 29.255 Z',
  BadgeFamily.variety =>
    'M 21.5 25.875 L 24.022 25.875 C 25.136 25.875 26.235 26.141 27.225 26.651 C 28.216 27.161 29.071 27.9 29.718 '
        '28.806 L 34.282 35.194 C 34.929 36.1 35.784 36.839 36.775 37.349 C 37.765 37.859 38.864 38.125 39.978 '
        '38.125 L 43.375 38.125 M 40.75 23.25 L 43.375 25.875 L 40.75 28.5 M 40.75 35.5 L 43.375 38.125 L 40.75 '
        '40.75 M 34.709 28.266 C 35.366 27.515 36.176 26.913 37.085 26.501 C 37.994 26.088 38.98 25.875 39.978 '
        '25.875 L 43.375 25.875 M 21.5 38.125 L 24.022 38.125 C 25.02 38.125 26.006 37.912 26.915 37.499 C 27.824 '
        '37.087 28.634 36.485 29.291 35.734',
};

/// L'hexagone de la médaille, coins arrondis, dans sa boîte de 64.
const _hexagon =
    'M 28 2.309 C 30.475 0.88 33.525 0.88 36 2.309 L 55.713 13.691 C 58.188 15.12 59.713 17.761 59.713 20.619 L '
    '59.713 43.381 C 59.713 46.239 58.188 48.88 55.713 50.309 L 36 61.691 C 33.525 63.12 30.475 63.12 28 61.691 L '
    '8.287 50.309 C 5.812 48.88 4.287 46.239 4.287 43.381 L 4.287 20.619 C 4.287 17.761 5.812 15.12 8.287 13.691 L '
    '28 2.309 Z';

/// La médaille d'une famille (19.1) : pleine, couleur du niveau, icône sombre ; « Not yet » : sombre, contour en
/// pointillés, icône grise. Muette : la tuile porte le nom et le niveau.
class BadgeMedal extends StatelessWidget {
  const BadgeMedal({super.key, required this.family, required this.level, this.size = 64});
  final BadgeFamily family;
  final int level;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _MedalPainter(family, level)),
  );
}

class _MedalPainter extends CustomPainter {
  const _MedalPainter(this.family, this.level);
  final BadgeFamily family;
  final int level;

  static final _hexagonPath = parseIconPath(_hexagon);
  static final _icons = <BadgeFamily, Path>{};

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    final isEarned = level > 0;
    canvas.drawPath(_hexagonPath, Paint()..color = isEarned ? badgeColor(level) : FluideColors.card);
    if (!isEarned) _drawDashed(canvas, _hexagonPath);
    canvas.drawPath(
      _icons.putIfAbsent(family, () => parseIconPath(_iconPath(family))),
      Paint()
        ..color = isEarned ? FluideColors.page : FluideColors.textMuted
        ..style = PaintingStyle.stroke
        ..strokeWidth = isEarned ? 3 : 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawDashed(Canvas canvas, Path path) {
    final paint = Paint()
      ..color = FluideColors.fieldBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const dash = 4.0, gap = 4.0;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash + gap) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_MedalPainter old) => old.family != family || old.level != level;
}

/// Les 6 traits du niveau (E06-REQ-62.3) : les [level] premiers de sa couleur, les autres gris.
class BadgeMarks extends StatelessWidget {
  const BadgeMarks({super.key, required this.level});
  final int level;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < badgeLevelCount; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Container(
            key: ValueKey('badge-mark-$i-${i < level ? 'on' : 'off'}'),
            width: 8,
            height: 4,
            decoration: BoxDecoration(
              color: i < level ? badgeColor(level) : FluideColors.fieldBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Un badge (15.1, 19.1) : la médaille, ses traits, le nom, « Level 1 · Rookie » ou « Not yet », et ce qui mène au
/// niveau suivant. Toucher ouvre son détail.
class BadgeTile extends StatelessWidget {
  const BadgeTile({super.key, required this.badge, required this.onTap});
  final BadgeLevel badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall!;
    return Semantics(
      button: true,
      label: En.badgeSemantics(badge),
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('badge-${badge.family.name}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              BadgeMedal(family: badge.family, level: badge.level),
              const SizedBox(height: 8),
              BadgeMarks(level: badge.level),
              const SizedBox(height: 12),
              Text(En.badgeName(badge.family), style: theme.textTheme.titleSmall, textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(
                badge.isEarned ? En.badgeLevel(badge.level) : En.notYet,
                style: small.copyWith(color: badgeColor(badge.level)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(En.badgeProgress(badge), style: small.copyWith(fontSize: 12), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

/// Les badges en grille de 3 colonnes (15.1, 19.1).
class BadgeGrid extends StatelessWidget {
  const BadgeGrid({super.key, required this.badges, required this.onOpen});
  final List<BadgeLevel> badges;
  final void Function(BadgeFamily family) onOpen;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row < badges.length; row += 3)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = row; i < row + 3; i++)
              Expanded(
                child: i < badges.length
                    ? BadgeTile(badge: badges[i], onTap: () => onOpen(badges[i].family))
                    : const SizedBox.shrink(),
              ),
          ],
        ),
    ],
  );
}

/// Les [count] badges les plus près de leur niveau suivant, par part faite (15.1) ; à égalité, l'ordre des familles.
/// Les badges au niveau 6 passent après.
List<BadgeLevel> closestBadges(List<BadgeLevel> levels, {int count = 3}) {
  double share(BadgeLevel b) => b.next == null ? -1 : b.value / b.next!;
  final sorted = [...levels]
    ..sort((a, b) {
      final byShare = share(b).compareTo(share(a));
      return byShare != 0 ? byShare : a.family.index.compareTo(b.family.index);
    });
  return sorted.take(count).toList();
}
