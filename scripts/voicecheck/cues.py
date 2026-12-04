"""Lists the recordings that seem to speak their acting direction instead of acting it: words
from a [bracketed direction] heard at the place the direction stands, and not part of the line.
The recognizer mishears, so every one listed needs a listen before it is believed.
  python3 -I scripts/voicecheck/cues.py Assets/Voice/manifest.json heard.jsonl
With --mend FOLDER OUT it also tries to mend each one for nothing: where the spoken direction is at
the very start and a silence parts it from the line, a copy with the start cut off (cut.py) is
written to OUT. Run voice-check.sh on OUT afterwards to hear whether each copy is now clean.
  python3 -I scripts/voicecheck/cues.py Assets/Voice/manifest.json heard.jsonl --mend Assets/Voice out"""
import array, json, os, re, subprocess, sys, tempfile, wave
def silences(mp3, least=0.18):
    """The quiet stretches of a recording as (start, end) in seconds."""
    with tempfile.TemporaryDirectory() as d:
        wav = os.path.join(d, 'a.wav')
        subprocess.run(['afconvert', '-f', 'WAVE', '-d', 'LEI16@44100', '-c', '1', mp3, wav], check=True)
        w = wave.open(wav); pcm = array.array('h', w.readframes(w.getnframes()))
    n = 441                                     # ten milliseconds
    rms = [(sum(x * x for x in pcm[i:i + n]) / n) ** 0.5 for i in range(0, len(pcm) - n, n)]
    floor = sorted(rms)[int(len(rms) * 0.9)] * 0.03
    out, start = [], None
    for i, v in enumerate(rms + [1e9]):
        if v < floor and start is None: start = i
        elif v >= floor and start is not None:
            if (i - start) * 0.01 >= least: out.append((start * 0.01, i * 0.01))
            start = None
    return out
from difflib import SequenceMatcher
man = json.load(open(sys.argv[1]))['lines']
def norm(s): return re.findall(r"[a-z0-9']+", s.lower().replace('’', "'").replace('—', ' ').replace('-', ' '))
def tokens(text):
    """The line as words, each marked spoken (False) or direction (True)."""
    out = []
    for i, part in enumerate(re.split(r'\[([^\]]*)\]', text)):
        out += [(w, i % 2 == 1) for w in norm(part)]
    return out
rows = [json.loads(l) for l in open(sys.argv[2]) if l.startswith('{"') and '"file"' in l]
mend = sys.argv[sys.argv.index('--mend') + 1:] if '--mend' in sys.argv else None
flag, mended = [], []
for r in rows:
    e = man.get(r['file'])
    if not e or '[' not in e['text']: continue
    timed = re.findall(r"(\S+)@([0-9.]+)-([0-9.]+)", r['text'])
    got = [(w, float(a), float(b)) for raw, a, b in timed for w in norm(raw)]
    tok = tokens(e['text'])
    full, heard = [w for w, _ in tok], [g[0] for g in got]
    spoken = set(w for w, d in tok if not d)
    # Align what was heard with the line as written, direction and all: a direction word that
    # lines up with a heard word, where the line's own words do not account for it, was spoken.
    hits = []
    for a, b, n in SequenceMatcher(None, full, heard, autojunk=False).get_matching_blocks():
        for k in range(n):
            if tok[a + k][1]: hits.append((a + k, b + k))
    # Runs of two or more direction words in a row, or one word that the line never says.
    runs, cur = [], []
    for a, b in hits:
        if cur and a == cur[-1][0] + 1 and b == cur[-1][1] + 1: cur.append((a, b))
        else:
            if cur: runs.append(cur)
            cur = [(a, b)]
    if cur: runs.append(cur)
    keep = [run for run in runs if len(run) >= 2 or (full[run[0][0]] not in spoken and len(full[run[0][0]]) > 3)]
    if keep:
        said = '; '.join(f"\"{' '.join(full[a] for a, _ in run)}\" at {got[run[0][1]][1]:.1f}s" for run in keep)
        flag.append((sum(len(run) for run in keep), r['file'], e.get('scene', ''), said, e['text'], ' '.join(heard)))
        if mend:
            # The direction ends at the last of its words that was heard; the line begins at the next
            # word heard after that. Cut from the start to the middle of the last silence between the
            # two. No silence there, or the direction is not at the start: it cannot be mended this way.
            last = keep[-1][-1][1]
            end = got[last][2]
            begin = got[last + 1][1] if last + 1 < len(got) else None
            quiet = [] if begin is None or got[keep[0][0][1]][1] > 2.5 else silences(os.path.join(mend[0], r['file'] + '.mp3'))
            gaps = [g for g in quiet if g[1] > end - 0.05 and g[0] < begin + 0.05]
            # The recognizer ran the direction's last word into the line's first: take the first
            # silence that follows closely, which is where the one stopped and the other began.
            if not gaps:
                gaps = [g for g in quiet if end <= g[0] <= end + 1.2][:1]
                if gaps: begin = gaps[0][1]
            if gaps:
                at = (max(gaps[-1][0], end - 0.05) + min(gaps[-1][1], begin + 0.05)) / 2 if len(gaps) == 1 else (gaps[-1][0] + gaps[-1][1]) / 2
                # Leave a little quiet before the first word, and no more.
                at = max(at, gaps[-1][1] - 0.12)
                os.makedirs(mend[1], exist_ok=True)
                subprocess.run([sys.executable, '-I', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cut.py'),
                                os.path.join(mend[0], r['file'] + '.mp3'), os.path.join(mend[1], r['file'] + '.mp3'), '0', f'{at:.3f}'], check=True, capture_output=True)
                mended.append((r['file'], at, len(gaps)))
            else: mended.append((r['file'], None, 0))
flag.sort(key=lambda f: (-f[0], f[1]))
print(len(rows), 'transcribed,', len(flag), 'may speak their direction')
for n, f, scene, said, text, heard in flag:
    print(f'\n{f} ({scene}): {said}\n  wrote: {text}\n  heard: {heard}')
if mend:
    print()
    for f, at, n in mended:
        print(f'{f}: ' + (f'start cut off at {at:.2f}s' + (f' (the last of {n} silences: listen)' if n > 1 else '') if at else 'not mended: no silence between the direction and the line'))
