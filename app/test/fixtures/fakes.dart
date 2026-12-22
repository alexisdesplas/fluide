import 'dart:ui' show Rect;

import 'package:fluide/data/services/file_sharer.dart';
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

  /// Bips du chrono en attente (E07), dans l'ordre ; vide sans chrono.
  List<Beep> pendingBeeps = const [];

  /// Chaque suite de bips programmée.
  final scheduledBeeps = <List<Beep>>[];

  /// Passages de l'app hors écran (false) et à l'écran (true), dans l'ordre.
  final screenChanges = <bool>[];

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
  Future<void> scheduleBeeps(List<Beep> beeps) async {
    if (failing) throw StateError('notifications refusées');
    final capped = cappedBeeps(beeps);
    scheduledBeeps.add(capped);
    pendingBeeps = capped;
  }

  @override
  Future<void> cancel() async {
    if (failing) throw StateError('notifications refusées');
    cancels++;
    pending = null;
    pendingBeeps = const [];
  }

  @override
  Future<void> appHidden() async => screenChanges.add(false);

  @override
  Future<void> appShown() async => screenChanges.add(true);
}
