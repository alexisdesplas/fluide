// Les sons que le code cite sont livrés avec l'app (INV-5) et tiennent dans les horaires du moteur : un fichier remplacé
// doit garder ses clics calés sur les secondes.

import 'dart:io';
import 'dart:typed_data';

import 'package:fluide/data/services/rest_alarm.dart';
import 'package:fluide/data/services/sound_player.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _folder = 'assets/sounds/raw';

/// Durée d'un WAV, lue dans ses blocs `fmt ` et `data`.
Duration _lengthOf(String file) {
  final data = ByteData.sublistView(File('$_folder/$file.wav').readAsBytesSync());
  String tag(int offset) => String.fromCharCodes([for (var i = 0; i < 4; i++) data.getUint8(offset + i)]);
  expect((tag(0), tag(8)), ('RIFF', 'WAVE'), reason: file);
  int? bytesPerSecond;
  for (var offset = 12; offset + 8 <= data.lengthInBytes;) {
    final size = data.getUint32(offset + 4, Endian.little);
    if (tag(offset) == 'fmt ') bytesPerSecond = data.getUint32(offset + 16, Endian.little);
    if (tag(offset) == 'data') return Duration(microseconds: (size * 1000000 / bytesPerSecond!).round());
    offset += 8 + size + size % 2;
  }
  throw StateError('$file : pas de bloc data');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('INV-5 the app bundles each sound it plays', () async {
    for (final sound in TimerSound.values) {
      expect((await rootBundle.load(sound.asset)).lengthInBytes, greaterThan(44), reason: sound.asset);
    }
  });

  test('INV-5 each notification sound is a resource of the iOS app, read from the same file', () {
    final project = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    final resources = RegExp(
      r'/\* Begin PBXResourcesBuildPhase section \*/.*/\* End PBXResourcesBuildPhase section \*/',
      dotAll: true,
    ).stringMatch(project)!;
    for (final AlarmSound(:file) in AlarmSound.values) {
      expect(File('$_folder/$file.wav').existsSync(), isTrue, reason: file);
      expect(project, contains('path = ../$_folder/$file.wav; sourceTree = SOURCE_ROOT;'));
      expect(resources, contains('/* $file.wav in Resources */'));
    }
  });

  test('INV-5 Android reads the same folder as resources, and keeps them in a release', () {
    expect(File('android/app/build.gradle.kts').readAsStringSync(), contains('res.srcDir("../../assets/sounds")'));
    expect(File('android/app/src/main/res/raw/keep.xml').readAsStringSync(), contains('tools:keep="@raw/*"'));
  });

  test('a countdown file lasts its clicks, one per second, then its own sound', () {
    for (final (countdown, sound) in [
      (AlarmSound.timerEndCountdown, AlarmSound.timerEnd),
      (AlarmSound.phaseChangeCountdown, AlarmSound.phaseChange),
    ]) {
      final difference = _lengthOf(countdown.file) - _lengthOf(sound.file) - countdownLead;
      expect(difference.inMilliseconds.abs(), lessThanOrEqualTo(10), reason: countdown.file);
    }
  });

  test('the phase sound is over before the next click or notification can start', () {
    expect(_lengthOf(AlarmSound.phaseChange.file), lessThanOrEqualTo(previousSoundMargin));
  });
}
