#!/usr/bin/env bash
# Usage: tool/android_smoke.sh <app.apk> <other app.apk>
# Runs tool/android_smoke.dart on the started emulator and takes pictures. Puts
# the app through what happens on a real run: locked screen, battery saving,
# a call, another music app, earphones, the notification buttons, the phone
# putting it to sleep, swiping it away and an update.
set -Eeuo pipefail

APK="$1"
OTHER="$2"
APP=com.stradio.app
SDK="$(adb shell getprop ro.build.version.sdk | tr -d '\r')"
SMOKE="smoke/android-$SDK"
mkdir -p "$SMOKE"

# The emulator itself can stop. Nothing may wait for it forever.
adb() { timeout 90 adb "$@"; }

for _ in 1 2 3 4 5; do
  sleep 3
  if adb root >/dev/null 2>&1; then break; fi
done
sleep 3
adb wait-for-device
adb install -r -g "$APK" >/dev/null
adb install -r "$OTHER" >/dev/null
adb logcat -c || true
adb shell settings put global window_animation_scale 0
adb shell svc power stayon false
adb shell settings put system screen_off_timeout 1800000

python3 tool/android_footsteps.py > "$SMOKE/footsteps.log" 2>&1 &
FEET=$!

LOG=/data/data/$APP/app_flutter/smoke.log
read_log() { adb shell "cat $LOG 2>/dev/null || true" | tr -d '\r'; }
picture() { adb exec-out screencap -p > "$SMOKE/$1.png" || true; }
start() { adb shell am start -n "$APP/.MainActivity" >/dev/null; }
last_run() { read_log | grep ' RUN ' | tail -1; }
steps() { last_run | sed -E 's/.* ([0-9]+) steps.*/\1/'; }
pushes() { last_run | sed -E 's/.* ([0-9]+) pushes.*/\1/'; }
seconds() { last_run | sed -E 's/.* RUN ([0-9]+) s.*/\1/'; }
fail() { echo "FAILED: $1"; picture failed; exit 1; }
# Goes on with the other situations, so that one start shows all problems.
PROBLEMS=0
problem() { echo "PROBLEM: $1"; PROBLEMS=$((PROBLEMS + 1)); picture "problem-$PROBLEMS"; }
finish() {
  kill "$FEET" 2>/dev/null || true
  local log; log="$(read_log)" || true
  [ -z "$log" ] || echo "$log" > "$SMOKE/smoke.log"
  adb logcat -d > "$SMOKE/logcat.txt" || true
  cat "$SMOKE/smoke.log"
  tail -3 "$SMOKE/footsteps.log" || true
  grep -E "FATAL EXCEPTION|ANR in|ForegroundService.*(Exception|Error)" -A8 "$SMOKE/logcat.txt" | head -60 || true
}
trap finish EXIT
trap 'echo "FAILED at line $LINENO: $BASH_COMMAND"' ERR

