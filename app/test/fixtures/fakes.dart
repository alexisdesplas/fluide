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
