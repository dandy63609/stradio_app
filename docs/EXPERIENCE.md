---
name: Stradio
status: draft
sources:
  - docs/PRD-MVP.md
  - assets/design/Stradio_brand_identity_system_a65eef14_2K.jpg
updated: 2026-11-13
---

# STRADIO: Experience Specification (EXPERIENCE.md)

## Foundation

STRADIO is a single-surface mobile application targeting Android (SDK 26+, Android 8.0+) with a Flutter cross-platform architecture ready for iOS.

`DESIGN.md` is the visual identity reference (Daylight Instrument Minimalism: Warm Ivory `{colors.warm-ivory}` canvas, dual-tone stacked headers, sentence-case microcopy, and solid Midnight `{colors.midnight}` bottom docks); this spine governs **how the product behaves, moves, and feels**.

### Core Experience Principles
1. **Zero-Friction Ignition:** From icon tap to headphones playing in seconds. Zero onboarding carousels, zero sign-in walls, zero mandatory profile setup; only a single one-tap Earphone Immersion reminder on launch.
2. **Tactile Synchronicity:** Every physical step must feel instantly registered through ear and eye (`<30 ms` sensor detection, `<50 ms` audio trigger).
3. **Pocket Immunity:** Running happens with phones locked in shorts pockets, armbands, or waist packs. The experience must deliver 100% of its audio feedback and state awareness with the screen completely off.
4. **Whisper-Quiet Glanceability:** Never shout at the runner with all-caps walls of text or dense stat tables. Every screen centers around one sculptural instrument with crisp tabular metrics.

---

## Information Architecture

The STRADIO MVP architecture is deliberately flat: a single continuous session lifecycle spanning 3 primary visual surfaces, 1 background pocket state, and lightweight frosted utility sheets (`Target Calibration`, `Sensor Calibration`, `Daylight Settings`, `Share Rhythm Modal`, and `Share Studio`):

```
┌────────────────────────────────────────────────────────┐
│           SURFACE 1: PRE-RUN (SUSPENDED DECK)          │
│   - Floating frosted brand halo + EQ & Tune buttons    │
│   - Editorial runner legs hero (flush top) + dial      │
│   - Suspended Liquid Glass Tray:                       │
│     • 6-Pack Sound Engine + Audition EQ + Popover      │
│     • Hero Metrics: SPM Target (172) | Pace Sync (5:12)│
│     • Micro Telemetry: Impulse Damp & Harmonic Lock    │
│   - Midnight Obsidian Pill: [ >  Swipe to start  o ]   │
└───────────────────────────┬────────────────────────────┘
                            │ Trigger Start
                            ▼
┌────────────────────────────────────────────────────────┐
│          SURFACE 2: ACTIVE RUN (CADENCE MONOLITH)      │
│   - Header: Stradio | [● LIVE • 32:14] [Pack] [Pause]  │
│   - Heroic 72px Cadence Monolith (164 SPM)             │
│   - 256px Concentric Compass + Step-Triggered Wave     │
│   - Frosted 3-Metric Bar: Distance | Pace | Steps      │
│   - Obsidian Pill: [ ■  Hold to finish  1.5s ]         │
└──────────────┬───────────────────────────┬─────────────┘
               │ Screen Locked             │ Hold 1.5s
               ▼                           ▼
┌──────────────────────────────┐ ┌───────────────────────┐
│   BACKGROUND POCKET MODE     │ │  SURFACE 3: SUMMARY   │
│   - Android Foreground Task  │ │  - Cadence Stem Chart │
│   - Real-time Audio Engine   │ │  - Tempo + Sync Orb   │
│   - Step Detection Active    │ │  - [ Share Rhythm ]   │
│   - Lockscreen Notification  │ │  - [ New run ]        │
└──────────────────────────────┘ └───────────────────────┘
```

