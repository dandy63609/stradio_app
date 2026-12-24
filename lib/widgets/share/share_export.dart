import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'share_card_canvas.dart';
import 'share_card_view.dart';

/// Width in pixels of a shared run report. Wider than the 1080 pixels most apps
/// show, so small text stays sharp after they resize the file.
const int shareExportWidth = 1440;

/// Draws a run report straight into a PNG.
///
/// This does not copy the screen, so the file has the same size and sharpness
/// on every phone. Only for scenes without glass: that needs the photo behind
/// it, and is captured from the screen instead.
///
/// [margin] is the room around the scene, in scene units.
Future<Uint8List> renderSharePng(
  ShareCardScene scene,
  ShareCardData data, {
  double margin = 0,
}) async {
  final images = await Future.wait([
    _load(ShareCardImages.logo),
    _load(ShareCardImages.ribbon),
    if (scene.usesPhoto) _load(ShareCardImages.photo),
  ]);
  final scale = shareExportWidth / (scene.width + 2 * margin);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(scale)
    ..translate(margin, margin);
  final target = ShareCardCanvas(
    canvas,
    logoImage: images[0],
    ribbonImage: images[1],
    photoImage: scene.usesPhoto ? images[2] : null,
    hasBackdrop: false,
  );
  for (final layer in scene.layers) {
    layer.paint(target, data);
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    shareExportWidth,
    ((scene.height + 2 * margin) * scale).ceil(),
  );
  picture.dispose();
  for (final source in images) {
    source?.dispose();
  }
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (bytes == null) throw StateError('Could not encode PNG image.');
  return bytes.buffer.asUint8List();
}

/// The decoded picture, or null when it cannot be loaded.
Future<ui.Image?> _load(ImageProvider provider) {
  final done = Completer<ui.Image?>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!done.isCompleted) done.complete(info.image.clone());
      info.dispose();
      stream.removeListener(listener);
    },
    onError: (_, _) {
      if (!done.isCompleted) done.complete(null);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  // A missing picture is better than a share button that never finishes.
  return done.future.timeout(
    const Duration(seconds: 8),
    onTimeout: () => null,
  );
}
