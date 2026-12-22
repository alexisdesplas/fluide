// Sons de fin des chronos (E02-REQ-11, 54 à 57, E07-REQ-07, AD-10, INV-5) : cinq clics puis un son, à chaque fin.
// Un seul des deux sonne : à l'écran, l'app joue les sons elle-même ; cachée ou fermée, le téléphone joue un fichier
// (clics et son) par une notification locale programmée d'avance, sans réseau.
// iOS : le bouton silencieux coupe le son des notifications ordinaires (les alertes critiques demandent un droit
// d'Apple) ; à vérifier sur téléphone.

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/en.dart';
import '../../utils/clock.dart';
import 'haptics.dart';
import 'sound_player.dart';

/// Un bip d'EMOM, de Tabata ou d'AMRAP : son heure et son texte, tiré de `en.dart`.
class Beep {
  const Beep({required this.at, required this.title, required this.body, this.isEnd = false});
  final DateTime at;
  final String title;
  final String body;

  /// La vraie fin du chrono ; sinon un changement de phase, au son plus court.
  final bool isEnd;

  @override
  bool operator ==(Object other) =>
      other is Beep && other.at == at && other.title == title && other.body == body && other.isEnd == isEnd;

  @override
  int get hashCode => Object.hash(at, title, body, isEnd);

  @override
  String toString() => 'Beep($at, $title, $body, isEnd: $isEnd)';
}

/// Bips programmés au plus à la fois : iOS n'en garde que 64 en attente, le bip du repos compris.
const maxBeeps = 60;

/// Les [beeps] à programmer, [maxBeeps] au plus : les premiers, et toujours le dernier (la fin du chrono).
List<Beep> cappedBeeps(List<Beep> beeps) =>
    beeps.length <= maxBeeps ? beeps : [...beeps.take(maxBeeps - 1), beeps.last];

abstract interface class RestAlarm {
  /// Demande d'envoyer des notifications ; à appeler sur un geste de l'utilisateur. false : refusé.
  Future<bool> requestPermission();

  /// Annonce la fin du repos à [at] ; remplace celle déjà prévue.
  Future<void> schedule(DateTime at);

  /// Annonce les bips d'un chrono d'intervalles ; remplace ceux déjà prévus, sans toucher au repos. App cachée,
  /// [maxBeeps] au plus sonnent (voir [cappedBeeps]).
  Future<void> scheduleBeeps(List<Beep> beeps);

  /// Annule tout, le repos et les bips d'un chrono, et coupe le son en cours.
  Future<void> cancel();

  /// L'app quitte l'écran : le téléphone sonne à sa place.
  Future<void> appHidden();

  /// L'app revient à l'écran : elle joue les sons elle-même.
  Future<void> appShown();
}

/// Son d'une notification. Android fige le son d'un canal à sa création : un canal par son.
enum AlarmSound {
  timerEndCountdown(
    'timer_end_countdown',
    'countdown_timer_end',
    En.timerEndCountdownChannelName,
    En.timerEndCountdownChannelDescription,
  ),
  timerEnd('timer_end', 'timer_end', En.timerEndChannelName, En.timerEndChannelDescription),
  phaseChangeCountdown(
    'phase_change_countdown',
    'countdown_phase_change',
    En.phaseChangeCountdownChannelName,
    En.phaseChangeCountdownChannelDescription,
  ),
  phaseChange('phase_change', 'phase_change', En.phaseChangeChannelName, En.phaseChangeChannelDescription);

  const AlarmSound(this.channelId, this.file, this.channelName, this.channelDescription);

  static AlarmSound of({required bool isEnd, required bool withCountdown}) => switch ((isEnd, withCountdown)) {
    (true, true) => timerEndCountdown,
    (true, false) => timerEnd,
    (false, true) => phaseChangeCountdown,
    (false, false) => phaseChange,
  };

  final String channelId;

  /// Nom du fichier, sans extension : ressource `raw` d'Android, fichier à la racine du paquet iOS.
  final String file;
  final String channelName;
  final String channelDescription;

