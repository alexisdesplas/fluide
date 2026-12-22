import 'dart:async';

import 'package:fluide/data/services/rest_alarm.dart';
import 'package:fluide/data/services/sound_player.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Une notification en attente ou affichée, sur [FakePhone].
class FakeNotification {
  FakeNotification({required this.at, required this.title, required this.sound, required this.details});
  final DateTime at;
  final String title;
  final AlarmSound sound;
  final NotificationDetails details;
}

/// Téléphone simulé : il sonne les notifications à leur heure et note tout ce qu'on entend, d'où que ça vienne.
/// À utiliser dans `fakeAsync`, avec la même horloge que l'alarme.
class FakePhone implements FlutterLocalNotificationsPlugin, SoundPlayer {
  FakePhone(this.now);

  final DateTime Function() now;

  /// Tout ce qui s'est entendu : l'instant, le son, et qui l'a joué (`app` ou `phone`).
  final heard = <({DateTime at, TimerSound sound, String by})>[];
  final pending = <int, FakeNotification>{};

  /// Le plus de notifications en attente à la fois.
  int mostPending = 0;
  int playerStops = 0;

  /// Ids dont la programmation échoue.
  final failingIds = <int>{};
  bool failingPlayer = false;

  /// Plateforme rendue par `resolvePlatformSpecificImplementation`.
  AndroidFlutterLocalNotificationsPlugin? android;

  final _timers = <int, List<Timer>>{};

  Iterable<TimerSound> get heardSounds => heard.map((h) => h.sound);

  // Lecteur de l'app.

  @override
  Future<void> play(TimerSound sound) async {
    if (failingPlayer) throw StateError('lecteur en panne');
    heard.add((at: now(), sound: sound, by: 'app'));
  }

  @override
  Future<void> stop() async {
    playerStops++;
    if (failingPlayer) throw StateError('lecteur en panne');
  }

  // Notifications.

  Future<void> _schedule(int id, String title, tz.TZDateTime date, NotificationDetails details) async {
    if (!date.isAfter(now())) throw ArgumentError.value(date, 'scheduledDate', 'Must be a date in the future');
    if (failingIds.contains(id)) throw StateError('notification refusée');
    _remove(id);
    // Comme le plugin iOS : les fractions de seconde sont coupées, et une heure passée ne sonne jamais.
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      date = date.subtract(Duration(milliseconds: date.millisecond, microseconds: date.microsecond));
      if (!date.isAfter(now())) return;
    }
    final sound = AlarmSound.values.singleWhere((s) => '${s.file}.wav' == details.iOS!.sound);
    pending[id] = FakeNotification(at: date, title: title, sound: sound, details: details);
    if (pending.length > mostPending) mostPending = pending.length;
    void ring(Duration after, TimerSound sound) =>
        _timers[id]!.add(Timer(after, () => heard.add((at: now(), sound: sound, by: 'phone'))));
    _timers[id] = [
      Timer(date.difference(now()), () {
        pending.remove(id);
        final (clicks, end) = switch (sound) {
          AlarmSound.timerEndCountdown => (5, TimerSound.timerEnd),
          AlarmSound.timerEnd => (0, TimerSound.timerEnd),
          AlarmSound.phaseChangeCountdown => (5, TimerSound.phaseChange),
          AlarmSound.phaseChange => (0, TimerSound.phaseChange),
        };
        for (var i = 0; i < clicks; i++) {
          ring(Duration(seconds: i), TimerSound.click);
        }
        ring(Duration(seconds: clicks), end);
      }),
    ];
  }

  /// Annuler retire aussi la notification affichée et coupe son son.
  void _remove(int id) {
    pending.remove(id);
    for (final timer in _timers.remove(id) ?? const <Timer>[]) {
      timer.cancel();
    }
  }

  @override
  T? resolvePlatformSpecificImplementation<T extends FlutterLocalNotificationsPlatform>() =>
      android is T ? android as T : null;

  @override
  dynamic noSuchMethod(Invocation call) {
    final args = call.namedArguments;
    return switch (call.memberName) {
      #initialize => Future<bool?>.value(false),
      #zonedSchedule => _schedule(
        args[#id] as int,
        args[#title] as String,
        args[#scheduledDate] as tz.TZDateTime,
        args[#notificationDetails] as NotificationDetails,
      ),
      #cancel => Future<void>.sync(() => _remove(args[#id] as int)),
      #cancelAll => Future<void>.sync(() => _timers.keys.toList().forEach(_remove)),
      _ => super.noSuchMethod(call),
    };
  }
}
