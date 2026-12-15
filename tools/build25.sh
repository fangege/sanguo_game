#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
touch build/.gdignore
godot --headless --editor --import
godot --headless -- --test 2>&1 | tee build/test.log
grep -q 'PASS controls' build/test.log
grep -q "PASS overview" build/test.log
grep -q 'PASS M2.5' build/test.log
grep -q 'PASS crossing' build/test.log
if grep -qE 'SCRIPT ERROR|ERROR:' build/test.log; then exit 1; fi
godot --headless --export-release Win64 build/SanGuo-M2.5.1.exe
