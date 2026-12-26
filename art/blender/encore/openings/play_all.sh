#!/bin/bash
# Plays every scene in Blender for the game, three at a time: bash play_all.sh [folder]
cd "$(dirname "$0")" || exit 1
B="${BLENDER:-D:/Tools/blender-4.2/blender-4.2.23-windows-x64/blender.exe}"
out="${1:-_game}"
mkdir -p "$out"
run() {
	"$B" -b --factory-startup --python-exit-code 1 --python to_game.py -- "$out" "$@" > "$out/$1.log" 2>&1 || echo "FAILED: see $out/$1.log"
}
run forgefire frostkeys sirencall jadeserpent &
run stormsplit prismatica eclipse goldenhour &
run stonequake ringfall thornrose halcyon &
wait
grep -hE "^PLAYED|^NO PARTS|Error" "$out"/*.log
