// Thème de l'app : DA bleue validée par Alexis le 2026-12-22. Sombre seulement.
// Bleu = action et charge, jaune = repos ; vert, orange, rose et violet : voir FluideAccents. Un écran ne prend ses
// couleurs que dans le ColorScheme et les FluideAccents.

import 'package:material_ui/material_ui.dart';

/// Couleurs de base. Les écrans passent par le [ColorScheme] et les [FluideAccents], jamais par ces valeurs.
abstract final class FluideColors {
  static const blueLight = Color(0xFF7DB2FF);
  static const blueVivid = Color(0xFF2A64F2);
  static const blueDeep = Color(0xFF1A3FB0);
  static const yellow = Color(0xFFF1F15C);
  static const yellowSoft = Color(0xFF2F2F17);
  static const red = Color(0xFFFF6B5E);
  static const redSoft = Color(0xFF311A17);
  static const blueSoft = Color(0xFF14264D);
  // #6FE18A depuis la 6.15 (au lieu de #6FE08A) : 3:1 sur la piste `outline` de la jauge de Today (E06-REQ-74.10).
  static const green = Color(0xFF6FE18A);
  static const greenSoft = Color(0xFF1A2C1E);
  static const pink = Color(0xFFF49AC1);
  static const pinkSoft = Color(0xFF2F2127);
  static const orange = Color(0xFFFF9B50);
  static const orangeSoft = Color(0xFF312115);
  static const violet = Color(0xFFB9A2FF);
  static const violetSoft = Color(0xFF262231);
  static const white = Color(0xFFFFFFFF);
  static const textBase = Color(0xFFC3CCDA);
  static const textMuted = Color(0xFF93A0B4);
  static const textFaint = Color(0xFF7384A0);
  static const fieldBorder = Color(0xFF5F7190);
  static const divider = Color(0xFF243044);
  static const raised = Color(0xFF1C2638);
  static const card = Color(0xFF111827);
  static const page = Color(0xFF080C14);
}

/// Couleurs que le [ColorScheme] n'a pas, nommées par leur sens (E02-REQ-35).
class FluideAccents extends ThemeExtension<FluideAccents> {
  const FluideAccents({
    this.done = FluideColors.green,
    this.doneSoft = FluideColors.greenSoft,
    this.late = FluideColors.pink,
    this.lateSoft = FluideColors.pinkSoft,
    this.effort = FluideColors.orange,
    this.effortSoft = FluideColors.orangeSoft,
    this.block = FluideColors.violet,
    this.blockSoft = FluideColors.violetSoft,
    this.selectionSoft = FluideColors.blueSoft,
    this.danger = FluideColors.red,
    this.dangerSoft = FluideColors.redSoft,
    this.textMuted = FluideColors.textMuted,
    this.textUpcoming = FluideColors.textFaint,
  });

  /// Fait, progrès.
  final Color done, doneSoft;

  /// En retard.
  final Color late, lateSoft;

  /// Effort et échauffement.
  final Color effort, effortSoft;

  /// Bloc.
  final Color block, blockSoft;

  /// Fond d'un élément choisi, en bleu.
  final Color selectionSoft;

  /// Suppression.
  final Color danger, dangerSoft;

  /// Texte discret : sous-titres, détails.
  final Color textMuted;

  /// Texte de ce qui vient : les jours à venir du calendrier, plus discrets que les jours passés (4,68:1 sur la carte).
  final Color textUpcoming;

  /// Les accents du thème ; ceux de la DA bleue si le thème n'en a pas.
  static FluideAccents of(BuildContext context) =>
      Theme.of(context).extension<FluideAccents>() ?? const FluideAccents();

