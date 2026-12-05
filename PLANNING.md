# STRADIO App — Refactor & MVP Implementation Plan

Dokumen ini merangkum rencana tindak lanjut (**follow-up refactor**) setelah migrasi awal Flutter dari repo eksperimen (`chore/migrate-app`), sekaligus peta jalan implementasi frontend sesuai spesifikasi di [`docs/PRD-MVP.md`](docs/PRD-MVP.md), [`docs/EXPERIENCE.md`](docs/EXPERIENCE.md), [`docs/DESIGN.md`](docs/DESIGN.md), dan mockup interaktif di [`docs/mockups/daylight-minimal-screens.html`](docs/mockups/daylight-minimal-screens.html).

> **Prinsip Eksekusi:** Setiap fase dikerjakan pada **PR terpisah** (bukan di PR migrasi awal) agar diff tetap bersih, mudah di-review, dan terverifikasi oleh CI (`flutter analyze` & `flutter test`).

---

## Status Saat Ini (PR #1 — `chore/migrate-app`)

- [x] Migrasi scaffold Flutter (`lib/`, `test/`, `android/`, `.github/`, `assets/images/`, `pubspec.yaml`, `analysis_options.yaml`) tanpa mengubah fitur/logic.
- [x] Gabung `.gitignore` dan pastikan 0 file sensitif (`.env`, `*.keystore`) ter-commit.
- [x] Registrasi `shaders/liquid_glass.frag` dan 13 file audio aktif (`.mp3` + `hoenn_island_loop.mp4`, hemat ~45 MB dari `.wav` & `.md`) di `pubspec.yaml`.
- [x] Update nama aset rilis APK di `.github/workflows/auto-release.yml` menjadi `stradio-*` + setup 5 GitHub Actions Secrets baru.
- [x] Verifikasi `flutter pub get`, `flutter analyze` (0 issues), dan `flutter test` (53/53 passed).

---

## Phase 1 — Housekeeping, Identitas Package & Privasi (UU PDP)

**Target Branch:** `chore/cleanup-and-privacy`

1. **Identitas Package & Android App ID**
   - [x] Rename package di `pubspec.yaml` dari `smartphone_step_detection_experiment` menjadi `stradio_app` dan perbarui seluruh `import 'package:...'` di `lib/` dan `test/`.
   - [x] Ubah `namespace` dan `applicationId` di `android/app/build.gradle.kts` dari `com.example.flutter_application_1` ke `com.stradio.app`, serta pindahkan `MainActivity.kt` ke `com/stradio/app/`.
2. **Penyatuan Sumber Algoritma (Single Source of Truth)**
   - [x] Pastikan `lib/algorithms/step_detector.dart` menjadi satu-satunya *source of truth* untuk algoritma **Adaptive Midpoint + Gravity (A1)**.
   - [x] Hapus folder duplikat `algorithm_reference/` serta hapus pengecualian `- algorithm_reference/**` di `analysis_options.yaml`.
3. **Kepatuhan UU PDP (UU No. 27/2022) untuk PostHog Analytics**
   - [x] Ubah default `analyticsEnabled` dari `true` (opt-out) menjadi **`false` (opt-in)** di `lib/models/experiment_models.dart` dan `lib/services/posthog_service.dart`.
   - [x] Matikan perekaman IP pada `PostHogEventRecord.toPostHogJson` dengan menambahkan `r'$ip': null` **dan** aktifkan *"Discard client IP data"* di PostHog Project Settings.
   - [x] Rapikan wiring toggle analytics agar konsisten memanggil `PostHogTelemetryService.setEnabled()` dan tetap dapat diakses user di Settings (serta tetap terjaga setelah `OnboardingScreen` lama dipangkas di Phase 3).