  NotificationDetails get _details => NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      sound: RawResourceAndroidNotificationSound(file),
    ),
    // À l'écran, l'app joue déjà le son : une notification qui partirait quand même reste muette.
    iOS: DarwinNotificationDetails(
      presentAlert: false,
      presentBanner: false,
      presentList: false,
      presentSound: false,
      sound: '$file.wav',
    ),
  );
}

/// Une fin à venir, repos ou bip d'un chrono.
class _TimerEnd {
  _TimerEnd({required this.id, required this.beep, this.previousEnd});

  /// Notification de cette fin ; null au-delà du plafond : elle ne sonne qu'app à l'écran.
  final int? id;
  final Beep beep;
  final DateTime? previousEnd;

  /// L'app joue cette fin : pas de notification.
  bool isTakenOver = false;

  /// Quand la notification programmée joue son dernier son : à [at], à l'arrondi d'iOS près (voir [_departure]).
  DateTime? phoneEnd;

  /// De retour à l'écran, les sons de cette fin jusqu'ici ont déjà sonné par le téléphone.
  DateTime? soundedUntil;

  bool get hasSounded => soundedUntil != null && !at.isAfter(soundedUntil!);

  DateTime get at => beep.at;

  /// À partir de là, l'app à l'écran prend la main : une seconde avant que la notification ne parte.
  DateTime get takeoverAt => at.subtract(countdownLead + const Duration(seconds: 1));
}

