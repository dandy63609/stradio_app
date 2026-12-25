#!/usr/bin/env bash
# Starts tool/speed_check.dart once for each given APK. See
# .github/workflows/speed.yml.
set -euo pipefail

APP=com.stradio.app
sleep 90 # A phone that has just started is busy with itself.
for apk in "$@"; do
  echo "== ${apk%.apk}"
  adb uninstall $APP >/dev/null 2>&1 || true
  adb install -g "$apk" >/dev/null
  adb logcat -c
  adb shell am start -n $APP/.MainActivity >/dev/null
  for _ in $(seq 1 120); do
    sleep 4
    if adb logcat -d -s flutter:I | grep -qE 'SPEED (DONE|ERROR)'; then break; fi
  done
  adb logcat -d -s flutter:I | grep -o 'SPEED .*' || adb logcat -d | tail -40
done
