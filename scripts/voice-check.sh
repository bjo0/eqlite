#!/bin/bash
# Listens to every recorded line with macOS's on-device speech recognition and lists the ones
# that say something twice or run past their text (the voice generator sometimes repeats a take),
# and then the ones that seem to speak their [acting direction] aloud instead of acting it.
# The first run asks for permission to use speech recognition. Fix a file with
# scripts/voicecheck/cut.py, using the word timings in the .jsonl to find the cut.
#   scripts/voice-check.sh [folder of mp3s]      (default Assets/Voice)
set -euo pipefail
cd "$(dirname "$0")/.."
SRC="${1:-Assets/Voice}"
OUT="$(mktemp -d)"
APP="$OUT/VoiceCheck.app"
mkdir -p "$APP/Contents/MacOS"
swiftc -O scripts/voicecheck/main.swift -o "$APP/Contents/MacOS/voicecheck"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>voicecheck</string>
<key>CFBundleIdentifier</key><string>local.counted.voicecheck</string>
<key>CFBundleName</key><string>Voice Check</string>
<key>NSSpeechRecognitionUsageDescription</key><string>Checks the game's voice recordings for repeated takes.</string>
</dict></plist>
PLIST
codesign -s - --force "$APP" 2>/dev/null
# Speech recognition needs an app bundle with a usage description; open runs it as one.
open -W "$APP" --args "$(cd "$SRC" && pwd)" "$OUT/heard.jsonl"
python3 -I scripts/voicecheck/compare.py Assets/Voice/manifest.json "$OUT/heard.jsonl"
echo
python3 -I scripts/voicecheck/cues.py Assets/Voice/manifest.json "$OUT/heard.jsonl"
echo "Word timings: $OUT/heard.jsonl"
