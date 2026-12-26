---
name: Stradio
description: Real-time movement-to-music running companion. Warm Ivory daylight minimalism, whisper-quiet sentence-case typography, and WebGL/GLSL Liquid Glass optical refraction.
colors:
  warm-ivory: '#F5F0E8'
  surface-base: '#F5F0E8'
  surface-recessed: '#EAE4DC'
  surface-card: '#FAF7F2'
  surface-glass: 'rgba(250, 247, 242, 0.72)'
  surface-glass-rim: 'rgba(255, 255, 255, 0.65)'
  midnight: '#191923'
  sonic-coral: '#FF765F'
  rhythm-violet: '#A995DB'
  twilight-plum: '#46509E'
  border-subtle: '#DFD9CE'
  border-focus: '#46509E'
  text-primary: '#191923'
  text-secondary: '#4F4A60'
  text-muted: '#4F4A60'
  text-on-dark: '#F5F0E8'
  text-plum: '#46509E'
  text-accent-deep: '#A83621'
  glow-coral-soft: 'rgba(255, 118, 95, 0.14)'
  glow-violet-soft: 'rgba(169, 149, 219, 0.14)'
typography:
  title-primary:
    fontFamily: 'Sora'
    fontWeight: 600
    fontSize: '28px'
    lineHeight: '32px'
    letterSpacing: '-0.02em'
  title-muted:
    fontFamily: 'Sora'
    fontWeight: 500
    fontSize: '28px'
    lineHeight: '32px'
    letterSpacing: '-0.02em'
  metric-hero:
    fontFamily: 'Sora'
    fontWeight: 500
    fontSize: '44px'
    lineHeight: '48px'
    letterSpacing: '-0.03em'
  metric-value:
    fontFamily: 'Sora'
    fontWeight: 500
    fontSize: '28px'
    lineHeight: '32px'
    letterSpacing: '-0.02em'
  metric-label:
    fontFamily: 'Inter'
    fontWeight: 500
    fontSize: '12px'
    lineHeight: '16px'
    letterSpacing: '0.00em'
  micro-cap:
    fontFamily: 'Inter'
    fontWeight: 600
    fontSize: '11px'
    lineHeight: '14px'
    letterSpacing: '0.04em'
  body:
    fontFamily: 'Inter'
    fontWeight: 400
    fontSize: '14px'
    lineHeight: '20px'
    letterSpacing: '0.00em'
  button-label:
    fontFamily: 'Inter'
    fontWeight: 500
    fontSize: '15px'
    lineHeight: '20px'
    letterSpacing: '0.00em'
  pill-badge:
    fontFamily: 'Inter'
    fontWeight: 500
    fontSize: '13px'
    lineHeight: '16px'
    letterSpacing: '0.00em'
rounded:
  sm: '4px'
  md: '12px'
  lg: '20px'
  xl: '28px'
  full: '9999px'
spacing:
  '1': '4px'
  '2': '8px'
  '3': '12px'
  '4': '16px'
  '5': '20px'
  '6': '24px'
  '8': '32px'
  '10': '40px'
  '12': '48px'
  '16': '64px'
components:
  button-primary:
    backgroundColor: '{colors.midnight}'
    textColor: '{colors.text-on-dark}'
    borderRadius: '{rounded.full}'
    padding: '{spacing.4} {spacing.6}'
    typography: '{typography.button-label}'
  button-icon-circle:
    backgroundColor: '{colors.surface-card}'
    textColor: '{colors.text-primary}'
    borderColor: '{colors.border-subtle}'
    borderRadius: '{rounded.full}'
    size: '48px'
  optical-glass-surface:
    renderer: 'Flutter native BackdropFilter(ImageFilter.blur) + layered LinearGradient'
    blurSigma: '16.0'
    gradientStops: '0.44 -> 0.16 -> 0.06 -> 0.26'
    rimBorder: 'rgba(255, 255, 255, 0.62)'
    specularHighlight: 'linear-gradient(125deg, rgba(255,255,255,0.46) 0%, rgba(255,255,255,0.0) 48%)'
    legacyShaderReference: 'shaders/liquid_glass.frag (archived reference, not instantiated in production screens)'
  liquid-glass-tray:
    shapeType: 'rounded'
    borderRadius: '32px'
    backgroundColor: '{colors.surface-glass}'
    rimBorder: '{colors.surface-glass-rim}'
    renderer: '{components.optical-glass-surface}'
  liquid-glass-lens:
    shapeType: 'circle'
    size: '144px'
    borderRadius: '{rounded.full}'
    backgroundColor: '{colors.surface-glass}'
    rimBorder: '{colors.surface-glass-rim}'
    renderer: '{components.optical-glass-surface}'
  liquid-glass-dock:
    shapeType: 'pill'
    borderRadius: '{rounded.full}'
    backgroundColor: '{colors.surface-glass}'
    rimBorder: '{colors.surface-glass-rim}'
    renderer: '{components.optical-glass-surface}'
  visualizer-dial:
    surfaceColor: '{colors.surface-recessed}'
    ringColor: '{colors.border-subtle}'
    activeCoral: '{colors.sonic-coral}'
    activeViolet: '{colors.rhythm-violet}'
    borderRadius: '{rounded.full}'
  visualizer-stems:
    barWidth: '3.5px'
    barSpacing: '14px'
    baseColor: '{colors.border-subtle}'
    activeCoral: '{colors.sonic-coral}'
    activeViolet: '{colors.rhythm-violet}'
    activePlum: '{colors.twilight-plum}'
    borderRadius: '{rounded.full}'
  metric-pair:
    backgroundColor: 'transparent'
    labelColor: '{colors.text-secondary}'
    valueColor: '{colors.text-primary}'
    padding: '{spacing.2} 0'
  frosted-pod:
    backgroundColor: 'rgba(255, 255, 255, 0.45)'
    borderColor: 'rgba(255, 255, 255, 0.65)'
    borderRadius: '{rounded.xl}'
    padding: '{spacing.4}'
    backdropFilter: 'blur(20px)'
