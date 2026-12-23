// Choix d'un fichier JSON sur le téléphone (E01-REQ-16.1). Lecture locale seulement : aucun appel réseau (INV-5).

import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../../utils/result.dart';

/// Fichier choisi : son nom, montré dans l'aperçu de l'import (maquette 23.1), et son contenu.
class PickedJson {
  const PickedJson({required this.content, this.name});
  final String content;
  final String? name;
}

abstract interface class JsonFilePicker {
  /// Fichier choisi, ou `null` si l'utilisateur ferme le sélecteur.
  Future<Result<PickedJson?>> pickJson();
}

class PlatformJsonFilePicker implements JsonFilePicker {
  const PlatformJsonFilePicker();

  /// Filtre du sélecteur : les fichiers JSON seulement.
  static const FileType fileType = FileType.custom;
  static const List<String> allowedExtensions = ['json'];

  @override
  Future<Result<PickedJson?>> pickJson() async {
    try {
      final file = await FilePicker.pickFile(type: fileType, allowedExtensions: allowedExtensions);
      if (file == null) return const Result.ok(null);
      final bytes = await file.readAsBytes();
      // Un fichier qui n'est pas du texte (une photo) se lit quand même : l'import le refuse avec sa vraie raison.
      return Result.ok(PickedJson(content: utf8.decode(bytes, allowMalformed: true), name: file.name));
    } on Object catch (e) {
      return Result.error(e);
    }
  }
}
