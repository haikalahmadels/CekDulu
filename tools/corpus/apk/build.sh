#!/usr/bin/env bash
# Builds manifest-only dummy APKs for the test corpus (PRD §10.1). No code, no malware:
# each APK holds just a manifest that declares the permissions/components under test.
# Usage: tools/corpus/apk/build.sh   → writes tools/corpus/apk/out/<name>.apk
set -euo pipefail
cd "$(dirname "$0")"
SDK="${ANDROID_HOME:-${LOCALAPPDATA:-$HOME}/Android/Sdk}"
AAPT2="$(ls -d "$SDK"/build-tools/*/ | sort -V | tail -1)aapt2"
JAR="$(ls -d "$SDK"/platforms/android-35/android.jar)"
mkdir -p out
for m in *.xml; do
  name="${m%.xml}"
  "$AAPT2" link --manifest "$m" -I "$JAR" -o "out/$name.apk"
  echo "built out/$name.apk"
done
