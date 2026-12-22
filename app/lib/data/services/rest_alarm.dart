// Bip de fin de repos (E02-REQ-11, AD-10, INV-5) : une notification locale programmée à l'heure de fin du repos.
// Le téléphone la sonne lui-même, app fermée et écran verrouillé, sans réseau. Les bips d'un EMOM ou d'un Tabata
// (E07-REQ-07) sont une suite de notifications programmées d'un coup, à chaque changement de phase.
// iOS : le bouton silencieux coupe le son des notifications ordinaires (les alertes critiques demandent un droit
// d'Apple) ; à vérifier sur téléphone.

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/en.dart';

/// Un bip d'EMOM ou de Tabata : son heure et son texte, tiré de `en.dart`.
class Beep {
  const Beep({required this.at, required this.title, required this.body});
  final DateTime at;
  final String title;
  final String body;

  @override
  bool operator ==(Object other) => other is Beep && other.at == at && other.title == title && other.body == body;

  @override
  int get hashCode => Object.hash(at, title, body);

  @override
  String toString() => 'Beep($at, $title, $body)';
}

/// Bips programmés au plus à la fois : iOS n'en garde que 64 en attente, le bip du repos compris.
const maxBeeps = 60;

/// Les [beeps] à programmer, [maxBeeps] au plus : les premiers, et toujours le dernier (la fin du chrono).
List<Beep> cappedBeeps(List<Beep> beeps) =>
    beeps.length <= maxBeeps ? beeps : [...beeps.take(maxBeeps - 1), beeps.last];

abstract interface class RestAlarm {
  /// Demande d'envoyer des notifications ; à appeler sur un geste de l'utilisateur. false : refusé.
  Future<bool> requestPermission();

  /// Programme le bip à [at] ; remplace le bip déjà programmé.
  Future<void> schedule(DateTime at);

  /// Programme les bips d'un chrono d'intervalles ([maxBeeps] au plus, voir [cappedBeeps]) ; remplace ceux déjà
  /// programmés, sans toucher au bip du repos.
  Future<void> scheduleBeeps(List<Beep> beeps);

  /// Annule tout : le bip du repos et ceux d'un chrono.
  Future<void> cancel();
}

/// Bip par flutter_local_notifications. Une erreur de la plateforme ne remonte jamais : sans notification,
/// le repos s'affiche quand même.
class LocalNotificationRestAlarm implements RestAlarm {
  LocalNotificationRestAlarm([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool>? _initialized;

  /// Programmer et annuler passent l'un après l'autre : une annulation demandée pendant que les bips se programment
  /// (jusqu'à 60 appels) attend la fin, sinon les derniers survivraient à l'arrêt du chrono.
  Future<void> _queue = Future.value();

  Future<void> _enqueue(Future<void> Function() action) => _queue = _queue.then((_) => action());

  static const _notificationId = 1;

  /// Bips d'un chrono : ids 100 à 100 + [maxBeeps] − 1.
  static const _firstBeepId = 100;
  static const _channelId = 'rest_end';

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      En.restChannelName,
      channelDescription: En.restChannelDescription,
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
    ),
    iOS: DarwinNotificationDetails(presentAlert: true, presentBanner: true, presentSound: true),
  );

  Future<bool> _initialize() => _initialized ??= () async {
    try {
      // Le retour ne dit pas si le plugin est prêt : sur iOS, il vaut false dès qu'aucune permission n'est demandée ici.
      // Seule une erreur compte.
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // La permission se demande au lancement d'une séance, pas à l'ouverture de l'app.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      return true;
    } on Object catch (e) {
      debugPrint('RestAlarm: initialisation impossible ($e)');
      return false;
    }
  }();

  @override
  Future<bool> requestPermission() async {
    if (!await _initialize()) return false;
    try {
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) return await ios.requestPermissions(alert: true, sound: true) ?? false;
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        // L'heure exacte vient de USE_EXACT_ALARM (manifeste), sans réglage à ouvrir ; sinon, repli inexact.
        return await android.requestNotificationsPermission() ?? false;
      }
      return false;
    } on Object catch (e) {
      debugPrint('RestAlarm: permission impossible ($e)');
      return false;
    }
  }

  @override
  Future<void> schedule(DateTime at) => _enqueue(() async {
    if (!await _initialize()) return;
    try {
      await _plugin.cancel(id: _notificationId);
      final mode = await _scheduleMode();
      await _plugin.zonedSchedule(
        id: _notificationId,
        title: En.restOverTitle,
        body: En.restOverBody,
        // Un instant absolu : l'heure UTC suffit, pas besoin du fuseau du téléphone.
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: mode,
      );
    } on Object catch (e) {
      debugPrint('RestAlarm: bip non programmé ($e)');
    }
  });

  Future<AndroidScheduleMode> _scheduleMode() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final exact = android == null || (await android.canScheduleExactNotifications() ?? false);
    return exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  @override
  Future<void> scheduleBeeps(List<Beep> beeps) => _enqueue(() async {
    if (!await _initialize()) return;
    try {
      for (var i = 0; i < maxBeeps; i++) {
        await _plugin.cancel(id: _firstBeepId + i);
      }
      final mode = await _scheduleMode();
      for (final (i, beep) in cappedBeeps(beeps).indexed) {
        await _plugin.zonedSchedule(
          id: _firstBeepId + i,
          title: beep.title,
          body: beep.body,
          scheduledDate: tz.TZDateTime.from(beep.at.toUtc(), tz.UTC),
          notificationDetails: _details,
          androidScheduleMode: mode,
        );
      }
    } on Object catch (e) {
      debugPrint('RestAlarm: bips non programmés ($e)');
    }
  });

  @override
  Future<void> cancel() => _enqueue(() async {
    if (!await _initialize()) return;
    try {
      await _plugin.cancelAll();
    } on Object catch (e) {
      debugPrint('RestAlarm: bip non annulé ($e)');
    }
  });
}
