#!/bin/bash
set -eu
export EXE="$1" OUT="$2" SEED="${3:-52712}" TEST="$(dirname "$0")/renew_campaign52713.gd"
mkdir -p "$OUT"
echo '190 ma 190 cao 196 ma 196 cao 228 wei 228 shu 190 dong 190 shao 190 shu_y 190 jian 190 bei 190 biao 190 yan 190 zan 190 tao 190 wang 196 shao 196 bei 196 shu_y 196 biao 196 zan 196 bu 196 ce 196 zhang 196 lu 196 li 228 wu 228 liao 228 nan'|xargs -P8 -n2 bash -c '
file=$OUT/$1-$2.log
XDG_DATA_HOME="$(realpath "$OUT")/runtime/$1-$2" timeout 600 godot --headless --main-pack "$EXE" --script "$TEST" -- "$1" "$2" "$SEED" > "$file" 2>&1 || { tail -12 "$file";exit 1; }
tail -1 "$file"
! grep -qE "ERROR|FAIL" "$file"' _
