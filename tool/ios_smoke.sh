#!/usr/bin/env bash
# Runs tool/ios_smoke.dart on the simulator $DEVICE, takes a picture at every
# "SHOW" line, and checks that steps are still counted in the background.
set -euo pipefail

APP=com.stradio.app
mkdir -p smoke
xcrun simctl install "$DEVICE" build/ios/iphonesimulator/Runner.app
xcrun simctl launch "$DEVICE" "$APP"
LOG="$(xcrun simctl get_app_container "$DEVICE" "$APP" data)/Documents/smoke.log"

picture() { xcrun simctl io "$DEVICE" screenshot "smoke/$1.png" >/dev/null 2>&1; }
steps() { grep ' RUN ' "$LOG" | tail -1 | sed -E 's/.* ([0-9]+) steps.*/\1/'; }
finish() {
  cp "$LOG" smoke/smoke.log 2>/dev/null || true
  cat smoke/smoke.log 2>/dev/null || true
}
trap finish EXIT

wait_for() {
  for _ in $(seq 1 150); do
    if grep -q "$1" "$LOG" 2>/dev/null; then return 0; fi
    if grep -q ' ERROR ' "$LOG" 2>/dev/null; then echo "The app reported an error."; return 1; fi
    sleep 1
  done
  echo "Nothing happened: $1"
  picture stuck
  return 1
}

sleep 1
picture launch
wait_for 'SHOW home'; sleep 1; picture home
wait_for 'SHOW run'; sleep 1; picture run

wait_for 'SHOW background'
xcrun simctl launch "$DEVICE" com.apple.Preferences
sleep 5
BEFORE="$(steps)"
sleep 40
AFTER="$(steps)"
echo "Steps in the background: $BEFORE -> $AFTER"
xcrun simctl launch "$DEVICE" "$APP"

wait_for 'SHOW summary'; sleep 1; picture summary
wait_for 'SHOW share'; sleep 1; picture share
wait_for ' DONE'

if grep ' ERROR ' "$LOG"; then exit 1; fi
if (( AFTER - BEFORE < 60 )); then
  echo "Step counting stopped in the background."
  exit 1
fi
