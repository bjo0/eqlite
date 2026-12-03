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
| **Rimefall** (35–45) | Giants' Road, Rimeglass Maze, Ysmere's Hollow | Past the toll stone where the Compact ends. Frost giants hold the road; under it lies a dragon nobody chained. |
| **Sallowmere** (41–48) | Sunken Fane, Rot Garden | A scaled people tend the garden of the wyrm they pray to. |
| **The Wyrmspine** (45–50) | Bone Aerie, Hall of the Brood, Open Sky | Vaskyr's kin, who are a choir (see Act IV). Athravane is the elder the Compact meant to chain next, and could not. Ysolde Marrane has sat in the open link for three hundred years. |
| **Sathrene** (50–55, not built) | to-do 54 | The southern land over the water, where all of this was done once before, with glass, and done wrong. |
| **The Hush** (55–60, not built) | to-do 54 | The northern ice. Something under it is listening for every dragon there is. |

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
the wyrm's terror), and kills it with its own group of five or six (to-do 58: no raid below level 50).

## The weave (to-do 41): one story, and what it is really about

Everything above is true as far as it goes. It is the story the town believes. Laid over it, in
`Sources/GameCore/StoryWeave.swift`, is the story underneath. The old lines were left untouched (so
their recordings still match) and now mean something else.

**The secret.** The fire the Compact kept was never a fire. The first Marrane took the wyrm's egg
from under her while she slept, set it in the first crucible of the giants' forge, in coals just
warm enough that it would never hatch and never die, and woke her to a bargain: lie in the chain,
and it will be kept warm. The tithe was conscience money. The boundary stones were set to keep the
*city* out. What the goblins hear through the rock is not a song; it is a mother saying *I am
here* to a child she can hear and cannot reach.

Lines written before this that now carry it: the slate's "NEVER THE FIRST FIRE. IT TAKES ITS LIGHT
FROM THE OTHERS"; Brann's "I do not sleep, because it does not"; the Regent's "it is still not the
end of the paying"; the seal with "the river on top"; Hesk's sister looking at him "so kindly";
Tam's "River froze" and "The orcs had silver. I don't know where from"; Pell's "I carried some of
those priests upriver" and "Three hundred years I'd have said that river had no moods"; Edda's hand
on the ledger "like a woman holding a door shut".

**The rule of the plot: every debt the guild settles is called somewhere else.**

| The guild does this | and so |
|---|---|
| Kills Krag | His wolves, and the dog that leads them, go up into the Antler Wood |
| (The orcs lift the stones) | The Slag Quarry, where they were cut, gets up and walks |
| Kills the Froglord on the way to the seal | Oolu is short of voices to hold the water down, and must become what he refused to be |
| Kills the Regent | His court's likenesses walk in the Mirror Halls, and the wyrm wakes |
| Relights the forge | The river rises at Fordwatch, and the egg quickens |

So the three places of the Sundered Reach are no longer off the story's road: each is a bill.

**The threads, and where they cross.**

- **The lamp silver** (Edda, Sela Alder, Tam, Krag). For twenty winters Edda paid the orcs forty
  silver to stay on their hill, out of the dead-share the Hall owed the kin of its dead, including
  the orphan of the Alders on the cairn. It worked until the goblins paid steel. The orcs' silver
  that bought Tam's grain in the bad winter was the Hall's own. Fordwatch's small bargain is
  Orlenne's large one in miniature: pay a thing on a hill to keep quiet. The guild reads Krag's
  reckoning and chooses who hears first: Sela, who was owed, or Edda, who asks to tell it herself.
- **The dog** (Sela, Krag's boast about the wolves, the burned folds on the Lower Slope). Old
  Greymane is a fold guardian dog taken as a pup, collared, and talked at every day of his life
  until the sounds had edges. He taught the wolves. They lift latches, spring snares and hunt in
  file; the farmers see only uncanny wolves. They are eating the wood bare, and by midwinter the
  thirty-one are nine: the ones clever enough to go hungry and wait, whose pups watch your mouth.
  One chapter of the account is told from the dog's side. (From Barry's guardian-dog idea.)
