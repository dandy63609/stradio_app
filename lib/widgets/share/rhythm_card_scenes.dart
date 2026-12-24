import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/stradio_theme.dart';
import 'share_card_canvas.dart';
import 'share_card_view.dart';
import 'share_template_models.dart';
import 'sticker_card_scenes.dart';

// The three run reports as finished cards for the Share Run Rhythm sheet: the
// drawings of `sticker_card_scenes.dart` on the app's runner photo. Two are
// printed in daylight (warm ivory), the dial at night (midnight).

const double rhythmCardWidth = 248;
const double rhythmCardHeight = 354;
const _margin = 18.0;

ShareCardScene rhythmCardScene(StickerTemplateId id) => _cards[id]!;

/// The same card with square corners, for the shared file. Apps that turn
/// pictures into JPEG would otherwise make the transparent corners black.
ShareCardScene rhythmCardFile(StickerTemplateId id) => _files[id]!;

final Map<StickerTemplateId, ShareCardScene> _cards = {
  for (final id in StickerTemplateId.values) id: _scene(id, StradioRadii.tray),
};
final Map<StickerTemplateId, ShareCardScene> _files = {
  for (final id in StickerTemplateId.values) id: _scene(id, 0),
};

ShareCardScene _scene(StickerTemplateId id, double radius) => ShareCardScene(
  width: rhythmCardWidth,
  height: rhythmCardHeight,
  bleed: 12,
  usesPhoto: true,
  layers: [ShareCardLayer(paint: (c, d) => _paintCard(c, d, id, radius))],
);

void _paintCard(
  ShareCardCanvas c,
  ShareCardData data,
  StickerTemplateId id,
  double radius,
) {
  final night = id == StickerTemplateId.sonicDial;
  final report = RunReport(
    id,
    data,
    night ? ReportInk.ivory : ReportInk.midnight,
  );
  const card = Rect.fromLTWH(0, 0, rhythmCardWidth, rhythmCardHeight);
  final shape = RRect.fromRectAndRadius(card, Radius.circular(radius));
  final canvas = c.canvas
    ..drawRRect(
      shape.shift(const Offset(0, 5)).deflate(3),
      Paint()
        ..color = const Color(0x3346509E)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    )
    ..save()
    ..clipRRect(shape);
  c.photo(card, night ? const Color(0xFF3A3854) : StradioColors.surfaceCard);
  if (!night) {
    // The runner stays a soft shadow, so ink stays readable on top of it.
    canvas.drawRect(
      card,
      Paint()..color = StradioColors.warmIvory.withValues(alpha: 0.80),
    );
  }

  final scale = math.min(
    (rhythmCardWidth - 2 * _margin) / reportWidth,
    (rhythmCardHeight - 2 * _margin) / report.height,
  );
  canvas
    ..translate(
      (rhythmCardWidth - reportWidth * scale) / 2,
      (rhythmCardHeight - report.height * scale) / 2,
    )
    ..scale(scale);
  report.paint(c);
  canvas.restore();
  if (radius > 0) {
    canvas.drawRRect(
      shape.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = night ? const Color(0x33F5F0E8) : StradioColors.borderSubtle,
    );
  }
}
