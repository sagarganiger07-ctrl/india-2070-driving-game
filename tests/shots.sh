#!/bin/bash
# usage: tests/shots.sh <time 0-3> view,view view,view   (each group runs in parallel)
cd "$(dirname "$0")/.."; G="../tools/godot-4.8/Godot_v4.8-stable_win64_console.exe"; T=$1; shift; mkdir -p build/shots
for g in "$@"; do timeout 60 "$G" --path . --windowed --resolution 1280x720 res://tests/city_shots.tscn -- --out="$(pwd -W)/build/shots" --time=$T --only=$g > "build/shots/$RANDOM.$$.log" 2>&1 & done; wait
cat build/shots/*.$$.log | grep -vE "^$|Godot Engine|Vulkan" | sort | uniq -c | sort -rn | head -${LINES_MAX:-40}; rm -f build/shots/*.$$.log