- **The voices** (Ilse, Oolu, Pell). The guild's road through the Drowned Court cost the frogfolk
  fourteen singers. Oolu asks for Ilse's voice: "It is not worship. It is work." The frogs kept the
  verse of doubt that her order cut, and sing it loudest.
- **Hers** (Hesk, Jory's sledges, Maren). The stones were hauled home whole and stacked "facing as
  they faced", by someone who writes "she". The first stone ever cut says more than its children.
  Maren calls it a mason's error, formally, which is how she lies.
- **The ferryman** (Pell, the court roll, Ysolde). Whoever has the pole is Pell and gets what the
  last one knew. The Pell of the closing carried a woman upriver who looked for her face in the
  water and did not find it.
- **The Queen's glass** (Maren, the physicians, the Mirror Halls). The Regent's consort Ysolde saw
  the egg, begged him to give it back, and was refused: the forge would go cold and the river with
  it. She was carrying his son and did not tell him, because an heir would have let him die and
  hand the bargain on ("I will not bear a jailer"). She told the tide-priests instead. Maren is
  not a cousin's descendant; she is what Ysolde kept from him.
- **The hand** (Nix, Hesk, every trade-tongue gloss in the game). The orders in Rukk's strongbox,
  the chit in the pay chest and the wall above the idols were written in trade-tongue by one
  person so that the Lamplighters could not fail to follow: Hesk's sister, who was never lost. She
  used the guild to break the bargain, says so, and then asks without tricks for one thing more.
  She can be seen, silent, at the door of the Roost long before she will speak.

**What Barry's squad idea gave it.** The Lamplighters are the outsiders with outsized power. Each
rescue buys them standing, and the town drifts toward asking the Hall before it sneezes; Tam's
offer at the end is the warlord's temptation in a kind man's mouth. Their power runs out (mana,
steel, the town's patience) and the old skills they walked past turn out better than they
assumed: Sela's clay-pit venison against their burnt stag, the frogs' offices, Pell's sledge and
Tam's clamped turnips once the river freezes, the goblins' bellows and charcoal. And there is no
single decisive battle that makes it right.

**The end: four ways, none clean.** Two women who have both lied to the guild are each certain.

| | How | What it costs | Who wanted it |
|---|---|---|---|
| **Paid** | Lift the First Fire from the forge, lay it on the slack chain in the Roost, ring nothing. No dragon fight. | She leaves and takes her fire: the forge goes cold and the river freezes. But the drowned court rests and the singers wake. | Nix |
| **Kept** | Ring the bells, kill her, keep the forge lit | Fordwatch grows rich and the Hall becomes its garrison: Orlenne again, with the Lamplighters as its Marranes. The dead stay restless; one day it hatches. | Tam |
| **Given** | Kill her, give the egg to Nix's people | A dragon raised on the truth by those who heard its mother. Nobody knows what that makes. Maren goes under the mountain to answer for her name. | Hesk |
| **Cold** | Kill her, rake out the coals | No bargain left anywhere, in Edda's name alone. Mother and child both dead; the singers hollow; the dead unpayable for ever. | Edda |

Maren, who chose last time, will not choose. Everyone in town has a last word for each ending.

**The account.** As the story passes each turn, a chapter of prose is added to the journal under
"The account" and offered once on the next visit to town: thirteen chapters with four different
last ones. It calls Maren "the archivist" throughout; its final paragraph, in her own voice, says
"I mean me."

**New people.** Sela Alder (woodward; arrives once Krag is dead, will not enter the Hall), Nix
(met at the door of the Roost), and three who are only read: Ysolde, the physicians, Krag's
reckoning. New quests: What Krag Broke (10), The Lamp Silver (10), Fewer Voices (13), Where the
Sledges Went (17), The Queen's Glass (25), What Was Kept (28). The Last Clause now waits on The
Queen's Glass, so nobody is sent to kill the wyrm without knowing what she is.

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


## Act IV and after (to-do 56): one story from level 1 to 60

The old world is **the Orlmark**. The two lands that open after it are **Sathrene** (cap 55) and
**the Hush** (cap 60). They sit where the game this imitates had a jungle continent and an ice
continent, and keep the bones of those (old empire and its dragons; ice, giants and a sleeper),
under our own names and our own story. Act IV is written in `Sources/GameCore/StoryAct4.swift`.
Sathrene and the Hush are designed here and not built.

### What we took from Adrian Tchaikovsky, and from C. Thi Nguyen

From interviews with Tchaikovsky and from how the books are built (sources at the end):

- **World first, plot as "therefore".** He builds the world until it is robust, then lets plot
  fall out of it like ripples from one "what if". Ours: *what if dragons cannot conceive of
  taking?* Everything in Act IV follows from that one fact about them.
- **Plot is information reaching the right person at the right time.** He says most of planning
  is exactly this. So each Act IV quest is a fact carried to the one townsperson whose own life
  lets them read it: the ferryman's memory, the priest's ear for an Office, the guildmistress's
  ledger, the archivist's blood.
- **Threads that looked like side plots funnel into the centre.** The frogs' Office of Slack, the
  dead-share, Brann's unrelieved watch, the blazed oak's count, the lamp that burns at noon and
  Pell's inherited memory were six separate things. At the Open Sky they are one thing.
- **Name it early, paint it in late.** A detail is mentioned in passing and explained books
  later, often inside the run-up to a climax. See the table of plants below; each has a payoff
  assigned, and nothing is planted that is not in the table.
- **Each climax reframes the one before and widens the frame.** Valley, then range, then a dead
  empire, then the world. The level 28 secret (the fire is an egg) becomes at 50 a detail of a
  larger one (her song was one voice in a choir), and so on up.
- **The other mind is a person with a logic of its own.** The Dog chapter did this; chapter XVI
  does it for the Elder. The conflict is a misunderstanding between kinds, and the best ending is
  one side learning to say what the other can hear, not a kill.
- **He fixes the scene before the ending and lets the ending find itself.** For Sathrene and the
  Hush the penultimate scenes below are fixed. The endings are left to the writing.

From Nguyen (*Games: Agency as Art*; this is from a first pass, and to-do 55 is the proper read):
games are the art of agency, and a player takes up a goal for the sake of the struggle and puts
it down again (striving play, disposable ends); the danger is value capture, where a clear simple
score replaces the rich thing it was counting. That is already this story's subject. Edda was
"proud of the column". The Hall "goes up there for scales". So the level 50 climax asks the player
the same question the fiction asks the guild: the best fight in the game is one arch away, with
the best loot, and the better ending is to let an archivist go first. And if they do, the fight
comes back as striving play in the plainest sense: the Elder returns each season to try them, and
"nobody dies of it who doesn't insist".

### The truth under Act IV

**Dragons cannot take.** It is not forbidden; they have no word for it. Whatever a dragon wants,
it asks for, and waits. That is why the first Marrane could lift an egg from under a sleeper, why
the kin never came for Vaskyr, and why the link cast "FOR THE ELDER, WHEN SHE CONSENTS" was
carried up the mountain open. The axis of the whole story turns out to be *asked* against
*taken*: the frogs were asked, Ilse was asked; the egg, the court's likenesses, Greymane and the
dead-share were taken, each for a good reason.

**The brood is a choir.** Every dragon sings one line north through the rock, all its life: *I am
here*. Something under the ice of the Hush listens for all of them, and while it hears them all it
sleeps. Vaskyr's song to her egg was the same sentence turned to one listener, so for three
hundred years her part went unsung and the Elder, Athravane, sang two. Sevrane on the Bone Aerie
died and did not stop because she could not be spared (as Brann could not, nor the Regent). The
Tenders of Sallowmere keep Morkaleth drowsy with smoke so that he sings his part in his sleep,
and their litany has rests in it for the voices they have forgotten.

**The raids are the debt.** The guild goes up the mountains for gear, and every dragon it kills
is a voice out of the count. This is "every debt the guild settles is called somewhere else" at
its largest, and the bill is for the player's own loot.

**The raids are a ladder at 50 (to-do 58).** Vaskyr at 28 is fought by the guild's own group, with
the bells and the crucibles; there is no raid below the cap. The five dragons past the Roost are
fought by fourteen at level 50, after the trials, in order: Ysmere, Morkaleth, Sevrane, the brood
under Orrowyn, and last the Elder. Act IV still walks a group through their places between 35 and
48 to read the stone, the litany, the cairn, the lintel and the link, so the guild learns at 48
what each dragon is, and only then is offered the ladder that kills them for gear. Under *Fewer*
the Elder is the fifth voice the guild has taken out of the count, not the first.

**Ysolde is alive.** The bench-book said it at level 25: "the body, having no likeness to grow
old in, cannot finish". Her likeness was taken before she left. She put her son in a margin of
the family, climbed, and gave the Elder the one thing a Marrane understood: a hostage, but given,
and with the truth. She sat down in the gap of the open link. She learned to sing Vaskyr's part.

**The lamps.** The first article of the Hall, older than the Hall: the lamps to be lit at dusk,
ford to stone, *that we be counted*. Before Orlenne had a wall the valley was a voice in the
count, in light, and the Elder counted it kindly. The city stopped lighting them when it owned a
dragon. The Hall kept one over its door, lit at noon, for three hundred years without knowing
why. It is in the first paragraph of the first chapter of the account.

### The quests

| Level | Quest | Who can read it | What arrives |
|---|---|---|---|
| 4 (news) | Edda reads out the articles | | Plants the lamps ("that we be counted") and explains the dead-share before her confession needs it |
| 35 | **Past the Stone** (Pell, then Maren) | The ferryman's handed-down memory | Ysolde left the Compact past the stone that says where it ends. Nix scratched under it. |
| 41 | **A Part for Many Voices** (Ilse) | A priest whose order cut a verse | The Tenders' litany is one part of an Office, with rests. Killing the hierophant ends the censers. |
| 45 | **The Climbers' Book** (Edda) | A woman who keeps a ledger of the dead | The lintel is a roll. Somebody up there is short-handed, and the Hall has been striking names. |
| 48 | **Called Three Times** (Maren, at the summit; closes with Edda) | A Marrane who has stopped going formal | Ysolde, the choir, the count, and the asking |

**The level 50 climax.** Maren must tell the Elder the truth about the child, so the Act III
ending decides what there is to say: *Paid* (it is free, and there is a new small flat voice in
the north), *Kept* (a voice sits in a crucible that has not said its first word), *Given* (it
will be asked, which is more than was done for any of them), *Cold* ("She says: two"). Then the
Elder asks whether the Lamplighters will answer for the names they have struck. This is the
dead-share, at the size of dragons, put to the guild in its own articles.

| | How | What follows |
|---|---|---|
| **Lit** (`end4.asked`) | Say yes before drawing steel | The way-lamps are lit, ford to stone, for the first time in three hundred years. The Elder goes north and returns each season to try the guild (the raid stays, as a trial). Ysolde comes down as far as the Toll Stone. |
| **Fewer** (`end4.struck`) | Go through the arch and kill her | The greatest feat of arms there has been. One human voice now holds the whole count, and what listens under the ice is listening harder. |

### Plants, and where each is paid

| Planted | Where | Paid |
|---|---|---|
| The lamp that burns at noon | Chapter I, the Hall's door | 50: the first article. 60: what the lamps were an answer to |
| "That we be counted" | Edda's articles, level 4 | 50 (Edda's closing) |
| The dead-share, "not struck till it is carried" | Edda, level 4; the lamp silver | 50: owed to dragons. 60: how it is carried |
| "The body, having no likeness, cannot finish" | Physicians' bench, level 25 | 50: Ysolde. 55: how a likeness is given back |
| Sevrane, who died and did not stop | The Climbers' Cairn | 50 (Edda, Ysolde) |
| Rests in the litany; "done once before, with glass, and done wrong" | Ilse 41; Ysolde 48; Maren | 55: Sathrene |
| Pell's handed-down memory: "it isn't a thing people do" | Pell 35, and after the lamps | 60: it was a dragon's wage for carrying the first lamp oil |
| Two goblin words, *the Sleeper* and *she* | Hesk, after the summit | 60: the Sleeper was never Vaskyr |
| "The word was the one Vaskyr used to the egg" | Ysolde 48 | 60: the listener under the ice is a mother |
| The voice in the crucible (Kept), the child who will be asked (Given), the new flat voice (Paid), "two" (Cold) | The summit | 60: who is there to sing |
| Ysolde's glass, with her handwriting on it, in Maren's archive | Level 25; Maren after the summit | 55 |

### Sathrene, level 55: the answer that was a lie

The scaled people of Sallowmere are the poor cousins of an empire over the southern water that
faced the same short count a thousand years ago and solved it. They had the art the Regent's
physicians later bought: a thing is its life and its likeness, and the two can be parted. They
took the likenesses of their dragons into glass, where nothing ages, and the glass sings. A
continent of mirrors has been answering *I am here* in the voices of the dead ever since. That is
why the listener has slept through centuries of dragon-slaying. It is Orlenne's mirror halls at
the size of a country, and it is failing: a likeness says only what it said on the day it was
taken, and the listener has begun to notice that her children never say anything new.

Threads that funnel here: Ysolde's face (the art that can give it back is the art that built the
lie); the Tenders' rests; Nix, who knows what it is to make people follow handwriting; the
Regent's court, who "were not consulted". **Fixed penultimate scene:** the guild stands in the
hall of the first glass with the means to mend the choir of likenesses, which would keep the
world asleep for another age on a forgery, and with Ysolde's own likeness in their hands. The
climax reframes level 50: the count the Elder kept was already mostly glass, and she did not know.

