#!/usr/bin/env bash
# Build finished videos: ./make.sh OUT_DIR [numbers...]   needs node + playwright, ffmpeg, python3 with numpy and scipy
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; out="$1"; shift; tmp="$out/tmp"; mkdir -p "$tmp"; export OMP_NUM_THREADS=1; fps=60
node "$here/render.js" spec "$tmp" >/dev/null
nums=("$@"); [ ${#nums[@]} -gt 0 ] || nums=($(ls "$tmp"/*.json | xargs -n1 basename | sed 's/.json//'))
for n in "${nums[@]}"; do n=$(printf %02d $((10#$n))); j="$tmp/$n.json"
  read -r slug total < <(node -e 'const v=require(process.argv[1]);console.log(v.slug,Math.floor(v.beats*60/v.bpm*'$fps'))' "$j")
  f="$tmp/fr$n"; rm -rf "$f"; mkdir -p "$f"; q=$(( (total+3)/4 )); pids=()
  python3 "$here/music.py" "$j" "$tmp/$n.wav" & pids+=($!)
  for i in 0 1 2 3; do a=$((i*q)); b=$(((i+1)*q)); [ $b -le $total ] || b=$total; node "$here/render.js" frames $((10#$n)) $a $b $fps "$f" & pids+=($!); done
  for p in "${pids[@]}"; do wait "$p"; done
  [ "$(ls "$f" | wc -l)" = "$total" ] || { echo "$n: missing frames"; exit 1; }
  ffmpeg -v error -y -framerate $fps -i "$f/%05d.jpg" -i "$tmp/$n.wav" -c:v libx264 -preset fast -crf 19 -pix_fmt yuv420p -vf "scale=out_color_matrix=bt709:out_range=tv" -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 192k -ar 48000 -shortest -movflags +faststart "$out/$n-$slug.mp4"
  "$here/level.sh" "$out/$n-$slug.mp4" "$tmp/$n.wav"
  rm -rf "$f"; echo "$n $slug done"
done
