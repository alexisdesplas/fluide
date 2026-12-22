// Écran gardé allumé pendant la séance (E02-REQ-60, règle C11 de l'audit UX) : sans lui, un repos de 2 min dépasse
// le verrouillage automatique de l'iPhone. API locale du téléphone, sans réseau (INV-5).

import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

abstract interface class ScreenWake {
  /// Empêche la mise en veille de l'écran. Ne lève jamais d'erreur.
  Future<void> keepOn();

  /// Rend la mise en veille au téléphone. Ne lève jamais d'erreur.
  Future<void> release();
}

/// Garde-écran du téléphone : `isIdleTimerDisabled` sur iOS, `FLAG_KEEP_SCREEN_ON` sur Android. Une erreur de la
/// plateforme ne remonte jamais : sans garde-écran, la séance continue.
class DeviceScreenWake implements ScreenWake {
  const DeviceScreenWake({this._toggle = WakelockPlus.toggle});

  final Future<void> Function({required bool enable}) _toggle;

  @override
  Future<void> keepOn() => _set(true);

  @override
  Future<void> release() => _set(false);

  Future<void> _set(bool enable) async {
    try {
      await _toggle(enable: enable);
    } on Object catch (e) {
      debugPrint('ScreenWake: garde-écran indisponible ($e)');
    }
  }
}

/// Rien : l'écran se met en veille comme d'habitude.
class NoScreenWake implements ScreenWake {
  const NoScreenWake();

  @override
  Future<void> keepOn() async {}

  @override
  Future<void> release() async {}
}
