import 'dart:ui' show Rect;

import 'package:fluide/data/services/file_sharer.dart';
import 'package:fluide/data/services/json_file_picker.dart';
import 'package:fluide/utils/result.dart';

/// Sélecteur de fichiers simulé : rend le contenu donné, ou null comme si l'utilisateur fermait le sélecteur.
class FakeJsonFilePicker implements JsonFilePicker {
  FakeJsonFilePicker([this.content]);

  String? content;

  /// Si posée, le sélecteur échoue avec cette erreur.
  Object? failure;
  int calls = 0;

  @override
  Future<Result<String?>> pickJson() async {
    calls++;
    if (failure case final error?) return Result.error(error);
    return Result.ok(content);
  }
}

/// Feuille de partage simulée : garde le fichier partagé, rien n'est envoyé.
class FakeFileSharer implements FileSharer {
  final List<(String fileName, String content)> shared = [];

  /// Zone d'ancrage reçue à chaque appel (iPad).
  final List<Rect?> origins = [];

  /// Si posée, la feuille de partage échoue avec cette erreur.
  Object? failure;

  @override
  Future<Result<void>> shareJson(String fileName, String content, {Rect? origin}) async {
    origins.add(origin);
    if (failure case final error?) return Result.error(error);
    shared.add((fileName, content));
    return const Result.ok(null);
  }
}
