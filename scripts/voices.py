#!/usr/bin/env python3
"""Generates the game's spoken lines with ElevenLabs.

  scripts/voices.py plan  [--only act1|pre20|reach|notes|classes|remarks|afterwords|trials|act4|all]             what would be made, and roughly what it costs
  scripts/voices.py make  --budget N [--only ...] [--who id]   make lines, stopping before N credits are spent

Continuity: Assets/Voice/cast.json fixes each character's voice, model, settings and seed. A line's
file is named by a hash of its speaker and words (the same id the game computes), and
Assets/Voice/manifest.json records what each file was made from. A line is only generated when it
has no file, or when its words, its direction or its speaker's cast entry have changed.

Acting: Assets/Voice/acting.txt holds a directed version of each line (audio tags, pauses, stress;
{shown|said} where the voice should say something other than the text, such as a key's name). Nothing is ever paid for twice.

The API key is read from the login keychain (service traintozone-elevenlabs); it is never printed.
Only the line being spoken and its neighbouring lines are sent.
"""
import hashlib, json, os, re, subprocess, sys, urllib.request, urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "Assets", "Voice")
CAST = json.load(open(os.path.join(OUT, "cast.json")))
MANIFEST_PATH = os.path.join(OUT, "manifest.json")
manifest = json.load(open(MANIFEST_PATH)) if os.path.exists(MANIFEST_PATH) else {"spent": 0, "lines": {}}

# Story order, so a limited budget is spent from the beginning of the game forwards.
# The numbers are positions in each person's list of replies (see `simcheck story export`); they only decide the order here.
ACT1 = ["scene/intro", "scene/tusk", "edda/", "tam/", "jory/", "pell/hail/0", "pell/hail/2", "pell/orlenne/4", "pell/errands/5", "pell/errands/7", "pell/look for him",
        "maren/hail/0", "maren/hail/1", "maren/hail/7", "maren/the drowned city/9", "maren/work/10", "maren/work/15", "maren/take it/16", "maren/take it/20",
        "hint/tusk", "hint//"]
ACT2 = ["scene/mire", "pell/hail/1", "pell/errands/6", "pell/bring some", "ilse/", "oolu/", "maren/hail/2", "maren/work/11", "maren/work/12",
        "maren/take it/17", "maren/take it/18", "maren/hail/3", "maren/hail/6", "maren/the drowned city/8", "maren/work/14", "pell/orlenne/3", "hint/mire"]
TRIALS = ["scene/trials"] + [f"scene/{c}{n}" for n in (3, 10, 20, 30) for c in ("war", "clr", "pal", "rng", "shd", "dru", "mnk", "brd", "rog", "shm", "nec", "wiz", "mag", "enc")] + \
         [f"scene/{t}{n}" for n in (1, 2) for t in ("hold", "walk", "pets")] + \
         [f"scene/{t}{n}" for n in (1, 2, 3) for t in ("dread", "leash", "fire", "thorn")] + \
         ["scene/watch", "scene/sleepless", "scene/choir", "scene/tithe", "scene/colossus", "scene/smoke"] + \
         [f"scene/c{c}{n}" for c in ("war", "enc", "clr", "shm", "brd", "mnk", "pal", "shd", "rng", "dru", "nec", "mag", "wiz", "rog") for n in (1, 2, 3)]
ACT4 = ["edda/", "pell/", "ilse/", "maren/", "ysolde/", "hesk/", "tam/", "sela/", "note/ch."]
GROUPS = {"act4": ACT4, "trials": TRIALS, "act1": ACT1, "pre20": ACT1 + ACT2, "reach": ["hint/reach", "hint//"], "notes": ["note/"], "classes": ["class/"], "remarks": ["remark/"], "afterwords": ["afterword/"], "all": ACT1 + ACT2 + [""]}

def script():
    tsv = os.path.join(OUT, ".script.tsv")
    subprocess.run(["swift", "run", "simcheck", "story", "export", tsv], cwd=ROOT, check=True, capture_output=True)
    rows = [l.rstrip("\n").split("\t") for l in open(tsv, encoding="utf-8")][1:]
    os.remove(tsv)
    return [dict(id=r[0], speaker=r[1], scene=r[2], text=r[3]) for r in rows]

def spoken(text):
    """What is actually said aloud: no [keyword] brackets, no stage directions, emphasis kept as plain words."""
    text = text.replace("[", "").replace("]", "")
    def star(m):
        inner = m.group(1)
        return "" if (" " in inner and inner[:1].isupper()) else inner     # *He laughs.* goes; *was* stays
    return re.sub(r"\s+", " ", re.sub(r"\*([^*]+)\*", star, text)).strip()

def words(text):
    """A line reduced to its letters, so a script line and its directed version can be matched."""
    return re.sub(r"[^a-z]", "", re.sub(r"\[[^\]]*\]", "", text).lower())

SAID = re.compile(r"\{([^|{}]*)\|([^|{}]*)\}")

def acting():
    """Assets/Voice/acting.txt: the directed version of each line, keyed by speaker and words."""
    out, who = {}, None
    path = os.path.join(OUT, "acting.txt")
    if not os.path.exists(path): return out
    for l in open(path, encoding="utf-8"):
        l = l.strip()
        if l.startswith("## "): who = l[3:].strip()
        elif l and not l.startswith("#") and who:
            # {shown|said}: the script has the first, the voice is sent the second (a key's name, say).
            out[(who, words(SAID.sub(r"\1", l)))] = SAID.sub(r"\2", l)
    return out

