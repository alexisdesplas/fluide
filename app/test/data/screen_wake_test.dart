// Garde-écran du téléphone (E02-REQ-60) : allumé, rendu, et une plateforme en panne.

import 'package:fluide/data/services/screen_wake.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keepOn and release toggle the wakelock', () async {
    final calls = <bool>[];
    final wake = DeviceScreenWake(toggle: ({required enable}) async => calls.add(enable));
    await wake.keepOn();
    await wake.release();
    expect(calls, [true, false]);
  });

  test('INV-5 a platform without screen lock: no error comes up', () async {
    final wake = DeviceScreenWake(toggle: ({required enable}) async => throw StateError('no wakelock'));
    await wake.keepOn();
    await wake.release();
  });
}