---

# STRADIO: Visual Design Specification (DESIGN.md)

> **Design Read:** Reading this as a real-time movement-to-music mobile companion for recreational runners, in a calm daylight sensor-instrument visual language with multi-layer Flutter optical glassmorphism, dial **ENERGY 1 / RHYTHM 2 / MOTION 2**.
> **Visual Reference & Key-Screen Mockup:** [`mockups/stitch-liquid-glass-preview.html`](mockups/stitch-liquid-glass-preview.html) & [`mockups/daylight-minimal-screens.html`](mockups/daylight-minimal-screens.html). `DESIGN.md` and `EXPERIENCE.md` win on any conflict with a mockup.

## Brand & Style

STRADIO bridges human biomechanics with live sound synthesis: **Stride + Audio = STRADIO**. The visual aesthetic rejects both the cluttered, multi-table spreadsheet feel of endurance GPS trackers and the loud, neon-drenched clichés of dark-mode fitness apps.

Instead, STRADIO adopts **Daylight Instrument Minimalism**, combining a serene paper-matte canvas with precision **Multi-Layer Optical Glassmorphism**:
- **Warm Daylight Canvas:** A serene **Warm Ivory** (`{colors.warm-ivory}` `#F5F0E8`) background paired with soft recessed stone (`{colors.surface-recessed}` `#EAE4DC`) and elevated alabaster cards (`{colors.surface-card}` `#FAF7F2`). This eliminates harsh `#FFFFFF` glare in outdoor sunlight while keeping the interface airy, grounded, and calm.
- **Tactile Optical Glassmorphism (Dose Cap: 1 to 2 per screen):** Rendered natively in Flutter via `BackdropFilter(ImageFilter.blur)` combined with 4-stop directional translucent gradients, diagonal specular corner sheen, and crisp white catchlight rims for reliable 60fps performance across mid-range Android GPUs (`shaders/liquid_glass.frag` remains in the repository only as an archived experimental reference).
- **Whisper-Minimal Copy:** Text is stripped to the absolute minimum required for instant comprehension at a running glance. Every label is 1 to 3 words in natural sentence case, using light-to-medium typographic weights (`400` to `600`) rather than heavy shouting all-caps.
- **Anchored Midnight Controls:** Deep **Midnight** (`{colors.midnight}` `#191923`) serves as the high-contrast ink (`15.37:1` against Warm Ivory) and anchors the bottom thumb zone as a solid, tactile pill (`Swipe to start`, `Stride Rhythm`).

## Colors

The light-mode palette rebalances the official STRADIO Brand Identity System (`Stradio_brand_identity_system_a65eef14_2K.jpg`) so that **Warm Ivory** leads as the 65% primary canvas, **Midnight** anchors structure and typography, and the sonic hues act as precision instruments refracted through Liquid Glass:

- **Warm Ivory (`#F5F0E8`)** (`{colors.warm-ivory}` / `{colors.surface-base}`):
  - *Purpose:* Primary screen background canvas across all surfaces. Prevents the clinical sterility of pure white while providing effortless outdoor readability.
- **Surface Recessed (`#EAE4DC`)** (`{colors.surface-recessed}`):
  - *Purpose:* Subtle tonal well used for the outer `256px` circular visualizer dial and summary card well, creating depth without drop shadows.
- **Surface Card (`#FAF7F2`)** (`{colors.surface-card}`):
  - *Purpose:* Solid opaque card surface for standard non-glass containers, separated from the base canvas by a `1px` `{colors.border-subtle}` (`#DFD9CE`) stroke.
- **Liquid Glass Tint & Specular Rim (`rgba(250, 247, 242, 0.72)` / `rgba(255, 255, 255, 0.65)`)** (`{colors.surface-glass}` / `{colors.surface-glass-rim}`):
  - *Purpose:* Warm ivory tint (`tintOpacity: 0.22`) and specular top-edge catchlight applied by the Liquid Glass shader over refracted background waveforms.
- **Midnight (`#191923`)** (`{colors.midnight}` / `{colors.text-primary}`):
  - *Purpose:* Primary typography, primary numeric readouts, and the solid floating bottom action pill. Delivers a `15.37:1` contrast ratio against `{colors.warm-ivory}` (WCAG AAA).
- **Text Secondary & Muted (`#4F4A60`)** (`{colors.text-secondary}` / `{colors.text-muted}`):
  - *Purpose:* Used for the second line of dual-tone stacked titles (`Stride / Rhythm`), metric labels (`Pace sync`, `Step latency`), and axis timestamps. Verified at `5.56:1` against `{colors.warm-ivory}`, `5.90:1` against `{colors.surface-card}`, and `5.00:1` against `{colors.surface-recessed}` (passing WCAG AA `4.5:1` for all text sizes).
- **Sonic Coral (`#FF765F`)** (`{colors.sonic-coral}`):
  - *Purpose:* Kinetic footstep strike indicator inside the visualizer, active state dots (`5px`), and progress ring fill during the hold-to-end gesture. Never used for small body text on light backgrounds (`2.31:1`); when a coral text accent is needed on light surfaces, use **Deep Coral (`#A83621`)** (`{colors.text-accent-deep}`, verified at `5.76:1` WCAG AA).
