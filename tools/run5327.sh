#!/usr/bin/env bash
# Godot 4.8, a complete M5.32.7 Windows executable or game pack.
set -euo pipefail
export BUILD="$(realpath "$1")" TESTDIR="$(cd "$(dirname "$0")" && pwd)" OUT="$(realpath -m "${2:-logs5327}")"
mkdir -p "$OUT"
function simulate_campaign() {
  local scenario="$1" key="$1-$3-$4" log="$OUT/$1-$3-$4.log"
  XDG_DATA_HOME="$OUT/users/$key" timeout 600 godot --headless --main-pack "$BUILD" --script "$TESTDIR/sim5327.gd" -- "$@" >"$log" 2>&1
  grep '^RESULT ' "$log"
  ! grep -Eq 'ERROR|FAIL' "$log"
}
for t in mobilize5327 strategy5327; do
  XDG_DATA_HOME="$OUT/users/$t" timeout 120 godot --headless --main-pack "$BUILD" --script "$TESTDIR/$t.gd" >"$OUT/$t.log" 2>&1
  tail -1 "$OUT/$t.log"
  if grep -Eq 'ERROR|FAIL' "$OUT/$t.log"; then exit 1; fi
done
for era in 190 196 228; do
  simulate_campaign "$era" 120 2 53270 all verbose
  simulate_campaign "$era" 80 1 53271 all
  simulate_campaign "$era" 60 3 53272 all
done
simulate_campaign 228 50 1 53273 wei fog
simulate_campaign 190 50 0 53274 cao fog
simulate_campaign 196 50 2 53275 shao fog