### The Hush, level 60: who is listening

Under the northern ice is the mother of dragons. The goblins' old word for her is the Sleeper.
The line every dragon sings is what a child calls back to a mother who would otherwise get up
and look for it, and her getting up is the end of the cold world. Vaskyr under the mountain was
the same story turned over: a mother saying *I am here* to a child she could not reach. The
giants of the ice are her warders as Brann was Vaskyr's, and for the same reason no relief has
come. **Fixed penultimate scene:** the guild at the ice with everything it has gathered since
level 1 that can say *I am here* and mean it: the Elder if she lives, Vaskyr and the hatchling or
the voice in the crucible or the child the goblins raised, Ysolde, Ilse and the frogs with their
verse of doubt, the hollowed singers of Emberdeep, and a road of lamps. The question of the
ending is whether a mother can be *asked* to go on sleeping by voices that are not her
children's, and told the truth about why they are fewer. Every earlier choice changes who is
there to sing. No ending is written yet, on purpose.

### The bones of the story past 50 (not built; waiting on a play-test to 50)

Nothing past level 50 is to be built until the game has been played through to 50. This is the
skeleton to build on when that is done: for each land, the spine of quests, the climax, and what
it hands to the next. The play-test may change any of it except the rule below.

**The rule both lands keep.** Every quest is a fact carried to the one person whose own life lets
them read it, and every climax puts the question the story has asked since level 1, *asked or
taken*, to the player at a larger size and at a cost to the player's own loot.

