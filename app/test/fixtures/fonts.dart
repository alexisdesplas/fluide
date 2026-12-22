// Les vraies polices de l'app : la police des tests est bien plus large, une mise en page n'y veut rien dire.

import 'package:flutter/services.dart';

Future<void> loadAppFonts() async {
  for (final (family, files) in [
    ('BarlowCondensed', ['BarlowCondensed-ExtraBoldItalic']),
    ('Barlow', ['Barlow-Regular', 'Barlow-Medium', 'Barlow-SemiBold']),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
}
