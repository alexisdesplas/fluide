// Vibrations du téléphone (E02-REQ-61) : les appels de plateforme de chaque vibration, et une plateforme en panne.

import 'dart:async';

import 'package:fluide/data/services/haptics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> vibrations;
  late bool failing;

  setUp(() {
    vibrations = [];
    failing = false;
  });

  void listen(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method != 'HapticFeedback.vibrate') return null;
      if (failing) throw PlatformException(code: 'no-vibrator');
      vibrations.add(call.arguments as String);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  }

  testWidgets('light on ±, medium on « Set done »', (tester) async {
    listen(tester);
    await const DeviceHaptics().light();
    await const DeviceHaptics().medium();
    expect(vibrations, ['HapticFeedbackType.lightImpact', 'HapticFeedbackType.mediumImpact']);
  });

  testWidgets('the end: three heavy impacts, 250 ms apart', (tester) async {
    listen(tester);
    var done = false;
    unawaited(const DeviceHaptics().strongRepeated().then((_) => done = true));
    await tester.pump();
    expect(vibrations, ['HapticFeedbackType.heavyImpact']);
    await tester.pump(const Duration(milliseconds: 249));
    expect(vibrations, hasLength(1));
    await tester.pump(const Duration(milliseconds: 1));
    expect(vibrations, hasLength(2));
    await tester.pump(const Duration(milliseconds: 250));
    expect(vibrations, List.filled(3, 'HapticFeedbackType.heavyImpact'));
    expect(done, isTrue);
  });

  testWidgets('INV-5 a platform without vibrator: no error comes up', (tester) async {
    listen(tester);
    failing = true;
    await const DeviceHaptics().light();
    await const DeviceHaptics().medium();
    final end = const DeviceHaptics().strongRepeated();
    await tester.pump(const Duration(seconds: 1));
    await end;
    expect(vibrations, isEmpty);
  });
}
