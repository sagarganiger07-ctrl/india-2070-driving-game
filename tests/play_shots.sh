#!/bin/bash
# usage: tests/play_shots.sh case:time ...  Plays missions with the real renderer, in parallel; sheets land in build/play
cd "$(dirname "$0")/.."; G="../tools/godot-4.8/Godot_v4.8-stable_win64_console.exe"; O="$(pwd -W)/build/play"; mkdir -p build/play build/logs
for a in "$@"; do c=${a%:*}; t=${a#*:}; rm -f build/play/${c}_*.png; timeout 112 "$G" --path . --windowed --resolution 1600x900 res://tests/play_test.tscn -- --case=$c --out="$O" --time=$t > build/logs/r_$c.log 2>&1 & done; wait
for a in "$@"; do c=${a%:*}; grep -E "PASS|FAIL|SCRIPT|rescue|FPS" build/logs/r_$c.log | cut -c1-260
python - $c <<'P'
import sys,glob
from PIL import Image
c=sys.argv[1]; f=sorted(glob.glob(f'build/play/{c}_*.png'))
f=f[:5]+f[-1:]
s=Image.new('RGB',(1600,1350))
for i,x in enumerate(f): s.paste(Image.open(x).resize((800,450)),((i%2)*800,i//2*450))
s.save(f'build/play/{c}_sheet.jpg',quality=88)
P
done