4. **Pemangkasan Kode Riset Lama**
   - [x] Hapus screen eksperimen lama yang tidak dipakai di MVP (`dashboard_screen.dart`, `setup_screen.dart`, `live_recording_screen.dart`, `results_screen.dart`, `export_screen.dart`, `sensor_labs_sheet.dart`, serta `StepDetectionApp`) beserta test terkait (`test/widget_test.dart`), sambil mengekstrak `StradioLabSettings` ke `lib/models/experiment_models.dart`.
5. **Kebersihan Aset Repo (Opsional — Ditunda ke Pasca Phase 2.3)**
   - [ ] Pindahkan `assets/audio/_raw_sources/` (~65 MB master `.wav`, tidak ter-bundle di APK) ke cloud storage tim setelah verifikasi *gapless loop* `.mp3`/`.ogg` di Phase 2.3 selesai.

---

## Phase 2 — Core Audio Engine & Background Pocket Mode

**Target Branch:** `feat/audio-engine`

1. **Arsitektur Audio 2 Layer (`docs/PRD-MVP.md` FR-3)**
   - [x] **Layer 1 (Background Loop):** Implementasi via `audioplayers` (`AudioplayersLoopBackend`, `PlayerMode.mediaPlayer`) dengan *gapless looping*, fade-in/fade-out 800 ms, dan hysteresis lockout (`>= 130 SPM` masuk Jogging Zone, `< 120 SPM` selama 3 detik keluar).
   - [x] **Layer 2 (Step SFX):** Implementasi via `audioplayers` (`AudioplayersSfxBackend`, `PlayerMode.lowLatency` — memakai native Android `SoundPool` di balik layar). *Catatan teknis:* menggantikan package `soundpool` (`2.4.1`) yang berstatus `discontinued` di pub.dev agar kompatibel penuh dengan AGP 8+ tanpa menurunkan kualitas/latensi audio.
2. **Orkestrasi 6 Sound Pack (`README.md` & `docs/PRD-MVP.md` FR-4)**
   - [x] `BREAKBEAT_FVNKY`: `Full_Fade_NoKick_BG.mp3` (>= 130 SPM) + `drums_1_step.mp3` per langkah.
   - [x] `LARI_NGACIR`: Dual-stem sinkron 140 BPM (`lari_ngacir_layer1_walk.mp3` + `lari_ngacir_layer2_jog.mp3` bar-aligned fade-in, Step SFX off).
   - [x] `GBA_SAND_HOP`: `hoenn_island_loop.mp4` dengan dynamic playback rate (`clamp(SPM / 132.5, 0.90, 1.18)`) + round-robin `gba_sand_01..03.mp3`.
   - [x] `SQUID` & `SPONGE`: Alternating left/right step SFX (`squid_1/2.MP3`, `sponge_1/2.mp3`).
   - [x] `RUBBER_BOUNCY`: `rubber_01.mp3` dengan micro-pitch alternation (1.00 / 1.03).
   - [x] Dukung **zero-interruption switching** (ganti pack saat lari tanpa reset step/timer) via `StradioAudioEngine.switchPack()` dan pemilih Sound Pack di `ActiveRunScreen`.
3. **Verifikasi Seamless Loop `LARI_NGACIR` di Perangkat Android *(Dipindahkan ke Phase 4)***
   - [ ] Uji apakah versi `.mp3` 320k sudah *gapless* tanpa klik di titik loop 72-bar saat uji HP Android fisik (Phase 4). Jika ditemukan jeda/padding MP3, convert dari `.wav` master di `assets/audio/_raw_sources/` ke `.ogg` (Vorbis/Opus).
4. **Pocket Mode (Foreground Service)**
   - [x] Hubungkan step detector + `StradioAudioEngine` ke `flutter_foreground_task` agar tetap sinkron (start, pause, resume, stop, dan tombol notifikasi `Stop run` + tampilan Sound Pack aktif).

---

## Phase 3 — Frontend Refactor ke Daylight Liquid Glass

