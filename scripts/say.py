#!/usr/bin/env python3
"""Speak a short message aloud with a Gemini text-to-speech voice.

    scripts/say.py "The bard's song now has a third verse."
    echo "text" | scripts/say.py
    scripts/say.py --voice Puck --style "cheerfully" "All tests pass."

Used by Claude to explain finished work to Barry out loud. Needs GEMINI_API_KEY in the
environment; if it is missing (a session started before the key was added), the export line
in ~/.zshrc is read instead. Standard library only.
"""
import argparse
import base64
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
import wave
from pathlib import Path

MODEL = os.environ.get("GEMINI_TTS_MODEL", "gemini-2.5-flash-preview-tts")
OUT = Path.home() / "Library/Caches/eqlite-say/last.wav"


def api_key():
    key = os.environ.get("GEMINI_API_KEY")
    if key:
        return key
    for profile in ("~/.zshrc", "~/.zprofile", "~/.bash_profile"):
        path = Path(profile).expanduser()
        if path.exists():
            m = re.search(r'^\s*export\s+GEMINI_API_KEY=["\']?([^"\'\s]+)', path.read_text(), re.M)
            if m:
                return m.group(1)
    sys.exit("say.py: GEMINI_API_KEY is not set (and not found in ~/.zshrc)")


def speak(text, voice, style):
    prompt = f"Say {style}: {text}" if style else text
    body = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {
            "responseModalities": ["AUDIO"],
            "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": voice}}},
        },
    }
    req = urllib.request.Request(
        f"https://generativelanguage.googleapis.com/v1beta/models/{MODEL}:generateContent",
        data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json", "x-goog-api-key": api_key()},
    )
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            reply = json.load(resp)
    except urllib.error.HTTPError as e:
        sys.exit(f"say.py: HTTP {e.code}: {e.read().decode(errors='replace')[:500]}")
    try:
        pcm = base64.b64decode(reply["candidates"][0]["content"]["parts"][0]["inlineData"]["data"])
    except (KeyError, IndexError):
        sys.exit(f"say.py: no audio in reply: {json.dumps(reply)[:500]}")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT), "wb") as w:  # Gemini returns 24 kHz, 16-bit, mono PCM
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(24000)
        w.writeframes(pcm)
    return OUT


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("text", nargs="*", help="what to say (or pipe it on stdin)")
    ap.add_argument("--voice", default=os.environ.get("GEMINI_TTS_VOICE", "Kore"),
                    help="prebuilt voice: Kore, Puck, Charon, Zephyr, Aoede, Fenrir, ...")
    ap.add_argument("--style", default="", help='delivery, e.g. "warmly" or "briskly"')
    ap.add_argument("--no-play", action="store_true", help="only write the .wav")
    args = ap.parse_args()
    text = " ".join(args.text) if args.text else sys.stdin.read()
    if not text.strip():
        sys.exit("say.py: nothing to say")
    path = speak(text.strip(), args.voice, args.style)
    if args.no_play:
        print(path)
    else:
        subprocess.run(["afplay", str(path)])


if __name__ == "__main__":
    main()
