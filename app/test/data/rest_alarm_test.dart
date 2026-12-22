import 'package:fluide/data/services/rest_alarm.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

/// Plugin dont chaque appel prend un tour de boucle, comme un vrai canal de plateforme. Comme sur iOS, `initialize`
/// répond false quand aucune permission n'y est demandée.
class _SlowPlugin implements FlutterLocalNotificationsPlugin {
  final pending = <int>{};

  @override
  T? resolvePlatformSpecificImplementation<T extends FlutterLocalNotificationsPlatform>() => null;

  @override
  dynamic noSuchMethod(Invocation call) {
    final id = call.namedArguments[#id] as int?;
    return switch (call.memberName) {
      #initialize => Future<bool?>.value(false),
      #zonedSchedule => Future<void>(() => pending.add(id!)),
      #cancel => Future<void>(() => pending.remove(id)),
      #cancelAll => Future<void>(pending.clear),
      _ => super.noSuchMethod(call),
    };
  }
}

void main() {
  final start = DateTime(2026, 12, 22, 18);
  List<Beep> beeps(int n) => [
    for (var i = 1; i <= n; i++)
      Beep(
        at: start.add(Duration(seconds: 10 * i)),
        title: '$i',
        body: '',
      ),
  ];

  test('E07-REQ-10.1 a stop while the beeps are being scheduled leaves none', () async {
    final plugin = _SlowPlugin();
    final alarm = LocalNotificationRestAlarm(plugin);
    final scheduling = alarm.scheduleBeeps(beeps(15));
    await alarm.cancel();
    await scheduling;
    expect(plugin.pending, isEmpty);
  });

  test('iOS answers false to initialize without a permission request: the beeps are scheduled anyway', () async {
    final plugin = _SlowPlugin();
    await LocalNotificationRestAlarm(plugin).schedule(start);
    expect(plugin.pending, {1});
  });

  test('the beeps leave the rest alone, and the last one is always kept', () async {
    final plugin = _SlowPlugin();
    final alarm = LocalNotificationRestAlarm(plugin);
    await alarm.schedule(start);
    await alarm.scheduleBeeps(beeps(3));
    expect(plugin.pending, {1, 100, 101, 102});
    final capped = cappedBeeps(beeps(119));
    expect((capped.length, capped.last.title), (maxBeeps, '119'));
  });
}