**Target Branch:** `feat/ui-daylight-liquid-glass` (Phase 3A: Design System + P0 & P1; Phase 3B: 6 Template P2)  
**Referensi Utama:** [`docs/DESIGN.md`](docs/DESIGN.md), [`docs/EXPERIENCE.md`](docs/EXPERIENCE.md), [`docs/mockups/daylight-minimal-screens.html`](docs/mockups/daylight-minimal-screens.html)

### 3.1 Design System & Shader Foundation (`lib/theme/` & `lib/widgets/`)
- [x] Terapkan palet tetap **Daylight Instrument Minimalism**: Canvas `#F5F0E8` (*Warm Ivory*), Recessed `#EAE4DC`, Card `#FAF7F2`, Glass `rgba(250, 247, 242, 0.72)`, Solid Dock `#191923` (*Midnight*), Aksen `#FF765F` (*Sonic Coral*), `#B53D28` (*Deep Coral* AA), `#A995DB` (*Rhythm Violet*), `#46509E` (*Twilight Plum*).
- [x] Bundle 4 font statis resmi `Sora` (500/600) + `Inter` (400/500) di `assets/fonts/` dengan *tabular figures* (`tnum`).
- [x] Bangun widget reusable **`LiquidGlassLens`** menggunakan `FragmentProgram` + `shaders/liquid_glass.frag` (dengan fallback untuk *high contrast / reduced transparency* & *reduced motion*).
- [x] Pastikan seluruh *touch target* $\ge 48\ \text{dp}$ ($56\ \text{dp}$ untuk primary dock pill) dan pangkas 6 screen shell 5-tab lama (`onboarding`, `root_navigation_shell`, `home`, `library`, `activity`, `settings`) beserta `stradio-reference-1..3.png`.

### 3.2 Core MVP Surfaces (Mapping dari 12 Layar Mockup Stitch)
| Prioritas | Status | Layar Mockup (`daylight-minimal-screens.html`) | Fungsi di Flutter MVP |
| :--- | :---: | :--- | :--- |
| **P0 (Core)** | [x] | **Audio Device Recommendation** | Modal *first-launch* (`340px` Daylight Cream card + vektor headphone `CustomPainter`, persist `has_seen_audio_recommendation` di `SharedPreferences`). |
| **P0 (Core)** | [x] | **Pre-Run Ignition** | **Surface 1:** Zero-friction launch (<3 detik), 1 `LiquidGlassLens` tray 6 Sound Pack, solid Midnight pill `Swipe to start`, tombol Settings ringkas (UU PDP opt-in). |
| **P0 (Core)** | [x] | **Active Run Instrument** | **Surface 2:** Dual-tone header (`Stride / Rhythm`), Circular Acoustic Dial + `LiquidGlassLens` yang bereaksi <30 ms per langkah, 2 borderless metrics (`Steps`, `Cadence`), bottom dock `LiquidGlassLens` + `Hold 1.5s to end`. |
| **P0 (Core)** | [x] | **Cadence Summary** | **Surface 3:** Hero Glass Circle (SPM ring), 3 frosted metric pills (Distance, Duration, Pace), 3.5px cadence stems + filter Active/Walking, audio footer pill, `Export IG Story` & `Start new run`. |
| **P1 (Support)** | [x] | **Sensor Calibration** | Sheet kalibrasi & fallback jujur jika izin/stream akselerometer belum tersedia (`SensorCalibrationSheet`). |
| **P1 (Share)** | [x] | **Share Rhythm Modal / Studio** | Halaman penuh `ShareStudioScreen` dengan 2 mode (*Transparent Sticker* & *Photo Glass*), 1-tap `Save to Gallery` (`gal`), & `Share` (`share_plus`). |
| **P2 (Phase 3B)** | [x] | **Photo Glass (3x):** *Classic Wave*, *Orbital Nexus*, *Topo Shard* | Template overlay foto 9:16 (`image_picker` Galeri + Kamera + 3 preset ambient) + auto-tint RGB dinamis + *drag-to-reposition*. |
| **P2 (Phase 3B)** | [x] | **9:16 Story (3x):** *Aura Wave*, *Sonic Dial*, *Minimal Stride* | Template stiker transparan siap export PNG resolusi tinggi tanpa foto latar. |