- **Rhythm Violet (`#A995DB`)** & **Twilight Plum (`#46509E`)** (`{colors.rhythm-violet}` / `{colors.twilight-plum}`):
  - *Purpose:* Harmonic cadence bars, refracted background soundwaves, and focus rings (`#46509E` delivers `6.38:1` against `#F5F0E8`).

## Typography

STRADIO pairs **Sora** and **Inter** with deliberate restraint, replacing heavy display weights and wide-tracked uppercase labels with calm, airy hierarchy:

1. **Sora (Stacked Headers & Tabular Numerals):**
   - *Reason:* Geometric open counters keep numerals legible while jogging, and medium weights (`500` to `600`) preserve a calm, hardware-instrument aesthetic.
   - *Dual-Tone Title Motif:* Every screen header stacks two words vertically in `28px / 32px` Sora (`{typography.title-primary}` in `#191923` SemiBold `600` on line 1; `{typography.title-muted}` in `#4F4A60` Medium `500` on line 2), such as **Stride / Rhythm** or **Cadence / Flow**.
   - *Tabular Numerals:* All numeric readouts enforce `font-variant-numeric: tabular-nums` so live step and cadence updates never jitter horizontally.
2. **Inter (Whisper Microcopy & Controls):**
   - *Reason:* Neutral grotesque with tall x-height keeps `12px` to `15px` sentence-case labels crisp at arm's length, including over Liquid Glass surfaces.
   - *Minimal Copy Rule:* Labels use natural sentence case (`Step latency`, `Pace sync`, `Swipe to start`, `New run`) with `0.00em` tracking. Uppercase (`{typography.micro-cap}`) is restricted to single-word card category tags (`RHYTHM`, `STILLNESS`) at `11px`.

### Typographic Ramp

| Role | Font | Weight | Size / Line Height | Letter Spacing | Case & Purpose |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `title-primary` | Sora | 600 (SemiBold) | 28px / 32px | -0.02em | Line 1 of stacked screen header (`#191923`) |
| `title-muted` | Sora | 500 (Medium) | 28px / 32px | -0.02em | Line 2 of stacked screen header (`#4F4A60`) |
| `metric-hero` | Sora | 500 (Medium) | 44px / 48px | -0.03em | Primary summary or focal numeric value (`tnum`) |
| `metric-value` | Sora | 500 (Medium) | 28px / 32px | -0.02em | Live in-run metrics (`96%`, `28 ms`, `156 spm`) |
| `metric-label` | Inter | 500 (Medium) | 12px / 16px | 0.00em | Sentence-case metric labels (`Pace sync`, `Step latency`) |
| `micro-cap` | Inter | 600 (SemiBold) | 11px / 14px | +0.04em | Single-word card corner tag (`RHYTHM`, `STILLNESS`) |
| `body` | Inter | 400 (Regular) | 14px / 20px | 0.00em | Short 1-line status note (`Motion sensor active and synced`) |
| `button-label` | Inter | 500 (Medium) | 15px / 20px | 0.00em | Sentence-case pill action (`Swipe to start`) |
| `pill-badge` | Inter | 500 (Medium) | 13px / 16px | 0.00em | Active dock pill label (`Stride Rhythm`) |

## Layout & Spacing

STRADIO uses an 8-point spatial scale with a 4px half-step (`4 / 8 / 12 / 16 / 20 / 24 / 32 / 40 / 48 / 64 px`), designed so at least **60% of the viewport remains open Warm Ivory canvas**:

- **Screen Padding:** `24px` (`{spacing.6}`) horizontal margin on compact phones (`<600px`), expanding to a centered `480px` max-width column with `32px` gutters on tablets and foldables (`600px` to `1024px`).
- **Top Bar & Stacked Title Zone (Top 18%):** Floating frosted brand halo (`Stradio`) with `36px` Equalizer/Settings (`graphic_eq`) and Calibration (`tune`) action buttons on Surface 1; minimal `Stradio` lockup paired with a live duration pill (`LIVE • 32:14`) plus compact **Sound Pack swap** and **Pause/Resume** icon controls (`>= 44x44 dp` hit area) on Surface 2; or the dual-tone stacked title (`Cadence / Flow`) on Surface 3.
- **Central Instrument Zone (Middle 52%):** Dedicated to a single focal visualizer:
  - *Surface 1 (Pre-Run: Suspended Glass Deck, `a65e9b77ea57478893da48c0d41e1e93`):* Top 46% Hero Monolith featuring an editorial runner's legs photographic cutout bleeding completely flush into the absolute top edge of the viewport (`y = 0`, zero top gap behind the status bar) over an ambient orbital cadence dial (`STRIDE NORTH 0°` / `180° PHASE`) and floating `100 Hz IMU • 168 Stride` coordinate pill, flowing directly into the lower 54% Suspended Curved Liquid Glass Tray (`rounded-[32px]`).
  - *Surface 2 (Active Run: Cadence Monolith, `241f03f82b5a46f199cf058b98dc356b`):* Giant `72px` to `76px` Sora Medium focal `164 SPM` Cadence Monolith above a `256px` acoustic compass calibration dial (`0° / N`, `90°`, `180° / S`, `270°`, `208px` rotating dashed ring, `144px` frosted optical core ring) layered over animated Sonic Coral and Rhythm Violet acoustic ribbon waves.
  - *Surface 3 (Summary):* Wide-spaced `3.5px` vertical pill stems (`14px` gap) showing cadence rhythm over time with `min. 118 spm` and `max. 164 spm` whispered below.
