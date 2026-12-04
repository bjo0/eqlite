#!/bin/bash
# To-do 79: puts together a folder of the Godot game that runs by itself on the system this is
# run on, with the recorded voices and music inside it.
#   GODOT=/path/to/godot ./scripts/godot-package.sh [--no-sound]
# Makes dist/godot/Counted-<system>/ holding:
#   game/     the Godot project and the rules (the bridge library; on Windows, Swift's own libraries too)
#   Assets/   Voice and Music, where the game looks for them (beside game/)
#   engine/   Godot itself, copied from GODOT
#   Counted.command, Counted.sh or Counted.bat: what to double-click
# A bridge built on one system runs only there, so each system's folder is made on that system
# (GitHub makes all three: .github/workflows/godot.yml). This carries Godot's whole editor as
# the engine; a smaller game made with Godot's export templates is a later step.
# Works on macOS, Linux and Windows (under Git Bash).
set -euo pipefail
cd "$(dirname "$0")/.."
SOUND=1
[[ "${1:-}" == "--no-sound" ]] && SOUND=0
GODOT="${GODOT:-}"
if [[ -z "$GODOT" && -x tools/godot/Godot.app/Contents/MacOS/Godot ]]; then GODOT=tools/godot/Godot.app/Contents/MacOS/Godot; fi
GODOT="${GODOT:-$(command -v godot || true)}"
[[ -n "$GODOT" && -e "$GODOT" ]] || { echo "Godot 4.7 not found: set GODOT"; exit 1; }

case "$(uname)" in
    Darwin) SYS=macos ;;
    Linux)  SYS=linux ;;
    *)      SYS=windows ;;
esac
OUT="dist/godot/Counted-$SYS"
rm -rf "$OUT"
mkdir -p "$OUT/game/bin" "$OUT/game/.godot" "$OUT/engine"

# The rules, built for this system.
extra=()
[[ $SYS == macos ]] && extra=(-Xswiftc -no-verify-emitted-module-interface)
swift build -c release --package-path godot/bridge ${extra[@]+"${extra[@]}"} 2>&1 | tail -1
BIN="$(swift build -c release --package-path godot/bridge --show-bin-path)"
cp "$BIN"/libCountedBridge.dylib "$BIN"/libCountedBridge.so "$BIN"/CountedBridge.dll "$OUT/game/bin/" 2>/dev/null || true
ls "$OUT/game/bin" | grep -q . || { echo "The bridge library was not built"; exit 1; }
# Swift's own libraries, which a player's machine does not have.
if [[ $SYS == windows ]]; then
    core="$(command -v swiftCore.dll || true)"
    if [[ -n "$core" ]]; then cp "$(dirname "$core")"/*.dll "$OUT/game/bin/"; else echo "swiftCore.dll is not on the PATH: the game will not start on a machine without Swift"; fi
elif [[ $SYS == linux ]]; then
    # Whatever of Swift's the bridge is linked against, put beside it; the launcher points the loader there.
    ldd "$OUT/game/bin/libCountedBridge.so" | awk '/swift|Foundation|dispatch|BlocksRuntime|icu/ && $3 ~ /^\// { print $3 }' | while read -r lib; do cp -L "$lib" "$OUT/game/bin/"; done
fi

# The project: the two files Godot reads, and the list of extensions its editor would have written.
cp godot/project.godot godot/game.tscn godot/counted.gdextension "$OUT/game/"
echo "res://counted.gdextension" > "$OUT/game/.godot/extension_list.cfg"

# The recordings, where the game looks: an Assets folder beside the project.
if [[ $SOUND == 1 ]]; then
    mkdir -p "$OUT/Assets"
    cp -R Assets/Voice Assets/Music "$OUT/Assets/"
fi

# The engine, and what to double-click.
case $SYS in
    macos)
        app="${GODOT%/Contents/MacOS/*}"
        cp -R "$app" "$OUT/engine/"
        cat > "$OUT/Counted.command" <<'EOF'
#!/bin/bash
here="$(cd "$(dirname "$0")" && pwd)"
exec "$here"/engine/*.app/Contents/MacOS/Godot ${COUNTED_ENGINE_FLAGS:-} --path "$here/game" -- "$@"
EOF
        chmod +x "$OUT/Counted.command"; RUN="$OUT/Counted.command" ;;
    linux)
        cp "$GODOT" "$OUT/engine/godot"; chmod +x "$OUT/engine/godot"
        cat > "$OUT/Counted.sh" <<'EOF'
#!/bin/bash
here="$(cd "$(dirname "$0")" && pwd)"
export LD_LIBRARY_PATH="$here/game/bin${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$here/engine/godot" ${COUNTED_ENGINE_FLAGS:-} --path "$here/game" -- "$@"
EOF
        chmod +x "$OUT/Counted.sh"; RUN="$OUT/Counted.sh" ;;
    windows)
        # Both of Godot's programs under their own names: the console one only starts the plain
        # one, and finds it by its own name with "_console" taken off, so neither may be renamed.
        con="$(basename "$GODOT")"; win="${con/_console/}"
        cp "$GODOT" "$OUT/engine/$con"
        [[ "$win" != "$con" && -f "$(dirname "$GODOT")/$win" ]] && cp "$(dirname "$GODOT")/$win" "$OUT/engine/$win"
        [[ -f "$OUT/engine/$win" ]] || win="$con"
        # Double-clicked: the plain engine, which opens no black window behind the game.
        printf '@echo off\r\nstart "" "%%~dp0engine\\%s" %%COUNTED_ENGINE_FLAGS%% --path "%%~dp0game" -- %%*\r\n' "$win" > "$OUT/Counted.bat"
        # For scripts: runs the console engine, which waits for the game and passes on what it prints.
        printf '#!/bin/bash\nhere="$(cd "$(dirname "$0")" && pwd)"\nexec "$here/engine/%s" ${COUNTED_ENGINE_FLAGS:-} --path "$here/game" -- "$@"\n' "$con" > "$OUT/Counted.sh"
        chmod +x "$OUT/Counted.sh"; RUN="$OUT/Counted.bat" ;;
esac

cat > "$OUT/READ ME.txt" <<EOF
Counted, the Godot version, for $SYS.

Double-click $(basename "$RUN") to play. Keep this folder together: the game, its recordings
and the engine find each other by where they sit.

Saves are kept in Godot's own folder for the game (app_userdata/Counted/saves), not here, so
this folder can be replaced by a newer one without losing anything.
EOF

du -sh "$OUT" | awk '{ print "Made " $2 " (" $1 ")" }'
