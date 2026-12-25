import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:stradio_app/evaluation/run_metrics_calculator.dart';
import 'package:stradio_app/l10n/stradio_strings.dart';
import 'package:stradio_app/models/sound_pack.dart';
import 'package:stradio_app/screens/stradio/share_studio_screen.dart';
import 'package:stradio_app/theme/stradio_theme.dart';
import 'package:stradio_app/widgets/share/rhythm_card_scenes.dart';
import 'package:stradio_app/widgets/share/share_card_view.dart';
import 'package:stradio_app/widgets/share/share_export.dart';
import 'package:stradio_app/widgets/share/share_png.dart';
import 'package:stradio_app/widgets/share/share_template_models.dart';
import 'package:stradio_app/widgets/share/sticker_card_scenes.dart';

// Minimal valid 1x1 coral PNG for photo upload tests.
final Uint8List _sample1x1Png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

const _sampleMetrics = RunSummaryMetrics(
  totalSteps: 3620,
  activeDurationSeconds: 1458,
  liveCadenceSpm: 156,
  averageCadenceSpm: 156,
  distanceKm: 3.44,
  speedKmh: 8.5,
  targetBpm: 156,
  rhythmScorePercent: 94,
  cadenceBucketsSpm: [118, 124, 148, 154, 156, 160, 158, 155, 162, 156],
);

const _shortRunMetrics = RunSummaryMetrics(
  totalSteps: 16,
  activeDurationSeconds: 6,
  liveCadenceSpm: 162,
  averageCadenceSpm: 162,
  distanceKm: 0.01,
  speedKmh: 6.0,
  targetBpm: 160,
  rhythmScorePercent: 91,
  cadenceBucketsSpm: [],
);

const _emptyMetrics = RunSummaryMetrics(
  totalSteps: 0,
  activeDurationSeconds: 0,
  liveCadenceSpm: 0,
  averageCadenceSpm: 0,
  distanceKm: 0,
  speedKmh: 0,
  targetBpm: 140,
  rhythmScorePercent: 0,
  cadenceBucketsSpm: [],
);

