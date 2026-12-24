#!/bin/bash
# Runs every play-test headless, 4 processes at a time, faster than real time.
cd "$(dirname "$0")/.."; mkdir -p build/logs; G="../tools/godot-4.8/Godot_v4.8-stable_win64_console.exe"; export G
CASES=${@:-world drive flow traffic m0 m1 m2 m3 m4 soak roam1 roam2 roam3 roam4}
one(){ timeout 100 "$G" --headless --fixed-fps 60 --path . res://tests/play_test.tscn -- --case=$1 > build/logs/$1.log 2>&1; echo "exit $?" >> build/logs/$1.log; }; export -f one
printf '%s\n' $CASES | xargs -P 4 -I{} bash -c 'one {}'
for c in $CASES; do echo "== $c ($(tail -1 build/logs/$c.log))"; grep -E "^(FAIL|RESULT|  )|ERROR" -A${CTX:-0} build/logs/$c.log | grep -v "^--" | head -${MAX:-14}; [ -n "$V" ] && grep "^PASS" build/logs/$c.log; done; true
