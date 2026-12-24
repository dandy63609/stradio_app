# Release notes: v0.1.10

Changes since v0.1.9. Focus: no lost runs, no stuck music, and two loading animations.

## Fixes

- **Back during a run** asks first: keep running, finish and save, or discard. Before, it ended the run without saving.
- **Music can no longer get stuck.** Loop commands run one after another, so a stop sent while a song is loading is not lost. Before, quick taps could leave the old song playing.
- **Calls and other music apps:** music pauses during a call and returns afterwards. The run goes on.
- **Unplugged earphones:** music pauses instead of switching to the speaker. Tap "Music paused" on the run screen, or pause and resume, to play it again.
- **Footstep-only packs** (Squid, Sponge, Rubber Bouncy) do not stop music from other apps.
- **Run timer** stays right when the phone skips timer calls, for example with the screen off.
- **Unfinished runs** are offered for recovery when the app opens, not only at the next start. The backup is also saved when the app leaves the screen.
- **Saved files** are written completely or not at all.
- **Opening the app** no longer depends on reading the saved settings.

## Design

- **Richer glass:** sharp rims, an edge that bends the photo like a lens, directional light and a plum-tinted shadow. The swipe and hold buttons, Audition and the status pills use the same material. Still no live blur: panels are drawn once and reused.
- **New Cadence Flow graphics:** a chart with the lock zone, average line and fastest part, a sync ring with scale marks, a glass sphere for Harmonic Refraction instead of a small photo, and clearer tiles. The run dial, home graphs and sync bar got finer detail too.
- **New run reports:** Pace Wave (your run as a soundwave), Split Dial (splits around the compass dial) and Full Stride (the distance filled with the ribbon wave) replace Aura Wave, Sonic Dial and Minimal Stride. They show real splits per kilometer (100 to 500 m on short runs), calculated from the recorded steps.
- **Sharper shared files:** run reports are saved 1440 pixels wide on every phone, and shared cards no longer get black corners in chat apps.
- **Opening animation:** the logo takes two steps, then fades into the home screen.
- **"Finding your rhythm":** shown after swipe to start, only while the sensor and music load. A run never waits longer than four seconds for music.
- **Portrait only.** Android may ignore this on tablets and unfolded phones.
- **Splash screen** is ivory instead of white, also in dark mode.
- **Status bar icons** are dark on light screens and light on the share studio.
- **System text size** is followed up to 1.4x, because larger text was cut off.
- **Narrow phones:** the Stradio name no longer overlaps the settings button.

## Error reports

The app sends an `app_error` event to PostHog when something unexpected fails: the error type, a short message and a stack trace. At most five per launch, and only while analytics is on. Crashes inside Android itself are not covered. Release builds are obfuscated, so reading a stack trace needs the matching `build/debug-info` folder.

## New files

| File | Role |
|---|---|
| `lib/widgets/stradio_loading.dart` | Both loading animations |
| `lib/screens/stradio/run_recovery.dart` | Recovering an unfinished run |
| `lib/services/run_clock.dart` | Run timer |
| `lib/services/audio_focus_service.dart` | Calls, other apps and earphones (Dart side) |
| `android/.../StradioAudioFocus.kt` | The same, Android side |
| `lib/services/error_reporter.dart` | Error reports |
| `test/robustness_test.dart` | Tests for all of the above |

## Check on a phone before releasing

1. Open the app: the logo should not jump or flicker after the splash screen. On Android 11 and older the splash logo is smaller, so it grows a little.
2. Start a run with a music pack, then call the phone. Music pauses and comes back.
3. Unplug or disconnect the earphones during a run. Music pauses.
4. Swipe back during a run and try all three choices.
5. Force-close the app after at least 10 seconds of running, then open it again.
6. Run for 10 minutes with the screen off and compare the time with a stopwatch.