| Surface | Reached From | Primary Purpose | Visual Focal Point | Primary Actions |
| :--- | :--- | :--- | :--- | :--- |
| **Launch Immersion Modal** | **Every Cold App Launch** (or Daylight Settings) | Remind runner to wear headphones or earphones for full adaptive audio immersion. | Daylight dialog card (`340px`) with 3D floating headphones and kinetic soundwaves over `6px` blurred Pre-Run canvas | 1. Tap `I'm Wearing Earphones`<br>2. Tap `Maybe later`<br>3. Tap `X` close |
| **Surface 1: Pre-Run (Suspended Glass Deck)** | Cold App Launch / Modal Dismiss | Audition & pick from the 6 sound packs, configure pace/sensor sheets if desired, and swipe to start. | Editorial runner monolith over orbital dial + Suspended Liquid Glass Tray (`a65e9b77ea57478893da48c0d41e1e93`) | 1. Tap `Audition` or open 6-Pack Sound Engine popover<br>2. Tap Settings / Target / Calibration buttons<br>3. Trigger `Swipe to start` pill |
| **Surface 2: Active Run (Cadence Monolith)** | Pre-Run Start Pill | Deliver real-time kinetic audio-visual synchrony with step-triggered wave feedback, mid-run pack swap & pause, and pocket-safe finish control. | `72px` Cadence Monolith (`164 SPM`) + `256px` concentric compass dial with step-reactive waves (`241f03f82b5a46f199cf058b98dc356b`) | 1. Glance at Monolith SPM, step-triggered wave & 3-metric glass bar<br>2. Tap header Sound Pack or Pause/Resume icon<br>3. Press & hold `Hold to finish` pill for `1.5s` to end |
| **Background Pocket Mode** | Screen Lock / Home | Maintain uninterrupted step detection, stem layering, and audio SFX in pocket (`FOREGROUND_SERVICE_MEDIA_PLAYBACK`). | System Notification Shade (Lockscreen) | 1. Lockscreen notification `Stop run` action |
| **Surface 3: Run Summary** | Active Run Hold-to-End | Reflect on rhythm consistency and cadence flow before exit, share, or restart. | Open `{colors.warm-ivory}` stem chart (`visualizer-stems`, `3px` bars) + `96px` Harmonic Refraction orb | 1. Inspect cadence stems & sync cards<br>2. Open Share Rhythm Modal (`Share Rhythm Card` with bundled caption for WhatsApp/messaging, or `Instagram story export 9:16` into `ShareStudioScreen`)<br>3. Tap `New run` |
| **Utility Sheets (`Target`, `Sensor`, `Settings`)** | Pre-Run / Active Run top icon buttons | Tune Run & Rhythm Target, IMU Stride Sensitivity, EN/ID language, runner height, and PostHog analytics opt-out. | Frosted daylight bottom sheet (`rounded-t-[28px]`, `#FAF7F2/92`) | 1. Adjust sliders or toggles<br>2. Apply or dismiss sheet |

---

## Voice and Tone

STRADIO speaks like a calm, precise studio instrument in both English (`EN`) and Bahasa Indonesia (`ID`). Short, natural sentence case, zero hype, zero exclamation marks.

| Do | Don't |
| :--- | :--- |
| `Swipe to start` | `RUN THE VIBE NOW!!!` |
| `Cadence` / `Flow` (dual-tone stacked header) | `ACTIVE WORKOUT TRACKING SESSION` |
| `Sensor active and synced` | `Revolutionary AI-powered biomechanics engine online` |
| `Hold to finish` (`1.5s`) | `Are you sure you want to quit this exercise?` |
| `Active •` / `Walking •` / `Avg. SPM` | `Cadence zone: Low intensity endurance matrix` |
| `BREAKBEAT FVNKY` / `LARI NGACIR` / `SQUID` | `Sound profile 1` / `Audio preset 2` |

---

## Component Patterns

