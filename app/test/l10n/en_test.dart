// Textes de l'app (E06-REQ-44.7) : le score et l'e1RM servent à comparer les séries, ils ne s'affichent jamais. Aucun
// texte de `en.dart` n'en parle.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('E06-REQ-44.7 no text speaks of a score, a 1RM or Epley', () {
    final source = File('lib/l10n/en.dart').readAsStringSync();
    // Les textes seuls : chaque littéral entre apostrophes, hors commentaires.
    final code = source.split('\n').where((line) => !line.trimLeft().startsWith('//')).join('\n');
    final texts = [for (final m in RegExp(r"'((?:[^'\\]|\\.)*)'").allMatches(code)) m.group(1)!];
    expect(texts, isNotEmpty);
    for (final word in [
      RegExp(r'\bscore', caseSensitive: false),
      RegExp(r'1\s?RM', caseSensitive: false),
      RegExp(r'one[- ]rep max', caseSensitive: false),
      RegExp('epley', caseSensitive: false),
    ]) {
      expect(texts.where(word.hasMatch), isEmpty, reason: word.pattern);
    }
  });
}
