import 'dart:ui' show Rect;

import 'package:fluide/data/services/file_sharer.dart';
import 'package:fluide/data/services/haptics.dart';
import 'package:fluide/data/services/json_file_picker.dart';
import 'package:fluide/data/services/rest_alarm.dart';
import 'package:fluide/data/services/screen_wake.dart';
import 'package:fluide/utils/result.dart';

/// Sélecteur de fichiers simulé : rend le contenu donné, ou null comme si l'utilisateur fermait le sélecteur.
class FakeJsonFilePicker implements JsonFilePicker {
  FakeJsonFilePicker([this.content, this.name = 'fluide-export.json']);

  String? content;

  /// Nom du fichier rendu avec le contenu.
  String? name;

  /// Si posée, le sélecteur échoue avec cette erreur.
  Object? failure;
  int calls = 0;

  @override
  Future<Result<PickedJson?>> pickJson() async {
    calls++;
    if (failure case final error?) return Result.error(error);
    return Result.ok(content == null ? null : PickedJson(content: content!, name: name));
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

/// Vibrations simulées : garde chaque vibration demandée, dans l'ordre (`light`, `medium`, `strongRepeated`).
class FakeHaptics implements Haptics {
  FakeHaptics({this.failing = false});

  /// Si vrai, chaque vibration lève une erreur, comme une plateforme sans vibreur.
  bool failing;
  final calls = <String>[];

  @override
  Future<void> light() => _record('light');

  @override
  Future<void> medium() => _record('medium');

  @override
  Future<void> strongRepeated() => _record('strongRepeated');

  Future<void> _record(String call) async {
    calls.add(call);
    if (failing) throw StateError('vibreur en panne');
  }
}

/// Garde-écran simulé : son état et le nombre de demandes.
class FakeScreenWake implements ScreenWake {
  FakeScreenWake({this.failing = false});

  /// Si vrai, chaque demande lève une erreur, comme une plateforme sans garde-écran.
  bool failing;

  /// L'écran est gardé allumé.
  bool isOn = false;
  int keepOns = 0;
  int releases = 0;

  @override
  Future<void> keepOn() async {
    keepOns++;
    isOn = true;
    if (failing) throw StateError('garde-écran en panne');
  }

  @override
  Future<void> release() async {
    releases++;
    isOn = false;
    if (failing) throw StateError('garde-écran en panne');
  }
}
