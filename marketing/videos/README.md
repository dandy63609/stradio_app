# Stradio game videos

Code that draws the vertical game videos (1080x1920, 60 fps) and makes their sound. Video 1 is in `01-jog-in-place/`; videos 2 to 31 share one drawing kit.

```bash
./make.sh OUT_DIR          # all videos, about 45 seconds each on 4 cores
./make.sh OUT_DIR 19 24    # only these numbers
```

Needs Node with Playwright, ffmpeg, and Python 3 with numpy and scipy. Finished videos are not stored in the repository.

| File | What it does |
|---|---|
| `lib.js` | Shoes, runner, hands, faces, ribbons, text |
| `scenes-body.js` | Videos 2 to 18, played with a body part |
| `scenes-social.js` | Videos 19 to 31: comments, pause, send, like, puzzles |
| `music.py` | Original backing tracks and sound effects, plus the DDHANNi packs |
| `make.sh`, `level.sh` | Build the videos and even out the loudness |
| `POSTING.md` | Captions, pinned comments and posting order |

Before drawing a new video, read the tap and layout rules in `POSTING.md`.

To change on-screen words, edit the `caps(...)` list in a scene. Times are in beats.

## Sound sources

- Videos 1, 18 and 24 use Breakbeat Fvnky; 2, 23 and 27 use Lari Ngacir. Both are by DDHANNi: get written OK before posting.
- The step drum in most videos is `drums_1_step` from the Breakbeat Fvnky pack, so the same OK applies.
- Everything else is synthesised by `music.py`. No samples, and nothing from the Squid, Sponge or GBA packs.

## Video 1

It has its own scene and a separate mix. From `01-jog-in-place/`, make `bg.wav` (`Full_Fade_NoKick_BG.mp3`) and `kick.wav` (`drums_1_step.wav`) at 44.1 kHz stereo, copy the two Sora fonts next to them, write `const CH=<chart.json>;` to `chart.js`, run `build.py`, then `node r.js frames 0 1667 60` and join the frames with `mix.wav` in ffmpeg.
