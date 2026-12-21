// Choix d'un fichier JSON sur le téléphone (E01-REQ-16.1). Lecture locale seulement : aucun appel réseau (INV-5).

import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../../utils/result.dart';

abstract interface class JsonFilePicker {
  /// Contenu du fichier choisi, ou `null` si l'utilisateur ferme le sélecteur.
  Future<Result<String?>> pickJson();
}

class PlatformJsonFilePicker implements JsonFilePicker {
  const PlatformJsonFilePicker();

  /// Filtre du sélecteur : les fichiers JSON seulement.
  static const FileType fileType = FileType.custom;
  static const List<String> allowedExtensions = ['json'];

  @override
  Future<Result<String?>> pickJson() async {
    try {
      final file = await FilePicker.pickFile(type: fileType, allowedExtensions: allowedExtensions);
      if (file == null) return const Result.ok(null);
      final bytes = await file.readAsBytes();
      return Result.ok(utf8.decode(bytes));
    } on Object catch (e) {
      return Result.error(e);
    }
  }
}
