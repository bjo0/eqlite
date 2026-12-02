# The world of Train to Zone

This is the story bible: the setting, its history, the people, and how the quests and puzzles hang
on them. It contains every spoiler. The text the player actually sees lives in
`Sources/GameCore/StoryContent.swift`; this file is the reasoning behind it, and the brief for
anyone (or any speech model) giving these people voices.

## The premise in one paragraph

Three hundred years ago the river-city of **Orlenne** grew rich on a contract with a dragon. Under
the **Ember Compact**, the wyrm **Vaskyr** slept in chains beneath the mountain while its fire ran
the giants' forge, and the ruling **House of Marrane** paid a tithe for the privilege. The Compact
held "for as long as a Marrane reigns in Orlenne". When the last Regent found himself dying without
an heir, he arranged not to die. His court went into undeath with him, unasked. The city's
tide-priests drowned the lower halls to keep them in, and the city died on top of them. Everyone
since has been living inside the consequences without knowing it. The player's guild, hired to
clear orcs off a hill, pulls the thread.

## Places

| Place | In the game | What it really is |
|---|---|---|
| **Fordwatch** | The town screen | The last toll town on the river Orl. Home of the guild. |
| **The Lamplighters' Hall** | The guild hall | The guild once lit the way-lamps on the ford road at dusk. It now clears what comes down the hill. |
| **Tuskhold** (levels 1–10) | Lower Slope, Trainer's Hill, Warlord's Hall | An orc fort built on the old boundary of Orlenne's grant. The orcs are being paid to dig up the boundary stones. |
| **Orlenne**, now the **Mirefang Ruins** (8–19) | Upper Causeways, Drowned Court, Halls of the Restless | The drowned city. The frogfolk above were *asked* to keep the water down on the dead below. |
| **Emberdeep** (18–35) | Cinder Tunnels, Giants' Forge, Wyrm's Roost | Goblins who hear the wyrm dreaming, giants who are its jailers, and the wyrm. |

## The Ember Compact

Five clauses, "each resting on the one before". The order matters: two puzzles depend on it.

1. **Stone** — the boundary of the grant is marked.
2. **Tithe** — the grant is paid for.
3. **Fire** — the wyrm's fire is kept, by the giant smiths.
4. **Chain** — the wyrm sleeps in a chain drawn by the forge.
5. **Bell** — either party may call the debt by ringing it.

*This to hold for as long as a Marrane reigns in Orlenne.*

The goblin king's wyrm-speakers want the Compact unmade. They cannot reach the Regent through the
frogfolk, so they work from the bottom: pay orcs to lift the stones (clause one), put out the
giants' crucibles (clause three), and let rumour send adventurers to do the rest.

## The arc

**Act I, Tuskhold.** Ordinary guild work turns up orders in goblin script, a pay-chit, and steel
stamped with a mark nobody has struck in three centuries. Meanwhile the town's own small griefs
come out: what Edda did on Trainer's Hill, what Tam did in a bad winter.

**Act II, Orlenne.** The frogfolk turn out to be wardens, not squatters. The archivist Maren sends
the guild for the Regent's seal, then to end the Regent. He is the last Marrane reigning in
Orlenne. Killing him is a mercy and it ends the Compact. Maren knew the clause and let it happen.
*The player's victory in Act II is the cause of Act III.*