- **Running Metrics Strip (Lower-Middle 15%):** On Surface 2, a single whisper-quiet frosted glass bar (`rounded-3xl`, `bg-surface-glass`) aligns three balanced metrics separated by micro dot dividers (`Distance 5.42 km`, `Pace 5:08 /km`, `Steps 4,820`), eliminating dense stat grids mid-stride.
- **Thumb-Zone Anchor Pill (Bottom 15%):** A single `56px` (`h-14`) Deep Midnight Obsidian pill anchors the thumb arc on both Surface 1 (`Swipe to start`) and Surface 2 (`Hold to finish • 1.5s` with horizontal Sonic Coral progress fill).

## Elevation & Depth

Depth is achieved through **Daylight Tonal Layering + Optical Liquid Glass Refraction** (strictly capped at 1 to 2 glass elements per screen per `R-10`, with zero generic floating drop shadows):

1. **Layer 0 (Base Canvas):** Flat `{colors.warm-ivory}` (`#F5F0E8`).
2. **Layer 1 (Recessed Instrument Well & Sonic Underlay):** Flat `{colors.surface-recessed}` (`#EAE4DC`) and the animated Sonic Coral / Twilight Plum waveform curves.
3. **Layer 2 (Optical Glassmorphism Layer, 1 to 2 Elements Max per Screen):**
   - Rendered natively in Flutter via `BackdropFilter(ImageFilter.blur(sigmaX: 16, sigmaY: 16))` paired with a 4-stop directional translucent `LinearGradient`, crisp `1.25px` specular white catchlight rim (`rgba(255, 255, 255, 0.62)`), and subtle diagonal corner sheen.
   - **Update (performance):** `GlassSurface` no longer uses `BackdropFilter`. It draws a pre-blurred photo once and reuses it. Live blur remains only inside the exported Photo Glass share cards. Do not add `BackdropFilter` to any other screen.
   - **Update (share cards):** the six cards and the Cadence Summary are painted from measurements of the HTML preview (`share_card_scenes.dart`, `cadence_summary_scene.dart`). The preview is the source of truth.
   - **Update (card graphics, v0.1.10):** the Cadence Summary uses detailed vector graphics from `share_card_graphics.dart` (chart with lock zone, sync ring, glass sphere, tiles). For these graphics this file is the source of truth, not the HTML preview. The Photo Glass cards still follow the preview.
   - **Update (run reports, v0.1.10):** the three run reports have no card, glass or pills around them. See section 8.
   - `shaders/liquid_glass.frag` is an archived experiment and is no longer bundled.
   - **Accessibility Fallback:** Under `prefers-reduced-transparency: reduce` (or high-contrast toggle), optical glass disables blur/translucency and renders as solid `{colors.surface-card}` (`#FAF7F2`) with a `1px` `{colors.border-subtle}` (`#DFD9CE`) border.
4. **Layer 3 (Midnight Anchor Pill):** Solid `{colors.midnight}` (`#191923`) pill dock at the bottom of the viewport, creating crisp figure-ground separation.

## Shapes

Three core geometric primitives map 1:1 to STRADIO's component roles:

- **Rounded Deck (`{rounded.xl}` / `24px` to `32px`):** Used for the Pre-Run Suspended Liquid Glass Deck, Settings/Calibration sheets, and frosted running metrics bar.
- **Circle (`{rounded.full}` / `50%` square):** Used for the Active Run `144px` optical core ring, the Summary `96px` `Sync` orb lens, and circular header icon actions.
- **Pill (`{rounded.full}` / capsule):** Used for the `56px` Deep Midnight Obsidian thumb-zone action pills (`Swipe to start`, `Hold to finish`) and live status badges.
- **Strict 90-Degree Sharp Edge (`0px`):** Reserved exclusively for the architectural `Topo Shard` Photo Glass story card (`BorderRadius.zero`).

## Components

### 1. Suspended Liquid Glass Deck (`liquid-glass-tray` on Surface 1 • Stitch ID `a65e9b77ea57478893da48c0d41e1e93`)
- **Purpose:** Sits directly beneath the editorial runner monolith and orbital cadence ring (`R-10`: sole glass element on Surface 1), uniting sound pack selection, live 10-second auditioning, and pre-run cadence targets in one sculpted floating deck.
- **Surface Configuration:** `BorderRadius.circular(32)`, native `BackdropFilter(sigmaX: 20, sigmaY: 20)`, warm translucent frosted gradient (`rgba(255, 255, 255, 0.88)` -> `rgba(250, 247, 242, 0.76)`), and `1.5px` specular white rim (`rgba(255, 255, 255, 0.95)`).
- **Nested Anatomy:**
  - *Sound Engine Selection Capsule:* Displays the active pack from the 6-pack catalog (default: **`BREAKBEAT FVNKY`**, `98% Match`, `DDHANNi • Kick on step • Beat 130+ SPM`) with an interactive **`Audition`** pill button (10-second loop preview with 3-bar animated EQ that shifts to Sonic Coral while playing) and an expandable selector housing all **6 shipped sound packs**:
    - **Music & Flow Packs:** `BREAKBEAT FVNKY` (step kick + pace-activated breakbeat loop), `LARI NGACIR` (dual-stem 140 BPM synchronized electronic flow), `GBA_SAND_HOP` (tempo-scaled 16-bit coastal loop + crunchy sand SFX).
    - **Silly / Meme Packs:** `SQUID` (alternating hollow suction clunks), `SPONGE` (alternating wet cartoon squelches), `RUBBER_BOUNCY` (springy elastic bounce with bipedal micro-pitch alternation).
  - *Typographic Cadence & Pace Hero Pair:* Split two-column `46px` Sora Bold readouts (`SPM TARGET: 172 spm` and `PACE SYNC: 5:12 /km`) separated by a subtle hairline divider.
  - *Micro Telemetry Strip:* `142ms Impulse Damp` (Twilight Plum dot) and `99.4% Harmonic Lock` (Sonic Coral dot).

