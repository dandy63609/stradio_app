import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/experiment_models.dart';
import 'models/sound_pack.dart';
import 'screens/stradio/pre_run_ignition_screen.dart';
import 'services/audio_engine_service.dart';
import 'services/error_reporter.dart';
import 'services/foreground_notification_service.dart';
import 'services/posthog_service.dart';
import 'services/preferences_service.dart';
import 'services/recording_repository.dart';
import 'services/recording_service.dart';
import 'theme/stradio_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The app must open even if the phone cannot read the saved settings.
  String? installId;
  try {
    await StradioPreferencesService.init().timeout(const Duration(seconds: 3));
    installId = await StradioPreferencesService.getOrCreateAnalyticsInstallId();
  } on Object catch (error) {
    debugPrint('Opening with default settings: $error');
  }

  final cachedApiKey = StradioPreferencesService.getPostHogApiKey()?.trim();
  final initialProfile = StradioPreferencesService.loadUserProfile();
  final labSettings = StradioPreferencesService.loadLabSettings();
  final postHogService = PostHogTelemetryService(
    apiKey: cachedApiKey == null || cachedApiKey.isEmpty ? null : cachedApiKey,
    installId: installId,
    enabled: initialProfile.analyticsEnabled,
  );
  StradioErrorReporter(
    postHogService,
    distinctId: labSettings.participantId,
  ).install();
  unawaited(
    postHogService.captureAppOpened(
      distinctId: labSettings.participantId,
      developerOverlayEnabled: initialProfile.developerModeEnabled,
    ),
  );

  runApp(
    StradioApp(
      postHogService: postHogService,
      initialUserProfile: initialProfile,
      initialSoundPackId: StradioPreferencesService.loadActiveSoundPackId(),
    ),
  );
}

/// Primary STRADIO application shell ("Stride + Audio: Movement becomes music").
///
/// Launches directly into Surface 1 ([PreRunIgnitionScreen]) with zero onboarding
/// or login friction (`docs/EXPERIENCE.md` & `docs/PRD-MVP.md` FR-5.1), using the
/// fixed Daylight Instrument Minimalism theme (`docs/DESIGN.md`).
class StradioApp extends StatelessWidget {
  const StradioApp({
    super.key,
    this.store,
    this.recordingService,
    this.postHogService,
    this.foregroundNotificationService,
    this.audioEngine,
    this.initialUserProfile,
    this.initialSoundPackId,
    this.showFirstLaunchModal,
    this.showIntro = true,
  });

  final RecordingStore? store;
  final RecordingService? recordingService;
  final PostHogTelemetryService? postHogService;
  final ForegroundNotificationService? foregroundNotificationService;
  final StradioAudioEngine? audioEngine;
  final StradioUserProfile? initialUserProfile;
  final SoundPackId? initialSoundPackId;
  final bool? showFirstLaunchModal;
  final bool showIntro;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stradio',
      debugShowCheckedModeBanner: false,
      theme: StradioTheme.daylightTheme,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
        ),
        // Larger system text is respected up to the size the screens can hold.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.4,
          child: child!,
        ),
      ),
      home: PreRunIgnitionScreen(
        store: store,
        recordingService: recordingService,
        postHogService: postHogService,
        foregroundService: foregroundNotificationService,
        audioEngine: audioEngine,
        initialProfile: initialUserProfile,
        initialSoundPackId: initialSoundPackId,
        showFirstLaunchModal: showFirstLaunchModal,
        showIntro: showIntro,
      ),
    );
  }
}