**Act III, Emberdeep.** The wyrm is waking. A goblin exile explains the singing and the forge. The
guild relights the forge to weaken the wyrm, rings the tithe bells to call the debt (which strips
the wyrm's terror), and kills it with a raid.

## People

Each has something they want, something they are ashamed of, and a way of talking that hides the
second behind the first. The `voice` line is the casting note carried in the game data.

### Edda Rourke — Guildmistress
- **Wants:** every name in the ledger to end in "went home", not a line through it.
- **Wound:** twenty years ago she was a puller. She brought half of Trainer's Hill back to her own
  camp, and Bran and Wenna Alder and Osric the Tall stood up to save her and died. She cut their
  names on a cairn and added, underneath, *I ran. They held. I led it to them.*
- **How it shows:** she teaches exactly one thing (one at a time) and jokes about everything else.
  Her hand goes flat on the ledger when the hill is mentioned. When she is moved she gets quieter.
- **Turn:** she asks the guild to see whether the cairn still stands, says she does not need to be
  told what it says, and listens to all of it anyway. She gives away her running boots.
- **Voice:** woman, fifties; low, dry, quick; northern-country vowels; jokes delivered flat.

### Tam Berrow — Grain factor
- **Wants:** to be thought generous. He is generous; that is the trouble.
- **Wound:** in the winter the river froze he sold grain to the orcs to pay a note. Every reason he
  gave himself was true. He has not slept a night through since.
- **Choice:** the guild recovers the orcs' tally sticks and decides who gets them. Give them to
  Tam and he burns them and finally sleeps ("now I'm only a man who did it, and not a man who can
  be shown to have"). Give them to Edda and she judges him privately; he finds that being known is
  also a kind of rest. Either way his greeting changes for good.
- **Voice:** man, forties; warm, hurried, West-country; laughs before the sentence ends, and the
  laugh stops when he is frightened.

### Pell — Ferryman
- **Wants:** his grandson back, and the dead left quiet.
- **Wound:** he has carried hooded goblins across at night for a fee and never asked why. He also
  ferried the tide-priests upriver after the drowning; none of them would look back.
- **Voice:** man, seventies; slow, creaky, amused; dread delivered as gossip.

### Sister Ilse Varn — Keeper of the ford shrine
- **Wants:** to know whether what her order did was kept or only abandoned.
- **Wound:** her faith has worn to a habit. Her order lost the Office of Slack and she has mumbled
  through it every dawn for forty years.
- **Turn:** a frog has the office whole. "I thought I was the last of something. I find I am only
  the worst at it. You cannot imagine what a relief that is."
- **Voice:** woman, sixties; precise, soft, tired; long pauses she does not apologise for.

### Maren Quill (Maren Marrane) — Archivist
- **Wants:** her ancestor's suffering to stop. And, underneath, for her family's crime to be
  indexed thoroughly enough to count as atoned.
- **Wound:** she found her name in a baptismal roll at nineteen and has spent eleven years
  cataloguing a city her family killed. She read the clause and "decided it was a figure of speech".
- **Tells:** a river-and-flame signet on a cord that she tucks away; she goes suddenly formal when
  she lies ("The circumstances of the closing are not well documented").
- **Turn:** after the Regent dies she confesses, takes the blame entire, and then does the work of
  finding the fifth clause. At the end she puts her real name on the archive door.
- **Voice:** woman, thirty; fast, bright, exact; enthusiasm outrunning caution.

### Hesk — Goblin tinker, exile (arrives at level 16, or once the Regent is dead)
- **Wants:** his sister back. Failing that, fewer people burnt.
- **Wound:** she started humming the wyrm's song in her sleep; he asked her to leave with him and
  "she looked at me so kindly. Like I was the one who was ill."
- **Detail:** he asks for the witchdoctors' song-fetishes to gauge how far the singing has spread.
  One is tied with a left-hand hitch, which only his mother taught. He keeps it.
- **Voice:** goblin man; quick, hoarse, sardonic; humour as armour; flat and slow about his sister.

### Met in the field
- **Jory** (Trainer's Hill, caged): Pell's grandson, sixteen, brave for four days and ready to
  stop. The witness who saw goblins hauling the stones away.
- **Oolu the Unsung** (Upper Causeways, behind the tide stones): a frogfolk mystic with no standing
  in the Froglord's court because he will not sing for war. "Uggul counts spears. I count voices."
  He holds the truth of Act II: *we did not take this city; we were asked to mind it.*
- **Regent Halvard Marrane** (the Ghoul Lord): never speaks. His confession is scratched into his
  altar, and ends *Would someone of my blood come and tell me it was enough.*
- **Forgemaster Brann**: never speaks either. His shift-slate ends *No relief has come. I do not
  sleep, because it does not.* He attacks because he takes the guild for goblins.

## Quests

Fourteen, in rough level order. `!` beside a name in town means work on offer; `?` means they are
waiting to hear how it went.

| Level | Quest | From | What it asks |
|---|---|---|---|
| 1 | One at a Time | Edda | Five pawns, pulled singly |
| 2 | The Scout's Strongbox | Edda, then Maren | A key from the grunts, the orders from the box |
| 3 | A Bad Winter | Tam (or Edda) | Four tally sticks, and a decision |
| 4 | Names on the Hill | Edda | Find and read the cairn |
| 4 | The Missing Hand | Pell | Free Jory (puzzle) |
| 6 | The Warlord's Pay | Maren | Open the vault (puzzle), bring the ingot |
| 8 | Break the Hold | Edda | Kill Krag |
| 8 | What the Frogs Keep | Ilse | Read three offices, set the tide stones (puzzle), meet Oolu |
| 8 | The Ferryman's Due | Pell | Five reed charms |
| 11 | The Regent's Seal | Maren | Open the petitioners' vault (puzzle) |
| 14 | A Marrane Lives | Maren | Light the vigil (puzzle), read the confession, kill the Ghoul Lord |
| 18 | The Singing | Hesk | Four fetishes, silence the shrine (puzzle) |
| 22 | The Jailer's Shift | Hesk | Relight the forge (puzzle) |
| 28 | The Last Clause | Maren | Ring the bells (puzzle), kill Vaskyr |

## Puzzles, and how they grow

Each one asks a little more of the player than the last. Clues are things you read in the zone;
everything read is kept in the journal (J).

| Zone | Puzzle | What is new | Solution |
|---|---|---|---|
| Lower Slope | Rukk's strongbox | Find a key, use it | Key drops from grunts and pawns |
| Trainer's Hill | Stockade pegs | Order, with the clue in one place | Shield, Spear, Horn (the drill post) |
| Warlord's Hall | Krag's banners | Order, with the clue split across two rooms | Wolf, Bear, Sheaf, Tower |
| Upper Causeways | Tide stones | Order deduced from three partial rules | Ebb, Low Water, Flood, High Water |
| Drowned Court | Audience floor | Timing: three flagstones down at once | Run the length of the hall inside nine seconds |
| Halls of the Restless | The vigil | Logic: each candle flips itself and its neighbours | Touch each of the five once |
| Cinder Tunnels | Five idols | Needs something learned in *another zone* | The Compact backwards: Bell, Chain, Flame, Scale, Stone |
| Giants' Forge | Four crucibles | Logic with uneven wiring and a cryptic hint | Second, Third, Fourth; never the First |
| Wyrm's Roost | Tithe bells | Order *and* timing, clue from an earlier zone | Sheaf, Coin, Crown, nine seconds apart |

A wrong step in an order puzzle resets it and usually brings company. Three puzzles change the
fight that follows: the vigil takes 15% off the Ghoul Lord, the crucibles take 10% off Brann now
and 10% off Vaskyr later, and the bells remove Vaskyr's fear roar.

## The field book (in-zone guidance)

Who explains the game to the player? Nobody who is standing there. The guild carries a field book,
and before a party goes anywhere the people who know the place write in its margins. The right
page "comes to mind" when it matters, in its writer's voice, as a note at the top of the screen.

It is Edda's book first: one-at-a-time is the only thing she teaches, and her notes are how a
woman who will not go back up the hill still goes up it with every party. Her note on runners ends
"Don't chase it into a camp. That's how I did it." Pell writes about Orlenne as the man who ferried
the bodies home, Ilse as the priest whose order's prayers still work on the dead, Hesk as someone
who grew up dodging giants. Seventeen notes; they are in `Sources/GameCore/SimHints.swift`.

## Voices

Speech is generated with ElevenLabs by `scripts/voices.py` and played by the game when a line is
shown: dialogue, zone-entry narration and field-book notes. A line with no recording is silent, so
the game works the same with none, some or all of the voices made. M mutes voices with the rest.

**Continuity** rests on three things:

- **One cast file.** `Assets/Voice/cast.json` fixes each character's voice id, model, settings and
  seed. Every line a character ever speaks is generated from that entry, so lines made months apart
  match. It is the only place a voice is chosen.
- **Stable line ids.** A recording is named by a hash of its speaker and words, the same id the
  game computes. Rewriting a line orphans its recording and nothing else.
- **A manifest.** `Assets/Voice/manifest.json` records what each file was made from and what it
  cost. The generator makes a line only if it has no file, or its words or its speaker's cast entry
  changed. Changing Edda's voice regenerates Edda and nobody else. Nothing is paid for twice.

Each request also carries the same speaker's previous and next paragraph as context, so a reply
split over several files is delivered as one speech. Stage directions (`*She closes the book.*`)
inside a spoken paragraph are not sent; whole paragraphs of narration go to the narrator.

**Acting** is written by hand in `Assets/Voice/acting.txt`: one directed version of each spoken
line, grouped by speaker. The model performs bracketed direction instead of reading it, so the
file is where a line gets its delivery:

- `[bracketed direction]` says how the next words are said, or names a sound the speaker makes
  (`[exhales]`, `[voice catching]`, `[a breath of a laugh]`). It has to be something you can hear.
- `...` is a pause with weight; CAPITALS stress a word.
- Direction changes inside a line where the feeling turns, which is where most of the acting is:
  Edda goes brisk to cover a kindness, Tam's laugh dies, Maren's control slips on "Please."
- Each character keeps a register across the file (Edda dry and level, Tam laughing over nerves,
  Pell slow, Ilse precise, Oolu set down a sentence at a time, the narrator close and quiet), so
  the big moments are departures from it.

The generator matches a directed line to its script line by its letters alone, so direction can be
rewritten freely without touching the story, and it reports any directed line that matches nothing
and any script line with no direction. The direction is part of what a recording was made from:
change one line's direction and only that line is made again. Direction is billed as characters,
which adds roughly a quarter to a line's cost.

| Character | Voice (ElevenLabs stock) | Why |
|---|---|---|
| Narrator | George | British, warm, storyteller |
| Edda | Lily | British, middle-aged, low and assured |
| Tam | Chris | warm, down-to-earth |
| Pell | Bill | the one old voice in the stock set |
| Ilse | Alice | British, clear, precise |
| Maren | Laura | young, quick, quirky |
| Hesk | Callum | husky trickster |
| Jory | Liam | young, energetic |
| Oolu | Brian | deep and slow |

These are stock voices, chosen from what the account already had. The accents are a compromise
(Tam and Pell should be West-country and river-drawl; the stock set has neither). Designing a
custom voice per character from the casting notes above is the obvious next step, and with this
setup costs only that character's lines again.

```
scripts/voices.py plan --only act1|pre20|all      # what is left to make, and its size
scripts/voices.py make --only pre20 --budget N    # make it, stopping before N credits
scripts/voices.py make --who edda --budget N      # one character
```

The API key is read from the login keychain (service `traintozone-elevenlabs`), never from the repo.

## Music

Music is generated with ElevenLabs (Eleven Music, `music_v2_5`) by `scripts/music.py` and played by
`Sources/TrainToZone/Music.swift`. A missing file is silence. M mutes it with the rest, and it drops
in volume while a voice is speaking.

- **Zones.** Tuskhold, Mirefang Ruins and Emberdeep each have a track of their own
  (`Assets/Music/<zone id>.mp3`), played in every scenario of the zone and repeated with a fade.
- **The theme.** `Assets/Music/theme.mp3` is one piece in six stages of 70 seconds, composed in a
  single request so that the stages share a tune: a solo flute at dawn, then oboe and strings, horns
  and snare, full brass, orchestra with choir, and finally everything at full power. The guild hall,
  the town and the adventure screen play the stage for the guild's highest level: 1–9, 10–19, 20–29,
  30–39, 40–49, 50 and up. The level cap today is 35, so the last two stages are waiting. Solo trials
  and duos have no track of their own and play the stage for the trial's level.

The descriptions each track was made from are in `scripts/music.py`. `scripts/music.py plan` shows
what would be made and what it costs (about 14 credits a second); a track is only made again when
its description changes. A new zone needs an entry in `ZONES` under its zone id.
