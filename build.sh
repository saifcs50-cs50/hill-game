#!/usr/bin/env bash
# Build the debug APK headlessly. Usage: ./build.sh            (import, run the checks, export the APK)
#                                         ./build.sh test       (import, tests and audio check only)
#                                         ./build.sh install    (export, then install and launch over adb)
# See env.sh for the environment variables it reads (GODOT, JAVA_HOME, ANDROID_HOME, keystore settings).
set -e
cd "$(dirname "$0")"
source ./env.sh

if [[ -z "$GODOT" || ! -x "$GODOT" ]]; then
  echo "Godot 4.7 not found: put \`godot\` on PATH or export GODOT=/path/to/Godot" >&2
  exit 1
fi

# Godot exits 0 even when a script does not compile, so each step's log is checked as well.
LOG="$(mktemp)"
trap 'rm -f "$LOG"' EXIT

fail() {
  echo "FAILED: $1" >&2
  exit 1
}

if ! "$GODOT" --headless --path game --import >"$LOG" 2>&1 || grep -qE "^ERROR|SCRIPT ERROR|Parse Error" "$LOG"; then
  cat "$LOG" >&2
  fail "import"
fi

# Usage: run_check <name> <line that must be printed> <godot arguments...>
run_check() {
  local name="$1" wanted="$2" status=0
  shift 2
  set +e
  "$GODOT" --headless --path game "$@" 2>&1 | tee "$LOG"
  status=${PIPESTATUS[0]}
  set -e
  if [[ $status -ne 0 ]] || grep -qE "SCRIPT ERROR|Parse Error" "$LOG" || ! grep -q "$wanted" "$LOG"; then
    fail "$name"
  fi
}

run_check "tests" "checks, 0 failed" --fixed-fps 60 -s res://tests/run_all.gd
# No --fixed-fps here: the music thread cannot keep up with a sped-up clock.
run_check "audio check" "^PASS" -s res://scripts/audio/audio_test.gd
if [[ "$1" == "test" ]]; then
  exit 0
fi

: "${GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD:?export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD (the password of your Android debug keystore) to export the APK}"
mkdir -p build
"$GODOT" --headless --path game --export-debug "Android" ../build/hilldemo.apk 2>&1 | grep -E "ERROR|Signed" || true
ls -la build/hilldemo.apk
if [[ "$1" == "install" ]]; then
  adb install -r build/hilldemo.apk
  adb shell monkey -p com.hillgame.demo -c android.intent.category.LAUNCHER 1 >/dev/null
fi
