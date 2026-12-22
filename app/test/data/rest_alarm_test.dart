// Sons de fin des chronos (E02-REQ-54 à 57) : ce qu'on entend, app à l'écran, cachée ou rouverte, et une seule fois.

import 'package:fake_async/fake_async.dart';
import 'package:fluide/data/services/haptics.dart';
import 'package:fluide/data/services/rest_alarm.dart';
import 'package:fluide/data/services/sound_player.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/fake_phone.dart';
import '../fixtures/fakes.dart';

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

class _SilentPlayer implements SoundPlayer {
  @override
  Future<void> play(TimerSound sound) async {}

  @override
  Future<void> stop() async {}
}

class _FakeAndroid implements AndroidFlutterLocalNotificationsPlugin {
  final deletedChannels = <String>[];

  @override
  dynamic noSuchMethod(Invocation call) => switch (call.memberName) {
    #canScheduleExactNotifications => Future<bool?>.value(true),
    #deleteNotificationChannel => Future<void>.sync(
      () => deletedChannels.add(call.namedArguments[#channelId] as String),
    ),
    _ => super.noSuchMethod(call),
  };
}

const _click = TimerSound.click, _phase = TimerSound.phaseChange, _end = TimerSound.timerEnd;

void main() {
  final start = DateTime(2026, 12, 22, 18);
  DateTime at(num seconds) => start.add(Duration(milliseconds: (seconds * 1000).round()));

  /// Déroule [body] sur une horloge simulée ; `wait(s)` avance jusqu'à la seconde s depuis le début.
  void run(void Function(DeviceRestAlarm alarm, FakePhone phone, void Function(num seconds) until) body) =>
      fakeAsync((async) {
        DateTime now() => start.add(async.elapsed);
        final phone = FakePhone(now);
        final alarm = DeviceRestAlarm(plugin: phone, player: phone, haptics: const NoHaptics(), now: now);
        body(alarm, phone, (seconds) => async.elapse(at(seconds).difference(now())));
        async.elapse(Duration.zero);
      });

  /// Les sons entendus, en secondes depuis le début.
  List<(double, TimerSound)> heard(FakePhone phone) => [
    for (final h in phone.heard) (h.at.difference(start).inMilliseconds / 1000, h.sound),
  ];

  /// Cinq clics puis [sound] à la seconde [end].
  List<(double, TimerSound)> countdown(double end, TimerSound sound) => [
    for (var s = 5; s >= 1; s--) (end - s, _click),
    (end, sound),
  ];

  List<Beep> beepsOf(IntervalPlan plan) => [
    for (final p in plan.phaseEnds(start.add(Duration(seconds: plan.totalSeconds))))
      Beep(at: p.at, title: p.isEnd ? En.clockOverTitle : En.effortPhase, body: '', isEnd: p.isEnd),
  ];

  group('app on screen', () {
    test('E02-REQ-54.1, 55.1 a 90 s rest: five clicks, then the end sound', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        until(120);
        expect(heard(phone), countdown(90, _end));
        expect(phone.heard.map((h) => h.by).toSet(), {'app'});
      });
    });