---

## Phase 4 — Validasi Perangkat Fisik & Kesiapan Rilis

**Target Branch:** `chore/release-readiness`

### Phase 4A — Runtime Reliability & `flutter_soloud` Audio Engine
- [x] **Android 14+ Pocket Mode (`FR-2.1`):** Ganti `FOREGROUND_SERVICE_HEALTH` / `foregroundServiceType="health"` ke `FOREGROUND_SERVICE_MEDIA_PLAYBACK` / `mediaPlayback` di `AndroidManifest.xml` & `ForegroundNotificationService` agar bebas `SecurityException` tanpa dialog izin baru.
- [x] **Auto-Save & PostHog `run_completed` saat Selesai (`FR-6.1`):** Simpan ringkasan lari ke lokal (`store.save`), bersihkan cache sesi aktif, dan kirim `captureWorkoutAndBenchmarks` langsung saat `_finishRun()` mendarat di `PostRunSummaryScreen` (idempoten, tidak hilang jika user langsung export story / tekan Back).
- [x] **Cadence Decay & Fast Cadence (`run_metrics_calculator.dart` & `experiment_models.dart`):** Perbaiki `rollingCadenceSpm` (window 5 detik + deteksi diam >2 detik agar tidak tertahan ~12 detik saat berhenti/transisi run↔walk) dan turunkan `minimumStepIntervalMs` default dari `310 ms` ke `260 ms` (~230 SPM cap) sambil mempertahankan **Adaptive Midpoint + Gravity (`A1`)**.
- [x] **Migrasi Audio Engine ke `flutter_soloud` (`FR-3.1`, `FR-3.4`, `OQ-3`):** Ganti backend `audioplayers` ke `SoLoudLoopBackend` + `SoLoudSfxBackend` (C++ FFI single mixer), Voice Group sample-accurate sync untuk `LARI_NGACIR`, konversi `hoenn_island_loop.mp4` & master `.wav` `LARI_NGACIR` ke `.ogg` (Vorbis gapless), serta 800 ms smooth `fadeVolume` pada `pauseSession()` dan `stopSession()`.

### Phase 4B — UX Revision Handoff (`docs/UX-REVISION-HANDOFF.md`) & Docs Sync
- [x] **Pre-Run Ignition (Card 07 — Foto 2):** Top-bleed runner legs hero (`assets/design/Generate_cinematic_storyboard_grid_fbd8354d_2K.jpg_322851f9.jpg` dengan `BlendMode.multiply`, ~52–55% layar) + Orbital Cadence Dial + Suspended Curved Liquid Glass Deck (`Audition` EQ, `SPM TARGET`, `PACE SYNC`) duduk proporsional ~20px tepat di atas `"Swipe to start"`.
- [x] **Run & Rhythm Target (`TargetCalibrationSheet` — Foto 3):** Redesign 4 kartu (`Target Pace`, `Target Distance` 4 chip `3.0 / 5.0 / 10.0 km / Custom`, `Sync Integrity` bar, & toggle `Adaptive Tempo Scaling` terhubung ke `StradioPreferencesService` + `StradioAudioEngine`) + tombol `Set Run Target` & `Reset`.
- [x] **Active Run (Card 10 — Foto 4):** `Cadence Monolith`, concentric compass dial, step-triggered acoustic wave (`SonicRibbonPainter` idle datar -> lonjak saat melangkah + decay 850 ms), pil status tengah (`ACTIVE/IDLE`, tap-to-simulate hanya saat sensor unavailable/Dev Mode), frosted 3-metric bar (`Distance`, `Pace`, `Steps`), single `1.5s` `Hold to finish` Obsidian pill di bawah + 2 tombol ikon ringkas Sound Pack & Pause di header.
- [x] **Share Run Rhythm Modal (Card 12 — Foto 5):** Hapus baris `Quick Share`, pertahankan 2 pil (`Share Rhythm Card` & `Instagram story export 9:16`), dan rapikan proporsi carousel pada layar `360px`–`390px`.
- [x] **Photo Glass, Topo Shard 90° & Sonic Dial Fix (Cards 01–03 — Foto 1):** Upgrade `_FrostedSurface` & sub-tile ke transparent optical glassmorphism, set sudut **Topo Shard** tegas 90° (`BorderRadius.zero`), dan perkecil teks `'LOCKED CADENCE'` pada `Sonic Dial` agar tidak menimpa circle bar.
- [x] **Sinkronisasi `docs/PRD-MVP.md`:** Perbarui tabel *Implementation Deltas* (`flutter_soloud`, `mediaPlayback`, `minimumStepIntervalMs = 260 ms`, `FR-5.1` swipe-only, `FR-5.2–5.5` Card 07/10/11/12).

