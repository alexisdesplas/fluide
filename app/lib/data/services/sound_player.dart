// Sons des chronos joués par l'app quand elle est à l'écran (E02-REQ-57.1) : même en mode silencieux, par-dessus la
// musique et sans la baisser. Fichiers livrés avec l'app (INV-5), sources dans tool/SOUNDS_SOURCE.md.

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum TimerSound {
  /// Une des dernières secondes.
  click('click'),

  /// Fin d'une phase d'EMOM ou de Tabata, avant la dernière.
  phaseChange('phase_change'),

  /// Vraie fin d'un chrono.
  timerEnd('timer_end');

  const TimerSound(this.file);

  /// Nom du fichier, sans extension.
  final String file;

  String get asset => 'assets/sounds/raw/$file.wav';
}

abstract interface class SoundPlayer {
  Future<void> play(TimerSound sound);

  /// Coupe tous les sons en cours.
  Future<void> stop();
}

/// Lecture par audioplayers : un lecteur par son, chargé dès la création. Une erreur est journalisée, jamais levée :
/// sans son, le chrono marche quand même.
class AudioSoundPlayer implements SoundPlayer {
  AudioSoundPlayer() {
    unawaited(_load());
  }

  final _players = <TimerSound, AudioPlayer>{};

  /// Avance à chaque [stop] : un son dont la lecture se préparait encore ne part pas après.
  int _stops = 0;

  Future<void> _load() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {AVAudioSessionOptions.mixWithOthers},
          ),
          android: const AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    } on Object catch (e) {
      debugPrint('SoundPlayer: réglage audio impossible ($e)');
    }
    for (final sound in TimerSound.values) {
      try {
        final player = AudioPlayer()
          // La position n'est jamais lue ; en basse latence, sans fin de son signalée, elle serait demandée à chaque image.
          ..positionUpdater = null;
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource(sound.asset.substring(player.audioCache.prefix.length)));
        _players[sound] = player;
      } on Object catch (e) {
        debugPrint('SoundPlayer: ${sound.file} non chargé ($e)');
      }
    }
  }

  @override
  Future<void> play(TimerSound sound) async {
    // Pas encore chargé : un son en retard serait pire que pas de son.
    final player = _players[sound];
    if (player == null) return;
    final stops = _stops;
    try {
      // Android ne signale pas la fin d'un son en basse latence : le lecteur se croit encore en lecture et ne
      // repartirait pas.
      if (player.state == PlayerState.playing) await player.stop();
      if (stops != _stops) return;
      await player.resume();
      if (stops != _stops) await player.stop();
    } on Object catch (e) {
      debugPrint('SoundPlayer: ${sound.file} non joué ($e)');
    }
  }

  @override
  Future<void> stop() async {
    _stops++;
    for (final player in _players.values) {
      if (player.state != PlayerState.playing) continue;
      try {
        await player.stop();
      } on Object catch (e) {
        debugPrint('SoundPlayer: son non coupé ($e)');
      }
    }
  }
}
