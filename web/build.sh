#!/bin/bash
# Builds the browser version into build/web (add "test" for build/web_test, which starts the play-tests).
# Needs the Godot 4.8 web export templates, see README.
cd "$(dirname "$0")/.."; G=../tools/godot-4.8/Godot_v4.8-stable_win64_console.exe
N="Web"; O=build/web; [ "$1" = test ] && { N="Web Test"; O=build/web_test; }
mkdir -p $O build/logs; timeout 100 "$G" --headless --path . --export-release "$N" $O/index.html > build/logs/export_$(basename $O).log 2>&1; r=$?
grep -E "SCRIPT|Parse|ERROR" build/logs/export_$(basename $O).log | head -5
cp web/warm.js web/programs.json web/*.jpg web/about.html $O/; echo "$N exit $r"