    test('E02-REQ-54.2 a rest shortened to 3 s: the clicks left, then the end sound', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        until(72);
        alarm.schedule(at(75));
        until(120);
        expect(heard(phone), [(72, _click), (73, _click), (74, _click), (75, _end)]);
      });
    });

    test('E02-REQ-55.3 +15 s during the clicks: they stop, then five more before the new end', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        until(87.5);
        final stops = phone.playerStops;
        alarm.schedule(at(105));
        expect(phone.playerStops, stops + 1);
        until(130);
        expect(heard(phone), [(85, _click), (86, _click), (87, _click), ...countdown(105, _end)]);
      });
    });

    test('E02-REQ-55.3 skipped or stopped during the clicks: silence, no notification left', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        alarm.scheduleBeeps([Beep(at: at(200), title: '', body: '', isEnd: true)]);
        until(87.5);
        final stops = phone.playerStops;
        alarm.cancel();
        expect(phone.playerStops, stops + 1);
        until(87.6);
        expect(phone.pending, isEmpty);
        until(300);
        expect(phone.heard, hasLength(3));
      });
    });

    test('E02-REQ-57.2 the same end scheduled again during the clicks replays none', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        until(87.1);
        alarm.cancel();
        alarm.schedule(at(90));
        until(88);
        alarm.schedule(at(90));
        until(120);
        expect(heard(phone), countdown(90, _end));
      });
    });

    test('E02-REQ-57.2 the notification is cancelled before it leaves; until then it covers a killed app', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        until(83.9);
        expect(phone.pending[1]!.at.isAtSameMomentAs(at(85)), isTrue);
        until(84);
        expect(phone.pending, isEmpty);
      });
    });

    test('a rest under 6 s is not scheduled as a notification', () {
      run((alarm, phone, until) {
        alarm.schedule(at(5));
        until(10);
        expect(phone.mostPending, 0);
        expect(heard(phone), countdown(5, _end));
      });
    });

    test('a rest already over makes no sound', () {
      run((alarm, phone, until) {
        alarm.schedule(at(0));
        until(10);
        expect(phone.heard, isEmpty);
        expect(phone.pending, isEmpty);
      });
    });

    test('E02-REQ-56.1 Tabata 8 × 20/10: five clicks before each of 15 changes, 14 short sounds, one end sound', () {
      run((alarm, phone, until) {
        final beeps = beepsOf(const IntervalPlan.tabata());
        alarm.scheduleBeeps(beeps);
        until(300);
        expect(heard(phone), [
          for (final b in beeps) ...countdown(b.at.difference(start).inSeconds.toDouble(), b.isEnd ? _end : _phase),
        ]);
        expect(phone.heardSounds.where((s) => s == _phase), hasLength(14));
        expect(phone.heardSounds.where((s) => s == _end), hasLength(1));
      });
    });

    test('E02-REQ-55.1 EMOM 10 min: a short sound each minute, then the end; AMRAP 12 min: the end only', () {
      run((alarm, phone, until) {
        alarm.scheduleBeeps(beepsOf(const IntervalPlan.emom()));
        until(700);
        expect(heard(phone), [for (var m = 1; m <= 9; m++) ...countdown(60.0 * m, _phase), ...countdown(600, _end)]);
      });
      run((alarm, phone, until) {
        alarm.scheduleBeeps([Beep(at: at(720), title: En.amrapOverTitle, body: '', isEnd: true)]);
        until(800);
        expect(heard(phone), countdown(720, _end));
      });
    });

    test('a click more than 250 ms late is skipped, a late end sound is not', () {
      fakeAsync((async) {
        // L'app se fige : l'horloge avance sans que les Timers tombent.
        var frozen = Duration.zero;
        DateTime now() => start.add(async.elapsed + frozen);
        final phone = FakePhone(now);
        DeviceRestAlarm(plugin: phone, player: phone, haptics: const NoHaptics(), now: now).schedule(at(5.5));
        async.elapse(const Duration(milliseconds: 600));
        // Les clics de 1,5 s et 2,5 s sont vus à 2,8 s.
        frozen = const Duration(milliseconds: 1300);
        async.elapse(const Duration(milliseconds: 2800));
        expect(heard(phone), [(0.5, _click), (3.5, _click), (4.5, _click)]);
        frozen += const Duration(milliseconds: 1000);
        async.elapse(const Duration(seconds: 20));
        expect(heard(phone).last, (6.5, _end));
        expect(phone.heard, hasLength(4));
      });
    });

    test('a failing player never throws, and the notifications still work', () {
      run((alarm, phone, until) {
        phone.failingPlayer = true;
        alarm.schedule(at(90));
        until(10);
        expect(phone.pending, hasLength(1));
        until(100);
        alarm.cancel();
      });
    });
  });

  group('app hidden', () {
    test('E02-REQ-55.2 a 90 s rest: one notification 5 s before the end, clicks then end sound', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        until(10);
        alarm.appHidden();
        until(11);
        final notification = phone.pending.values.single;
        expect(notification.at.isAtSameMomentAs(at(85)), isTrue);
        expect((notification.title, notification.sound), ('In 5 s: Rest over', AlarmSound.timerEndCountdown));
        until(120);
        expect(heard(phone), countdown(90, _end));
        expect(phone.heard.map((h) => h.by).toSet(), {'phone'});
      });
    });

    test('E02-REQ-55.2 hidden 3 s before the end: the clicks stop, a notification rings the end sound alone', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        until(87);
        alarm.appHidden();
        until(87.5);
        final notification = phone.pending.values.single;
        expect(notification.at.isAtSameMomentAs(at(90)), isTrue);
        expect((notification.title, notification.sound), (En.restOverTitle, AlarmSound.timerEnd));
        until(120);
        expect(heard(phone), [(85, _click), (86, _click), (87, _click), (90, _end)]);
      });
    });

    test('E02-REQ-55.3 skipped while hidden: silence', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        alarm.appHidden();
        until(87.5);
        alarm.cancel();
        until(120);
        expect(phone.heard, hasLength(3));
        expect(phone.pending, isEmpty);
      });
    });

    test('E02-REQ-55.2 one failed notification does not stop the others', () {
      run((alarm, phone, until) {
        phone.failingIds.add(101);
        alarm.scheduleBeeps(beepsOf(const IntervalPlan.emom(rounds: 4)));
        until(1);
        expect(phone.pending.keys, [100, 102, 103]);
      });
    });

    test('Tabata: the short sounds then the end, all by the phone', () {
      run((alarm, phone, until) {
        final beeps = beepsOf(const IntervalPlan.tabata());
        alarm.scheduleBeeps(beeps);
        alarm.appHidden();
        until(300);
        expect(heard(phone), [
          for (final b in beeps) ...countdown(b.at.difference(start).inSeconds.toDouble(), b.isEnd ? _end : _phase),
        ]);
        expect(phone.heard.map((h) => h.by).toSet(), {'phone'});
      });
    });

    test('a phase shorter than the clicks rings its sound alone', () {
      run((alarm, phone, until) {
        alarm.scheduleBeeps(beepsOf(const IntervalPlan.tabata(rounds: 2, offSeconds: 5)));
        alarm.appHidden();
        until(100);
        expect(heard(phone), [...countdown(20, _phase), (25, _phase), ...countdown(45, _end)]);
      });
    });
  });

  group('app shown again', () {
    test('E02-REQ-57.2 shown during the clicks: the notification is removed, the app plays the rest, once', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        alarm.appHidden();
        until(87);
        alarm.appShown();
        until(120);
        expect(heard(phone), countdown(90, _end));
        expect(phone.heard.map((h) => h.by), ['phone', 'phone', 'phone', 'app', 'app', 'app']);
      });
    });

    test('E02-REQ-57.2 shown well before the end: only the app is heard', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        alarm.appHidden();
        until(60);
        alarm.appShown();
        until(120);
        expect(heard(phone), countdown(90, _end));
        expect(phone.heard.map((h) => h.by).toSet(), {'app'});
      });
    });

    test('shown after the end: nothing more', () {
      run((alarm, phone, until) {
        alarm.schedule(at(90));
        alarm.appHidden();
        until(90.2);
        alarm.appShown();
        until(120);
        expect(heard(phone), countdown(90, _end));
      });
    });

    test(
      'E02-REQ-57.2 iOS rounds the phone to a whole second: shown again at any moment, each sound is heard once',
      () {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        try {
          for (final fraction in [.1, .4, .5, .6, .9]) {
            final end = 90 + fraction;
            // Rouverte pendant les clics ou juste après la fin ; cachée avant les clics, puis pendant.
            for (final hiddenAt in [10.0, 88.0]) {
              for (var shownAt = hiddenAt < 80 ? 84.0 : 88.3; shownAt < 93; shownAt += .1) {
                run((alarm, phone, until) {
                  alarm.schedule(at(end));
                  until(hiddenAt);
                  alarm.appHidden();
                  until(shownAt);
                  alarm.appShown();
                  until(120);
                  final reason = 'end $end, hidden $hiddenAt, shown ${shownAt.toStringAsFixed(1)}';
                  expect(phone.heardSounds.where((s) => s == _end), hasLength(1), reason: reason);
                  expect(phone.heardSounds.last, _end, reason: reason);
                  final clicks = phone.heardSounds.where((s) => s == _click).length;
                  // Un clic passé depuis plus de 250 ms au retour est sauté ; aucun n'est rejoué.
                  expect(clicks, inInclusiveRange(hiddenAt < 80 ? 4 : 3, 5), reason: reason);
                });
              }
            }
          }
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    test('hidden and shown every few seconds of a Tabata: each sound is heard once at most, each end once', () {
      run((alarm, phone, until) {
        final beeps = beepsOf(const IntervalPlan.tabata());
        alarm.scheduleBeeps(beeps);
        for (var s = 3; s < 240; s += 7) {
          until(s + .5);
          (s.isOdd ? alarm.appHidden : alarm.appShown)();
        }
        until(300);
        expect(heard(phone).toSet(), hasLength(phone.heard.length));
        expect(phone.heardSounds.where((s) => s != _click), hasLength(15));
      });
    });

    test('app killed and reopened 3 s before the end: the notification that left is removed, no sound twice', () {
      fakeAsync((async) {
        DateTime now() => start.add(async.elapsed);
        final phone = FakePhone(now);
        DeviceRestAlarm(plugin: phone, player: phone, haptics: const NoHaptics(), now: now)
          ..schedule(at(90))
          ..appHidden();
        async.elapse(const Duration(milliseconds: 87500));
        DeviceRestAlarm(plugin: phone, player: phone, haptics: const NoHaptics(), now: now).schedule(at(90));
        async.elapse(const Duration(seconds: 30));
        expect(heard(phone), countdown(90, _end));
        expect(phone.heard.last.by, 'app');
      });
    });
  });

  test('limit: a 40-round Tabata schedules 60 notifications at most, the end included; on screen, every sound', () {
    final beeps = beepsOf(const IntervalPlan.tabata(rounds: 40));
    expect(beeps, hasLength(79));
    run((alarm, phone, until) {
      alarm.scheduleBeeps(beeps);
      until(1);
      expect(phone.pending, hasLength(maxBeeps));
      expect(phone.pending[159]!.sound, AlarmSound.timerEndCountdown);
      until(1300);
      expect(phone.mostPending, maxBeeps);
      expect(phone.heardSounds.where((s) => s == _phase), hasLength(78));
      expect(phone.heardSounds.where((s) => s == _end), hasLength(1));
      expect(phone.heardSounds.where((s) => s == _click), hasLength(5 * 79));
    });
  });

  test('E02-REQ-55.2 a 40-round Tabata hidden late: the free places go to the next beeps, none is silent', () {
    run((alarm, phone, until) {
      final beeps = beepsOf(const IntervalPlan.tabata(rounds: 40));
      alarm.scheduleBeeps(beeps);
      until(900);
      alarm.appHidden();
      until(1300);
      expect(phone.mostPending, maxBeeps);
      expect(phone.heardSounds.where((s) => s != _click), hasLength(79));
      expect(phone.heardSounds.last, _end);
    });
  });

  test('E02-REQ-55.2 Android: one channel per sound, the former channel is deleted', () {
    run((alarm, phone, until) {
      final android = phone.android = _FakeAndroid();
      alarm.scheduleBeeps(beepsOf(const IntervalPlan.tabata(rounds: 2, offSeconds: 5)));
      alarm.schedule(at(300));
      until(1);
      expect(android.deletedChannels, ['rest_end']);
      expect(
        {
          for (final n in phone.pending.values)
            n.details.android!.channelId: (n.details.android!.sound! as RawResourceAndroidNotificationSound).sound,
        },
        {
          'phase_change_countdown': 'countdown_phase_change',
          'phase_change': 'phase_change',
          'timer_end_countdown': 'countdown_timer_end',
        },
      );
    });
    expect(AlarmSound.values.map((s) => s.channelId).toSet(), hasLength(AlarmSound.values.length));
  });

  test('E02-REQ-57.2 iOS: a notification received on screen shows nothing and stays silent', () {
    run((alarm, phone, until) {
      alarm.schedule(at(90));
      until(1);
      final ios = phone.pending.values.single.details.iOS!;
      expect((ios.presentAlert, ios.presentBanner, ios.presentList, ios.presentSound), (false, false, false, false));
    });
  });

  test('E02-REQ-55.2 iOS keeps whole seconds only: the notification stays within half a second, and always rings', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      // Fin, dernier instant à l'écran, son de fin attendu.
      for (final (end, hiddenAt, rung) in [(90.9, 10, 91), (90.3, 10, 90), (90.9, 90.2, 91), (90.4, 90.1, 91)]) {
        run((alarm, phone, until) {
          alarm.schedule(at(end));
          until(hiddenAt);
          alarm.appHidden();
          until(120);
          expect((heard(phone).last, phone.heard.last.by), ((rung, _end), 'phone'), reason: '$end, $hiddenAt');
        });
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  group('slow plugin', () {
    DeviceRestAlarm alarmOf(_SlowPlugin plugin) =>
        DeviceRestAlarm(plugin: plugin, player: _SilentPlayer(), haptics: const NoHaptics(), now: () => start);
    List<Beep> beeps(int n) => [for (var i = 1; i <= n; i++) Beep(at: at(10 * i), title: '$i', body: '')];

    test('E07-REQ-10.1 a stop while the beeps are being scheduled leaves none', () async {
      final plugin = _SlowPlugin();
      final alarm = alarmOf(plugin);
      final scheduling = alarm.scheduleBeeps(beeps(15));
      await alarm.cancel();
      await scheduling;
      expect(plugin.pending, isEmpty);
    });

    test('a stop in the middle of the scheduling leaves none', () async {
      final plugin = _SlowPlugin();
      final alarm = alarmOf(plugin);
      final scheduling = alarm.scheduleBeeps(beeps(15));
      while (plugin.pending.length < 5) {
        await Future<void>.delayed(Duration.zero);
      }
      await alarm.cancel();
      await scheduling;
      expect(plugin.pending, isEmpty);
    });

    test('iOS answers false to initialize without a permission request: the beeps are scheduled anyway', () async {
      final plugin = _SlowPlugin();
      final alarm = alarmOf(plugin);
      await alarm.schedule(at(90));
      expect(plugin.pending, {1});
      await alarm.cancel();
    });

    test('the beeps leave the rest alone, and the last one is always kept', () async {
      final plugin = _SlowPlugin();
      final alarm = alarmOf(plugin);
      await alarm.schedule(at(90));
      await alarm.scheduleBeeps(beeps(3));
      expect(plugin.pending, {1, 100, 101, 102});
      await alarm.cancel();
      final capped = cappedBeeps(beeps(119));
      expect((capped.length, capped.last.title), (maxBeeps, '119'));
    });
  });

  group('E02-REQ-61.3 the end vibrates with its sound, app on screen only', () {
    /// Comme [run], avec des vibrations simulées.
    void runFelt(
      void Function(DeviceRestAlarm alarm, FakePhone phone, FakeHaptics haptics, void Function(num) until) body, {
      bool failing = false,
    }) => fakeAsync((async) {
      DateTime now() => start.add(async.elapsed);
      final phone = FakePhone(now);
      final haptics = FakeHaptics(failing: failing);
      final alarm = DeviceRestAlarm(plugin: phone, player: phone, haptics: haptics, now: now);
      body(alarm, phone, haptics, (seconds) => async.elapse(at(seconds).difference(now())));
      async.elapse(Duration.zero);
    });

    test('a rest on screen: no vibration on the clicks, a strong one with the end sound', () {
      runFelt((alarm, phone, haptics, until) {
        alarm.schedule(at(90));
        until(89.5);
        expect(phone.heardSounds, List.filled(5, _click));
        expect(haptics.calls, isEmpty, reason: 'the clicks do not vibrate');
        until(90);
        expect(phone.heardSounds.last, _end);
        expect(haptics.calls, ['strongRepeated']);
        until(120);
        expect(haptics.calls, ['strongRepeated']);
      });
    });

    test('EMOM, Tabata or AMRAP on screen: the phase changes do not vibrate, the end does, like a rest', () {
      for (final beeps in [
        beepsOf(const IntervalPlan.emom(rounds: 3)),
        beepsOf(const IntervalPlan.tabata(rounds: 2)),
        [Beep(at: at(720), title: En.amrapOverTitle, body: '', isEnd: true)],
      ]) {
        runFelt((alarm, phone, haptics, until) {
          alarm.scheduleBeeps(beeps);
          until(beeps.last.at.difference(start).inSeconds - 0.5);
          expect(haptics.calls, isEmpty);
          until(beeps.last.at.difference(start).inSeconds + 30);
          expect(phone.heardSounds.where((s) => s == _end), hasLength(1));
          expect(haptics.calls, ['strongRepeated']);
        });
      }
    });

    test('app hidden at the end: only the notification, no vibration, not even back on screen', () {
      runFelt((alarm, phone, haptics, until) {
        alarm.schedule(at(90));
        until(10);
        alarm.appHidden();
        until(100);
        expect(heard(phone), countdown(90, _end));
        alarm.appShown();
        until(120);
        expect(haptics.calls, isEmpty);
      });
    });

    test('a vibrator that fails: the end sound plays anyway', () {
      runFelt(failing: true, (alarm, phone, haptics, until) {
        alarm.schedule(at(90));
        until(120);
        expect(heard(phone), countdown(90, _end));
        expect(haptics.calls, ['strongRepeated']);
      });
    });
  });
}
