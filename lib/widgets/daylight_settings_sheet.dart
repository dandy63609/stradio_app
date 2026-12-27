import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/stradio_strings.dart';
import '../models/experiment_models.dart';
import '../services/preferences_service.dart';
import '../theme/stradio_theme.dart';
import 'glass_surface.dart';
import 'motion/glass_lens.dart';
import 'motion/motion.dart';

/// Compact Daylight Settings Sheet reachable from Surface 1 top-right icon.
///
/// Includes anonymous PostHog telemetry toggle (default true), earphone guide re-access,
/// height stride calibration, language toggle, and workout history clearing
/// with tactile animated press feedback on action buttons.
class DaylightSettingsSheet extends StatefulWidget {
  const DaylightSettingsSheet({
    super.key,
    required this.profile,
    required this.onUpdateProfile,
    required this.onShowEarphoneGuide,
    required this.onClearHistory,
  });

  final StradioUserProfile profile;
  final ValueChanged<StradioUserProfile> onUpdateProfile;
  final VoidCallback onShowEarphoneGuide;
  final Future<void> Function() onClearHistory;

  static Future<void> show(
    BuildContext context, {
    required StradioUserProfile profile,
    required ValueChanged<StradioUserProfile> onUpdateProfile,
    required VoidCallback onShowEarphoneGuide,
    required Future<void> Function() onClearHistory,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      sheetAnimationStyle: StradioMotion.sheet,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: double.infinity),
      builder: (_) => DaylightSettingsSheet(
        profile: profile,
        onUpdateProfile: onUpdateProfile,
        onShowEarphoneGuide: onShowEarphoneGuide,
        onClearHistory: onClearHistory,
      ),
    );
  }

  @override
  State<DaylightSettingsSheet> createState() => _DaylightSettingsSheetState();
}

