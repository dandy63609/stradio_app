# Stradio

A running app that plays a beat for every step you take. Speed up and the music joins in, slow down and it leaves. It uses only the phone's motion sensor, so you don't need a watch.

Website: https://stradio.dandy-adya2006.workers.dev

## How it works

1. The phone reads its own motion about 100 times a second.
2. The app follows the last second of that motion. A peak that rises above it counts as one step.
3. Every step plays a sound right away.
4. From 130 steps a minute the music joins. Below 120 for three seconds, it leaves.

The step detector is in [`lib/algorithms/step_detector.dart`](lib/algorithms/step_detector.dart).

## Status

- **Android:** working test version, 0.1.10 (December 2026). See the [release notes](docs/RELEASE-v0.1.10.md).
- **iPhone:** being tested. See [Stradio on iPhone](docs/IOS.md).
- Not in an app store yet.

## Team

- **Dandy Adya Deswara** ([dandy63609](https://github.com/dandy63609)): core idea, design, and planning how the music plays
- **Ridwan Suryantara** ([Yogs4R](https://github.com/Yogs4R)): code
- **Dhani** (DDHANNi): music for the Breakbeat Fvnky and Lari Ngacir packs

## How we used AI

AI wrote most of the code, turned the designs into screens, and helped with testing and docs. The idea, the look and how the music reacts to the runner were decided by the team. `AGENTS.md` holds the instructions we give the AI tools.

## Run it

You need [Flutter](https://docs.flutter.dev/get-started/install) and an Android phone. An emulator has no real motion sensor.

```bash
flutter pub get
flutter run
```

## Where things are

| Folder | What is in it |
| :--- | :--- |
| `lib/algorithms` | Step detection |
| `lib/services` | Sound, recording and saving |
| `lib/screens`, `lib/widgets` | The screens |
| `assets/audio` | Sound packs |
| `docs` | Product plan, design, [sound pack list](docs/SOUND-PACKS.md) and release notes |
| `test` | Automatic tests |