### 2. Primary Ignition Pill (`button-primary` on Surface 1)
- **Purpose:** Provides an unmistakable, high-contrast start control (`Swipe to start`) in the bottom thumb zone.
- **Visuals:** Deep Midnight Obsidian (`lg-obsidian-pill`) capsule, `56px` height, sentence-case `{typography.button-label}` in `{colors.text-on-dark}` (`#F5F0E8`), flanked by a `44px` alabaster circular thumb slider (`chevron_right`) on the left and a pulsing Sonic Coral sensor live ring on the right.

### 3. Cadence Monolith, Compact Active Header & Acoustic Compass Dial (Surface 2 • Stitch ID `241f03f82b5a46f199cf058b98dc356b`)
- **Purpose:** Eliminates mid-run visual noise by pairing a giant `72px` to `76px` Sora Medium **Cadence Monolith** (`164 SPM`) with a step-triggered acoustic compass dial (`R-10`: glass element 1 of 2 on Surface 2).
- **Compact Active Header Controls:** Left `Stradio` brand lockup; right live duration badge (`LIVE • 32:14`) paired with two compact frosted circular action buttons (`>= 44x44 dp` touch target):
  - **Sound Pack Picker (`graphic_eq`):** Zero-interruption mid-run switching across all 6 sound packs (`FR-4.2`) without resetting step count or timer.
  - **Pause / Resume (`pause` / `play_arrow`):** Smooth 800 ms audio fade-out and timer pause for crosswalks or water breaks.
- **Dial Anatomy:** Outer `256px` orbit ring without labels with ultra-fine crosshairs, middle `208px` rotating dashed calibration ring with Sonic Coral and Twilight Plum cadence notches, and an inner `144px` frosted optical core ring housing a step-triggered Sonic Coral strike node. All three rings are strictly concentric. Multi-layered SVG / Canvas acoustic ribbon waves (`#FF765F` / `#B53D28` coral and `#46509E` / `#8C79BD` violet) sit behind the dial.
- **Step-Reactive Wave Physics:** The acoustic ribbon wave does **not** oscillate continuously while stationary. When idle (zero steps detected), all three ribbons rest as a calm, low-amplitude baseline (`~1.5px`, `35%` opacity). On every confirmed footstrike (`<30 ms`), wave energy spikes to `1.0` (amplitude expanding up to `36px`, opacity `100%`) and an expanding Sonic Coral shockwave ring radiates from the center strike node. If no subsequent step arrives, the wave decays smoothly back to the calm resting baseline over `~850 ms`.
- **Update (dial):** `cadence_dial.dart` draws the dial as hairlines only, with no scale marks and no heavy glass disc, so the wave stays the focus. The status pill above the metrics fades out while steps come in, and returns when the app waits for steps, is paused, or has no sensor or music.

### 4. Frosted Running Metrics Bar & Hold-to-Finish Obsidian Pill (Surface 2)
- **Purpose:** Replaces the legacy 3-button dock with a calmer, pocket-safe two-tier bottom layout (`R-10`: glass element 2 of 2 on Surface 2).
- **Frosted Running Metrics Bar:** Full-width `rounded-3xl` translucent glass capsule (`bg-surface-glass`, `border-surface-glass-rim`, `backdrop-blur-md`) displaying three glanceable tabular metrics separated by micro dot dividers: **Distance** (`5.42 km`), **Pace** (`5:08 /km`), and **Steps** (`4,820` live cumulative step count).
- **Hold-to-Finish Obsidian Pill:** Single `56px` Deep Midnight Obsidian pill (`lg-obsidian-surface`) with a left `44px` circular alabaster stop badge (`stop` in Deep Coral), centered `Hold to finish` label, and right `1.5s` hint. Pressing and holding sweeps a horizontal Sonic Coral progress fill across the pill over `1.5 seconds` (`Finishing...` -> `Run Saved ✓`), preventing accidental sweat or pocket stops.

### 5. Minimal Cadence Stem Chart & Sync Lens (`visualizer-stems` on Surface 3)
- **Purpose:** Answers "How steady was my running rhythm across the session?" on Surface 3 without spreadsheet tables.
- **Anatomy:** 12 vertical `3.5px` pill bars spaced `14px` apart across `{colors.warm-ivory}`. Below the chart, the right summary card houses a `96px` circular `liquid-glass-lens` (`Sync`) refracting a soft coral-violet harmonic gradient (`R-10`: sole glass element on Surface 3).

- **Update (typography):** the page uses five text sizes only: `72` average cadence, `26` numbers, `20` name and sync, `15` titles and buttons, `13` everything else. Nothing is smaller than `13`. Sora is for numbers and the name, Inter for labels and units, all in sentence case. Order: average cadence, the metric bar of Active Run, chart, sync with the glass sphere, share, new run.

### 6. Borderless Metric Pair (`metric-pair`)
- **Purpose:** Surfaces the two numbers a runner checks mid-stride (`Pace sync` and `Step latency`) directly on the flat `{colors.warm-ivory}` canvas with zero container noise.

