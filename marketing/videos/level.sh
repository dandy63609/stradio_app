#!/usr/bin/env bash
# level.sh video.mp4 sound.wav: bring the sound to about -14 LUFS with peaks under -1 dB, picture untouched
set -euo pipefail
r=$(ffmpeg -hide_banner -i "$1" -vn -af ebur128=peak=true -f null - 2>&1)
g=$(python3 -c 'import re,sys;t=sys.argv[1];i=float(re.findall(r"I:\s+(-?[\d.]+)",t)[-1]);p=float(re.findall(r"Peak:\s+(-?[\d.]+)",t)[-1]);print(round(min(-14-i,-1.2-p),2))' "$r")
ffmpeg -v error -y -i "$1" -i "$2" -map 0:v -map 1:a -c:v copy -af "volume=${g}dB" -c:a aac -b:a 192k -ar 48000 -shortest -movflags +faststart "$1.new.mp4"
mv "$1.new.mp4" "$1"