**What the player brings in from level 50.** Two flags decide the tone of everything after:
`end4.asked` (Lit) or `end4.struck` (Fewer), and under them the Act III ending (Paid, Kept, Given
or Cold). Sathrene and the Hush never ask the player to choose these again. They count them.

#### Sathrene, 51 to 55

| Level | Beat | Who can read it | What arrives |
|---|---|---|---|
| 51 | **A voice that never says anything new** | Nix, who once made a town follow a copied hand | Across the southern water the choir is loud and exact. Nix hears what a forger hears: the same breath in the same place, every time. These are copies. |
| 52 | **The mother house** | Ilse, whose order cut a verse | The Tenders of Sallowmere are a lost mission of Sathrene's priesthood. Their rests are the voices whose glass has already cracked. The empire is not dead; it is a staff of caretakers who no longer know what they are tending. |
| 53 | **The bench the physicians copied** | Maren, with Ysolde's glass | The art in whole: how a likeness is taken, and that it can be given back. Giving one back lets the body finish. That is true of Ysolde, and of every dragon in the glass whose body is still somewhere, not finishing. |
| 54 | **Not consulted** | The Regent's court, or what walks in the Mirror Halls | The court knows what it is to be a likeness kept for a use. They are the only witnesses who can say what the glass dragons would answer if anyone asked them. |
| 55 | **The hall of the first glass** | The guild, and Ysolde | The climax, below |

