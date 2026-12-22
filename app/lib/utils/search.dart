// Recherche dans les noms d'exercices : sans tenir compte des accents ni de la casse.

const _accents = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ã': 'a', //
  'ç': 'c',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'î': 'i', 'ï': 'i', 'í': 'i',
  'ô': 'o', 'ö': 'o', 'ó': 'o', 'õ': 'o',
  'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u',
  'ÿ': 'y', 'ñ': 'n', 'œ': 'oe', 'æ': 'ae',
};

/// [text] en minuscules, sans accents ni espaces au bord : la forme comparée par la recherche.
String foldForSearch(String text) {
  final lower = text.trim().toLowerCase();
  final out = StringBuffer();
  for (final char in lower.split('')) {
    out.write(_accents[char] ?? char);
  }
  return out.toString();
}

/// [text] contient-il chacun des mots de [query], sans accents ni casse ? Le trait d'union est facultatif :
/// « pullup » et « pull up » trouvent « Pull-up ».
bool matchesSearch(String text, String query) {
  final folded = foldForSearch(text), joined = folded.replaceAll('-', '');
  return foldForSearch(query)
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .every((w) => folded.contains(w) || joined.contains(w.replaceAll('-', '')));
}
