# Stradio on iPhone

Same app and same code as Android. Needs iOS 15 or newer. Only a Mac can build iPhone apps, so GitHub does it (`.github/workflows/ios.yml`).

## Install

Apple only runs apps that are signed with an Apple account.

| | Free Apple ID | Apple Developer Program |
| :--- | :--- | :--- |
| Price | Free | $99 per year |
| For | Your own iPhone, for testing | Testers and customers |
| How | Sideloadly on Windows | TestFlight or App Store |
| Works for | 7 days, then install again | 90 days per TestFlight build |

### Free, from Windows

1. Download `stradio-<version>-ios-unsigned.ipa` from the GitHub release, or `stradio-ios-unsigned` from a run of **iOS Build** (a zip with the ipa inside).
2. Install [Sideloadly](https://sideloadly.io) and connect the iPhone with a cable.
3. Drag the ipa into Sideloadly, enter your Apple ID and press Start. A second Apple ID, only for this, is safer than your main one.
4. On the iPhone: **Settings > General > VPN & Device Management**, trust your Apple ID.
5. iOS 16 or newer: switch on **Settings > Privacy & Security > Developer Mode** and restart.

### TestFlight and App Store

Not set up yet. It needs the paid account, a signing certificate as a GitHub secret, and a logo of at least 1024 x 1024 px (the current one is 259 x 342 px).

## Before selling

- [ ] **Sounds.** Apple refuses sounds and names used without permission (guideline 5.2.1), and the owners can act against an app on Android too.
  - Squid and Sponge: their `SOURCES.md` says they are extracted from SpongeBob and meant for prototypes only. The replacements it names (`cartoon_wooden`, `underwater_cartoon`) are not in this project.
  - GBA Sand Hop: `hoenn_island_loop` has no source on file, and its name and notes point to Pokemon music.
  - Breakbeat Fvnky and Lari Ngacir: get written permission from DDHANNi for selling.
  - Rubber Bouncy: free to sell, but its licence (CC BY 4.0) requires a credit in the app: "Springy UI" by akelley6 (Freesound.org).
- [ ] **Privacy policy:** a web page, linked in the App Store and inside the app.
- [ ] **Support page** with contact details.
- [ ] **Apple Developer Program** and signing.
- [ ] **Paid download or in-app purchase through Apple.** Selling the ipa file itself, or charging TestFlight testers, is not possible.
- [ ] **Review note:** explain that the app plays footsteps with the screen locked, because Apple checks why an app uses background sound.
- [ ] The test list below, on at least one real iPhone.

## Differences from Android

| | Android | iPhone |
| :--- | :--- | :--- |
| Screen locked | Foreground service | Sound session stays on, silent between footsteps |
| Controls | Notification: pause and finish | Lock screen player: sound off and on |
| Phone call | Run goes on, steps are counted | Stradio tries to stay awake. If iOS pauses it, that time is left out and the runner is told |
| Another music app during a run | Music stops, steps are counted | The same. Tap "Music paused" to take the sound back |
| Save picture | "Stradio" album | Recent photos, no access to other photos |

- The lock screen button never pauses a run, because AirPods send the same signal when one is taken out. A paused run does continue with the play button.
- Footstep-only packs (Squid, Sponge, Rubber Bouncy) play along with Spotify or Apple Music. The lock screen then shows that app, not Stradio.

## Test on a real iPhone

The simulator has no motion sensor, so these need a phone. Without one: ask a friend with an iPhone. A rented phone in the cloud (BrowserStack App Live, AWS Device Farm) shows crashes and layout, but nobody can run with it.

- [ ] Run 5 minutes with the screen locked: are all steps counted?
- [ ] Take a call during a run: does the music return afterwards?
- [ ] Take one AirPod out: music stops, run goes on.
- [ ] Start Spotify during a run with a music pack, lock the screen for 2 minutes: are the steps counted? The simulator cannot test this.
- [ ] Squid pack together with Spotify.
- [ ] Share a report to Instagram and WhatsApp, and save one to Photos.
- [ ] Battery use over 30 minutes.
- [ ] Take a photo as report background, and refuse the permission once.

## Code

| Part | File |
| :--- | :--- |
| Sound session, calls, earphones | `ios/Runner/StradioAudioSession.swift`, `lib/services/audio_focus_service.dart` |
| Lock screen player | `ios/Runner/StradioWorkoutControls.swift`, `IosWorkoutControls` in `lib/services/foreground_notification_service.dart` |
| Simulator test drive with made-up steps: other apps, sleep, forced close, update, large text, no Photos access | `tool/ios_smoke.dart`, `tool/ios_smoke.sh`, `tool/ios_other_app.swift` |
| Permission texts (a missing one closes the app) | `ios/Runner/Info.plist` |
| Unsigned app | `tool/build_ios_ipa.sh` |