### Validasi Perangkat Fisik & Rilis
- [ ] Uji di HP Android fisik Android 14+ (tangan & saku celana, layar mati, TWS Bluetooth) untuk memverifikasi Pocket Mode `mediaPlayback`, latensi deteksi <30 ms, latensi audio `flutter_soloud` <50 ms, 0 drift `LARI_NGACIR` `.ogg` 72-bar, dan 0 *false steps* saat diam.
- [ ] Pindahkan `assets/audio/_raw_sources/` (~65 MB master `.wav`, tidak ter-bundle di APK) ke cloud storage tim setelah uji HP fisik `.ogg` terverifikasi.
- [ ] Uji `gal` (`Save to Gallery`) di HP Android fisik *(catatan: `image_picker` Galeri/Kamera sudah terverifikasi berjalan; shader GPU `shaders/liquid_glass.frag` saat ini N/A karena seluruh permukaan kaca memakai `BackdropFilter` native Flutter)*.
- [x] Uji alur CI/CD rilis otomatis dengan tag `v*` di `.github/workflows/auto-release.yml` dan verifikasi ukuran APK split-ABI (`stradio-v*-arm64-v8a.apk` & `armeabi-v7a.apk`).
- [ ] Siapkan dokumen **Privacy Policy** dan pengisian **Google Play Data Safety** (jika dipublikasikan ke Play Store).

---

## Phase 5 — Visual Polish: Artsy ICM Pre-Run & Transparent Glassmorphism Modals

> **Catatan:** Algoritma step detection (`A1`), metrics calculator, dan audio engine (`flutter_soloud`) tidak diubah sama sekali.

- [x] **Pre-Run Ignition (`PreRunIgnitionScreen`):** Background full-bleed `assets/images/runner_bw_artsy_icm.jpg`, pil gelap `100 HZ IMU • STRIDE AUDIO`, dan deck kaca 2-kolom Bento (`Sound` + `Cadence`) yang membungkus tombol Smoked Obsidian glassmorphism `Swipe to start` (tanpa mengubah header `Stradio` / Settings / Run Target maupun gaya tombol `Swipe to start`).
- [x] **Earphones Recommendation Modal (`EarphonesRecommendationModal`):** Ubah kartu modal menjadi *transparent glassmorphism* (`BackdropFilter` + gradien putih transparan + border putih crisp + badge `Recommended` di atas judul).
- [x] **Target, Sensor & Settings Sheets (`TargetCalibrationSheet`, `SensorCalibrationSheet`, `DaylightSettingsSheet`):** Ubah seluruh sheet menjadi *transparent glassmorphism* ringan (`sigma: 12`) dan perbarui bar `Sync Integrity` menjadi gradien `Twilight Plum -> Rhythm Violet -> Sonic Coral`.

