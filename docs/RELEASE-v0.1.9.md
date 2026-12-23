# Release notes: v0.1.9

Changes since v0.1.8. The HTML preview (`docs/mockups/stitch-liquid-glass-preview.html`) is the source of truth for the UI.

## Fixes

- **Distance:** each part of a run uses a stride length based on its own cadence, so mixed walk and run sessions no longer get one average stride. Recovered sessions count all their steps.
- **Analytics:** each install has its own anonymous ID. Algorithm benchmark events are sent only when a recording was really replayed.
- **GBA Sand Hop:** the music keeps its original tempo at any pace. Only the footstep sounds follow your steps.
- **Logo:** sized as in the preview.

## Design

- **Share cards:** all 6 story cards, the 3 cards in the share sheet and the Cadence Summary page are drawn from measurements of the preview. They show real run data.
- **Swipe to start and Hold to finish:** new glass thumb and trail, with no orange on the animation.
- **Glass panels:** new shared look on the home screen, target sheet, settings and earphones pop-up.
- **Fonts:** added Sora Bold and ExtraBold, Inter SemiBold, and Space Grotesk.

### Different from the preview on purpose

- No orange ring on the swipe button.
- No "Adaptive Tempo Scaling" card, because GBA tempo is fixed.
- Pace is calculated from distance and time. The preview's 5:12 is sample text.
- Placeholder values such as "Latency 28ms" are replaced by real data, such as steps.

## Performance

- Glass panels no longer blur the screen live. Shadow, fill and rim are drawn once and reused. Live blur remains only on the Photo Glass share cards.
- Share cards are drawn once and reused while they are dragged. Exports are still drawn at full resolution.
- Background music streams from storage instead of loading fully into memory (about 87 MB less for LARI NGACIR).
- The wave animation stops when the runner stops stepping.
- The dial ring and wave reuse shapes that were recalculated on every frame.

Compared with the build before the glass rework, in a desktop browser with software graphics. This was measured before the last round of small edits, and not on a phone:

| Screen | Graphics work per frame | App work per frame |
|---|---|---|
| During a run | about 40% less | about 25% less |
| Home, while swiping | about 30% less | about 35% less |

## Code map

| File | Role |
|---|---|
| `lib/widgets/glass_surface.dart` | Glass panel. Do not add `BackdropFilter` to other screens. |
| `lib/widgets/glass_action_track.dart` | Swipe and hold controls |
| `lib/widgets/share/share_card_canvas.dart` | Drawing helpers for boxes, text and shadows |
| `lib/widgets/share/share_card_view.dart` | Card widget and the data shown on it |
| `lib/widgets/share/share_card_scenes.dart` | The 6 story cards |
| `lib/widgets/share/rhythm_card_scenes.dart` | The 3 share sheet cards |
| `lib/widgets/share/cadence_summary_scene.dart` | Cadence Summary page |

Removed: `photo_glass_cards.dart`, `transparent_sticker_cards.dart` and `liquid_glass_lens.dart`.

## Still to check on a phone

- Smoothness on an entry-level device, using a release or profile build.
- Whether there is a small gap where each song loops, now that music streams from storage.
- Saving and sharing each card.