**The level 55 climax.** The guild can mend the choir. It needs one thing the caretakers have
lost: a fresh likeness to tune the old ones against, and the only one in reach that has sung in
the true count is Ysolde's. Mended, the forgery holds for another age and nobody north of here
ever need learn there was a question. The trap for the player is that mending is the generous,
competent, guild-like thing to do, and it is *taking* again: the empire's answer, at the empire's
price. The other way is to let the glass go quiet, one voice at a time, each given back to a body
that can at last finish, and to carry north what is left. Ysolde's glass is hers; whichever way
it goes she has to be asked, and she may not give the answer the player wants.

| | How | What follows |
|---|---|---|
| **Mended** (`end5.mended`) | Tune the choir, with Ysolde's likeness if she gives it, or by force of arms against the caretakers if she will not | The world sleeps on a lie the guild now owns. Ysolde cannot finish. The Hush opens as a question nobody is asking yet, and the listener is the one who asks it. |
| **Quiet** (`end5.quiet`) | Give the likenesses back | The dragons of the glass die properly, a thousand years late. The count drops to almost nothing, and the truth of level 50 is reframed: the Elder was keeping a count that was already mostly glass. The Hush opens because it must. |

Raids here are the glass dragons themselves, which is why they can be fought every week: a
likeness comes back. That is the fiction for repeatable raid content, and under *Quiet* the last
fight with each is the one that lets it stop.

