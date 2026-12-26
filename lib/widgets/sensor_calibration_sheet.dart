import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../evaluation/run_metrics_calculator.dart';
import '../l10n/stradio_strings.dart';
import '../services/preferences_service.dart';
import '../theme/stradio_theme.dart';
import 'glass_surface.dart';
import 'motion/bending_slider.dart';
import 'motion/motion.dart';

/// Honest state of the 100 Hz smartphone accelerometer pipeline.
enum SensorPipelineState { ready, calibrating, active, unavailable }

/// Shows whether the motion sensor works, and how strongly a step has to be
/// felt before it counts. Offers a test step when there is no sensor.
class SensorCalibrationSheet extends StatefulWidget {
  const SensorCalibrationSheet({
    super.key,
    required this.state,
    this.healthReport,
    this.errorMessage,
    this.onRetrySensor,
    this.onSimulateStride,
    this.initialSensitivity,
    this.onApplyCalibration,
    this.language = AppLanguage.en,
  });

  final SensorPipelineState state;
  final SensorHealthReport? healthReport;
  final String? errorMessage;
  final VoidCallback? onRetrySensor;
  final VoidCallback? onSimulateStride;
  final double? initialSensitivity;
  final ValueChanged<double>? onApplyCalibration;
  final AppLanguage language;

  static Future<void> show(
    BuildContext context, {
    required SensorPipelineState state,
    SensorHealthReport? healthReport,
    String? errorMessage,
    VoidCallback? onRetrySensor,
    VoidCallback? onSimulateStride,
    double? initialSensitivity,
    ValueChanged<double>? onApplyCalibration,
    AppLanguage language = AppLanguage.en,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      sheetAnimationStyle: StradioMotion.sheet,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: double.infinity),
      builder: (_) => SensorCalibrationSheet(
        state: state,
        healthReport: healthReport,
        errorMessage: errorMessage,
        onRetrySensor: onRetrySensor,
        onSimulateStride: onSimulateStride,
        initialSensitivity: initialSensitivity,
        onApplyCalibration: onApplyCalibration,
        language: language,
      ),
    );
  }

  @override
  State<SensorCalibrationSheet> createState() => _SensorCalibrationSheetState();
}

class _SensorCalibrationSheetState extends State<SensorCalibrationSheet> {
  static const double _defaultSensitivity = 1.68;

  late double _strideSensitivity;

  @override
  void initState() {
    super.initState();
    _strideSensitivity = (widget.initialSensitivity ?? _defaultSensitivity)
        .clamp(0.8, 2.4);
  }

  void _resetDefaults() {
    HapticFeedback.selectionClick();
    setState(() => _strideSensitivity = _defaultSensitivity);
  }

  @override
  Widget build(BuildContext context) {
    final s = StradioStrings.of(widget.language);
    final isUnavailable = widget.state == SensorPipelineState.unavailable;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return GlassSurface(
      key: const Key('sensor_calibration_sheet'),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomPadding),
      child: RepaintBoundary(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: StradioColors.borderSubtle,
                    borderRadius: BorderRadius.circular(StradioRadii.full),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.sensorCalibrationTitle,
                          style: StradioTypography.headingSmall(),
                        ),
                        const SizedBox(height: 3),
                        // What the sensor really does right now.
                        Text(
                          switch (widget.state) {
                            SensorPipelineState.active => s.sensorActiveTitle,
                            SensorPipelineState.ready => s.sensorReadyTitle,
                            SensorPipelineState.calibrating =>
                              s.sensorCalibratingTitle,
                            SensorPipelineState.unavailable =>
                              s.sensorUnavailableTitle,
                          },
                          style: StradioTypography.metricLabel(
                            color: isUnavailable
                                ? StradioColors.textAccentDeep
                                : StradioColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('sensor_calibration_close_button'),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: s.closeLabel,
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Honest hardware unavailable banner & fallback actions if accelerometer stream failed
              if (isUnavailable) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: StradioColors.glowCoralSoft,
                    borderRadius: BorderRadius.circular(StradioRadii.lg),
                    border: Border.all(
                      color: StradioColors.sonicCoral.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.errorMessage ?? s.sensorUnavailableBody,
                        style: StradioTypography.body(
                          fontSize: 12,
                          color: StradioColors.textPrimary,
                        ),
                      ),
                      if (widget.onSimulateStride != null) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            key: const Key(
                              'sensor_sheet_simulate_stride_button',
                            ),
                            onPressed: () {
                              widget.onSimulateStride?.call();
                              Navigator.of(context).pop();
                            },
                            icon: const Icon(
                              Icons.directions_run_rounded,
                              size: 17,
                            ),
                            label: Text(s.simulateStrideAction),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              _ParameterCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.speed_rounded,
                              size: 16,
                              color: StradioColors.textAccentDeep,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              s.strideSensitivityLabel,
                              style: StradioTypography.pillBadge(),
                            ),
                          ],
                        ),
                      ],
                    ),
                    BendingSlider(
                      key: const Key('sensor_sensitivity_slider'),
                      value: _strideSensitivity,
                      min: 0.80,
                      max: 2.40,
                      divisions: 40,
                      tickEvery: 0.2,
                      sweetSpot: _defaultSensitivity,
                      color: StradioColors.sonicCoral,
                      format: (v) => '${v.toStringAsFixed(2)}x',
                      onChanged: (v) => setState(() => _strideSensitivity = v),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.sensitivityLowLabel,
                          style: StradioTypography.metricLabel(),
                        ),
                        Text(
                          s.sensitivityHighLabel,
                          style: StradioTypography.metricLabel(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.sensitivityHint,
                      style: StradioTypography.metricLabel(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Footer Buttons: Apply & Calibrate + Reset
              Row(
                children: [
                  Expanded(
                    child: PressScale(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton(
                          key: const Key('sensor_apply_calibrate_button'),
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            unawaited(
                              StradioPreferencesService.saveStrideSensitivity(
                                _strideSensitivity,
                              ),
                            );
                            widget.onApplyCalibration?.call(_strideSensitivity);
                            Navigator.of(context).pop();
                            widget.onRetrySensor?.call();
                          },
                          child: Text(s.applyAndCalibrateAction),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  PressScale(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        key: const Key('sensor_reset_button'),
                        onPressed: _resetDefaults,
                        child: Text(s.resetAction),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParameterCard extends StatelessWidget {
  const _ParameterCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GlassSurface.inset(
      borderRadius: BorderRadius.circular(StradioRadii.lg),
      padding: const EdgeInsets.all(14),
      child: child,
    );
  }
}