### Bagian Kedua — Photo Glass Editorial & ICM Runner Backdrop
- [x] **Photo Glass — `Classic Wave` & `Orbital Nexus` (`lib/widgets/share/photo_glass_cards.dart`):** Upgrade `_FrostedSurface` dengan mode *clear optical glassmorphism* (`clearOptical: true`) sehingga background foto terlihat lebih jernih dan teks putih editorial terbaca kontras; perbarui layout `Classic Wave` (header Stradio + pil `GROOVE LOCK`, split `SPM` / `Average Stride Rhythm`, 15 batang cadence + `WARMUP / LOCK ZONE / FINISH`, metrik 3 kolom borderless, footer pil gelap + wave crest) dan `Orbital Nexus` (lingkaran resonansi dengan arc gradien & wave bawah + kapsul metrik 3 kolom terpisah + watermark `stradio.app`). Template `Topo Shard` tetap dipertahankan tanpa perubahan.
- [x] **Share Studio ICM Runner & Forest Trail Backdrop (`lib/screens/stradio/share_studio_screen.dart` & `share_template_models.dart`):** Ekstrak foto asli *Alpine Pine Trail Runner* dari `docs/mockups/daylight-minimal-screens.html` ke `assets/images/forest_trail_backdrop.jpg` sebagai preset background **default** pertama tepat di sebelah kanan tombol `Add`, diikuti `assets/images/runner_bw_artsy_icm.jpg`.
- [x] **Refinement Glassmorphism Cermin + Orbital Nexus & Classic Wave (`photo_glass_cards.dart`):** Ganti *smoked tint* abu-abu gelap pada `clearOptical` dengan kilau *specular* putih cerah + `tint` latar belakang agar tampak seperti kaca optik/cermin, lebarkan radius arc `Orbital Nexus` (`0.455`) dan turunkan gelombang bawah agar tidak memotong pil `Harmonic Lock`, serta perbaiki warna & posisi batang cadence `Classic Wave`.
- [x] **Optimasi GPU Sheet Glassmorphism (`DaylightSettingsSheet`, `TargetCalibrationSheet`, `SensorCalibrationSheet`):** Turunkan radius `BackdropFilter` dari `sigma: 12` menjadi `sigma: 7` dan bungkus konten scrollable sheet dengan `RepaintBoundary` agar transisi buka/tutup dan interaksi tombol/slider lebih ringan pada GPU entry-level (Samsung Galaxy A12).

---

## Post-MVP / Polish Backlog

- [x] **v0.1.1 Post-Device-Test Refinements (`af5d586`):**
  - **Home (`PreRunIgnitionScreen`):** Open Radar + Full-Width Sonic Ribbons (`100 Hz IMU`), Unified Glass Timbre Capsule dengan fitur **Audio Preview 10 detik + Progress Line Bar** & daftar 6 Sound Pack *expandable* (label kategori seragam `Runner Groove`, `16-Bit Nostalgia`, `Meme Pack` + sub-kredit `by DDHANNi`), serta tombol `"Swipe to start"` bergaya *Smoked Obsidian Glassmorphism* yang dikunci menjadi *swipe-only*.
  - **Mockup 08 & Mockup 09:** Ilustrasi vektor 3D *Alabaster Over-Ear Headphones* + bokeh cahaya jendela pada `EarphonesRecommendationModal`, serta 4 kartu parameter interaktif (*Stride Sensitivity IMU*, *Audio Sync Latency* 3 pil, *Cadence Lock Window*, *Adaptive Spatial EQ*) pada `SensorCalibrationSheet`.
  - **Notification & Settings:** Teks notifikasi konsumen bersih (`Steps: <n> · mm:ss` tanpa `/ 100` dan `Adaptive midpoint`), default PostHog Anonymous Telemetry `true`, penghapusan teks `"UU PDP"`, dan animasi transisi warna taktil pada tombol aksi Settings.
  - **Active Run & Export System:** Top Brand Bar (`Logo + Stradio`) di atas sub-header `Stride / Rhythm`, animasi gelombang kontinu 60fps multi-harmonik, pemisahan waveform & *Radial Frosted Halo Pillow* pada `Orbital Nexus`, penambahan preset background `Photo Glass` menjadi 9 pilihan (`None` + 8 preset), watermark promosi `STRADIO`, dan caption otomatis saat share.
