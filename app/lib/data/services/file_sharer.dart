// Feuille de partage du téléphone (E01-REQ-20.3, INV-6) : le fichier ne quitte le téléphone que si l'utilisateur
// choisit où l'envoyer. Aucun appel réseau ici, aucune sauvegarde automatique.

import 'dart:convert';

import 'package:share_plus/share_plus.dart';

import '../../utils/result.dart';

abstract interface class FileSharer {
  /// Ouvre la feuille de partage avec un fichier JSON nommé [fileName]. Feuille fermée sans choix : rien n'est envoyé,
  /// et le résultat est ok. Erreur : la feuille n'a pas pu s'ouvrir.
  Future<Result<void>> shareJson(String fileName, String content);
}

class PlatformFileSharer implements FileSharer {
  const PlatformFileSharer();

  @override
  Future<Result<void>> shareJson(String fileName, String content) async {
    try {
      // share_plus écrit le fichier dans le dossier temporaire de l'app, puis le passe à la feuille de partage.
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(utf8.encode(content), mimeType: 'application/json')],
          fileNameOverrides: [fileName],
        ),
      );
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }
}