### 7. Graphic Ribbon Wave System (Brand Graphic Language)
- **Purpose:** Supplies the high-contrast multi-layered soundwave curves (`assets/design/stradio_ribbon_vector.svg`, `ribbon_tight_duo.png`) that pass behind the Liquid Glass lenses so the SDF edge refraction has rich chromatic contours to bend.

### 8. Share Rhythm Modal & 9:16 Story Card Suite (`7b5582113012427782ee0b7b0f91e01a`, `story_06` to `story_14`)
- **Share Rhythm Modal (`7b5582113012427782ee0b7b0f91e01a`):** Clean, streamlined frosted share sheet constrained strictly to the `390px` mobile viewport (`overflow-x: hidden`, zero right-edge button or text clipping) displaying a scrollbar-free proportional card preview carousel (`244px` cards: `Pace Wave`, `Split Dial`, `Full Stride`) directly above **only two primary actions** (no redundant `Quick Share` icon grid):
  1. **`Share Rhythm Card`** (solid Midnight pill): Triggers the native OS share sheet (`share_plus` / Android Intent / iOS `UIActivityViewController`) with **both** the rendered Rhythm Card image **and** a pre-composed run summary message/caption automatically included so sharing to WhatsApp, Telegram, or Messages works in one tap.
  2. **`Instagram story export 9:16`** (light pill): Opens the full 9:16 Story Export suite (`Transparent Sticker` / `Photo Glass`).
- **Purpose:** Lets the runner switch between **Transparent Sticker / Liquid Glass** and **Photo Glass** in the top 2-option navbar pill (`Transparent Sticker | Photo Glass`), plus toggle card themes in the sub-navbar below.
- **Photo Glass Material Spec (`story_12` to `story_14`):** Three kinds of glass (`ShareGlass.aura`, `ShareGlass.pane`, `ShareGlass.crystal`). Every text must stay readable on any photo.
  - *Aura (`Classic Wave`):* soft panes that turn the photo into a wash of colour. `blur(20px)`, `saturate(150%)`, brightness `0.5`. No hard rim: white light glows inwards from the edge. Coral and violet light inside.
  - *Pane (`Orbital Nexus`):* clear panes that keep the photo recognisable. `blur(7px)`, `saturate(125%)`, brightness `0.46`, and a `1px` white rim that is brightest at the top left and bottom right.
  - *Crystal (`Topo Shard`, dark text):* one thick slab. `blur(10px)`, `saturate(160%)`, brightness `0.5`, lift `0.48`. The outer `9px` stay clear and bend the photo inwards by `44px` (`_BentPhoto`). Raised tiles (`glassTile`) and a plum-tinted shadow (`glassShadow`).
  - *Performance:* all panes of a card share one `BackdropFilter` (`ShareCardLayer.panes`). Do not give every pane its own.
  - *No photo:* with the `None` backdrop or high contrast the glass gets a solid fill (`#232130` at 88%, crystal `#FAF7F2` at 95%), because there is nothing to frost.
- **Transparent Sticker & Liquid Glass Series:**
  The three run reports (`sticker_card_scenes.dart`) replace `story_06` to `story_08`. The drawing itself is the report. Type is Sora and Inter in sentence case, colours come from the palette above, and every value comes from the recorded steps. Heart rate and elevation are not measured, so they are never shown.
  - **Pace Wave** (was Aura Wave): the run as a soundwave. Four `3.8px` stems per split, one for each quarter, mirrored around the centre. Wider is faster. Coral, violet and plum mark fast, middle and slow.
  - **Split Dial** (was Sonic Dial): the splits around the compass dial of the run screen, clockwise from the top. Further out is faster, the fastest split is coral. Distance and time sit in the midnight disc.
  - **Full Stride** (was Minimal Stride): the exact distance in Sora ExtraBold, filled with the ribbon wave.
  - *Ink:* ivory on photos and dark backgrounds, midnight in daylight (`ReportInk`). The share sheet prints Pace Wave and Full Stride on warm ivory and Split Dial on midnight (`rhythm_card_scenes.dart`).
  - *Splits:* 1 km. Shorter runs use 100, 200 or 500 m, longer runs 2 or 5 km, so there are never more than 21.
  - *Shared file:* `renderSharePng` draws the report straight into a `1440px` wide PNG, independent of the phone's screen. Stickers are transparent. Cards fill the file with square corners, because apps that convert to JPEG turn transparent corners black.
  - *Retired Designs (Removed per user directive):* `story_09_glass_pods` (Bento capsule cluster), `story_10_biometric_hud` (Dual dark-indigo HUD pods), and `story_11_fluid_pebble` (Asymmetric pebble) have been completely removed from the product design plan in favor of the canonical Google Stitch daylight liquid glass system.
- **Photo Glass Dynamic Tint Series (`story_12` to `story_14`):**
  - Selecting `Photo Glass` reveals the Photo Glass options (`Classic Wave | Orbital Nexus | Topo Shard`) and the bottom **Horizontal Photo Carousel Strip** (`None`, `+ Add` custom photo upload, active photo thumbnail with `#FF765F` ring, and preset backdrops).
  - **Classic Wave** (`photo_glass_scenes.dart`): a large pane with cadence at seven moments of the run, joined to one glowing line with the fastest moment marked. The circles below are minutes (seconds on a run under six minutes). Four pills: average cadence, distance, pace and beat sync.
  - **Orbital Nexus** (`photo_glass_scenes.dart`): five tiles with dotted numbers, drawn as shapes and not a font. The mirrored lines next to the distance are the cadence from start to finish; the coral one is the fastest. Below: cadence, beat sync, pace and rhythm (how much cadence varied, on a scale from 0 to 20%).
  - For these two cards the code is the source of truth, not the HTML preview. Only measured values are shown: no calories, heart rate or hydration.
  - `story_14_pg_topo_shard` (`cf875846d06d41a3a0c188ccfabaecdf` Topo Shard): Strict **90-degree sharp architectural corners** (`borderRadius: 0` on the outer glass plate and inner metric tiles, zero chamfer/rounding) featuring a faceted topographic ridge graph and 3 crisp square-edge glass tiles (`DST 5.42`, `TIME 32:40`, `TEMPO 5:12`).
  - Uploading any photo via `+ Add` (or choosing a preset) samples its RGB palette on a 2D Canvas (`--pg-r`, `--pg-g`, `--pg-b`) and dynamically tints all three Photo Glass themes (`Classic Wave`, `Orbital Nexus`, `Topo Shard`) while preserving `#191923` Midnight and `#4A4658` Slate typography (`>= 4.5:1` contrast) and `prefers-reduced-transparency: reduce` fallback.