- [x] **Revamp Layout 6 Story Cards (`Photo Glass` & `Transparent Sticker`) & Post-Run Summary (Mockup 11):** Penyelarasan visual *Classic Wave*, *Orbital Nexus*, dan *Balanced Architectural Topo Shard* (Photo Glass), *Aura Wave* (dengan `assets/design/ribbon_tight_corner.png`), *Sonic Dial*, dan *Minimal Stride* (*Smoked Obsidian Glassmorphism*), serta perombakan `PostRunSummaryScreen` sesuai Mockup 11 (2 kartu Bento `TEMPO` & `96px Harmonic Refraction Orb` + label `"Export Story"` tanpa `"IG"`).
- [x] **v0.1.2 Performance (100+ Step Lag/ANR) & Speaker-Vibration Step Calibration Fix:**
  - **Anti-ANR & O(1) Background Checkpointing:** Menghapus serialisasi penuh JSON sinkron per 100 sampel di UI thread; Consumer Mode memakai checkpoint ringkas `<2 KB` tiap 10 detik + *single-flight lock* & *ring buffer* kesehatan sensor 300 sampel (raw sample hanya disimpan di Developer Mode via `compute(...)` isolate), detektor live tunggal `A1` (`retainSamples: false` di `RecordingService`), `RepaintBoundary` pada `SonicRibbonPainter`, dan cache volume pada `AudioplayersSfxBackend`.
  - **Step Detection Hysteresis & Calibration Wiring:** Mempertahankan *Adaptive Midpoint + Gravitation* (`A1`) dengan `smoothingSamples: 7` (70 ms), `minimumStepIntervalMs: 310`, `minWindowSpreadMps2: 2.2`, serta margin *hysteresis* puncak/lembah (`minPeakProminenceMps2: 0.45`) untuk meredam getaran bass speaker HP; menghubungkan slider `Stride Sensitivity (IMU)` pada `SensorCalibrationSheet` ke `StradioPreferencesService` dan `StepDetector`.
- [x] **Pre-Run Ignition (Home — Mockup 07) Alignment & Target Calibration (Eval 1 & Eval 2):**
  - **Kompas Sinkron + Waveform Infinity:** Menyelaraskan koordinat cincin kompas, elips orbit, label derajat (`0°/N`, `90°`, `180°/S`, `270°`), titik resonansi coral, dan lensa fokus kaca pada satu `outerR`, serta memastikan siklus animasi `SonicRibbonPainter` mulus tanpa sambungan (*seamless infinity*).
  - **Sound Pack Overlay (Bottom-to-Top) & Full-Edge Glassmorphism Modals:** Memposisikan kapsul Sound Pack sebagai overlay dengan animasi ekspansi dari bawah ke atas (`AnimatedSize`) sehingga kompas/waveform dan 2 kurva ambient bawah tetap diam tidak terdorong saat daftar lagu dibuka; menjadikan `TargetCalibrationSheet` (lengkap dengan kartu **Sync Integrity** + tombol **`Lock Optimal Pace`**) & `DaylightSettingsSheet` *full left/right/bottom frosted glassmorphism*; serta menampilkan foto asli Mockup 08 pada `EarphonesRecommendationModal` setiap kali aplikasi dibuka.