void main() {
  testWidgets('A packed picture has exactly the same pixels', (tester) async {
    for (final transparent in [false, true]) {
      const width = 61;
      const height = 47;
      final random = math.Random(7);
      final pixels = Uint8List(width * height * 4);
      for (var i = 0; i < pixels.length; i += 4) {
        final smooth = (i ~/ 4 % width) * 4;
        pixels[i] = smooth;
        pixels[i + 1] = 255 - smooth;
        pixels[i + 2] = random.nextInt(256);
        // Fully clear pixels have no colour to compare.
        pixels[i + 3] = transparent && i % 12 == 0 ? 0 : 255;
        if (pixels[i + 3] == 0) pixels.fillRange(i, i + 3, 0);
      }
      await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(
          encodePng(pixels, width, height),
        );
        final image = (await codec.getNextFrame()).image;
        expect((image.width, image.height), (width, height));
        final read = await image.toByteData();
        expect(read!.buffer.asUint8List(), pixels);
        // The same way as a report: from a picture through the packer.
        final again = await ui.instantiateImageCodec(await packPng(image));
        final copy = (await again.getNextFrame()).image;
        expect((await copy.toByteData())!.buffer.asUint8List(), pixels);
      });
    }
  });

  group('Photo Glass material', () {
    for (final template in PhotoGlassTemplateId.values) {
      testWidgets('${template.name} frosts a photo, and fills in without one', (
        tester,
      ) async {
        final data = ShareCardData(
          metrics: _sampleMetrics,
          soundPack: StradioSoundPack.catalog.first,
          completedAt: DateTime(2026, 12, 24, 7, 15),
        );
        Future<void> pumpCard({required bool hasBackdrop}) => tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: FittedBox(
                child: ShareCardView(
                  scene: photoGlassScene(template),
                  data: data,
                  hasBackdrop: hasBackdrop,
                  semanticLabel: template.name,
                ),
              ),
            ),
          ),
        );
        final frost = find.descendant(
          of: find.byType(ShareCardView),
          matching: find.byType(BackdropFilter),
        );

        await pumpCard(hasBackdrop: true);
        // One blur per card, however many panes it has.
        expect(frost, findsOneWidget);
        expect(tester.takeException(), isNull);

        await pumpCard(hasBackdrop: false);
        expect(frost, findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group(
    'Phase 3B: ShareStudioScreen (Full-Screen Glassmorphism + 6 P2 Templates)',
    () {
      testWidgets(
        'Switches across both modes and renders all 6 P2 templates cleanly',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: StradioTheme.daylightTheme,
              home: ShareStudioScreen(
                metrics: _sampleMetrics,
                soundPack: StradioSoundPack.byId(SoundPackId.breakbeatFvnky),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Mode 1: Transparent Sticker shows checkerboard outside capture + 3 sticker cards
          expect(
            find.byKey(const Key('share_transparent_checkerboard')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('sticker_card_aura_wave')),
            findsOneWidget,
          );
          expect(find.text('Save Photo'), findsOneWidget);
          expect(find.text('Add to Story'), findsOneWidget);
          expect(PhotoBackdropPreset.presets.length, 10);

          await tester.tap(find.byKey(const Key('share_template_sonicDial')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('sticker_card_sonic_dial')),
            findsOneWidget,
          );

          await tester.tap(
            find.byKey(const Key('share_template_minimalStride')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('sticker_card_minimal_stride')),
            findsOneWidget,
          );

          // Switch to Mode 2: Photo Glass (3 templates + Save / Add to Story)
          await tester.tap(find.byKey(const Key('share_mode_photo_glass_tab')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('photo_glass_classic_wave')),
            findsOneWidget,
          );
          expect(find.text('Save Photo'), findsOneWidget);
          expect(find.text('Add to Story'), findsOneWidget);

          await tester.tap(
            find.byKey(const Key('share_template_orbitalNexus')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('photo_glass_orbital_nexus')),
            findsOneWidget,
          );

          await tester.tap(find.byKey(const Key('share_template_topoShard')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('photo_glass_topo_shard')),
            findsOneWidget,
          );
        },
      );

      ShareCardData dataFor(RunSummaryMetrics metrics) => ShareCardData(
        metrics: metrics,
        soundPack: StradioSoundPack.byId(SoundPackId.breakbeatFvnky),
        completedAt: DateTime(2026, 1, 2, 7, 5),
      );

      test('Cards show the numbers of this run', () {
        final data = dataFor(_sampleMetrics);
        expect(data.spm, '156');
        expect(data.sync, '94%');
        expect(data.duration, _sampleMetrics.formattedDuration);
        expect(data.peak, '162');
        expect(data.rhythmLine, contains('varied by ±'));
        expect(data.bars(9), hasLength(9));
      });

      test('Short runs still draw bars while 0-step runs stay honest', () {
        expect(dataFor(_shortRunMetrics).bars(9), hasLength(9));

        final empty = dataFor(_emptyMetrics);
        expect(empty.spm, '--');
        expect(empty.peak, '--');
        expect(empty.syncFraction, 0);
        expect(empty.bars(9), isEmpty);
        expect(empty.rhythmLine, 'No steps recorded');
        expect(empty.stepsLine, '0 steps');
      });

      test('Run reports print the distance and splits honestly', () {
        ShareCardData run(double km, {List<RunSplit> splits = const []}) =>
            dataFor(
              RunSummaryMetrics(
                totalSteps: 100,
                activeDurationSeconds: 3890,
                liveCadenceSpm: 160,
                averageCadenceSpm: 160,
                distanceKm: km,
                speedKmh: 10,
                targetBpm: 160,
                rhythmScorePercent: 100,
                cadenceBucketsSpm: const [160],
                splits: splits,
              ),
            );
        expect(run(0.859).headline, ('859', 'meters'));
        expect(run(21.98).headline, ('21.98', 'kilometers'));
        expect(dataFor(_emptyMetrics).headline, ('0', 'meters'));
        expect(run(10).totalTime, '1:04:50');

        // Without splits the whole run is one row; without steps there is none.
        expect(run(5.03).splits.single.km, '5.03');
        expect(dataFor(_emptyMetrics).splits, isEmpty);

        final row = run(
          2,
          splits: const [
            RunSplit(endKm: 0.5, lengthKm: 0.5, seconds: 150, steps: 400),
          ],
        ).splits.single;
        expect((row.km, row.pace, row.time), ('0.5', '5:00', '2:30'));
        expect((row.spm, row.sync), ('160', '100%'));
      });

      test('Photo Glass numbers come from the run', () {
        final data = dataFor(_sampleMetrics);
        expect(data.cadence(7), hasLength(7));
        expect(data.variationPercent, isNotNull);
        expect(data.bestPace, isNull, reason: 'no splits to compare');

        RunSplit split(double endKm, double seconds) =>
            RunSplit(endKm: endKm, lengthKm: 1, seconds: seconds, steps: 900);
        final withSplits = dataFor(
          RunSummaryMetrics(
            totalSteps: 1800,
            activeDurationSeconds: 670,
            liveCadenceSpm: 160,
            averageCadenceSpm: 160,
            distanceKm: 2,
            speedKmh: 10.7,
            targetBpm: 160,
            rhythmScorePercent: 100,
            cadenceBucketsSpm: const [150, 170],
            splits: [split(1, 350), split(2, 320)],
          ),
        );
        expect(withSplits.bestPace, '5:20');

        final empty = dataFor(_emptyMetrics);
        expect(empty.cadence(7), isEmpty);
        expect(empty.variationPercent, isNull);
        expect(empty.isSteady, isFalse);
      });

      testWidgets('Photo Glass draws empty, short and very long runs', (
        tester,
      ) async {
        const longRun = RunSummaryMetrics(
          totalSteps: 124500,
          activeDurationSeconds: 43210,
          liveCadenceSpm: 98,
          averageCadenceSpm: 98,
          distanceKm: 102.34,
          speedKmh: 8.5,
          targetBpm: 100,
          rhythmScorePercent: 100,
          cadenceBucketsSpm: [70, 92, 110, 96, 88, 104, 131, 99],
        );
        for (final language in AppLanguage.values) {
          for (final metrics in [
            _emptyMetrics,
            _shortRunMetrics,
            _sampleMetrics,
            longRun,
          ]) {
            for (final template in PhotoGlassTemplateId.values) {
              await tester.pumpWidget(
                MaterialApp(
                  home: Center(
                    child: FittedBox(
                      child: ShareCardView(
                        key: UniqueKey(),
                        scene: photoGlassScene(template),
                        data: ShareCardData(
                          metrics: metrics,
                          soundPack: StradioSoundPack.catalog.first,
                          completedAt: DateTime(2026, 12, 24, 7, 15),
                          language: language,
                        ),
                        semanticLabel: template.name,
                      ),
                    ),
                  ),
                ),
              );
              expect(
                tester.takeException(),
                isNull,
                reason: '${template.name} $language ${metrics.distanceKm} km',
              );
            }
          }
        }
      });

      testWidgets('Shared files are large and keep their edges', (
        tester,
      ) async {
        final data = dataFor(_sampleMetrics);
        Future<(ui.Image, int)> open(Uint8List png) async {
          final codec = await ui.instantiateImageCodec(png);
          final image = (await codec.getNextFrame()).image;
          final pixels = await image.toByteData();
          return (image, pixels!.getUint8(3)); // Alpha of the first pixel.
        }

        // Pictures and asset lists that earlier tests started to load would
        // never finish here.
        rootBundle.clear();
        imageCache
          ..clear()
          ..clearLiveImages();
        await tester.runAsync(() async {
          for (final id in StickerTemplateId.values) {
            final scene = stickerScene(id, data);
            final (sticker, stickerCorner) = await open(
              await renderSharePng(scene, data, margin: 14),
            );
            expect(sticker.width, shareExportWidth);
            expect(
              sticker.height / sticker.width,
              closeTo((scene.height + 28) / (scene.width + 28), 0.002),
            );
            expect(stickerCorner, 0, reason: 'stickers are transparent');

            final (card, cardCorner) = await open(
              await renderSharePng(rhythmCardFile(id), data),
            );
            expect(card.width, shareExportWidth);
            expect(cardCorner, 255, reason: 'cards fill the whole file');
          }

          // The coral, violet and plum of the ribbon must be in the digits, not
          // only ivory and midnight.
          final (stride, _) = await open(
            await renderSharePng(
              stickerScene(StickerTemplateId.minimalStride, data),
              data,
            ),
          );
          final pixels = (await stride.toByteData())!;
          var colourful = 0;
          for (var i = 0; i < pixels.lengthInBytes; i += 400) {
            final red = pixels.getUint8(i);
            final green = pixels.getUint8(i + 1);
            if (pixels.getUint8(i + 3) == 255 && red - green > 60) colourful++;
          }
          expect(colourful, greaterThan(200));
        });
      });

      test('Chart lines and bars share one scale', () {
        final data = dataFor(_sampleMetrics);
        final chart = data.chart(12);
        expect(chart.bars, hasLength(12));
        expect(chart.average, inInclusiveRange(0, 1));
        expect(chart.zone!.low, lessThan(chart.zone!.high));

        final empty = dataFor(_emptyMetrics).chart(12);
        expect(empty.bars, isEmpty);
        expect(empty.average, isNull);
        expect(empty.zone, isNull);
      });

      testWidgets(
        'Photo Glass supports photo chooser, None transparent mode, custom 2-color picker, drag/pinch & double-tap reset',
        (tester) async {
          ImageSource? requestedSource;

          await tester.pumpWidget(
            MaterialApp(
              theme: StradioTheme.daylightTheme,
              home: ShareStudioScreen(
                metrics: _sampleMetrics,
                soundPack: StradioSoundPack.byId(SoundPackId.lariNgacir),
                initialMode: ShareExportMode.photoGlass,
                onPickPhoto: (source) async {
                  requestedSource = source;
                  return _sample1x1Png;
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Default backdrop is the forest trail photo placed right next to Add
          expect(
            find.byKey(const Key('backdrop_option_forest_trail')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('backdrop_option_runner_icm')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('photo_glass_asset_backdrop')),
            findsOneWidget,
          );

          // Tap Add -> verify both Gallery and Camera options appear
          await tester.tap(find.byKey(const Key('backdrop_add_photo_button')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('photo_source_chooser_sheet')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('photo_source_gallery_button')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('photo_source_camera_button')),
            findsOneWidget,
          );

          // Pick from Camera
          await tester.tap(find.byKey(const Key('photo_source_camera_button')));
          await tester.pumpAndSettle();
          expect(requestedSource, ImageSource.camera);
          expect(
            find.byKey(const Key('photo_glass_custom_image')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('backdrop_active_photo_thumb')),
            findsOneWidget,
          );

          // Drag card vertically and confirm offset changes & hint updates
          expect(find.text('Drag to move · Pinch to resize'), findsOneWidget);
          await tester.drag(
            find.byKey(const Key('photo_glass_drag_handle')),
            const Offset(0, 40),
          );
          await tester.pumpAndSettle();
          expect(find.text('Double-tap card to reset center'), findsOneWidget);

          // Two-finger pinch gesture scales cleanly without assertion errors
          final handleCenter = tester.getCenter(
            find.byKey(const Key('photo_glass_drag_handle')),
          );
          final g1 = await tester.startGesture(
            handleCenter - const Offset(30, 0),
          );
          final g2 = await tester.startGesture(
            handleCenter + const Offset(30, 0),
          );
          await tester.pump();
          await g1.moveBy(const Offset(-20, 0));
          await g2.moveBy(const Offset(20, 0));
          await tester.pump();
          await g1.up();
          await g2.up();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Double-tap resets offset & scale back to default
          await tester.tapAt(handleCenter);
          await tester.pump(const Duration(milliseconds: 50));
          await tester.tapAt(handleCenter);
          await tester.pumpAndSettle();
          expect(find.text('Drag to move · Pinch to resize'), findsOneWidget);

          // Selecting None displays true transparent checkerboard stage
          await tester.tap(find.byKey(const Key('backdrop_option_none')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('share_transparent_checkerboard')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('photo_glass_gradient_backdrop')),
            findsNothing,
          );

          // Custom 2-Color Gradient Picker Sheet
          final customBtn = find.byKey(
            const Key('backdrop_custom_color_button'),
          );
          await tester.ensureVisible(customBtn);
          await tester.tap(customBtn);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('custom_color_picker_sheet')),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('custom_top_color_0')));
          await tester.tap(find.byKey(const Key('custom_bottom_color_4')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('custom_color_apply_button')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('photo_glass_gradient_backdrop')),
            findsOneWidget,
          );

          // Switching to a curated preset keeps the Photo Glass card vertically synchronized with None
          final noneCenter = tester.getCenter(
            find.byKey(const Key('photo_glass_drag_handle')),
          );
          final forestBtn = find.byKey(
            const Key('backdrop_option_forest_mist'),
          );
          await tester.ensureVisible(forestBtn);
          await tester.tap(forestBtn);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('photo_glass_custom_image')),
            findsNothing,
          );
          final forestCenter = tester.getCenter(
            find.byKey(const Key('photo_glass_drag_handle')),
          );
          expect((forestCenter.dy - noneCenter.dy).abs(), lessThan(2.0));
        },
      );

      testWidgets(
        'Responsive ShareStudioScreen reflows cleanly at 360x640 and 768x1024 without overflow',
        (tester) async {
          for (final size in const [Size(360, 640), Size(768, 1024)]) {
            await tester.binding.setSurfaceSize(size);
            for (final mode in ShareExportMode.values) {
              await tester.pumpWidget(
                MaterialApp(
                  theme: StradioTheme.daylightTheme,
                  home: ShareStudioScreen(
                    metrics: _sampleMetrics,
                    soundPack: StradioSoundPack.byId(SoundPackId.gbaSandHop),
                    initialMode: mode,
                  ),
                ),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              expect(
                find.byKey(const Key('share_save_gallery_button')),
                findsOneWidget,
              );
              expect(
                find.byKey(const Key('share_export_png_button')),
                findsOneWidget,
              );
            }
          }
          addTearDown(() => tester.binding.setSurfaceSize(null));
        },
      );
    },
  );
}
