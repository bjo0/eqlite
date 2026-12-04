# Recordings that spoke their acting direction

To-do 83. On 3 December 2026 every recording in `Assets/Voice` (1,199 of them) was run through
macOS's on-device speech recognition (`scripts/voice-check.sh`) and what was heard was set beside
the line's text and its bracketed direction (`scripts/voicecheck/cues.py`). 55 recordings began by
saying the direction as words. Nobody has listened to them: the judgment is the recognizer's, and
in every one of these it heard several direction words in a row, in order, before the line began.

All 55 were mended the same day for no credits: the direction was at the very start with a
silence after it, so the start was cut off (`cues.py --mend`, which uses `cut.py`). The cut copies
were listened to again by the recognizer: none speaks a direction now, and each begins with the
first words of its line. The originals are in git, in the commit before the one that added this file.

What they have in common: 53 of the 55 are the narrator's trial briefings directed
`[level, a plain warning, ...]`; 117 lines carry that direction, so nearly half of them read it
aloud. "A plain warning" reads as a thing to say. Before any of these lines is made again, the
direction should be reworded to something that can only be a manner (`[level, dry, unhurried]`).
Rewording it now would change the signature of all 117 and have them made again, so it waits.

If a cut copy sounds wrong when listened to (a clipped breath, a click at the start), making these
55 again is 9,306 characters with their directions, and they cost 4,096 credits the first time.

