// Vibrations de la séance (E02-REQ-61, règle C10 de l'audit UX), tout le vocabulaire en un seul endroit : légère sur
// ±, moyenne sur « Set done », forte et répétée en fin de repos ou de chrono. API locale du téléphone (INV-5).

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract interface class Haptics {
  /// Une valeur a changé (± charge ou reps). Ne lève jamais d'erreur.
  Future<void> light();

  /// Une série est notée. Ne lève jamais d'erreur.
  Future<void> medium();

  /// Un repos ou un chrono arrive à sa fin, app à l'écran. Ne lève jamais d'erreur.
  Future<void> strongRepeated();
}

/// Vibrations du téléphone par `HapticFeedback`. Une erreur de la plateforme ne remonte jamais.
class DeviceHaptics implements Haptics {
  const DeviceHaptics();

  /// Vibrations fortes de la fin, et leur écart.
  static const strongCount = 3;
  static const strongGap = Duration(milliseconds: 250);

  @override
  Future<void> light() => _quietly(HapticFeedback.lightImpact);

  @override
  Future<void> medium() => _quietly(HapticFeedback.mediumImpact);

  @override
  Future<void> strongRepeated() async {
    for (var i = 0; i < strongCount; i++) {
      if (i > 0) await Future<void>.delayed(strongGap);
      await _quietly(HapticFeedback.heavyImpact);
    }
  }

  Future<void> _quietly(Future<void> Function() vibrate) async {
    try {
      await vibrate();
    } on Object catch (e) {
      debugPrint('Haptics: vibration impossible ($e)');
    }
  }
}

/// Rien : le téléphone ne vibre pas.
class NoHaptics implements Haptics {
  const NoHaptics();

  @override
  Future<void> light() async {}

  @override
  Future<void> medium() async {}

  @override
  Future<void> strongRepeated() async {}
}