/// Sons par l'app à l'écran, par flutter_local_notifications sinon. Une erreur de la plateforme ne remonte jamais :
/// sans notification ni son, le chrono s'affiche quand même. Chaque son de fin joué par l'app s'accompagne d'une
/// vibration forte (E02-REQ-61.3) ; cachée, seule la notification signale la fin.
class DeviceRestAlarm implements RestAlarm {
  DeviceRestAlarm({
    FlutterLocalNotificationsPlugin? plugin,
    SoundPlayer? player,
    this._haptics = const DeviceHaptics(),
    this._now = DateTime.now,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _player = player ?? AudioSoundPlayer();

  final FlutterLocalNotificationsPlugin _plugin;
  final SoundPlayer _player;
  final Haptics _haptics;
  final Now _now;
  Future<bool>? _initialized;

  // L'état change tout de suite, à l'appel ; les notifications le suivent dans [_queue].
  bool _onScreen = true;
  _TimerEnd? _rest;
  List<_TimerEnd> _beeps = const [];

  /// Réveil au prochain clic, son ou passage de main ; seulement app à l'écran.
  Timer? _timer;

  /// Dernier instant dont le son est passé : reprogrammer la même fin pendant ses clics n'en rejoue aucun.
  DateTime? _soundedUntil;

  /// Les envois au plugin passent l'un après l'autre : une annulation demandée pendant que les bips se programment
  /// (jusqu'à [maxBeeps] appels) attend la fin, sinon les derniers survivraient à l'arrêt du chrono.
  Future<void> _queue = Future.value();

  Future<void> _enqueue(Future<void> Function() action) => _queue = _queue.then((_) => action());

  static const _restId = 1;

  /// Bips d'un chrono : ids 100 à 100 + [maxBeeps] − 1.
  static const _firstBeepId = 100;

  /// Canal Android d'avant les clics, au son par défaut.
  static const _formerChannelId = 'rest_end';

  /// Un clic plus en retard que cela est sauté : il se confondrait avec le suivant.
  static const _clickTolerance = Duration(milliseconds: 250);

  Iterable<_TimerEnd> get _ends => [?_rest, ..._beeps];

  // ——— Demandes de l'app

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
  Future<void> schedule(DateTime at) {
    if (_rest?.at != at) _stopSounds();
    _rest = at.isAfter(_now())
        ? _TimerEnd(
            id: _restId,
            beep: Beep(at: at, title: En.restOverTitle, body: En.restOverBody, isEnd: true),
          )
        : null;
    return _replaced(const [_restId]);
  }

  @override
  Future<void> scheduleBeeps(List<Beep> beeps) {
    if (_beeps.lastOrNull?.at != beeps.lastOrNull?.at) _stopSounds();
    _setBeeps(beeps);
    return _replaced(_beepIds);
  }

  static final _beepIds = [for (var i = 0; i < maxBeeps; i++) _firstBeepId + i];

  void _setBeeps(List<Beep> beeps) {
    final now = _now();
    final left = beeps.where((beep) => beep.at.isAfter(now)).toList();
    final ids = {for (final (i, beep) in cappedBeeps(left).indexed) beep: _beepIds[i]};
    _beeps = [
      for (final (i, beep) in left.indexed)
        _TimerEnd(id: ids[beep], beep: beep, previousEnd: i == 0 ? null : left[i - 1].at),
    ];
  }

  @override
  Future<void> cancel() {
    _rest = null;
    _beeps = const [];
    _stopSounds();
    _setTimer();
    return _enqueue(() async {
      if (await _initialize()) await _quietly('notifications non annulées', _plugin.cancelAll);
    });
  }

  @override
  Future<void> appHidden() {
    _onScreen = false;
    _setTimer();
    _stopSounds();
    final now = _now();
    final released = [
      for (final end in _ends)
        if (end.isTakenOver && end.at.isAfter(now)) end..isTakenOver = false,
    ];
    // Plus de [maxBeeps] bips au départ : les places libérées depuis servent aux suivants.
    final refill = _beeps.any((end) => end.id == null && end.at.isAfter(now));
    if (refill) _setBeeps([for (final end in _beeps) end.beep]);
    return _refresh({for (final end in released) ?end.id, if (refill) ..._beepIds}.toList());
  }

  @override
  Future<void> appShown() {
    _onScreen = true;
    // Ce qui précède a sonné par notification, ou n'a pas à sonner. Le téléphone peut être un peu en avance ou en
    // retard sur l'heure exacte : le même décalage dit où il en est.
    final now = _now();
    for (final end in _ends) {
      end.soundedUntil = now.add(end.at.difference(end.phoneEnd ?? end.at));
    }
    final taken = _takeOver();
    _setTimer();
    return _refresh(taken);
  }

  // ——— À l'écran : l'app joue

  /// Des fins viennent d'être remplacées : l'app prend les plus proches, et les notifications [ids] se remettent à jour.
  Future<void> _replaced(List<int> ids) {
    _takeOver();
    _setTimer();
    return _refresh(ids);
  }

  /// Prend la main sur les fins proches, app à l'écran ; rend les notifications à annuler. Celles des autres fins
  /// restent programmées, au cas où l'app serait tuée.
  List<int> _takeOver() {
    if (!_onScreen) return const [];
    final now = _now();
    return [
      for (final end in _ends)
        if (!end.isTakenOver && !end.hasSounded && !end.takeoverAt.isAfter(now)) ?(end..isTakenOver = true).id,
    ];
  }

  /// Les sons de toutes les fins qui ne sont pas encore passés.
  Iterable<({DateTime at, TimerSound sound})> get _soundsLeft => [
    for (final end in _ends)
      ...[
        for (final at in clickTimes(end.at, previousEnd: end.previousEnd)) (at: at, sound: TimerSound.click),
        (at: end.at, sound: end.beep.isEnd ? TimerSound.timerEnd : TimerSound.phaseChange),
      ].where((s) => end.soundedUntil == null || s.at.isAfter(end.soundedUntil!)),
  ].where((s) => _soundedUntil == null || s.at.isAfter(_soundedUntil!));

  void _setTimer() {
    _timer?.cancel();
    _timer = null;
    if (!_onScreen) return;
    final now = _now();
    DateTime? next;
    for (final at in _soundsLeft.map((s) => s.at).followedBy([
      // Une fin que le téléphone a sonnée n'est plus à prendre en main.
      for (final end in _ends)
        if (!end.isTakenOver && !end.hasSounded) end.takeoverAt,
    ])) {
      if (next == null || at.isBefore(next)) next = at;
    }
    if (next == null) return;
    final wait = next.difference(now);
    // Arrondi au-dessus : un Timer tombe à la milliseconde, il ne doit pas sonner en avance.
    _timer = Timer(Duration(milliseconds: wait.isNegative ? 0 : (wait.inMicroseconds + 999) ~/ 1000), _onTimer);
  }

  void _onTimer() {
    final now = _now();
    for (final (:at, :sound) in _soundsLeft.where((s) => !s.at.isAfter(now)).toList()) {
      if (_soundedUntil == null || at.isAfter(_soundedUntil!)) _soundedUntil = at;
      if (sound == TimerSound.click && now.difference(at) > _clickTolerance) continue;
      unawaited(_quietly('son non joué', () => _player.play(sound)));
      // La vraie fin d'un repos ou d'un chrono vibre avec son son ; ni les clics ni les changements de phase.
      if (sound == TimerSound.timerEnd) unawaited(_quietly('vibration non jouée', _haptics.strongRepeated));
    }
    final taken = _takeOver();
    if (taken.isNotEmpty) unawaited(_refresh(taken));
    _setTimer();
  }

  void _stopSounds() => unawaited(_quietly('son non coupé', _player.stop));

  // ——— Cachée ou fermée : le téléphone joue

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
    } on Object catch (e) {
      debugPrint('RestAlarm: initialisation impossible ($e)');
      return false;
    }
    await _quietly('ancien canal non supprimé', () async {
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.deleteNotificationChannel(channelId: _formerChannelId);
    });
    return true;
  }();

