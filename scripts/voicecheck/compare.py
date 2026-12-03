"""Compares what was heard in each recording with what its line says, and lists those that say
something more often than written (a repeated take) or run well past it. Word timings are dropped."""
import json, re, sys
from collections import Counter
man = json.load(open(sys.argv[1]))['lines']
def words(s):
    s = re.sub(r'\[[^\]]*\]', ' ', s)          # stage directions
    s = s.replace('—', ' ').replace('-', ' ')
    return re.findall(r"[a-z0-9']+", s.lower().replace('’', "'"))
def grams(w, n): return Counter(tuple(w[i:i+n]) for i in range(len(w)-n+1))
rows = [json.loads(l) for l in open(sys.argv[2]) if l.startswith('{"') and '"file"' in l]
flag = []
for r in rows:
    e = man.get(r['file'])
    if not e: continue
    r['text'] = re.sub(r'@[0-9.]+-[0-9.]+', '', r['text'])
    exp, got = words(e['text']), words(r['text'])
    if r['err'] or not got: flag.append((r['file'], 'no transcript ' + r['err'], e['text'], r['text'])); continue
    why = []
    for n in (3, 2):
        ge, gg = grams(exp, n), grams(got, n)
        rep = [' '.join(g) for g, c in gg.items() if c >= 2 and c > ge.get(g, 0)]
        if rep: why.append(f'{n}-gram repeated: ' + '; '.join(rep[:4])); break
    if len(got) > len(exp) * 1.25 + 3: why.append(f'{len(got)} words heard for {len(exp)} written')
    if why: flag.append((r['file'], ' | '.join(why), e['text'], r['text']))
print(len(rows), 'transcribed,', len(flag), 'flagged')
for f in flag: print(f'\n{f[0]}: {f[1]}\n  wrote: {f[2]}\n  heard: {f[3]}')