- [x] **Active Run Screen (Mockup 10) Alignment & Eval 2 Audio/ANR/Pace Fixes:**
  - **Glassmorphism Dial + 7-Bar Equalizer & 0% Stop Ring:** Menghapus waveform dari dalam dial lingkaran, menambahkan efek *backdrop-blur glassmorphism* di bola tengah (`<spm>` / `SPM`) + kilau specular atas, cincin orbit putus-putus + titik coral mengorbit, marker `KICK / BASS / SYNC / STEM`, 7 batang equalizer, serta menyetel indikator `hold_to_end_run_button` mulai persis di **0%** saat istirahat.
  - **Live Rolling Pace + Bebas Duplikasi & Progres Target:** Mengganti ikon sensor kanan atas dengan pil progres jarak target (`<pct>% · <target> km`), mengganti metrik duplikat menjadi **`Pace` (`/km`)** berbasis *live rolling cadence* + stride adaptif (`~10:00–11:00 /km` saat jalan normal tanpa terdistorsi jeda diam), dan menampilkan **`mm:ss · X.XX km`** di bawah metrik.
  - **Audio Continuity & Anti-ANR Pipeline:** Mengatasi suara hilang setelah 1 detik dan lag >100 langkah melalui pool 2-voice `SoundPoolPlayer` (`stop() + resume()`), penonaktifan `positionUpdater` agar tidak memicu callback frame `getCurrentPosition` 60fps, `AndroidAudioFocus.none`, shared `StradioAudioEngine` dari Home, `includeLinearStream: _isDeveloperMode`, throttle sensor `~100 Hz`, scan O(1) `rollingCadenceSpm`, dan bottom sheet `Sound Pack` & `Sensor Calibration` *full left/right/bottom frosted glassmorphism*.
- [x] **Post-Run Summary (Mockup 11) Bold Luminous Harmonic Refraction Orb & Bottom Ribbons Polish:** Mencerahkan gradien di dalam bola *Harmonic Refraction* (`#FFD6CB → #F2C6DC → #D2C2F5 → #A995DB`) + menebalkan border putih `3.5px` agar teks hitam `SYNC / <pct>% / Groove` terbaca tajam dan rapi di dalam `ClipOval`, serta menambahkan 2 pita lengkung oranye & biru di bagian bawah.
- [x] **Mockup 12 (`ShareRunRhythmSheet`) Full-Edge Glassmorphism & Centered Carousel:** Menjadikan modal penuh kiri, kanan, dan bawah dengan `BackdropFilter` *frosted glassmorphism*, merapikan posisi tengah ketiga kartu (*Aura Wave*, *Sonic Dial*, *Minimal Stride*) dengan `padEnds: true` dan jarak atas-bawah simetris, serta mempertahankan 3 tombol `QUICK SHARE` (`Save`, `Copy Text`, `Messages`) + `Share Rhythm Card` & `Story export 9:16`.
- [x] **Share Studio (`ShareStudioScreen`) Full-Screen Glassmorphism, Vertical Alignment Sync & True Transparent Export:** Merombak *Transparent Sticker* & *Photo Glass* menjadi stage **full-screen edge-to-edge** di belakang kontrol melayang *dark smoked glassmorphism* (`BackdropFilter`), dukungan **drag-to-reposition + pinch-to-resize** (+ double-tap reset), ekspor PNG *true alpha transparency* (pola kotak transparansi di luar `RepaintBoundary` pada *Transparent Sticker* maupun opsi `None`), menyamakan posisi vertikal kartu antara `None` dan preset backdrop (`fromLTRB(20, 96, 20, 152)`), strip background ringkas, serta *Custom 2-Color Gradient Picker* & batang oranye/ungu adaptif.
- [ ] **Direct Share Intent ke Instagram Stories** *(dibatalkan / tidak diprioritaskan sesuai evaluasi desain)*: flow share menggunakan `ShareRunRhythmSheet` + `SharePlus` OS share sheet & `ShareStudioScreen` 9:16.
- [x] **Cleanup & Wiring `lib/l10n/` (EN / ID):** Pangkas string lama `v0.2.0` yang sudah tidak terpakai di `stradio_strings*.dart` dan hubungkan seluruh copy UI Daylight 3-Surface + `ShareStudioScreen` ke `StradioStrings` agar toggle bahasa EN/ID di Settings menerjemahkan seluruh aplikasi secara konsisten.