### 1. Suspended Glass Deck & Primary Ignition Pill (`liquid-glass-tray` + `button-primary`)
- **Location:** Surface 1 (Pre-Run), lower 54% Suspended Glass Deck and bottom thumb-zone pill.
- **Behavior:**
  - Tapping the Sound Engine capsule opens an upward frosted selector listing all **6 shipped sound packs** (`BREAKBEAT FVNKY`, `LARI NGACIR`, `GBA_SAND_HOP`, `SQUID`, `SPONGE`, `RUBBER_BOUNCY`) with match scores and 1-line audio behavior hints.
  - Tapping **`Audition`** plays a live 10-second loop preview via `flutter_soloud`, turning the button Sonic Coral with animated 3-bar EQ bounce.
  - Swiping the Deep Midnight Obsidian pill (`Swipe to start`) fires an immediate haptic click (`HapticFeedback.mediumImpact`), starts `flutter_soloud` audio playback, begins `100 Hz` raw accelerometer sampling, and transitions smoothly to Surface 2 (Active Run: Cadence Monolith).

### 2. Active Header Controls, Frosted Metrics Bar & Hold-to-Finish Pill (Surface 2)
- **Header Controls (Top-Right):** Compact frosted circular icons (`>= 44x44 dp` touch target) flanking the `LIVE • 32:14` pill:
  - **Sound Pack Picker (`graphic_eq`):** Opens an overlay sheet to hot-swap between all 6 packs mid-run (`FR-4.2`) with zero timer or step reset.
  - **Pause / Resume (`pause` / `play_arrow`):** Fades audio smoothly over `800 ms` and pauses the run timer during crosswalks or breaks.
- **Bottom Thumb Zone Anatomy:**
  - Upper frosted glass bar (`rounded-3xl`, `bg-surface-glass`): Displays `Distance` (`km`), `Pace` (`/km`), and `Steps` (live cumulative step count) in tabular Sora numerals separated by micro dot dividers.
  - Bottom `56px` Deep Midnight Obsidian pill (`lg-obsidian-surface`): Left `44px` circular alabaster Stop badge (`■` in Deep Coral), centered `Hold to finish` label, and right `1.5s` duration hint.
- **Behavior (Anti-Accidental-Trigger):**
  - Instant taps do *not* end the run; the pill requires a continuous **1.5-second** press-and-hold.
  - Holding sweeps a horizontal `{colors.sonic-coral}` progress fill from `0%` to `100%` while the label updates to `Finishing...`, accompanied by light haptic ticks every `300 ms`.
  - Reaching `1.5 seconds` triggers heavy haptic confirmation (`Run Saved ✓`), fades audio over `800 ms`, auto-saves the session, and transitions to Surface 3 (Run Summary).
  - Releasing early snaps the fill bar back to `0%` without interrupting audio.

### 3. Cadence Monolith & Step-Reactive Acoustic Compass Dial
- **Location:** Upper-center (`72px` to `76px` `164 SPM` Cadence Monolith) and middle (`256px` concentric acoustic compass dial) of Surface 2.
- **Optical Rendering Engine:**
  - Rendered natively in Flutter via `BackdropFilter(ImageFilter.blur)` + layered directional frosted gradients (`shaders/liquid_glass.frag` remains in the repository as an archived GPU experiment).
- **Behavior:**
  - **Idle State (No Steps Detected):** When stationary, the three acoustic ribbon waves rest at a calm, nearly flat baseline (`~1.5px` amplitude, `35%` opacity) and the strike node stays still.
  - **Step-Detected Active Surge:** Within `<30 ms` of foot contact, the acoustic wave springs alive (amplitude surging up to `36px`, `100%` opacity) and the central coral strike node emits an expanding shockwave ring. As long as the runner keeps stepping, the wave flows continuously; when steps pause, it smoothly decays back to the calm baseline within `~850 ms`.
  - **Reduced Motion & Transparency:** When `prefers-reduced-motion: reduce` is enabled, radial expansion is replaced by a calm opacity cross-fade. When `prefers-reduced-transparency: reduce` is enabled, frosted glass yields to a solid `{colors.surface-card}` (`#FAF7F2`) surface.

