// Bip de fin de repos (E02-REQ-11, AD-10, INV-5) : une notification locale programmée à l'heure de fin du repos.
// Le téléphone la sonne lui-même, app fermée et écran verrouillé, sans réseau.

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/fr.dart';

abstract interface class RestAlarm {
  /// Demande d'envoyer des notifications ; à appeler sur un geste de l'utilisateur. false : refusé.
  Future<bool> requestPermission();

  /// Programme le bip à [at] ; remplace le bip déjà programmé.
  Future<void> schedule(DateTime at);

  /// Annule le bip programmé.
  Future<void> cancel();
}

/// Bip par flutter_local_notifications. Une erreur de la plateforme ne remonte jamais : sans notification,
/// le repos s'affiche quand même.
class LocalNotificationRestAlarm implements RestAlarm {
  LocalNotificationRestAlarm([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool>? _initialized;

  static const _notificationId = 1;
  static const _channelId = 'rest_end';

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      Fr.restChannelName,
      channelDescription: Fr.restChannelDescription,
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
    ),
    iOS: DarwinNotificationDetails(presentAlert: true, presentBanner: true, presentSound: true),
  );

  Future<bool> _initialize() => _initialized ??= () async {
    try {
      return await _plugin.initialize(
            settings: const InitializationSettings(
              android: AndroidInitializationSettings('@mipmap/ic_launcher'),
              // La permission se demande au lancement d'une séance, pas à l'ouverture de l'app.
              iOS: DarwinInitializationSettings(
                requestAlertPermission: false,
                requestBadgePermission: false,
                requestSoundPermission: false,
              ),
            ),
          ) ??
          false;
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
  Future<void> schedule(DateTime at) async {
    if (!await _initialize()) return;
    try {
      await _plugin.cancel(id: _notificationId);
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final exact = android == null || (await android.canScheduleExactNotifications() ?? false);
      await _plugin.zonedSchedule(
        id: _notificationId,
        title: Fr.restOverTitle,
        body: Fr.restOverBody,
        // Un instant absolu : l'heure UTC suffit, pas besoin du fuseau du téléphone.
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } on Object catch (e) {
      debugPrint('RestAlarm: bip non programmé ($e)');
    }
  }

  @override
  Future<void> cancel() async {
    if (!await _initialize()) return;
    try {
      await _plugin.cancel(id: _notificationId);
    } on Object catch (e) {
      debugPrint('RestAlarm: bip non annulé ($e)');
    }
  }
}