### 9. Launch Audio Device Recommendation Modal (`modal_launch_audio` • Stitch ID `d2a348197ade4542b9cb973d00d90655`)
- **Purpose:** On **every cold app launch**, this focused dialog advises runners to wear earphones or headphones so they always experience the full immersion of real-time adaptive soundscapes and step-synchronized audio feedback.
- **Trigger Lifecycle:**
  - Presented automatically on **every cold app launch** over the blurred Pre-Run Ignition canvas (`30%` Midnight scrim `bg-text-primary/30` + `6px` backdrop blur `backdrop-blur-[6px]`).
  - Dismissing via `"I'm Wearing Earphones"`, `"Maybe later"`, the top-right close button, or Android back gesture smoothly dismisses the modal in `180 ms` and records `has_seen_audio_recommendation` for analytics without suppressing future launch reminders.
  - Can also be re-opened anytime from Daylight Settings.
- **Card Anatomy & Layout Tokens:**
  - **Outer Container:** Floating dialog card with `max-w-[340px]`, `24px` corner radius (`rounded-3xl`), `95%` opacity Surface Card fill (`#FAF7F2/95`), crisp `1px` translucent white rim (`rgba(255, 255, 255, 0.90)`), and soft ambient elevation (`shadow-2xl`).
  - **Hero Illustration Header:** `176px` height (`h-44`) top banner framed by an inner warm recessed ivory background (`#EAE4DC`), showcasing a floating daylight studio render of minimalist over-ear headphones encircled by kinetic coral and violet acoustic soundwave ribbons (Stitch asset ID `0ec12181bbb946bc8244cae5770ef349`).
  - **Top-Right Dismiss Button:** `28px` circular floating blur pill (`w-7 h-7 rounded-full bg-black/20 hover:bg-black/35 backdrop-blur-md`) with centered `15px` white `close` icon.
  - **Title & Badge:** `18px` Sora semibold (`font-title-stacked-primary`, `#191923`, line-height `1.35`) headline reading `"Sounds best with earphones"`, flanked by a soft coral status badge `"Recommended"` (`bg-secondary-container/15 text-text-accent-deep`, `#B53D28`, `11px` font weight `600`).
  - **Instructional Microcopy:** `13px` Inter regular (`font-body-subtle`, `#4F4A60`, line-height `1.5`) reading: `"For a better experience, please use your earphones or headphones so you can clearly hear adaptive tempo soundscapes and stride feedback."`
  - **Action Controls Cluster:** Horizontal two-action thumb dock:
    - *Primary Action:* `"I'm Wearing Earphones"` (`flex-1`, `44px` touch target, solid Midnight `#191923` capsule pill with `#F5F0E8` Warm Ivory text, font weight `500`, active scale `0.98`).
    - *Secondary Action:* `"Maybe later"` (`px-3 py-2.5`, rounded-full text action in `#4F4A60` with subtle hover wash, active scale `0.98`).
- **Accessibility & Contrast:**
  - Headline contrast against card surface: `14.8:1` (WCAG AAA compliant).
  - Body text contrast against card surface: `5.1:1` (WCAG AA compliant).
  - Primary button contrast: `15.37:1` (WCAG AAA compliant).
  - Accessible name applied to close button (`aria-label="Close modal"`).
  - Fully dismissible via Android hardware back gesture and keyboard `Esc`.

### 10. Calibration Sheets, Daylight Settings & Bilingual EN/ID Rules
- **Run & Rhythm Target Sheet (`TargetCalibrationSheet` • Card 09 `c25be88e7a1a4943b480de5e31ba2c2a`):** Frosted daylight bottom sheet (`rounded-t-[28px]`, `#FAF7F2/92`) for configuring Target Pace (`4:00` to `7:00 /km`), Target Distance (`3.0 km`, `5.0 km`, `10.0 km`, `Custom`), Sync Integrity readout, and the **Adaptive Tempo Scaling** toggle.
- **Sensor Calibration Sheet (`SensorCalibrationSheet`):** Frosted bottom sheet exposing the user-adjustable **Stride Sensitivity (IMU)** slider and live step-impulse verification meter so runners can tune pocket vs armband sensitivity.
- **Daylight Settings Sheet (`DaylightSettingsSheet`):** Frosted bottom sheet housing **EN / ID Language Switcher** (`stradio_strings_en.dart` / `stradio_strings_id.dart`), **Runner Height (cm)** for stride-length distance/pace estimation, **PostHog Anonymous Telemetry** toggle (default `true`), and a shortcut to re-view the Earphone Recommendation dialog.
- **Full-Screen Share Studio (`ShareStudioScreen`):** Dedicated 9:16 canvas supporting `Transparent Sticker` and `Photo Glass` modes, pinch-to-resize & drag positioning, custom photo upload (`+ Add`), and custom 2-color backdrop gradients.
- **Bilingual EN / ID Copy Guardrail:** All button pills, headers, and status chips must support both English (`EN`) and Bahasa Indonesia (`ID`) without two-line wrapping or horizontal overflow on `360px` compact phones (`maxLines: 1`, `TextOverflow.ellipsis` / `FittedBox(fit: BoxFit.scaleDown)` where needed).

