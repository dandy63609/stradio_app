#!/usr/bin/env bash
# Usage: tool/ios_smoke.sh small|new
# Runs tool/ios_smoke.dart on an iPhone simulator and takes pictures. Puts the
# app through what happens on a real run: another app in front, another music
# app, iOS putting it to sleep, a forced close and an update.
set -euo pipefail

APP=com.stradio.app
OTHER=com.stradio.otherapp
BUILD=build/ios/iphonesimulator/Runner.app
SMOKE="smoke/$1"
mkdir -p "$SMOKE"

DEVICE="$(python3 tool/ios_simulator.py "$1")"
xcrun simctl boot "$DEVICE"
xcrun simctl bootstatus "$DEVICE" -b

# Another music app
mkdir -p build/OtherApp.app
xcrun -sdk iphonesimulator swiftc -parse-as-library \
  -target "$(uname -m)-apple-ios15.0-simulator" \
  tool/ios_other_app.swift -o build/OtherApp.app/OtherApp
cat > build/OtherApp.app/Info.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$OTHER</string>
<key>CFBundleExecutable</key><string>OtherApp</string>
<key>CFBundleName</key><string>OtherApp</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1</string>
<key>MinimumOSVersion</key><string>15.0</string>
<key>UILaunchScreen</key><dict/>
<key>UIBackgroundModes</key><array><string>audio</string></array>
</dict></plist>
PLIST
codesign --force --sign - build/OtherApp.app
xcrun simctl install "$DEVICE" build/OtherApp.app

xcrun simctl install "$DEVICE" "$BUILD"
xcrun simctl privacy "$DEVICE" grant photos-add "$APP"

log() { echo "$(xcrun simctl get_app_container "$DEVICE" "$APP" data)/Documents/smoke.log"; }
start() { PID="$(xcrun simctl launch "$DEVICE" "$APP" | sed 's/.*: //')"; }
start
LOG="$(log)"

picture() { xcrun simctl io "$DEVICE" screenshot "$SMOKE/$1.png" >/dev/null 2>&1; }
steps() { grep ' RUN ' "$LOG" | tail -1 | sed -E 's/.* ([0-9]+) steps.*/\1/'; }
seconds() { grep ' RUN ' "$LOG" | tail -1 | sed -E 's/.* RUN ([0-9]+) s.*/\1/'; }
fail() { echo "FAILED: $1"; exit 1; }
finish() {
  xcrun simctl shutdown "$DEVICE" || true
  cp "$LOG" "$SMOKE/smoke.log" 2>/dev/null || true
  cat "$SMOKE/smoke.log" 2>/dev/null || true
}
trap finish EXIT

wait_for() {
  for _ in $(seq 1 150); do
    if grep -q "$1" "$LOG" 2>/dev/null; then return 0; fi
    if grep -q ' ERROR ' "$LOG" 2>/dev/null; then picture error; echo "The app reported an error."; return 1; fi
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
echo "Steps with another app in front: $BEFORE -> $AFTER"
(( AFTER - BEFORE >= 60 )) || fail "Step counting stopped in the background."

# iOS gives an interrupted app about 30 seconds. After that only sound helps.
xcrun simctl launch "$DEVICE" "$OTHER"
sleep 45
picture other
echo "Seconds without music next to the other music app: $(grep -c 'music off' "$LOG" || true)"
BEFORE="$(steps)"
sleep 30
AFTER="$(steps)"
echo "Steps next to another music app: $BEFORE -> $AFTER"
(( AFTER - BEFORE >= 45 )) || fail "Another music app stopped the step counting."
xcrun simctl terminate "$DEVICE" "$OTHER"

# iOS puts the app to sleep anyway
kill -STOP "$PID"
BEFORE="$(seconds)"
sleep 20
kill -CONT "$PID"
sleep 5
AFTER="$(seconds)"
echo "Run time around 20 seconds of sleep: $BEFORE s -> $AFTER s"
(( AFTER - BEFORE <= 9 )) || fail "Sleep was counted as running."
xcrun simctl launch "$DEVICE" "$APP"

wait_for 'SHOW slept'; sleep 1; picture slept
wait_for 'SHOW summary'; sleep 1; picture summary
wait_for 'SHOW share'; sleep 1; picture share
wait_for 'SHOW save'; sleep 1; picture save
wait_for ' DONE 1'

# Forced close in the middle of a run, on a dark phone with the largest text
xcrun simctl terminate "$DEVICE" "$APP"
xcrun simctl ui "$DEVICE" appearance dark
xcrun simctl ui "$DEVICE" content_size accessibility-extra-extra-extra-large
start
wait_for 'SHOW killme'; sleep 1; picture large_text
xcrun simctl terminate "$DEVICE" "$APP"

# Update, then no access to Photos
xcrun simctl install "$DEVICE" "$BUILD"
xcrun simctl privacy "$DEVICE" revoke photos-add "$APP"
start
LOG="$(log)"
wait_for 'SHOW recovery'; sleep 1; picture recovery
wait_for 'SHOW recovered'; sleep 1; picture recovered
wait_for ' DONE 3'

if grep ' ERROR ' "$LOG"; then exit 1; fi
echo "All situations passed."
