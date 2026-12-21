import 'package:fluide/data/services/json_file_picker.dart';
import 'package:fluide/data/services/rest_alarm.dart';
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

/// Bip de repos simulé : garde les heures programmées et les annulations.
class FakeRestAlarm implements RestAlarm {
  FakeRestAlarm({this.granted = true, this.failing = false});

  /// Réponse à la demande de permission.
  bool granted;

  /// Si vrai, programmer ou annuler lève une erreur, comme une plateforme sans notifications.
  bool failing;
  int permissionRequests = 0;
  final scheduled = <DateTime>[];
  int cancels = 0;

  /// L'heure du bip programmé, ou null.
  DateTime? pending;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return granted;
  }

  @override
  Future<void> schedule(DateTime at) async {
    if (failing) throw StateError('notifications refusées');
    scheduled.add(at);
    pending = at;
  }

  @override
  Future<void> cancel() async {
    if (failing) throw StateError('notifications refusées');
    cancels++;
    pending = null;
  }
}