  /// Remet les notifications [ids] d'accord avec les fins à venir, telles qu'elles sont quand vient leur tour : chacune
  /// est annulée (son en cours compris), puis reprogrammée si le téléphone doit la sonner.
  Future<void> _refresh(List<int> ids) => ids.isEmpty
      ? Future.value()
      : _enqueue(() async {
          if (!await _initialize()) return;
          for (final id in ids) {
            await _quietly('notification non annulée', () => _plugin.cancel(id: id));
          }
          final ends = _ends.where((end) => ids.contains(end.id)).toList();
          if (ends.every((end) => end.isTakenOver)) return;
          final mode = await _scheduleMode();
          for (final end in ends) {
            if (!end.isTakenOver) await _quietly('notification non programmée', () => _send(end, mode));
          }
        });

  Future<void> _send(_TimerEnd end, AndroidScheduleMode mode) async {
    final now = _now();
    final notification = endNotification(end.at, now, previousEnd: end.previousEnd);
    if (notification == null) return;
    final EndNotification(:at, :withCountdown) = notification;
    final departure = _departure(at, now);
    end.phoneEnd = withCountdown ? departure.add(countdownLead) : departure;
    await _plugin.zonedSchedule(
      id: end.id!,
      title: withCountdown ? En.inFiveSeconds(end.beep.title) : end.beep.title,
      body: end.beep.body,
      // Un instant absolu : l'heure UTC suffit, pas besoin du fuseau du téléphone.
      scheduledDate: tz.TZDateTime.from(departure.toUtc(), tz.UTC),
      notificationDetails: AlarmSound.of(isEnd: end.beep.isEnd, withCountdown: withCountdown)._details,
      androidScheduleMode: mode,
    );
  }

  /// L'heure à donner au plugin. Sur iOS, il coupe les fractions de seconde : la notification partirait jusqu'à une
  /// seconde trop tôt, ou jamais si cette seconde est entamée. On arrondit donc à la plus proche encore à venir.
  static DateTime _departure(DateTime at, DateTime now) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return at;
    const second = Duration.microsecondsPerSecond;
    final seconds = (at.microsecondsSinceEpoch + second ~/ 2) ~/ second;
    final rounded = DateTime.fromMicrosecondsSinceEpoch(seconds * second);
    return rounded.isAfter(now) ? rounded : rounded.add(const Duration(seconds: 1));
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    var exact = true;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      exact = android == null || (await android.canScheduleExactNotifications() ?? false);
    } on Object catch (e) {
      debugPrint('RestAlarm: heure exacte inconnue ($e)');
      exact = false;
    }
    return exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> _quietly(String failure, Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      debugPrint('RestAlarm: $failure ($e)');
    }
  }
}
