#!/usr/bin/env bash
# Builds the tiny music app with the Android SDK alone. Usage: build.sh <apk>
set -euo pipefail

SOURCE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
TOOLS="$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)"
PLATFORM="$(ls -d "$ANDROID_HOME"/platforms/android-[0-9]* | sort -V | tail -1)/android.jar"

javac -source 11 -target 11 -nowarn -classpath "$PLATFORM" -d "$WORK/classes" "$SOURCE/OtherApp.java"
"$TOOLS/d8" --min-api 24 --lib "$PLATFORM" --output "$WORK" $(find "$WORK/classes" -name '*.class')
"$TOOLS/aapt2" link -o "$WORK/app.apk" -I "$PLATFORM" --manifest "$SOURCE/AndroidManifest.xml"
(cd "$WORK" && zip -q app.apk classes.dex)
"$TOOLS/zipalign" -f 4 "$WORK/app.apk" "$WORK/aligned.apk"
keytool -genkeypair -keystore "$WORK/key" -storepass android -alias a -dname CN=Test \
  -keyalg RSA -validity 10000 2>/dev/null
"$TOOLS/apksigner" sign --ks "$WORK/key" --ks-pass pass:android --out "$1" "$WORK/aligned.apk"
