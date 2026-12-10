#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
DART="${DART:-.fvm/flutter_sdk/bin/dart}"
# Match sqlite3 3.5.2 in pubspec.lock; review this pin when upgrading SQLite.
wasm=web/sqlite3.wasm
checksum=13d3f11d05b39ba0618a7115fb41640a5d48b6300f5d3f325f554b42bd6688a4
verify_wasm() {
  printf '%s  %s\n' "$checksum" "$1" | shasum -a 256 -c -
}

if [[ ! -f "$wasm" ]] || ! verify_wasm "$wasm"; then
  download="$(mktemp "${wasm}.XXXXXX")"
  trap 'rm -f "$download"' EXIT
  curl --fail --location --retry 2 \
    https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-3.5.2/sqlite3.wasm \
    -o "$download"
  verify_wasm "$download"
  mv -f "$download" "$wasm"
fi
"$DART" compile js -O4 web/drift_worker.dart -o web/drift_worker.dart.js