  @override
  FluideAccents copyWith({
    Color? done,
    Color? doneSoft,
    Color? late,
    Color? lateSoft,
    Color? effort,
    Color? effortSoft,
    Color? block,
    Color? blockSoft,
    Color? selectionSoft,
    Color? danger,
    Color? dangerSoft,
    Color? textMuted,
    Color? textUpcoming,
  }) => FluideAccents(
    done: done ?? this.done,
    doneSoft: doneSoft ?? this.doneSoft,
    late: late ?? this.late,
    lateSoft: lateSoft ?? this.lateSoft,
    effort: effort ?? this.effort,
    effortSoft: effortSoft ?? this.effortSoft,
    block: block ?? this.block,
    blockSoft: blockSoft ?? this.blockSoft,
    selectionSoft: selectionSoft ?? this.selectionSoft,
    danger: danger ?? this.danger,
    dangerSoft: dangerSoft ?? this.dangerSoft,
    textMuted: textMuted ?? this.textMuted,
    textUpcoming: textUpcoming ?? this.textUpcoming,
  );

  // Un seul thème, sombre : pas de transition entre deux palettes.
  @override
  FluideAccents lerp(FluideAccents? other, double t) => t < 0.5 ? this : other ?? this;
}

const _scheme = ColorScheme(
  brightness: Brightness.dark,
  // Texte, icône et lien en bleu clair ; le bleu vif, trop sombre pour du texte, sert de fond aux boutons.
  primary: FluideColors.blueLight,
  onPrimary: FluideColors.page,
  primaryContainer: FluideColors.blueDeep,
  onPrimaryContainer: FluideColors.white,
  secondary: FluideColors.blueLight,
  onSecondary: FluideColors.page,
  secondaryContainer: FluideColors.raised,
  onSecondaryContainer: FluideColors.white,
  // Repos.
  tertiary: FluideColors.yellow,
  onTertiary: FluideColors.page,
  tertiaryContainer: FluideColors.yellowSoft,
  onTertiaryContainer: FluideColors.yellow,
  error: FluideColors.red,
  onError: FluideColors.page,
  errorContainer: FluideColors.redSoft,
  onErrorContainer: FluideColors.red,
  surface: FluideColors.page,
  onSurface: FluideColors.white,
  onSurfaceVariant: FluideColors.textBase,
  surfaceContainerLowest: FluideColors.page,
  surfaceContainerLow: FluideColors.card,
  surfaceContainer: FluideColors.card,
  surfaceContainerHigh: FluideColors.raised,
  surfaceContainerHighest: FluideColors.raised,
  outline: FluideColors.fieldBorder,
  outlineVariant: FluideColors.divider,
  inverseSurface: FluideColors.raised,
  onInverseSurface: FluideColors.white,
  inversePrimary: FluideColors.blueLight,
  surfaceTint: Colors.transparent,
);

const _textFont = 'Barlow';

/// Titres et chiffres : Barlow Condensed ExtraBold Italic, la seule graisse embarquée.
TextStyle displayStyle(double size, {double height = 1.1, Color color = FluideColors.white}) => TextStyle(
  fontFamily: 'BarlowCondensed',
  fontWeight: FontWeight.w800,
  fontStyle: FontStyle.italic,
  fontSize: size,
  height: height,
  letterSpacing: 0,
  color: color,
);

TextStyle _text(double size, {FontWeight weight = FontWeight.w400, Color color = FluideColors.textBase}) =>
    TextStyle(fontFamily: _textFont, fontWeight: weight, fontSize: size, height: 1.45, letterSpacing: 0, color: color);

final _textTheme = TextTheme(
  displayLarge: displayStyle(112, height: 1),
  displayMedium: displayStyle(64, height: 1),
  displaySmall: displayStyle(48, height: 1),
  headlineLarge: displayStyle(40),
  headlineMedium: displayStyle(40),
  headlineSmall: displayStyle(32),
  titleLarge: displayStyle(24),
  titleMedium: _text(16, weight: FontWeight.w600, color: FluideColors.white),
  titleSmall: _text(14, weight: FontWeight.w600, color: FluideColors.white),
  bodyLarge: _text(16),
  bodyMedium: _text(16),
  bodySmall: _text(14, color: FluideColors.textMuted),
  labelLarge: _text(14, weight: FontWeight.w500),
  labelMedium: _text(14, weight: FontWeight.w500),
  labelSmall: _text(12, weight: FontWeight.w500),
);