### 4. Minimal Cadence Stem Chart (`visualizer-stems`)
- **Location:** Upper-middle zone of Surface 3 (Run Summary).
- **Behavior:**
  - Renders 12 to 16 vertical `3px` pill stems with `14px` horizontal spacing directly on `{colors.warm-ivory}`.
  - Running intervals (`>= 130 SPM`) display in `{colors.twilight-plum}` and `{colors.sonic-coral}`; walking intervals (`< 130 SPM`) display in `{colors.rhythm-violet}`.
  - Tapping `Active •` or `Walking •` in the legend highlights the matching intervals.

### 5. In-Pocket Lockscreen Notification
- **Location:** Android System Notification Shade and Always-On Display.
- **Behavior:**
  - Persistent foreground service notification titled `Stradio • Active Stride`.
  - Subtitle updates once per second in sentence case: `24:18 • 3,620 steps • 154 spm`.
  - Includes a direct `[ Stop run ]` action.

---

## State Patterns

| State | Context | Visual & Audio Behavior |
| :--- | :--- | :--- |
| **Every Cold App Launch** | App opened from cold start | Pre-caches `flutter_soloud` audio assets and presents the focused Earphone Immersion Dialog (`"Use Earphones for Full Immersion"`) over blurred Pre-Run Ignition so every runner remembers to wear headphones before starting. |
| **Modal Dismissed (Ready)** | User taps `"I'm Wearing Earphones"`, `"Maybe later"`, or `X` | Modal scales away in `180 ms`, revealing Surface 1 (Suspended Glass Deck) on `{colors.warm-ivory}`. |
| **Empty / First Run** | 0 steps recorded at session start | Dial sits at calm equilibrium; metric pairs read `0` steps and `-- spm` with helper note `Take a step to trigger audio`. |
| **Loading Sensor** | Accelerometer stream initializing | Subtle pulsing dot next to `Calibrating motion sensor...` inside the status strip; controls remain responsive. |
| **Sensor / Audio Error** | Permission denied or audio init failure | Clear inline card on `{colors.surface-card}` with `1px` `{colors.text-accent-deep}` border stating the exact cause (`Motion sensor permission required to detect steps`) and a single `[ Grant permission ]` button. |
| **Walking Mode** | Active run, cadence `< 130 SPM` | Layer 1 stem plays ambient arrangement. Dial status dot turns `{colors.rhythm-violet}` (`Walking groove`). |
| **Running Mode** | Active run, cadence `>= 130 SPM` | Layer 1 stem cross-fades into driving rhythm stem. Dial pulses with `{colors.sonic-coral}` (`Active Stride`). |
| **Pocket / Screen Off** | Runner locks phone and pockets device | Foreground service maintains wake lock; sensor sampling and audio layering continue without dropped beats. |

---

## Interaction Primitives

1. **Thumb-Zone Dominance:** Every primary control sits in the bottom 15% to 30% of the viewport for effortless one-handed use while jogging.
2. **Defensive Running Affordances:**
   - Minimum `48 x 48 dp` circular controls and `56 dp` tall primary pill docks with `12 dp` separation.
   - `1.5-second` hold gesture on session termination to prevent accidental pocket or sweat taps.
3. **Multi-Sensory Confirmation:** Every critical transition registers across three channels:
   - **Visual:** Tonal shift or ring fill inside the daylight instrument.
   - **Auditory:** Discrete low-latency one-shot SFX in headphones.
   - **Haptic:** Crisp tactile pulse through the device chassis.
4. **Banned Patterns:**
   - No account login or sign-up walls.
   - No mandatory GPS permission dialogs.
   - No social feeds, fake leaderboards, or calorie spreadsheets.
   - No all-caps shouting or decorative AI badges.

---

## Accessibility Floor