| Recording | Speaker | Line | Heard at the start (the direction, then the line's first words) | Cut at |
|---|---|---|---|---|
| `edda-f8c18b768969cd46` | edda | `edda/hail/5` | Shut not today there are three | 2.82s |
| `narrator-21e05f9d0684ed7d` | narrator | `scene/brd10/34` | Level a plane warning a little dry two kinds | 3.85s |
| `narrator-2dfacc8b2408088c` | narrator | `scene/brd3/20` | Crawlers a plane warning a little dry crawlers then | 4.07s |
| `narrator-b7935032c013455` | narrator | `scene/cbrd1/101` | Level a plane warning a little dry a range | 4.32s |
| `narrator-68fe5d1c4820a047` | narrator | `scene/cbrd3/103` | Level a plane warning a little dry warming at the prize a bar | 5.58s |
| `narrator-f009f8c1ceeaf907` | narrator | `scene/cclr2/96` | Level a plane warning a little dry a druid | 3.97s |
| `narrator-315d4d06001b4e65` | narrator | `scene/cdru3/118` | Level a plane warning a little dry warming at the prize a drew | 5.51s |
| `narrator-5b430eebdaf6b48e` | narrator | `scene/cenc3/94` | Level a plane warning warming at the prize an enchanted | 4.47s |
| `narrator-4ac8236d60245822` | narrator | `scene/clr3/14` | A plane warning a little dry he will fight | 3.01s |
| `narrator-c3a6b100c7ca202d` | narrator | `scene/cmag1/122` | Level a plane warning a little dry a wizard | 3.74s |
| `narrator-6f96f568eb31fa43` | narrator | `scene/cmag2/123` | Level a plane warning a shaman | 2.40s |
| `narrator-c21cf342e1f61539` | narrator | `scene/cmag3/124` | Level a plane warning warming at the prize a magician | 4.30s |
| `narrator-6ae603cf5a242434` | narrator | `scene/cmnk3/106` | Level a plane warning a little dry warming at the prize a monk | 5.56s |
| `narrator-6f5ee342e237c9fa` | narrator | `scene/crng1/113` | A plane warning a little dry drew it alone | 2.99s |
| `narrator-8741c0b1a25e73c0` | narrator | `scene/crng2/114` | Well a plane warning a little dry a bar | 3.92s |
| `narrator-864f01fc0403602a` | narrator | `scene/crng3/115` | Level a plane warning a little dry warming at the prize a range | 5.59s |
| `narrator-280d62541bcac955` | narrator | `scene/crog1/128` | Level a plane warning a little dry a monk | 3.94s |
| `narrator-a857be57416e3518` | narrator | `scene/crog3/130` | Level a plane warning warming at the prize a rogue | 4.33s |
| `narrator-2de69915454b397a` | narrator | `scene/cshd3/112` | Level a plane warning warming at the prize a shadow | 4.25s |
| `narrator-382df6cc9142528c` | narrator | `scene/cshm1/98` | Level a plane warning a little dry a necromancer | 3.84s |
| `narrator-5e26da415cf62e41` | narrator | `scene/cshm2/99` | Level a plane warning a little dry a ranger | 3.67s |
| `narrator-4e5c2081e0bc30b7` | narrator | `scene/cshm3/100` | Level a plane warning warming at the prize a shaman | 4.40s |
| `narrator-ab738d21df2bd234` | narrator | `scene/cwar2/90` | Well a plane warning a little dry a ranger | 3.72s |
| `narrator-35fd0c083fade84d` | narrator | `scene/cwar3/91` | Level a plane warning warming at the prize a warrior | 4.52s |
| `narrator-f1124c9864add2df` | narrator | `scene/cwiz1/125` | Level a plane warning a little dry a bar | 3.88s |
| `narrator-93b459ff80349d91` | narrator | `scene/cwiz2/126` | Level a plane warning a magician | 2.52s |
| `narrator-a302969d877c0529` | narrator | `scene/cwiz3/127` | Level a plane warning a little dry warming at the prize a wizard | 5.51s |
| `narrator-bb052fe5dcd1601b` | narrator | `scene/dru10/32` | Charcoal a plain warning a little dry charcoal burners | 3.87s |
| `narrator-d81ab17425b3ef52` | narrator | `scene/dru3/18` | Mud a plane warning a little dry mud lumps | 3.87s |
| `narrator-38763a282323ba6c` | narrator | `scene/dru30/60` | Level a plane warning a little dry clause barely | 3.91s |
| `narrator-17d42049ddf856c5` | narrator | `scene/mnk10/33` | Level a plane warning a little dry you can | 3.58s |
| `narrator-e07989d3260e9f6f` | narrator | `scene/mnk3/19` | Level a plane warning a little dry two is | 3.64s |
| `narrator-3bd7bb959180a699` | narrator | `scene/mnk30/61` | Nothing a plane warning a little dry nothing you | 3.65s |
| `narrator-14fd506c5f09af69` | narrator | `scene/nec10/37` | Robbers a plane warning a little dry robbers and | 3.89s |
| `narrator-693290bf20c674e0` | narrator | `scene/nec3/23` | Level a plane warning a little dry they hit | 3.85s |
| `narrator-32a9636ab99035b6` | narrator | `scene/pets1/83` | Val a plane warning magician necromancer | 2.37s |
| `narrator-149ad3d66bb1ddc` | narrator | `scene/pets2/84` | So a plane warning so the | 2.15s |
| `narrator-811ef75896787988` | narrator | `scene/rng20/44` | Giants a plane warning a little dry giants cannot | 3.74s |
| `narrator-75c6b83abf8d49c2` | narrator | `scene/rng3/16` | A plane warning a little dry hedge trolls three | 3.18s |
| `narrator-1edf1f02f635c197` | narrator | `scene/rng30/58` | Nothing a plane warning a little dry nothing here | 3.66s |
| `narrator-e824a148d1d3f6fb` | narrator | `scene/rog30/63` | Bursa a plane warning a little dry versa quill | 3.58s |
| `narrator-75c09df369e954a3` | narrator | `scene/shd10/31` | Level a plane warning a little dry three fights | 3.69s |
| `narrator-33167f7a34be9a1c` | narrator | `scene/shd20/45` | Level a plane warning a little dry a frightened | 3.72s |
| `narrator-630318198b3db715` | narrator | `scene/shd3/17` | A plane warning a little dry two of his | 3.00s |
| `narrator-c69456dce02bba34` | narrator | `scene/thorn1/75` | Level a plane warning a little dry a tank | 3.64s |
| `narrator-4eae3d674de18bd9` | narrator | `scene/thorn2/76` | Level a plane warning a little dry the rat | 3.59s |
| `narrator-3b327fd1216acbf0` | narrator | `scene/thorn3/80` | Level a plane warning a little dry a piper | 3.90s |
| `narrator-7e20db60ea67360a` | narrator | `scene/walk1/85` | Level a plane warning a little dry a ranger | 3.88s |
| `narrator-1326b4dd584ffd3b` | narrator | `scene/war3/13` | For a plane warning four bouts | 2.44s |
| `narrator-470e0deeb6674da1` | narrator | `scene/watch/87` | Level a plane warning a little dry a burrow | 3.91s |
| `narrator-60a56ffabe498c0b` | narrator | `scene/wiz10/38` | Level a plane warning a little dry two of | 3.99s |
| `narrator-347a947610eb9d0d` | narrator | `scene/wiz20/52` | Well a plane warning a little dry four at | 3.98s |
| `narrator-3a31b383e390b866` | narrator | `scene/wiz3/24` | Level a plane warning a little dry glass pups | 3.91s |
| `narrator-7da5f3bfc83669a2` | narrator | `scene/wiz30/66` | So a plane warning a little dry so you | 3.36s |
| `ysolde-eeacd06cc54df7be` | ysolde | `ysolde/the link/4` | The last sentence barely said so I came up | 2.48s |

## The transcripts, kept

So that none of this needs listening to again:

- `docs/voice-audit/heard.jsonl`: what the recognizer heard in every recording as it now stands
  (all 1,199, the 55 as heard after the cut), one line each, every word with its start and end time.
- `docs/voice-audit/heard-before-cuts.jsonl`: the 55 as they were heard before the cut, direction and all.

Both lists can be made again from the first file in a second, with no listening:

    python3 -I scripts/voicecheck/cues.py Assets/Voice/manifest.json docs/voice-audit/heard.jsonl
    python3 -I scripts/voicecheck/compare.py Assets/Voice/manifest.json docs/voice-audit/heard.jsonl

The second is the list of repeated or overrunning takes: 34 on 3 December 2026, none of them looked
into here. A recording made after that date is not in the file; `scripts/voice-check.sh` listens
to a folder afresh and says where it wrote its own transcript.

