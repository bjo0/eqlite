#!/bin/bash
# To-do 79: builds the bridge and opens the battle in Godot.
#   ./scripts/godot-play.sh [scenario id] [--nofog] [--lit] [--mute]
#   ./scripts/godot-play.sh tusk1 --shot out.png 12     (fight alone for 12 seconds, save a picture, quit)
# Godot 4.7 is taken from GODOT, else from tools/godot, else `godot` on the PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-}"
if [[ -z "$GODOT" && -x tools/godot/Godot.app/Contents/MacOS/Godot ]]; then GODOT=tools/godot/Godot.app/Contents/MacOS/Godot; fi
GODOT="${GODOT:-godot}"
FLAGS=()
if [[ "$(uname)" == "Darwin" ]]; then FLAGS=(-Xswiftc -no-verify-emitted-module-interface); fi
swift build -c release --package-path godot/bridge ${FLAGS[@]+"${FLAGS[@]}"} 2>&1 | tail -1
BIN="$(swift build -c release --package-path godot/bridge --show-bin-path)"
mkdir -p godot/bin godot/.godot
# Old copies are removed first, not written over: a game still open keeps the one it loaded, and macOS
# refuses a library whose file was changed underneath a running program.
rm -f godot/bin/libCountedBridge.dylib godot/bin/libCountedBridge.so godot/bin/CountedBridge.dll
cp "$BIN"/libCountedBridge.dylib "$BIN"/libCountedBridge.so "$BIN"/CountedBridge.dll godot/bin/ 2>/dev/null || true
echo "res://counted.gdextension" > godot/.godot/extension_list.cfg
exec "$GODOT" --path godot -- "$@"
