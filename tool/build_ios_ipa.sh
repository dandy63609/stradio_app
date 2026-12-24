#!/usr/bin/env bash
# Builds the iPhone app without a signature. Apple only lets signed apps run, so
# a tool such as Sideloadly signs it with your own Apple ID while installing.
# Usage: tool/build_ios_ipa.sh <output.ipa> [extra flutter build options]
set -euo pipefail

OUTPUT="$PWD/$1"
shift

flutter build ios --release --no-codesign "$@"

WORK="$(mktemp -d)"
mkdir "$WORK/Payload"
cp -R build/ios/iphoneos/Runner.app "$WORK/Payload/"
rm -f "$OUTPUT"
(cd "$WORK" && zip -qry "$OUTPUT" Payload)
ls -lh "$OUTPUT"