- **Daylight Contrast Verification:** Primary text in `{colors.midnight}` (`#191923`) on `{colors.warm-ivory}` (`#F5F0E8`) achieves **15.37:1** (WCAG AAA). Secondary labels in `{colors.text-secondary}` (`#625D72`) achieve **5.56:1** on Warm Ivory, **5.90:1** on `{colors.surface-card}`, and **5.00:1** on `{colors.surface-recessed}` (passing WCAG AA `4.5:1` across all surfaces).
- **Non-Color State Signaling:** Every status dot (`5px`) is paired with an explicit text label (`Active •`, `Walking •`, `Sensor active`) so state never relies on hue alone.
- **Eyes-Free Audio Navigation:** Distinct audio earcons accompany run start, tempo transitions (`130 SPM` threshold), and run completion.
- **Dynamic Type & Reflow:** Tabular numeric containers (`tnum`) scale to 200% text zoom without clipping, and dual cards stack into a single column on narrow screens (`<360px`).

---

## Key Flows

### Flow 1: Alex, Evening Decompression Run
*Alex is a 27-year-old developer going for a 5K jog before sunset to clear their head.*

1. **Preparation & Launch Guidance:** Alex steps outside and opens STRADIO. On every launch, the app presents the Daylight Immersion Dialog: `"Use Earphones for Full Immersion"`. Alex connects wireless earbuds and taps **`"I'm Wearing Earphones"`**. The dialog smoothly scales away in `180 ms`.
2. **Ignition:** Surface 1 (Suspended Glass Deck) opens on a calm Warm Ivory canvas. Alex taps **`Audition`** on `BREAKBEAT FVNKY` (`98% Match`) to preview the beat, then swipes the Deep Midnight Obsidian pill: **`[ >  Swipe to start  o ]`**.
3. **Stride Lock:** Surface 2 (Cadence Monolith) appears with the `LIVE • 00:01` pill (+ compact Sound Pack & Pause icons), the `72px` **Cadence Monolith**, and the `256px` concentric acoustic compass dial resting at calm baseline. On the third step, Alex's foot strikes the pavement: a deep sub-kick fires in the earbuds within `28 ms` while the acoustic ribbon wave surges alive in Sonic Coral and `Steps` increments in real time.
4. **Acceleration:** Alex settles into a `164 spm` rhythm. The frosted 3-metric bar below the dial updates smoothly in tabular numerals (`5.42 km`, `5:08 /km`, `4,820` steps).
5. **The Climax Beat:** As cadence holds above `130 spm`, the breakbeat background stem fades in smoothly over `800 ms`. Alex locks the phone, slips it into a pocket, and runs eyes-free for 32 minutes as every footfall drives the beat.
6. **Finish:** Back at the doorstep, Alex unlocks the phone and presses and holds the bottom **`Hold to finish`** (`1.5s`) Obsidian pill. The horizontal Sonic Coral fill sweeps across (`Finishing...` -> `Run Saved ✓`), audio fades out over `800 ms`, and Surface 3 (`Cadence / Flow`) displays the clean `3px` vertical cadence stems alongside `156 spm` average and `98%` harmonic sync.

---

### Flow 2: Jordan, Recovery Jog with Friends
*Jordan is a 21-year-old student taking an easy recovery jog and wants playful audio feedback.*

1. **Selection:** Jordan launches STRADIO, dismisses the Earphone Immersion Dialog, opens the 6-pack Sound Engine selector inside the Suspended Glass Deck, selects `SQUID` (Squidward suction clunks), taps **`Audition`** for a quick preview, and swipes **`Swipe to start`**.
2. **Active Run & Mid-Run Swap:** During the jog on Surface 2, Jordan watches the step-triggered wave react to every step, pauses briefly at a traffic light via the compact header Pause icon, and taps the header Sound Pack button to hot-swap from `SQUID` to `SPONGE` or `RUBBER_BOUNCY` without resetting steps.
3. **Wrap Up:** Jordan either holds **`Hold to finish`** (`1.5s`) or taps `[ Stop run ]` directly from the Android lockscreen notification and shares the run card via `Share Rhythm Card` (PNG + bundled WhatsApp caption).