emulator_state() {
  pgrep -af qemu | cut -c1-80 || echo "Its process has ended."
  free -m | head -2
  sudo dmesg | tail -5 || true
}
wait_for() {
  for _ in $(seq 1 100); do
    local log; log="$(read_log)" || { echo "FAILED: The emulator is gone."; emulator_state; exit 1; }
    [ -z "$log" ] || echo "$log" > "$SMOKE/smoke.log"
    if grep -q "$1" <<<"$log"; then return 0; fi
    if grep -q ' ERROR ' <<<"$log"; then fail "The app reported an error."; fi
    sleep 2
  done
  fail "Nothing happened: $1"
}
# The state must appear in the newest lines within 20 seconds.
expect_state() {
  for _ in $(seq 1 20); do
    if last_run | grep -q "$1"; then echo "OK: $2"; return 0; fi
    sleep 1
  done
  problem "$2"
}
# Every movement that the motion sensor reports must be counted. The emulator
# gets 160 per minute but may pass them on more slowly.
expect_steps() {
  local before after moved_before moved
  before="$(steps)"; moved_before="$(pushes)"; sleep "$2"
  after="$(steps)"; moved=$(( $(pushes) - moved_before ))
  echo "$1: $before -> $after steps for $moved movements in $2 s"
  # With the screen on, a busy emulator also passes on half movements, which are
  # not steps.
  (( (after - before) * 10 >= moved * ${3:-6} - 20 )) || problem "$1: steps were lost."
  (( moved > 0 )) || problem "$1: the motion sensor stopped."
}
# The middle of a notification button. Unfolds the notification if needed.
button_spot() {
  python3 -c '
import re, sys
def middle(node):
    a = [int(n) for n in re.findall(r"\d+", re.search(r"bounds=\"([^\"]+)", node)[1])]
    return (a[0] + a[2]) // 2, (a[1] + a[3]) // 2
nodes = re.findall(r"<node [^>]*>", sys.stdin.read())
for node in nodes:
    if re.search("text=\"%s\"" % sys.argv[1], node, re.I):
        print("button", *middle(node)); sys.exit()
ours = [middle(n)[1] for n in nodes if "Stradio" in n]
arrows = [middle(n) for n in nodes if "expand_button" in n]
if ours and arrows:
    print("arrow", *min(arrows, key=lambda spot: abs(spot[1] - ours[0])))
' "$1"
}
press_once() {
  local spot=""
  adb shell cmd statusbar expand-notifications; sleep 3
  # Android only describes the screen when nothing moves on it for a moment.
  for _ in 1 2 3 4 5 6 7 8; do
    # The notification changes every second, so the app holds still for that.
    adb shell 'kill -STOP $(pidof com.stradio.app); uiautomator dump /sdcard/ui.xml; kill -CONT $(pidof com.stradio.app)' >/dev/null 2>&1 || true
    adb shell "cat /sdcard/ui.xml 2>/dev/null; rm -f /sdcard/ui.xml" > "$SMOKE/ui.xml"
    spot="$(button_spot "$1" < "$SMOKE/ui.xml")" || true
    case "$spot" in
      button*) break ;;
      arrow*) adb shell input tap ${spot#arrow }; sleep 2 ;;
      *) sleep 2 ;;
    esac
  done
  [[ "$spot" != button* ]] || adb shell input tap ${spot#button }
  sleep 1
  adb shell cmd statusbar collapse
}
# Presses a button of the notification until the run is paused or running.
press() {
  for _ in 1 2 3; do
    press_once "$1"
    for _ in $(seq 1 10); do
      if last_run | grep -q "$2"; then echo "OK: $1 in the notification"; return 0; fi
      sleep 1
    done
  done
  problem "$1 in the notification"
  grep -oE 'text="[^"]+"' "$SMOKE/ui.xml" | head -20 | tr '\n' ' ' || true
}

# A phone that has just started is busy for minutes, and then even its own
# notifications stop answering.
sleep 30
for _ in $(seq 1 30); do
  LOAD="$(adb shell cat /proc/loadavg | cut -d. -f1)"
  if (( LOAD < 3 )); then break; fi
  sleep 10
done
echo "Load of the emulator: $LOAD"

echo "== Whole run on Android API $SDK"
start
wait_for 'SHOW home'; sleep 1; picture home
wait_for 'SHOW run'; sleep 1; picture run
wait_for 'SHOW situations'

press Pause ', paused,'
press Resume ', running,'
adb shell cmd statusbar expand-notifications; sleep 2; picture notification
adb shell cmd statusbar collapse

adb shell dumpsys battery unplug
adb shell input keyevent KEYCODE_SLEEP; sleep 3
expect_steps "Screen off" 30 9
adb shell dumpsys deviceidle force-idle || true
expect_steps "Battery saving (Doze)" 40 9
adb shell dumpsys deviceidle unforce || true
adb shell dumpsys battery reset
adb shell input keyevent KEYCODE_WAKEUP; adb shell wm dismiss-keyguard; sleep 2

# 1 means ringing, 2 means talking.
in_call() {
  for _ in $(seq 1 15); do
    if adb shell dumpsys telephony.registry | grep -q "mCallState=$1"; then return 0; fi
    sleep 1
  done
  return 1
}
call_starts() {
  for _ in 1 2 3; do
    adb emu gsm call 5551234 >/dev/null
    if in_call 1; then
      sleep 3
      adb emu gsm accept 5551234 >/dev/null
      if in_call 2; then return 0; fi
    fi
    adb emu gsm cancel 5551234 >/dev/null || true; sleep 5
  done
  return 1
}
sound_owners() {
  adb shell dumpsys audio | grep -iA12 "focus stack" | head -16 || true
  adb shell dumpsys audio | grep -iE "mMode|mode owner|Audio mode" | head -4 || true
}
for call in 1 2 3; do
  if ! call_starts; then
    echo "SKIPPED: The emulator did not pass on the call."
    break
  fi
  MISSED="$PROBLEMS"
  expect_state 'music off' "Call $call pauses the music"
  [ "$MISSED" = "$PROBLEMS" ] || sound_owners
  # The emulator with Android 8 has one speed for all sensors, and its phone
  # app makes them slow.
  if [ "$call" = 1 ] && [ "$SDK" -ge 28 ]; then expect_steps "During a call" 20; fi
  [ "$call" != 1 ] || picture call
  adb emu gsm cancel 5551234 >/dev/null
  expect_state 'music on' "The music returns after call $call"
  sleep 5
