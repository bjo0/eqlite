#!/bin/bash
# To-do 79: builds the rules as a library for Godot (godot/bridge), has Godot load it with no
# window, and checks that the three scenarios it plays come out as simcheck plays them.
#   GODOT=/path/to/godot ./scripts/godot-check.sh      (Godot 4.7; `godot` on the PATH if not given)
# Works on macOS, Linux and Windows (under Git Bash, as GitHub runs it).
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
mkdir -p godot/bin
main() {
    swift build -c release --package-path godot/bridge
    BIN="$(swift build -c release --package-path godot/bridge --show-bin-path)"
    cp "$BIN"/libCountedBridge.dylib "$BIN"/libCountedBridge.so "$BIN"/CountedBridge.dll godot/bin/ 2>/dev/null || true
    ls -l godot/bin
    swift build -c release --product simcheck
    SIM="$(swift build -c release --show-bin-path)/simcheck"
    # The first pass lets Godot find the extension and note it; the second runs the check.
    "$GODOT" --headless --path godot --import || true
    "$GODOT" --headless --path godot --script check.gd 2>&1 | tr -d '\r' | tee godot/bin/godot-out.txt || true
    sed -n '/^--- rules begin$/,/^--- rules end$/p' godot/bin/godot-out.txt | sed '1d;$d' > godot/bin/from-godot.txt
    "$SIM" all | tr -d '\r' | grep -v '^ ' | head -3 > godot/bin/from-simcheck.txt
    echo "== from Godot";    cat godot/bin/from-godot.txt
    echo "== from simcheck"; cat godot/bin/from-simcheck.txt
    if [[ -s godot/bin/from-godot.txt ]] && diff godot/bin/from-godot.txt godot/bin/from-simcheck.txt; then
        echo "PASS: Godot loaded the rules and they play as simcheck plays them"
    else
        echo "FAIL"; return 1
    fi
}
# Everything is also kept in godot/bin/log.txt. On GitHub a failure puts the end of it on the run
# as a note, which can be read without signing in (the full log cannot).
set +e
( set -e; main ) 2>&1 | tee godot/bin/log.txt
status=${PIPESTATUS[0]}
if [[ $status -ne 0 && -n "${GITHUB_ACTIONS:-}" ]]; then
    d="$(grep -v '^\[[0-9]* */ *[0-9]*\]' godot/bin/log.txt | tail -c 3500)"
    d="${d//'%'/%25}"; d="${d//$'\r'/}"; d="${d//$'\n'/%0A}"
    echo "::error title=godot-check failed on ${RUNNER_OS:-?}::$d"
fi
exit $status