final ThemeData fluideTheme = ThemeData(
  colorScheme: _scheme,
  extensions: const [FluideAccents()],
  fontFamily: _textFont,
  textTheme: _textTheme,
  scaffoldBackgroundColor: FluideColors.page,
  appBarTheme: AppBarTheme(
    backgroundColor: FluideColors.page,
    foregroundColor: FluideColors.white,
    scrolledUnderElevation: 0,
    titleTextStyle: displayStyle(24),
  ),
  cardTheme: const CardThemeData(
    color: FluideColors.card,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: FluideColors.blueVivid,
      foregroundColor: FluideColors.white,
      disabledBackgroundColor: FluideColors.raised,
      disabledForegroundColor: FluideColors.textMuted,
      minimumSize: const Size(64, 64),
      textStyle: displayStyle(24),
      shape: const FoldedCornerBorder(),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      backgroundColor: FluideColors.raised,
      foregroundColor: FluideColors.white,
      disabledForegroundColor: FluideColors.textMuted,
      side: BorderSide.none,
      minimumSize: const Size(48, 48),
      textStyle: displayStyle(20),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: FluideColors.blueLight,
      minimumSize: const Size(48, 48),
      textStyle: _text(16, weight: FontWeight.w600),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: FluideColors.raised,
    selectedColor: FluideColors.blueVivid,
    // Désactivée : la forme reste visible, le texte s'efface.
    disabledColor: FluideColors.card,
    checkmarkColor: FluideColors.white,
    labelStyle: _text(16, weight: FontWeight.w500, color: FluideColors.white),
    side: BorderSide.none,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    linearTrackColor: FluideColors.raised,
    borderRadius: BorderRadius.all(Radius.circular(4)),
  ),
  dividerTheme: const DividerThemeData(color: FluideColors.divider),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: FluideColors.card,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
  ),
  snackBarTheme: SnackBarThemeData(
    backgroundColor: FluideColors.raised,
    actionTextColor: FluideColors.blueLight,
    contentTextStyle: _text(16, color: FluideColors.white),
  ),
);

/// Action répétée dans une liste (« Lancer » sur chaque séance) : bleue, mais basse et sans pli.
final ButtonStyle compactFilledButton = FilledButton.styleFrom(
  minimumSize: const Size(48, 48),
  padding: const EdgeInsets.symmetric(horizontal: 16),
  textStyle: displayStyle(20),
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
);

/// Le pli de la DA bleue : rectangle arrondi dont le coin bas droit est coupé à 45°. Bouton principal seulement.
class FoldedCornerBorder extends OutlinedBorder {
  const FoldedCornerBorder({super.side, this.radius = 16, this.fold = 20});

  final double radius;
  final double fold;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final r = Radius.circular(radius.clamp(0, rect.shortestSide / 2));
    final f = fold.clamp(0, rect.shortestSide / 2).toDouble();
    return Path()
      ..moveTo(rect.left + r.x, rect.top)
      ..lineTo(rect.right - r.x, rect.top)
      ..arcToPoint(Offset(rect.right, rect.top + r.y), radius: r)
      ..lineTo(rect.right, rect.bottom - f)
      ..lineTo(rect.right - f, rect.bottom)
      ..lineTo(rect.left + r.x, rect.bottom)
      ..arcToPoint(Offset(rect.left, rect.bottom - r.y), radius: r)
      ..lineTo(rect.left, rect.top + r.y)
      ..arcToPoint(Offset(rect.left + r.x, rect.top), radius: r)
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(side.strokeInset), textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    canvas.drawPath(getOuterPath(rect.deflate(side.width / 2)), side.toPaint());
  }

  @override
  FoldedCornerBorder copyWith({BorderSide? side}) =>
      FoldedCornerBorder(side: side ?? this.side, radius: radius, fold: fold);

  @override
  FoldedCornerBorder scale(double t) => FoldedCornerBorder(side: side.scale(t), radius: radius * t, fold: fold * t);

  @override
  bool operator ==(Object other) =>
      other is FoldedCornerBorder && other.side == side && other.radius == radius && other.fold == fold;

  @override
  int get hashCode => Object.hash(side, radius, fold);
}
