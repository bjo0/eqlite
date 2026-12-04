#!/bin/bash
# To-do 79: builds the rules as a library for Godot (godot/bridge), has Godot load it with no
# window, and checks that the three scenarios it plays come out as simcheck plays them.
#   GODOT=/path/to/godot ./scripts/godot-check.sh      (Godot 4.7; `godot` on the PATH if not given)
# Works on macOS, Linux and Windows (under Git Bash, as GitHub runs it).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
swift build -c release --package-path godot/bridge
BIN="$(swift build -c release --package-path godot/bridge --show-bin-path)"
mkdir -p godot/bin
cp "$BIN"/libCountedBridge.dylib "$BIN"/libCountedBridge.so "$BIN"/CountedBridge.dll godot/bin/ 2>/dev/null || true
ls -l godot/bin
swift build -c release --product simcheck
SIM="$(swift build -c release --show-bin-path)/simcheck"
# The first pass lets Godot find the extension and note it; the second runs the check.
"$GODOT" --headless --path godot --import || true
"$GODOT" --headless --path godot --script check.gd | tr -d '\r' | tee godot/bin/godot-out.txt || true
sed -n '/^--- rules begin$/,/^--- rules end$/p' godot/bin/godot-out.txt | sed '1d;$d' > godot/bin/from-godot.txt
"$SIM" all | tr -d '\r' | grep -v '^ ' | head -3 > godot/bin/from-simcheck.txt
echo "== from Godot";    cat godot/bin/from-godot.txt
echo "== from simcheck"; cat godot/bin/from-simcheck.txt
if [[ -s godot/bin/from-godot.txt ]] && diff godot/bin/from-godot.txt godot/bin/from-simcheck.txt; then
    echo "PASS: Godot loaded the rules and they play as simcheck plays them"
else
    echo "FAIL"; exit 1
fi