class _DaylightSettingsSheetState extends State<DaylightSettingsSheet> {
  late StradioUserProfile _profile;
  late TextEditingController _heightController;
  String? _heightError;
  bool _clearing = false;
  bool _hasOwnStride = false;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    final own = StradioPreferencesService.loadStrideCalibration();
    _hasOwnStride = own.walk != null || own.run != null;
    _heightController = TextEditingController(
      text: _profile.validHeightCm?.round().toString() ?? '',
    );
  }

  @override
  void dispose() {
    _heightController.dispose();
    super.dispose();
  }

  void _commitProfile(StradioUserProfile next) {
    setState(() => _profile = next);
    widget.onUpdateProfile(next);
  }

  void _saveHeight() {
    final s = StradioStrings.of(_profile.language);
    final raw = _heightController.text.trim();
    if (raw.isEmpty) {
      setState(() => _heightError = null);
      _commitProfile(_profile.copyWith(clearHeight: true));
      return;
    }
    final parsed = double.tryParse(raw);
    if (parsed == null ||
        parsed < StradioUserProfile.minHeightCm ||
        parsed > StradioUserProfile.maxHeightCm) {
      setState(() => _heightError = s.heightErrorRange);
      return;
    }
    setState(() {
      _heightError = null;
      _hasOwnStride = false;
    });
    unawaited(
      StradioPreferencesService.saveStrideCalibration(StrideCalibration.none),
    );
    _commitProfile(_profile.copyWith(heightCm: parsed));
  }

  /// A new height counts without pressing Save, which is easy to miss.
  void _leaveHeight() {
    FocusManager.instance.primaryFocus?.unfocus();
    final saved = _profile.validHeightCm?.round().toString() ?? '';
    if (_heightController.text.trim() != saved) _saveHeight();
  }

  Future<void> _confirmAndClearHistory() async {
    final s = StradioStrings.of(_profile.language);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: StradioColors.surfaceCard,
        title: Text(
          s.clearHistoryDialogTitle,
          style: StradioTypography.headingSmall(),
        ),
        content: Text(
          s.clearHistoryDialogBody,
          style: StradioTypography.body(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.cancelAction),
          ),
          FilledButton(
            key: const Key('confirm_clear_history_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: StradioColors.textAccentDeep,
            ),
            child: Text(s.clearAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _clearing = true);
    try {
      await widget.onClearHistory();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.historyClearedMessage)));
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StradioStrings.of(_profile.language);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return GlassSurface(
      backdrop: GlassBackdrop.runnerPhoto,
      key: const Key('daylight_settings_sheet'),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + bottomPadding + bottomInset,
      ),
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.settingsTitle,
                      style: StradioTypography.headingSmall(fontSize: 20),
                    ),
                  ),
                  IconButton(
                    key: const Key('settings_sheet_close_button'),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: s.closeLabel,
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 1. Anonymous Telemetry Toggle (Default ON)
              GlassSurface.inset(
                borderRadius: BorderRadius.circular(StradioRadii.lg),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.analyticsOptInTitle,
                            style: StradioTypography.pillBadge(),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.analyticsOptInSubtitle,
                            style: StradioTypography.metricLabel(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GlassSwitch(
                      key: const Key('settings_analytics_optin_switch'),
                      value: _profile.analyticsEnabled,
                      label: s.analyticsOptInTitle,
                      onWord: s.switchOnWord,
                      offWord: s.switchOffWord,
                      onChanged: (enabled) => _commitProfile(
                        _profile.copyWith(analyticsEnabled: enabled),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. Language Switcher (EN / ID)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.languageLabel,
                      style: StradioTypography.pillBadge(),
                    ),
                  ),
                  Container(
                    key: const Key('settings_language_segmented'),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: StradioColors.surfaceRecessed,
                      borderRadius: BorderRadius.circular(StradioRadii.full),
                      border: Border.all(color: StradioColors.borderSubtle),
                    ),
                    child: GlassLensRow(
                      dark: false,
                      selected: _profile.language == AppLanguage.en ? 0 : 1,
                      children: [
                        for (final language in const [
                          AppLanguage.en,
                          AppLanguage.id,
                        ])
                          GlassLensChoice(
                            label: language == AppLanguage.en ? 'EN' : 'ID',
                            selected: _profile.language == language,
                            height: 40,
                            padding: 20,
                            idleColor: StradioColors.textPrimary,
                            onTap: () => _commitProfile(
                              _profile.copyWith(language: language),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3. Optional Height Calibration (cm)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('settings_height_field'),
                      controller: _heightController,
                      keyboardType: TextInputType.number,
                      // The number keyboard of an iPhone has no key to close it.
                      onTapOutside: (_) => _leaveHeight(),
                      onSubmitted: (_) => _leaveHeight(),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: InputDecoration(
                        labelText: s.heightFieldLabel,
                        hintText: '170',
                        errorText: _heightError,
                        errorMaxLines: 2,
                        helperText: _hasOwnStride ? s.ownStrideNote : null,
                        helperMaxLines: 2,
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.56),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(StradioRadii.md),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  PressScale(
                    child: SizedBox(
                      height: 54,
                      child: OutlinedButton(
                        key: const Key('settings_save_height_button'),
                        onPressed: _saveHeight,
                        child: Text(s.saveLabel),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 4. Re-open First-Launch Earphone Recommendation (with tactile color transition)
              _AnimatedActionButton(
                buttonKey: const Key('settings_earphone_guide_button'),
                icon: Icons.headphones_rounded,
                label: s.earphoneGuideAction,
                baseColor: Colors.white.withValues(alpha: 0.56),
                pressedColor: StradioColors.glowVioletSoft,
                foregroundColor: StradioColors.textPrimary,
                pressedForegroundColor: StradioColors.twilightPlum,
                pressedBorderColor: StradioColors.twilightPlum,
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onShowEarphoneGuide();
                },
              ),
              const SizedBox(height: 10),

              // 5. Clear Local Workout History (with tactile coral color transition)
              _AnimatedActionButton(
                buttonKey: const Key('settings_clear_history_button'),
                icon: Icons.delete_outline_rounded,
                label: s.clearHistoryAction,
                baseColor: Colors.white.withValues(alpha: 0.56),
                pressedColor: StradioColors.glowCoralSoft,
                foregroundColor: StradioColors.textAccentDeep,
                pressedForegroundColor: StradioColors.textAccentDeep,
                pressedBorderColor: StradioColors.sonicCoral,
                onTap: _clearing ? null : _confirmAndClearHistory,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedActionButton extends StatefulWidget {
  const _AnimatedActionButton({
    required this.buttonKey,
    required this.icon,
    required this.label,
    required this.baseColor,
    required this.pressedColor,
    required this.foregroundColor,
    required this.pressedForegroundColor,
    required this.pressedBorderColor,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final String label;
  final Color baseColor;
  final Color pressedColor;
  final Color foregroundColor;
  final Color pressedForegroundColor;
  final Color pressedBorderColor;
  final VoidCallback? onTap;

  @override
  State<_AnimatedActionButton> createState() => _AnimatedActionButtonState();
}

class _AnimatedActionButtonState extends State<_AnimatedActionButton> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed == value) return;
    setState(() => _isPressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final activeFg = _isPressed
        ? widget.pressedForegroundColor
        : widget.foregroundColor;

    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        key: widget.buttonKey,
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: widget.onTap == null
            ? null
            : (_) {
                HapticFeedback.selectionClick();
                _setPressed(false);
                widget.onTap?.call();
              },
        child: AnimatedScale(
          scale: _isPressed ? 0.985 : 1.0,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: _isPressed ? widget.pressedColor : widget.baseColor,
              borderRadius: BorderRadius.circular(StradioRadii.full),
              border: Border.all(
                color: _isPressed
                    ? widget.pressedBorderColor
                    : StradioColors.borderSubtle,
                width: _isPressed ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(widget.icon, size: 18, color: activeFg),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: StradioTypography.buttonLabel(color: activeFg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
