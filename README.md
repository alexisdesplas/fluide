# Fluide

Workout logbook driven by the **Fluide System**: a program built around your week, sessions that adapt to where you train and how much time you have, automatic progressive overload and a weekly set target per muscle.

Flutter app for iOS and Android, in `app/`. Everything works offline and the data stays on the phone.

Release notes: [releases](https://github.com/alexisdesplas/fluide/releases) (`app-v1.x` tags, pre-releases for now).

## Getting started

- **Onboarding**: overall goal, target physique, your week (days and time per session), strong and weak points, goal per muscle. Fluide then proposes a program (Full body, Upper / Legs, Push / Pull / Legs…) with its recommendation preselected.
- **Import**: data from the previous version of Fluide (templates, loads, history, muscle settings) can be imported on first launch.

## Today

- **Today's session**: the one that catches up on the most missing sets of the week, with the reason why. "Change" opens the other templates.
- **Today's place** (Gym, Home, Street): any exercise the place can't support is swapped for the same movement with other equipment, or another exercise for the same muscle. When the load is too light, it switches to a **slow tempo** instead. The "What changes" screen shows everything before you start.
- **An adaptive week**: when sets are missing, Fluide offers to add some to the session, and says when the week can no longer be completed.
- **Formats at start**: supersets when the session runs long, EMOM, Tabata or AMRAP for variety. At home, Tabata for endurance muscles and AMRAP for the others.
- **Blocks**: 4 weeks, then a deload. The block review measures progress and proposes extra sets for the next block, applied only if you accept them.

## During a session

- One-handed set screen: load and reps under the thumb, effort, nearby loads sheet, "Replace" when the machine is taken.
- Rest, EMOM, Tabata and AMRAP timers anchored to their end time: five clicks then a sound, even with the screen locked or the app closed.
- Start and end photos for each movement, available offline.
- Session summary: duration, sets, volume and the loads going up.

## Progress and Settings

- **Progress**: the week's target, each muscle against its target, each week of the block and the progress of every exercise.
- **Settings**: movements to progress, places and their equipment, program regeneration, data backup and restore.

## Development

Flutter, MVVM following the official Flutter architecture guide.

- `app/lib/ui/`: screens and ViewModels
- `app/lib/data/`: repositories, drift (SQLite) database, services
- `app/packages/fluide_engine/`: the Fluide System engine, pure Dart
- `app/lib/pwa_import/`: import from the previous version
- `app/assets/`: exercise catalogue, photos, sounds, font

Run, generate and test: see [`app/README.md`](app/README.md). Branches, pull requests and releases: see [`CONTRIBUTING.md`](CONTRIBUTING.md).

```sh
cd app
flutter pub get
flutter run
```

## Previous version

The repository root still holds the first version of Fluide, a French-language PWA for iPhone (HTML, CSS and JavaScript, no build), online at https://alexis-fluide.vercel.app/ (`v0.x` tags). It is the functional reference for the app and its exercise base (`js/exercices.js`) feeds the app's catalogue. Local test: `python3 -m http.server 8765`; tests: `node --test test/*.test.js`.
