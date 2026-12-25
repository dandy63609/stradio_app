#!/usr/bin/env bash
# level.sh video.mp4 sound.wav: put the sound on the video at about -14 LUFS, peaks near -1 dB, picture untouched
set -euo pipefail
enc() { ffmpeg -v error -y -i "$1" -af "volume=$2dB" -c:a aac -b:a 192k -ar 48000 "$3"; }
gain() { python3 -c 'import re,sys;t=sys.argv[1];i=float(re.findall(r"I:\s+(-?[\d.]+)",t)[-1]);p=float(re.findall(r"Peak:\s+(-?[\d.]+)",t)[-1]);print(round(float(sys.argv[2])+min(-14-i,-1-p),2))' "$(ffmpeg -hide_banner -i "$1" -af ebur128=peak=true -f null - 2>&1)" "$2"; }
a="$1.a.m4a"; g=0
# compressing changes the peaks a little, so measure the compressed sound twice
for _ in 1 2; do enc "$2" "$g" "$a"; g=$(gain "$a" "$g"); done
enc "$2" "$g" "$a"
ffmpeg -v error -y -i "$1" -i "$a" -map 0:v -map 1:a -c copy -shortest -movflags +faststart "$1.new.mp4"
mv "$1.new.mp4" "$1"; rm -f "$a"
