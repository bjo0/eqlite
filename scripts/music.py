#!/usr/bin/env python3
"""Generates the game's music with ElevenLabs (Eleven Music).

  scripts/music.py plan                      what would be made, and roughly what it costs
  scripts/music.py make --budget N [--only id]   make tracks, stopping before N credits are spent

One track for each zone (Assets/Music/<zone id>.mp3) and one theme (Assets/Music/theme.mp3). The
theme is a single piece in six stages, composed in one go so the stages share a tune; the game plays
the stage that suits the guild's highest level (see Sources/TrainToZone/Music.swift, which must agree
with STAGE_SECONDS here). Assets/Music/manifest.json records what each file was made from, and a
track is only made again when its description here changes.

Music costs about 14 credits a second. The API key is read from the login keychain; it is never
printed. Only the descriptions below are sent.
"""
import hashlib, json, os, subprocess, sys, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets", "Music")
MANIFEST_PATH = os.path.join(OUT, "manifest.json")
MODEL = "music_v2_5"
FORMAT = "mp3_44100_128"
PER_SECOND = 14          # credits, measured; used only to stay inside the budget

ZONES = {
    "tuskhold": (110, "Orchestral fantasy underscore for an orc hill fort above windswept farmland. 96 BPM, D dorian. "
                      "Start with just a low frame-drum march and a distant war horn call, then bring in gruff low strings, "
                      "a rough fiddle tune and bodhran, with tom-toms answering each phrase. Open air, daylight, wary but brave: "
                      "a first adventure. Natural hall reverb, live players, no synthesizers. Steady level throughout, "
                      "no big finish, ends as it began so it can repeat. Instrumental."),
    "mirefang": (110, "Dark ambient orchestral underscore for a drowned, ruined city held by frogfolk, with the restless dead below. "
                      "66 BPM, C sharp minor. Start with just dripping water, a bowed waterphone and a low bass clarinet, then bring in "
                      "glass harmonica, slow detuned harp figures, soft marimba like croaking, and a distant wordless murmur of low voices. "
                      "Murky, patient, uneasy, cavernous wet reverb. Steady level throughout, no big finish, ends as it began so it "
                      "can repeat. Instrumental."),
    "emberdeep": (110, "Heavy orchestral fantasy underscore for goblin warrens and a giants' forge deep under a volcano, a dragon sleeping below. "
                       "104 BPM, E phrygian. Start with just hammered anvils and a low taiko pulse, then bring in growling contrabasses, "
                       "muted trombones, scuttling pizzicato and wooden clackers for the goblins, and a deep male choir humming like heat. "
                       "Hot, cramped, dangerous, close stone reverb. Steady level throughout, no big finish, ends as it began so it "
                       "can repeat. Instrumental."),
}

# The theme: one tune, six stages, from a level-1 guild to a level-60 one.
STAGE_SECONDS = 70
TUNE = "the same rising four-note theme in D major"
THEME = [
    ("Dawn", ["orchestral fantasy main theme", "calm", "aspirational", "solo wooden flute melody", "soft harp arpeggios", "warm quiet strings",
              "72 BPM", "D major", "pastoral dawn", "instrumental", "no vocals", "great production quality"],
     "{solo flute states " + TUNE + ", harp beneath, very gentle}"),
    ("Setting Out", ["hopeful", "oboe and flute share the melody", "fuller warm strings", "light hand percussion", "walking pace", "instrumental"],
     "{" + TUNE + " on oboe, strings fill in, a light drum joins}"),
    ("The Road", ["adventurous", "french horns carry the melody", "full string section", "snare drum", "confident", "88 BPM", "instrumental"],
     "{" + TUNE + " on french horns, strings in full, snare drives forward}"),
    ("Banners", ["heroic", "full brass", "timpani", "driving string ostinato", "bold", "100 BPM", "instrumental"],
     "{" + TUNE + " in trumpets and horns over a driving ostinato, timpani}"),
    ("The Host", ["epic", "full orchestra", "wordless mixed choir enters", "taiko drums", "urgent", "soaring", "112 BPM", "instrumental apart from wordless choir"],
     "{" + TUNE + " with full orchestra and wordless choir, taiko underneath}"),
    ("Legend", ["epic and intense", "massive full choir", "pounding percussion", "blazing brass fanfares", "fast string ostinato", "fierce", "triumphant",
                "126 BPM", "instrumental apart from wordless choir"],
     "{" + TUNE + " at full power: choir, brass fanfares, pounding drums, relentless strings}"),
]

def jobs():
    out = {}
    for k, (secs, prompt) in ZONES.items():
        out[k] = (secs, {"prompt": prompt, "music_length_ms": secs * 1000, "model_id": MODEL, "force_instrumental": True})
    chunks = [{"text": f"[{name}]\n{text}", "duration_ms": STAGE_SECONDS * 1000, "positive_styles": styles,
               "negative_styles": ["sung lyrics", "pop", "electronic", "synthesizer"], "context_adherence": "high"} for name, styles, text in THEME]
    out["theme"] = (STAGE_SECONDS * len(THEME), {"composition_plan": {"chunks": chunks}, "model_id": MODEL})
    return out

def sig(body): return hashlib.sha1(json.dumps([FORMAT, body], sort_keys=True).encode()).hexdigest()[:12]

def main():
    a = sys.argv[1:]
    cmd = a[0] if a else "plan"
    opt = lambda k, d=None: a[a.index(k) + 1] if k in a else d
    os.makedirs(OUT, exist_ok=True)
    manifest = json.load(open(MANIFEST_PATH)) if os.path.exists(MANIFEST_PATH) else {"spent": 0, "tracks": {}}
    work = [(k, secs, body) for k, (secs, body) in jobs().items()
            if (opt("--only") in (None, k))
            and not (manifest["tracks"].get(k, {}).get("sig") == sig(body) and os.path.exists(os.path.join(OUT, k + ".mp3")))]
    print(f"{len(work)} tracks to make ({', '.join(f'{k} {s}s' for k, s, _ in work)}): about {sum(s for _, s, _ in work) * PER_SECOND} credits")
    print(f"already made: {len(manifest['tracks'])} tracks, about {manifest['spent']} credits")
    if cmd != "make": return
    budget = int(opt("--budget", "0"))
    key = subprocess.run(["security", "find-generic-password", "-a", "elevenlabs", "-s", "traintozone-elevenlabs", "-w"], capture_output=True, text=True, check=True).stdout.strip()
    spent = 0
    for k, secs, body in work:
        cost = secs * PER_SECOND
        if spent + cost > budget: print(f"stopping: {k} could pass the budget of {budget}"); break
        req = urllib.request.Request(f"https://api.elevenlabs.io/v1/music?output_format={FORMAT}", data=json.dumps(body).encode(),
                                     headers={"xi-api-key": key, "Content-Type": "application/json", "User-Agent": "music.py"})
        try:
            with urllib.request.urlopen(req, timeout=900) as resp:
                audio, song = resp.read(), resp.headers.get("song-id")
        except urllib.error.HTTPError as e:
            print(f"failed on {k}: HTTP {e.code} {e.read()[:400].decode(errors='replace')}"); break
        with open(os.path.join(OUT, k + ".mp3"), "wb") as f: f.write(audio)
        manifest["tracks"][k] = {"sig": sig(body), "seconds": secs, "cost": cost, "song": song}
        manifest["spent"] += cost; spent += cost
        json.dump(manifest, open(MANIFEST_PATH, "w"), indent=1)
        print(f"  {k}: {len(audio) // 1024} KB")
    print(f"about {spent} credits this run; about {manifest['spent']} in all")

main()