done

adb shell am start -n com.stradio.otherapp/.OtherApp >/dev/null
expect_state 'music off' "Another music app takes the sound"
expect_steps "Next to another music app" 40
adb shell am force-stop com.stradio.otherapp

# Phones only put apps to sleep that are not on the screen.
adb shell input keyevent KEYCODE_HOME; sleep 3
PID="$(adb shell pidof $APP | tr -d '\r')"
BEFORE="$(seconds)"
STEPS_BEFORE="$(steps)"; MOVED_BEFORE="$(pushes)"
adb shell kill -STOP "$PID"; sleep 25; adb shell kill -CONT "$PID"; sleep 6
AFTER="$(seconds)"
STEPS_AFTER="$(steps)"; MOVED=$(( $(pushes) - MOVED_BEFORE ))
echo "Around 25 seconds of sleep: $BEFORE s -> $AFTER s, $STEPS_BEFORE -> $STEPS_AFTER steps for $MOVED movements"
# Some phones hand over the missed movements afterwards. Then time and steps
# both count. Otherwise neither of them does, and the runner is told.
SLEPT=no
if (( AFTER - BEFORE <= 12 )); then
  SLEPT=yes
elif (( (STEPS_AFTER - STEPS_BEFORE) * 10 < MOVED * 6 - 20 || MOVED < 5 )); then
  problem "Sleep was counted as running."
fi
start; sleep 5
expect_steps "After the sleep" 20

adb shell am broadcast -a android.media.AUDIO_BECOMING_NOISY >/dev/null 2>&1 || true

start
adb shell touch /data/data/$APP/app_flutter/finish
wait_for 'SHOW note'; sleep 1; picture note
read_log | grep -q "SHOW note $SLEPT" || problem "The note about the sleep is wrong (slept: $SLEPT)."
wait_for 'SHOW summary'; sleep 1; picture summary
wait_for 'SHOW save'; sleep 1; picture save
wait_for ' DONE 1'
adb shell content query --uri content://media/external/images/media --projection _display_name | grep -i stradio \
  || problem "The report is not in the gallery."
adb shell dumpsys activity services $APP | grep -q ForegroundService && problem "The notification stayed after the run."

echo "== Swiped away in the middle of a run, dark and with large text"
adb shell am force-stop $APP
adb shell settings put system font_scale 2.0
adb shell cmd uimode night yes >/dev/null || true
start
wait_for 'SHOW swipeaway'; sleep 1; picture large_text
TASK="$(adb shell am stack list | tr -d '\r' | awk '
  /^(Stack|RootTask) id=/ { split($2, id, "="); stack = id[2] }
  /com\.stradio\.app\// { print stack; exit }')"
adb shell am stack remove "$TASK"
for _ in $(seq 1 20); do
  sleep 2
  adb shell dumpsys activity services $APP | grep -q ForegroundService || break
done
sleep 5
adb shell am stack list | grep -q "$APP/" && problem "The app could not be swiped away."
GONE=yes
if adb shell dumpsys activity services $APP | grep -q ForegroundService; then
  adb shell cmd statusbar expand-notifications; sleep 2
  GONE=no
  problem "The notification stays after the app was swiped away."
  adb shell dumpsys activity services $APP | head -40
  adb shell dumpsys notification | grep -i "$APP" | head -5 || true
  adb shell pidof $APP || true
fi
if adb shell dumpsys power | grep "WAKE_LOCK.*'ForegroundService:WakeLock'"; then
  GONE=no
  problem "The phone is kept awake."
fi
[ "$GONE" = no ] || echo "OK: Swiping the app away leaves nothing behind"

echo "== Update"
adb shell am force-stop $APP
adb install -r "$APK" >/dev/null
start
wait_for 'SHOW recovery'; sleep 1; picture recovery
wait_for 'SHOW recovered'; sleep 1; picture recovered
wait_for 'SHOW battery_tip'; sleep 1; picture battery_tip
wait_for 'SHOW settings'; sleep 1; picture settings
adb shell dumpsys activity activities | grep -iE 'resumed' | grep -qi settings || problem "The phone settings did not open."
wait_for ' DONE 3'
read_log | grep ' ERROR ' && exit 1
(( PROBLEMS == 0 )) || { echo "FAILED: $PROBLEMS problems on Android API $SDK."; exit 1; }
echo "All situations passed on Android API $SDK."