ACTING = acting()

def performed(r):
    """What is sent: the directed line if there is one, else the plain words."""
    plain = spoken(r["text"])
    return ACTING.get((r["speaker"], words(plain)), plain)

def signature(c, text=""):
    return hashlib.sha1(json.dumps([CAST["model"], CAST["format"], c, text], sort_keys=True).encode()).hexdigest()[:12]

def wanted(rows, only, who):
    order = GROUPS[only]
    def rank(r):
        for i, p in enumerate(order):
            if r["scene"].startswith(p): return i
        return None
    picked = [(rank(r), n, r) for n, r in enumerate(rows) if rank(r) is not None and (who is None or r["speaker"] == who)]
    return [r for _, _, r in sorted(picked, key=lambda t: (t[0], t[1]))]

def todo(rows):
    out = []
    for r in rows:
        c = CAST["cast"].get(r["speaker"])
        if c is None or not spoken(r["text"]): continue
        m = manifest["lines"].get(r["id"])
        if m and m["sig"] == signature(c, performed(r)) and os.path.exists(os.path.join(OUT, r["id"] + ".mp3")): continue
        out.append(r)
    return out

def neighbours(rows, r):
    """The same speaker's lines just before and after in the same reply, as context for delivery."""
    same = [x for x in rows if x["scene"] == r["scene"] and x["speaker"] == r["speaker"]]
    i = same.index(r)
    return (spoken(same[i - 1]["text"]) if i > 0 else None, spoken(same[i + 1]["text"]) if i + 1 < len(same) else None)

def generate(key, rows, r):
    c = CAST["cast"][r["speaker"]]
    prev, nxt = neighbours(rows, r)
    body = {"text": performed(r), "model_id": CAST["model"],
            "seed": int(hashlib.sha1(r["speaker"].encode()).hexdigest()[:7], 16),
            "voice_settings": {"stability": c["stability"], "similarity_boost": c["similarity"], "style": c["style"], "speed": c["speed"], "use_speaker_boost": True}}
    if prev: body["previous_text"] = prev
    if nxt: body["next_text"] = nxt
    req = urllib.request.Request(f"https://api.elevenlabs.io/v1/text-to-speech/{c['voice']}?output_format={CAST['format']}",
                                 data=json.dumps(body).encode(), headers={"xi-api-key": key, "Content-Type": "application/json", "User-Agent": "voices.py"})
    with urllib.request.urlopen(req, timeout=120) as resp:
        audio = resp.read()
        cost = int(resp.headers.get("character-cost") or len(body["text"]))
    with open(os.path.join(OUT, r["id"] + ".mp3"), "wb") as f: f.write(audio)
    manifest["lines"][r["id"]] = {"speaker": r["speaker"], "scene": r["scene"], "sig": signature(c, body["text"]), "cost": cost, "text": body["text"]}
    manifest["spent"] += cost
    return cost

def main():
    a = sys.argv[1:]
    cmd = a[0] if a else "plan"
    opt = lambda k, d=None: a[a.index(k) + 1] if k in a else d
    only, who = opt("--only", "pre20"), opt("--who")
    rows = script()
    work = todo(wanted(rows, only, who))
    chars = sum(len(performed(r)) for r in work)
    by = {}
    for r in work: by[r["speaker"]] = by.get(r["speaker"], 0) + len(performed(r))
    print(f"{only}: {len(work)} lines to make, {chars} characters ({', '.join(f'{k} {v}' for k, v in sorted(by.items(), key=lambda t: -t[1]))})")
    print(f"already made: {len(manifest['lines'])} lines, {manifest['spent']} credits spent so far")
    used = {(r["speaker"], words(spoken(r["text"]))) for r in rows}
    for k in ACTING:
        if k not in used: print(f"acting.txt: matches no script line: [{k[0]}] {ACTING[k][:70]}")
    bare = [r for r in work if performed(r) == spoken(r["text"])]
    if bare: print(f"{len(bare)} lines have no direction:")
    for r in bare: print(f"  [{r['speaker']}] {r['scene']}: {spoken(r['text'])[:70]}")
    if cmd != "make": return
    budget = int(opt("--budget", "0"))
    key = subprocess.run(["security", "find-generic-password", "-a", "elevenlabs", "-s", "traintozone-elevenlabs", "-w"], capture_output=True, text=True, check=True).stdout.strip()
    spent = made = 0
    try:
        for r in work:
            # A line costs at most one credit a character: never start one that could pass the budget.
            if spent + len(performed(r)) > budget: print(f"stopping: the next line could pass the budget of {budget}"); break
            try: spent += generate(key, rows, r); made += 1
            except urllib.error.HTTPError as e:
                print(f"failed on {r['id']}: HTTP {e.code} {e.read()[:300].decode(errors='replace')}"); break
            if made % 20 == 0: print(f"  {made} lines, {spent} credits"); json.dump(manifest, open(MANIFEST_PATH, "w"), indent=1, ensure_ascii=False)
    finally:
        json.dump(manifest, open(MANIFEST_PATH, "w"), indent=1, ensure_ascii=False)
    print(f"made {made} lines for {spent} credits this run; {manifest['spent']} credits in all")

main()