#### The Hush, 56 to 60

| Level | Beat | Who can read it | What arrives |
|---|---|---|---|
| 56 | **She** | Hesk, with two words of old goblin | The goblins' Sleeper was never Vaskyr. Their oldest stories are a child's account of a mother, and the goblins were the first people she was ever told about. |
| 57 | **The wage** | Pell | "It isn't a thing people do" was not a taboo. It was a contract: Pell's line was paid by a dragon to carry lamp oil up the river, so the valley could answer in light. The lamps were the first time anything that was not her child said *I am here* and was counted. It has been done before. |
| 58 | **No relief has come** | Whoever stood Brann down | The giants of the ice are warders, as Brann was, as the Regent was, as Sevrane was. The guild knows by now what such a watch costs and how one is relieved. |
| 59 | **Carried** | Edda | The dead-share, the third article, at last: a share of the take carried to the kin of the dead, the name not struck until it is. The kin of every dragon the Hall ever killed is one person, under the ice. Edda, who never had the face, goes to the door. |
| 60 | **I am here** | Everyone | The fixed scene above |

**What any ending at 60 must do**, though none is written: it counts who is there, so every flag
since level 1 is heard in it (a guild that struck the Elder and mended the glass arrives with
almost nothing true to say, and a guild that lit the lamps arrives with a road of them); it is an
asking, so it can be refused; it cannot be won by the best fight in the game, though the best
fight in the game is there for a guild that insists; and its last line belongs to a townsperson,
as each climax's has, not to the narrator.

**What this needs from the game before 50, if the play-test allows.** Nothing new has to be
planted: every thread above starts from something already in the table of plants. Two would be
stronger for one more passing mention early on, and both are single lines: Nix remarking that a
copied hand always breathes in the same place, and Pell's family being paid for something
upriver that nobody will name.

### Sources for the craft notes

- [BSFA interviews Adrian Tchaikovsky](https://bsfa.co.uk/BSFA-Interviews-Adrian-Tchaikovsky)
- [How to Write Absurdly Well, Adrian Tchaikovsky (transcript)](https://sozai.app/transcript/write-absurdly-well-adrian-tchaikovsky/)
- [Reimagining What It Means to Be Human: Adrian Tchaikovsky, Alien Ecologist (Reactor)](https://reactormag.com/reimagining-what-it-means-to-be-human-adrian-tchaikovsky-alien-ecologist/)
- [Goodreads interview with Adrian Tchaikovsky](https://www.goodreads.com/author_blog_posts/7018346-interview-with-adrian-tchaikovsky)
- [C. Thi Nguyen, Games: Agency as Art (PhilArchive)](https://philarchive.org/archive/NGUGAA)