## Do's and Don'ts

| Do | Don't |
| :--- | :--- |
| **Do** maintain an open **Warm Ivory** (`#F5F0E8`) daylight canvas across at least 60% of every screen. | **Don't** revert to dark-mode backgrounds or pure `#FFFFFF` sterile white canvases. |
| **Do** cap **Optical Glassmorphism** (`BackdropFilter` + layered frosted gradient) at **1 to 2 focal elements per screen** (`R-10`). | **Don't** apply heavy frosted blur to every card, header, button, and background simultaneously. |
| **Do** layer directional sheen gradients and specular white rims over `BackdropFilter` so Photo Glass reads as real glass, not flat milky blur. | **Don't** bury background photos under flat `70%` to `80%` opaque white fills. |
| **Do** use natural sentence case (`Swipe to start`, `Hold to finish`, `Audition`) and medium weights (`400` to `600`). | **Don't** shout with `800 ExtraBold` all-caps strings or wide-tracked uppercase button labels. |
| **Do** anchor primary thumb actions in solid **Midnight** (`#191923`) pills with `#F5F0E8` text (`15.37:1` contrast). | **Don't** place low-contrast grey text over translucent glass without verifying `>= 4.5:1` WCAG AA contrast. |
| **Do** keep Active Run acoustic waves calm at baseline when idle and respect `prefers-reduced-transparency` with solid `#FAF7F2` fallbacks. | **Don't** oscillate high-amplitude waves when the runner is stationary. |

## Design Rationale Log (R-31)

- **Why Warm Ivory (`#F5F0E8`) + Recessed Stone (`#EAE4DC`)?** Pulls directly from STRADIO's official brand palette while achieving the calm, daylight hardware-instrument feel of the reference without harsh `#FFFFFF` glare.
- **Why native Flutter `BackdropFilter` + multi-layer optical glassmorphism instead of a live GLSL fragment shader?** Native `BackdropFilter` paired with 4-stop directional translucent gradients, crisp specular rims, and diagonal corner sheen renders consistently at 60fps across mid-range Android GPUs without shader compilation jank (`shaders/liquid_glass.frag` stays archived as a reference).
- **Why solid Midnight (`#191923`) for the bottom pill dock?** Anchors thumb-zone actions (`Swipe to start`, `Hold to finish`) and guarantees `15.37:1` contrast in outdoor sunlight.
- **Why Sora `500`/`600` + Inter `400`/`500` in sentence case?** Eliminates loud fitness-app shouting so the typography feels quiet, precise, and effortless to scan in under a second.
- **Why add editorial running imagery to Pre-Run Ignition and step-triggered waves to Active Run (Design Review Feedback from Mas Zay)?** The earlier ultra-clean layout risked looking too abstract at first glance, making first-time users unsure what category of app Stradio is. Pinning the striding runner cutout flush to the top of Pre-Run Ignition communicates "running" in under 0.5 seconds, while making the Active Run acoustic wave stay calm until an actual footstep triggers it gives immediate visual confirmation that the motion sensor is actively working.
- **Why a `256px` acoustic compass dial and `72px` Cadence Monolith on Active Run?** Elevates live SPM into an unmistakable focal monolith while the compass ring and step-triggered coral/violet ribbons communicate live sensor detection at a split-second glance.
- **Why a single `Hold to finish` (`1.5s`) Obsidian pill paired with compact header `Sound Pack` and `Pause` icons?** Keeps the bottom thumb zone completely pocket-safe (preventing accidental run stops) while still honoring `FR-4.2` zero-interruption mid-run sound pack switching and traffic-light pauses in the top-right header.
- **Why the Suspended Glass Deck with built-in `Audition` on Pre-Run Ignition?** Lets runners preview and switch across all 6 shipped sound packs (`BREAKBEAT FVNKY`, `LARI NGACIR`, `GBA_SAND_HOP`, `SQUID`, `SPONGE`, `RUBBER_BOUNCY`) right next to their `SPM TARGET` and `PACE SYNC` before swiping to start.
- **Why show the Earphone Recommendation modal on every app launch?** Ensures every runner remembers to connect earphones or headphones before starting a run so Stradio's core adaptive audio value is never missed over muffled phone speakers.

## Feel (follows Apple's design rules)

- **Touch:** everything that can be tapped is at least `44` high and gives way (`0.94`-`0.98`) the moment the finger lands. No ripples.
- **Text:** nothing below `11px`. Letter spacing follows the size: numbers `-3.5%`, headings `-1.5%`, small text `0`.
- **Glass:** panels higher than `300px` are thicker, so text stays readable over the dark runner photo (at least `4.5:1` for labels).
- **Movement:** springs without overshoot; a barely visible one (`0.8`) only for the glass lens and knob. A page closes into the button it came from. Past an end, things follow the finger less and less instead of stopping hard.
- **Less motion:** changes fade instead of moving.
- **Vibration:** light tick for a choice, "success" when a picture is saved, "error" when saving or sharing fails.
- **Words:** plain language, no uppercase labels, no technical terms. A control or status is only shown when it does or measures something.
