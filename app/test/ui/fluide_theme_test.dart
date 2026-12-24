// La DA bleue tient ses contrastes (WCAG AA : 4,5:1 pour du texte, 3:1 pour une bordure ou un fond de bouton).

import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluide/ui/core/fluide_theme.dart';
import 'package:fluide/ui/workout/workout_widgets.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  final scheme = fluideTheme.colorScheme, accents = fluideTheme.extension<FluideAccents>()!;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final font = FontLoader('BarlowCondensed')
      ..addFont(rootBundle.load('assets/fonts/BarlowCondensed-ExtraBoldItalic.ttf'));
    await font.load();
  });

  test('text colours reach 4.5:1 on every background they are used on', () {
    final pairs = {
      'title on card': (scheme.onSurface, scheme.surfaceContainerLow),
      'body on card': (fluideTheme.textTheme.bodyMedium!.color!, scheme.surfaceContainerLow),
      'muted on raised': (fluideTheme.textTheme.bodySmall!.color!, scheme.surfaceContainerHighest),
      'link on raised': (scheme.primary, scheme.surfaceContainerHighest),
      'load on card': (scheme.primary, scheme.surfaceContainerLow),
      'on primary container': (scheme.onPrimaryContainer, scheme.primaryContainer),
      'rest on page': (scheme.tertiary, scheme.surface),
      'error on raised': (scheme.error, scheme.surfaceContainerHighest),
      'error container': (scheme.onErrorContainer, scheme.errorContainer),
      'on error': (scheme.onError, scheme.error),
      'muted on card': (accents.textMuted, scheme.surfaceContainerLow),
      'done on page': (accents.done, scheme.surface),
      'done on its soft background': (accents.done, accents.doneSoft),
      'done on card': (accents.done, scheme.surfaceContainerLow),
      'done on raised': (accents.done, scheme.surfaceContainerHighest),
      'effort on page': (accents.effort, scheme.surface),
      'chosen effort': (scheme.surface, accents.effort),
      'number in the current badge': (scheme.surface, scheme.primary),
      'delete on page': (accents.danger, scheme.surface),
      'delete on a sheet': (accents.danger, scheme.surfaceContainerLow),
      'message': (accents.danger, accents.dangerSoft),
    };
    for (final MapEntry(key: name, value: (text, background)) in pairs.entries) {
      expect(_contrast(text, background), greaterThanOrEqualTo(4.5), reason: name);
    }
  });

  test('main button: readable enabled and disabled, visible on the page and on a card', () {
    final style = fluideTheme.filledButtonTheme.style!;
    for (final states in [
      <WidgetState>{},
      {WidgetState.disabled},
    ]) {
      final (text, background) = (style.foregroundColor!.resolve(states)!, style.backgroundColor!.resolve(states)!);
      expect(_contrast(text, background), greaterThanOrEqualTo(4.5), reason: '$states');
    }
    final background = style.backgroundColor!.resolve({})!;
    expect(_contrast(background, scheme.surface), greaterThanOrEqualTo(3));
    expect(_contrast(background, scheme.surfaceContainerLow), greaterThanOrEqualTo(3));
    expect(_contrast(scheme.outline, scheme.surfaceContainerLow), greaterThanOrEqualTo(3));
  });

  test('E06-REQ-74.2 the marks of the calendar and the gauge track are seen on a card (3:1)', () {
    final card = scheme.surfaceContainerLow;
    final pairs = {
      'gauge track': (scheme.outline, card),
      'ring of a week not done': (scheme.outline, card),
      'dashed ring of this week': (scheme.primary, card),
      'check and star': (accents.done, accents.doneSoft),
      'deload check': (scheme.tertiary, scheme.tertiaryContainer),
      'session day': (FluideColors.white, FluideColors.blueVivid),
      'flame': (accents.effort, accents.effortSoft),
      'today ring': (scheme.onSurface, card),
    };
    for (final MapEntry(key: name, value: (mark, background)) in pairs.entries) {
      expect(_contrast(mark, background), greaterThanOrEqualTo(3), reason: name);
    }
    // Le texte « x/y » dans l'anneau et les sous-libellés du calendrier se lisent (4,5:1).
    expect(_contrast(scheme.onSurfaceVariant, card), greaterThanOrEqualTo(4.5), reason: 'x/y');
    expect(_contrast(scheme.primary, card), greaterThanOrEqualTo(4.5), reason: 'Now');
    expect(_contrast(scheme.tertiary, card), greaterThanOrEqualTo(4.5), reason: 'Deload');
  });

  // Les quatre points reportés de la 6.6, d'après la planche avant/après de Sally (501:10067).
  test('E06-REQ-74.10 the Today gauge: track, done and aim mark are seen on the card and the track (3:1)', () {
    final card = scheme.surfaceContainerLow;
    final (track, done, aim) = (scheme.outline, accents.done, scheme.onSurface);
    final pairs = {
      'track on card': (track, card),
      'done on card': (done, card),
      'aim mark on card': (aim, card),
      'aim mark on track': (aim, track),
      // Aussi le remplissage des barres de muscles de Progress, sur la même piste.
      'done on track': (done, track),
    };
    for (final MapEntry(key: name, value: (a, b)) in pairs.entries) {
      expect(_contrast(a, b), greaterThanOrEqualTo(3), reason: name);
    }
    // Le vert passe de #6FE08A à #6FE18A pour tenir 3:1 sur la piste (décision d'Alexis du 2026-12-23).
    // Une paire reste sous 3:1, acceptée par Alexis : le repère sur le vert, 1,64:1, quand le fait atteint le visé.
    // Le repère dépasse de 4 en haut et en bas, et ces bouts se voient sur la carte (17,7:1) ; la géométrie est
    // testée dans today_screen_test.
    expect(_contrast(aim, done), closeTo(1.64, 0.01));
  });

  test('E06-REQ-74.8 upcoming days read at 4.5:1 on the card, and stay quieter than past days', () {
    final card = scheme.surfaceContainerLow;
    expect(accents.textUpcoming, FluideColors.textFaint);
    expect(_contrast(accents.textUpcoming, card), greaterThanOrEqualTo(4.5));
    expect(_contrast(accents.textUpcoming, card), lessThan(_contrast(accents.textMuted, card)));
  });

  test('E06-REQ-74 the gold of the records: its texts read at 4.5:1, its trophy is seen at 3:1', () {
    final card = scheme.surfaceContainerLow, gold = scheme.tertiaryContainer;
    final texts = {
      'NEW RECORD and the tag on the gold card': (scheme.tertiary, gold, 11.35),
      'lift name on the gold card': (scheme.onSurface, gold, 13.64),
      'record lines on the gold card': (scheme.onSurfaceVariant, gold, 8.42),
      'muted on the gold card': (accents.textMuted, gold, 5.15),
    };
    for (final MapEntry(key: name, value: (text, background, measured)) in texts.entries) {
      expect(_contrast(text, background), greaterThanOrEqualTo(4.5), reason: name);
      expect(_contrast(text, background), closeTo(measured, 0.01), reason: name);
    }
    // Le trophée de l'écran d'un exercice, sur la carte : en or avec un record, en gris sans.
    expect(_contrast(scheme.tertiary, card), greaterThanOrEqualTo(3));
    expect(_contrast(scheme.tertiary, card), closeTo(14.76, 0.01));
    expect(_contrast(accents.textMuted, card), greaterThanOrEqualTo(3));
    // Le texte le plus discret ne se lit pas sur la carte dorée (3,6:1) : il n'y sert jamais.
    expect(_contrast(accents.textUpcoming, gold), lessThan(4.5));
  });

  test('E06-REQ-74.9 the active tab background is seen on the bar (3:1), its white icon too', () {
    expect(_contrast(scheme.outline, scheme.surface), greaterThanOrEqualTo(3));
    expect(_contrast(scheme.onSurface, scheme.outline), greaterThanOrEqualTo(3));
  });

  test('the fold cuts only the bottom right corner', () {
    const rect = Rect.fromLTWH(0, 0, 200, 64);
    final path = const FoldedCornerBorder().getOuterPath(rect);
    expect(path.contains(const Offset(194, 58)), isFalse);
    expect(path.contains(const Offset(6, 58)), isTrue);
    expect(path.contains(const Offset(194, 6)), isTrue);
    expect(path.contains(const Offset(186, 46)), isTrue);
  });

  // Le chrono le plus large : EMOM à intervalles de 10 minutes. Il fait 168 px et rétrécit sur un petit écran ; la taille
  // de texte du téléphone ne l'agrandit pas.
  for (final (width, textScale, shrinks) in [(390.0, 1.0, false), (320.0, 1.0, true), (320.0, 2.0, true)]) {
    testWidgets('« 10:00 » stays on one line, inside $width px at text scale $textScale', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = Size(width, 800);
      addTearDown(tester.view.reset);
      const key = ValueKey('clock');
      await tester.pumpWidget(
        MaterialApp(
          theme: fluideTheme,
          home: MediaQuery(
            data: MediaQueryData(size: Size(width, 800), textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [BigClock('10:00', textKey: key, color: scheme.primary)],
              ),
            ),
          ),
        ),
      );
      final onScreen = tester.getRect(find.byKey(key));
      expect(onScreen.left, greaterThanOrEqualTo(16));
      expect(onScreen.right, lessThanOrEqualTo(width - 16));
      expect(tester.getSize(find.byKey(key)).height, 140);
      expect(onScreen.height < 140, shrinks);
    });
  }
}
