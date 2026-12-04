# To do

Things set aside for later so the current goal stays in focus. Known gaps found while building are
listed in `docs/formulas-and-status.md`; this file is for features we have decided we want.

Items keep the number they were given when added, so references elsewhere still hold. A new idea
takes the next number (107) and goes under the category it fits.

## Open, at a glance

**Waiting on a play-test** (see the section below): 93, 91, 90, 88, 87, 86, 85, 84, 83, 81, 80, 73, 71, 60, 59, 56, 53, 52, 51, 50, 49, 48, 44, 45, 20, 43, 23, 35, 37, 2, 7, 21, 39, 40, 41, 42

**Multiplayer**
- 46. Local network multiplayer: up to fourteen players together from level 1, zones that need all of them, and catching up after a missed session (for a play-test with Barry's team)

**Content**
- 54. Sathrene (cap 55) and the Hush (cap 60): the endgame again, harder (postponed until the game is played through to 50; story bones written)

**Design**
- 72. What the game teaches a child who plays it (a place to stop, ranks that end and words before numbers are built; the rest waits on to-do 46 and on Barry)
- 95. A place to stop that does not close the game and cannot be played past: a themed, narrated screen that says the town is asleep until tomorrow; skipping it is a hidden setting made when the game is created, for play testing
- 98. Does "Equip best from stash" take away a choice the player should be making? And a better way of showing each slot and the gear available for it (to be weighed and put to Barry, not built)
- 99. A sense of time passing: seasons that can be seen in different places (a fire in the hearth in winter, falling leaves in autumn) (to be thought through and put to Barry)
- 100. The game's story retold as a bedtime series: three-minute episodes for a four-year-old (to be planned and put to Barry)
- 101. The victory screen: easier to take in, with icons, speech and a proper layout (Godot front end)
- 102. The same gear drops again too often: make an item the guild already has less likely to drop again

**Platforms**
- 79. Run on Windows and Linux as well as macOS, with publishing in mind some day (Godot loads the rules on all three; on this Mac the Godot game has the battle, the Guild Hall with gear, Fordwatch, recruiting, the card's editors, choosing a zone and party, saves and waypoints, songs to read, the ledger and the trial nudges; the song stage, a few battle leftovers and the Windows and Linux builds are still to do)

**Waiting on ElevenLabs credits** (they reset on 2 January 2027)
- 62. Re-record the last 87 directed lines (about 9,900 credits)
- 89. Record Edda's note on what breaks a root, with the other new notes (a few hundred credits)
- 74. Record the remarks (about 20,400 credits)
- 67. The singing test (about 3,000 credits)
- 69. A lute figure for each bard song in a fight (a few hundred credits)
- 94. The level-up gong made with Sound Effects: one real-sounding gong, then one for each class if it is better (about 800 credits for the test; about 4,500 more for all fourteen)
- 68. Record the songbook and play it in the game (66 is done; after 67; 50,000 to 60,000 credits)
- 77. A one-minute narrated pitch: what the game is, what it aims to teach, and what else a player may learn (still to be written; about 1,000 credits to record)
- 82. Record the "In plain words" explanations (for the reset after January's, about 2 February 2027; 255 texts, 57,400 characters, so 25,000 to 57,000 credits)
- 88. New spells at a new level: the telling is built and shown; what is left is the adventurer explaining it in their own voice, plain words, and the recordings (to be written first; not yet counted)

**Leftovers from finished items** (pick up only if wanted)
- 2. Challenges: a play-through of the trials, most of which the test script cannot judge
- 55. Craft: the rest of Nguyen's writing, a stopping point for commission ranks, the roll of names

---

# Waiting on a play-test

Built and checked only by the test script, which cannot tell whether something is fun or fair.
Each of these needs to be played and reported on before more is built on top of it. When one has
been played, write what was found beside it (or say it to Claude) and it comes off this list.

- **The level-up gong (93).** Gain a level: is the gong loud and satisfying, as EverQuest's was,
  or too loud beside the rest? Does it ring long enough? Does each class's own figure over the gong
  suit the class, and is any of them unpleasant? With several gaining a level on one kill, is the
  peal (half a second apart) welcome or too much? All fourteen can be heard without playing:
  `dist/Counted.app/Contents/MacOS/Counted --gongs ~/Desktop/gongs` writes them as sound files.
- **The group growing (91).** Take one adventurer alone from level 5 to 6 (or two from 10 to 11):
  does the card that ends the fight say the group has grown, and is the line under it about
  recruiting easy to see among the level lines? Back in the Guild Hall, is the yellow plus on
  Recruit and the yellow line under the group figures enough, or too much? Recruit someone: both
  should go. Then with somebody left at home, cross the next tier: are they named?
  And the helper line under it (a recruit beside one level 6; beside two of level 11): is it
  clear, and too long for the card? Does "Make Brakka a helper" on the adventure screen do what
  is expected?
- **Stopping the voice (90).** In Fordwatch, talk to someone and press "Stop the voice" under
  their words: the voice should stop and the text stay. The button should then read "Hear it
  again". Do the same on a card in the Guild Hall (a song, a chapter, Edda closing the ledger).
  Press ⌘. while somebody is speaking, in town and in a zone. In the journal, play a field-book
  note: is the small "Stop the voice" at the top of the window where you would look for it?
- **Group and single buffs (86).** Give a druid of 9 or more auto-buff "everyone" on both Barkskin
  and Circle of Bark and take three or more out: one circle and no Barkskins. Read the green line
  under each in the spell list: does it say plainly what will happen? At 14 to 18 Barkskin is the
  stronger and is cast on each: is paying 60 each for the stronger one what you want there?
- **New spells told (88).** Gain a level that brings a spell (a druid reaching 9 gets Circle of
  Bark). Is the line in the fight noticed? On the card that ends the fight, is the telling the
  right length, and does the how and why for a buff say what you wanted to know? In the Guild
  Hall, is the yellow "new" on the roster and on the card welcome, and is "Got it" the right way
  to clear it?
- **Root and snare (87).** Root something and have somebody else throw a direct damage spell at
  it: the root should break every time, and Edda's note should come up the first time. Root a
  runner: it should turn and fight. Alone as a wizard or druid, root and burn: your own root should
  mostly hold. Is a stray bolt freeing the parked monster a lesson or a nuisance in a group?
- **One quest at a time (85).** Take work from Edda and ask her for work again before handing it
  in: she should send you back to it, and Fordwatch should show no "!" for her, while Maren and
  the others still offer theirs. Does it feel like good order or like being refused? Is "handed
  in" the right moment, or should the next piece wait until the reward is collected too?
- **Low on mana in the Briar Patch (84).** Take a level 3 druid into the first druid trial and run
  the mana down on the Big Lump. The narrator's note should come up once: does it come soon enough
  to act on, and can a new player do what it says (get ahead, sit, stand in time)?
- **Briefings that read their direction aloud (83).** Walk into a few trials (the druid's first,
  any commission's third) and hear the narrator's briefing start: it should begin with the line
  and not with "Level. A plain warning. A little dry." Does the cut start sound clean? The same
  for Edda's "There are three names in here not struck" and Ysolde's "So I came up".
- **Stats placed for you (81).** Recruit someone new and open their card: the stats should be
  numbers only, with no "+" buttons, and 20 points higher in total than the class starts with. Open
  an old save too: anyone who still had points to place should have them placed. Not looked at in
  the app, only built and run through the test harness. Is strength and stamina right for the
  rogue, ranger, monk and bard, or should some of theirs go to dexterity or agility?
- **In plain words (80).** Click "In plain words" under what someone in Fordwatch says, on a scene
  in the Guild Hall, and on a note or a chapter of the account. Do the explanations say what you
  would have wanted said, at the right reading age? The ones on puzzle clues say what the clue
  means (the order of the bells, for one): is that too much help?
- **The first death (73).** Die for the first time in a new guild, alone, so that the death ends
  the run. Edda's page about dying should be up above the "Wiped out" card and spoken. Checked only
  by the test script, which sees that the note is raised, not that it is shown or heard.
- **A new target stops the attack (71).** With attack on, any target you pick yourself (Y, Tab, T,
  F8, a click, Escape) now turns attack off, and A starts it again. Is that right for every way of
  picking, or should a click on a monster already in reach carry the attack over? While there
  is a fight, Y steps only through the monsters in it (Barry, 3 December 2026).
- **Waypoints (60).** The Guild Hall's "Keep a waypoint" button and the Saves screen's "Play from
  here". Checked only as a picture of the Saves screen. Is the hall the right place for the button,
  and is a fresh save each time you play from a waypoint what you wanted?
- **The fourteen adventurers (59).** Open Recruit and listen to each class explain itself. Are the
  people right, and the voices? Nine of the fourteen share a voice with someone in the story
  (see the item under Done); say which clash and they can be recast.
- **Trial nudges and briefings (50).** The Guild Hall shows a "Duo ready" / "Trio ready" / "Trial
  ready" button above Adventure whenever the roster can fill a trial's seats at its level and
  someone going has not won it; clicking it opens the adventure screen with that party chosen. The
  adventure list marks such trials "ready: A + B", and picking one fills the seats. Edda says a word
  in the hall the first time a duo or trio is ready. Every trial has a
  three-paragraph narrator briefing when you walk in (the place, the task, how it is done, naming
  the abilities). Recorded: 229 lines, narrator and Edda (the duo, trio-id and Edda lines since rewritten). Listen to a few.
  Do the briefings say the right thing for how each trial really plays?
- **Trials at the top (49).** No trial holds anyone back (the level gates, first at 5 and 12, then
  spread 21 to 32 by class, both felt wrong). Instead the Third Proving, the duos and the trios are
  all played at 48 to 50, and their gear is what carries a guild into the endgame. Monsters stand
  four levels under the trial (at the cap, monster health outgrows the classes). The Third Proving's
  gear grew 1.3 times. Duos: three to each pair (dread1-3, leash1-3, fire1-3, thorn1-3), each pair
  with at least one seat a full group leaves at home: Shadow Knight + Shaman; Paladin or Cleric +
  Enchanter or Bard; Rogue + Magician or Necromancer; Warrior, Paladin or Shadow Knight + Druid or
  Ranger. Trios: hold1-2, pets1-2, walk1-2. Every duo and trio seat wins its own piece (42 pieces,
  `World.seatRewards`), near what the last raids drop, with a proc, a click or a spellcasting
  focus; the hardest of each pair gives the best. The nudges: Edda's word once when the first
  becomes ready, the Guild Hall's "Duo ready" button, the "ready" tags, and the gear named in each
  briefing. On stock scripts the duos and trios play about as before or a little easier (thorn,
  hold and walk now win; fire and pets2 still lose). Do the prizes pull you into them, and is the
  gear right beside the raids'?
- **Party cards (51).** Health and mana bars show the raw numbers; each pet has its own health bar
  under its owner. Not yet looked at in the app.
- **Commissions (52).** Gear for one class, won by others, at 48 to 50. The Long Watch (a druid
  keeps six level-14 recruits alive against a swarm with thorns, skin and heals) opens the rest,
  and afterwards Edda explains power-levelling with a druid helper. All fourteen classes have a
  chain of three now (solo, pair, claim), each piece locked to the class it is for, and every class
  solos once for somebody else. Five fights are what the gear is for: the Sleepless King (warrior,
  enchanter), the Lightless Choir (cleric, paladin, druid), the Tithe-Taker (shadow knight,
  necromancer, shaman), the Glass Colossus (monk, rogue, ranger) and the Smoke That Walks (wizard,
  magician, bard). The four new ones heal themselves fast under half their health, and the twelve
  new classes' pieces are made against their fight (30% more damage dealt there and 10% less taken,
  for each piece). On stock scripts each is lost in plain gear or with one class's pieces and won
  with all three (`simcheck gearcheck`). The chain trials are a floor on stock scripts as usual
  (most lose). None of it has been played. Is the shape right (solo, pair, claim)? Is the Watch a
  good first lesson? Do the fights read as needing the gear, and is "made against one enemy" a
  bonus you want on gear, or does it feel like a key for a lock?
- **Endgame pacing (53).** Three things. (1) The Sleepless King and the last two Wyrmspine raids
  (The Hall of the Brood, The Open Sky) take the group alone: no helpers; the adventure list marks
  them "no helpers". (2) Once anyone reaches 50, everyone learns faster: a seventh more experience
  for each adventurer at the cap, up to double at seven, shown in the Guild Hall. (3) Commissions
  can be won again and again: each win raises its rank (up to 6), monsters a fifth tougher and a
  tenth harder-hitting per rank, and gives the piece again, a tenth stronger per rank. The list
  shows the rank. Is double at seven the right top, and do ranks climb at a good pace?
- **Choosing a class (48).** Recruit opens a full class guide: the classes grouped by role, and
  for each one a pitch, where it excels, why play one, its catch, three ratings (alone early on,
  in a full group, easy to play), its kit and its abilities by level. With the Autoplay switch on
  (the default, remembered), the narrator reads each class's pitch as you open it; it never moves
  to another class by itself. The speaker button plays it again. Are the ratings fair to how the
  classes really play? Listen to the 14 recordings.
- **Introductions (44).** Start a new save and hail Edda, then someone out in a zone (Jory on
  Trainer's Hill). Does "Name, title." and the description before their first words read well, and
  only the once?
- **The Fordwatch key (45).** Is "! work  ? report  NEW not yet met" under the town list clear at
  a glance, and does it fit the column?
- **Past the Roost (20).** The level cap is 50 and there are three new places: Rimefall,
  Sallowmere and the Wyrmspine. Nothing in them has been played by hand. Do the new spells from
  36 to 50 arrive at a good pace? Are the three dungeons fair for six? For each of the six raids:
  is the dragon's one trick clear, does gear from the dungeon before it make its breath bearable,
  and do the two puzzles (three horns, four censers) read from their clues? Athravane is meant to
  be a coin-toss for twelve at 50 in ordinary gear: is she?
- **Several saves (43).** Does your old guild appear as "First guild" with everything in it? Copy
  it, play the copy, and check the original is untouched. Make a new save, rename one, delete
  one (it should be in the Trash). Is opening on the Saves screen each time welcome or a nuisance?
- **No more races (42).** Load your existing save: does every character still have sensible
  stats and the points you placed? Recruit a new warrior and a new caster: do the first Tusk
  camps feel fair, and are the warrior trials now too easy?
- **The Sundered Reach (23).** Are the three places hard enough with the usual group and fair
  with the right one? Do the "Bring:" line, the yellow traits under a target and the field-book
  notes make it clear why? Listen to the nine new recordings.
- **Two thirds (35).** Is the level it asks for right (24 in a group whose middle is 35, 8 at
  12)? Is the warning on the adventure screen clear, and does it send you somewhere sensible?
  Listen to Edda's recording of the note for it.
- **Feign death (37).** Does lying down and watching them leave furthest-first feel right? Are 3
  seconds between leavers, and 9 more for the nearest, enough time to stand up in?
- **The level 30 solo trials and level 20 trios (2).** Seventeen new problems, none played. For
  each: can it be won the intended way, and is it too easy any other way? The mending rates are
  first guesses. The monk's (The Slow Wardens) is the only one checked as intended.
- **Resists by element (7).** Does fire gear from Emberdeep make the wyrm's breath bearable
  without making it trivial? Is the wyrm too hard now that it turns aside half of all fire?
- **Notes read aloud (39).** Once recorded: is each writer's voice right (the orcs, the goblins,
  the Regent, Brann, the court of Orlenne)? Is hearing a long note such as the Compact welcome?
- **Reading the fight at a glance (40).** Can you tell each effect tile apart without hovering?
  Are the resist and weakness tiles clear, or did the yellow sentence say it better?
- **Graphics (21).** Everything that moves, which a screenshot cannot show: the bolts by kind of
  spell (fire, frost, poison, a spell on the mind, a hold), the fog easing back as you walk, the
  firelight on a lit brazier. And by eye: the doubled sprites, and the new frames on the panels.
- **The woven story (41).** Read it as a player would. Does the secret land, and is it fair: can
  you look back and see it was there? Is the choice at the end a real one, or is one answer
  plainly right? Is a chapter of the account welcome on coming back to town, or in the way? Do the
  new quests show up when they should (Sela after Krag; the letter from Pell at 26 after The
  Queen's Glass)? Play the give-it-back ending at least once: lift the First Fire in the Giants'
  Forge, lay it on the Slack Chain in the Roost. Listen to the
  new voices too: Sela, Nix and Ysolde are new to the cast, and the chapters are long reads for
  the narrator.
- **Older, still unplayed:** the level 3, 10 and 20 trials (2).

---

# Open

## Multiplayer

### 46. Local network multiplayer

Let two or more people on the same network play in one guild's adventure together, each on their
own Mac.

An idea that would make it worth doing (Barry, 3 December 2026): one shared experience in the room.
A single Mac is the speaker for the narration and the story, and every player's game is
synchronized to it, so the story pauses happen for everyone at once and are heard together rather
than each player sitting through their own. To work out: which Mac is the speaker, what the others
show while it speaks, and who may move the story on.

**What it has to do** (Barry, 3 December 2026). The aim is a play-test with Barry's team at work,
at their next team bonding session, so this is what "done" means for a first version:

- **Many players from level 1.** Everyone starts together and levels up together. Today a guild
  sends one adventurer out at level 1 and only reaches six at level 40 (`GroupRules.tiers`), so
  the game as it stands gives a room of people nothing to do together for a long time. With
  several players that rule has to give way: each player brings an adventurer from the start.
- **Up to fourteen at once in the beginner zones.** The first zones scale to however many are
  playing, from two to fourteen (one of each class is fourteen, which is the size of a raid today).
- **Everyone is needed.** At any size the zone can only be beaten if all the players who are there
  work together; it must not be something the strongest three can carry while the rest watch. Mild
  at the start, and asking more of the group as it levels.
- **Catching up.** Somebody who misses a session must not be left behind. Barry's first thought:
  they gain the levels the group gained while they were away, but none of the gear.
- **Playing alone stays.** A playthrough by one player has to go on working as it does now.
  Whether one playthrough can be both, played alone on some days and together on others, is open:
  Barry is flexible but leans toward fixing each playthrough as one or the other when it is begun.

To work out before building:
- Whether a playthrough is fixed as solo or multiplayer when it starts (Barry's leaning), or can
  move between the two. Fixing it means the group rule, the zone scaling and catching up only ever
  have to be right for one kind of guild at a time.
- How a zone scales: more monsters, tougher ones, or more to do at once (several pulls, a puzzle
  that needs hands in different places). Only the last makes every player necessary.
- What "needed" means for fourteen at level 1, when each class has two or three abilities.
- Whether a player is one adventurer or may bring more, and what fills the seats when fewer than
  the zone wants turn up.
- How loot is shared, and whether the absent player's missing gear is enough of a difference or
  too much of one.
- The story with fourteen in the room: one speaker Mac (below) and who may move it on.
- How long a session is, and how far a team should get in one.

To-do 47, the same over the internet, was dropped on 3 December 2026 (Barry's decision): the story
pauses are too long and too important for play over the internet to work.

## Content

### 54. Sathrene and the Hush: soft caps and the endgame again

**Postponed.** Barry's decision, 3 December 2026: no work on the game past level 50 until he has
play-tested through to 50. The one exception was the bones of the story, which are written in
`docs/world.md` ("The bones of the story past 50"): a spine of five beats for each land, the level 55
climax with its two endings (`end5.mended`, `end5.quiet`), and what any ending at 60 has to do.

Level 50 becomes a soft cap. Once the guild has beaten the old world's level 50 content (the last
Wyrmspine raids, the Sleepless King), Sathrene opens and the cap rises to 55. There the endgame
repeats at higher difficulty: a Third Proving, duos, trios and commissions again, each harder and
stranger than before, with gear a step above. Beating Sathrene's top opens the Hush, with a cap of 60,
and the same again, crazier still. To work out when we build it: what exactly unlocks each (which
fights, and does the whole guild or one character need to have won them), new zones and raids for
50 to 55 and 55 to 60, spell lists past 50 (they stop at 50 now), how experience and the
seventh-per-capped-adventurer boost count against a cap that moves, and whether a commission's
rank carries over or starts again. The story for both is designed in `docs/world.md` ("Sathrene, level
55" and "The Hush, level 60"), with a climax at each cap and every thread it has to pay off listed.

## Platforms

### 79. Run on Windows and Linux as well as macOS

Asked for (Barry, 3 December 2026): make the game cross-platform, macOS and Windows and Linux too
if that is achievable, because "maybe someday I publish this". He doubts a console would suit it,
since the game leans on the keyboard, and wonders whether it needs rewriting on an engine such as
Unity.

Where it stands: `Sources/GameCore` (the simulation, the story, every line and rule, about
two-thirds of the code) imports nothing but Foundation and was kept free of any screen on purpose,
and Swift itself builds on Windows and Linux, so `simcheck` may well run there as it is (not
tried). `Sources/Counted` is the part that is Apple's alone: SwiftUI for the menus, SpriteKit for
the battle, AVFoundation for sound. To work out: whether to keep GameCore in Swift and write a new
front end over it for the other systems, or to move everything to an engine (Godot or Unity),
which means rewriting GameCore in that engine's language and re-proving it against `simcheck`;
what a controller would need for the keyboard's part; and, before any publishing, what the
ElevenLabs licence allows for the recorded voices and music. A first step that costs little:
build GameCore and `simcheck` on Linux and Windows and see what breaks.

Looked at (3 December 2026; nothing built or tried, there is no Linux or Windows machine here):

- No rewrite of the rules is needed. GameCore (13,800 lines) and `simcheck` (2,900) use only
  Foundation, and the only calls worth a second look are `String(format:)` and one
  `NSRegularExpression`, both of which exist in Swift's Foundation for Linux and Windows. The first
  step is still to build them there (`swift build -c release --product simcheck`, then
  `simcheck all`) and compare the output with the Mac's for the same seeds.
- What must be written again is `Sources/Counted`: 7,900 lines in 22 files, all of it Apple's
  (SwiftUI menus, SpriteKit battle and song stage, AVFoundation sound, AppKit keys and windows).
  The pictures are drawn in code and the sound is 1,203 mp3 files, so there is no art to convert.
- Barry's condition: no engine that charges for each download or takes a share. That rules
  nothing in that is needed. Godot is MIT-licensed: no fee, no royalty, no account, ever. SDL and
  raylib are free libraries. Unity dropped its per-install fee in 2024 but is the one that tried
  it, charges for each seat above a revenue line, and would mean rewriting GameCore in C#. Unreal
  takes 5% above a million dollars. Neither is worth it here.
- Recommended: Godot for the front end, with GameCore kept in Swift and loaded into Godot through
  SwiftGodot (an open-source bridge; macOS, Windows and Linux). Godot brings menus, text, sound,
  controllers and the export to all three systems, and it would replace the Mac front end too, so
  there is one front end and not two. To prove first: that SwiftGodot builds and loads on Windows.
- Second choice: Swift with SDL. No engine at all, but every menu, scrolling text and button
  would be made by hand, and this game is mostly menus and text.
- Costs that are not the engine's: Steam takes $100 for each game and 30% of sales; itch.io is
  free and the share is the seller's to set (down to nothing); Apple's notarizing is $99 a year;
  a Windows signing certificate is optional. None is charged for each download.
- Still to read before publishing: the ElevenLabs terms for the recorded voices and music (what
  the plan they were made on allows to be sold).

The first step is done (3 December 2026): Godot loads the rules on all three systems.

- `godot/bridge` is a small package of its own that builds GameCore and SwiftGodot into one
  library; `godot/` is a Godot 4.7 project with nothing in it but `check.gd`, which asks that
  library to play the first three scenarios of `simcheck all`; `scripts/godot-check.sh` builds
  it, runs Godot with no window and compares the answer with simcheck's. It passes on this Mac
  (Godot is in `tools/godot`, which git ignores) and, through `.github/workflows/godot.yml`, on
  GitHub's Linux, Windows and macOS machines. That workflow takes most of an hour, so it runs
  only when the rules, the bridge or the check change.
- GameCore and `simcheck` built on Linux and Windows with no change to the code.
- The same seed did not play the same on the three systems: `simcheck all` differed in kills and
  outcomes. The cause was the system's own sine and cosine, which differ in the last digit. The
  rules now use `steadySin` and `steadyCos` (`Sources/GameCore/Core.swift`), plain arithmetic
  only, and the three print the same. This moved the Mac's own results for a given seed (21 of
  the 36 lines of `simcheck all`), as a different seed would; no rule changed. It matters for
  to-do 46 if players on different systems are ever to run the same fight.
- Learned on the way: on Windows the bridge needs Swift's own libraries (about twenty `.dll`
  files) beside it, and a game sent to players would carry them; Godot's editor crashed on its
  way out on this Mac and seems to have hung once on Linux, so the check does not run it;
  SwiftGodot's release build needs one check switched off under Xcode 26.5; a first build of
  SwiftGodot takes eight minutes here and far longer on GitHub.
- Not yet proven: a window. Everything so far is Godot with no screen, so nothing is known about
  drawing, sound or keys on Windows or Linux, nor about exporting a finished game. A new
  character's first weapon and chest piece are seeded from `name.hashValue`
  (`Sources/GameCore/Character.swift`), which Swift changes at every launch on every system; it
  does not touch `simcheck`, but it is not the same from run to run. The Windows part of the
  workflow uses two settings of its Swift installer that the installer says will go away.
- Next, if the port goes ahead: one real screen in Godot (the battle is the hardest and tells
  the most), seen on this Mac and in UTM for Windows.
- Decided (4 December 2026): the Mac version is to be played as the Godot game too, so that
  nearly all play testing happens on the front end every system shares. The SwiftUI and
  SpriteKit front end in `Sources/Counted` stays as the playable game until the Godot one can
  replace it, and is then retired; no screen is to be kept up twice for long.

**The battle screen is in Godot (4 December 2026).** `./scripts/godot-play.sh [scenario id]` builds
the bridge and opens it on this Mac with a stock party.
- The screen is written in Swift, in `godot/bridge/Sources/CountedBridge` (`Battle*.swift`), not
  in Godot's own language. It reads the rules directly and changes them only with the commands
  the Mac game sends, so nothing had to be copied across a boundary. A rebuild takes ten seconds.
- Carried over from the Mac game: the painted ground, every sprite and object (the same text
  grids, now turned into plain bytes with no Apple code: `SpriteArt.swift`, `TerrainArt.swift`,
  `PropArt.swift`), fog of war, firelight, doors, the zone line, health and cast bars, rings,
  consider colours, status marks, the blows, bolts and numbers, the camera and zoom, all the sound
  cues (`Sounds.swift`), the party frames, target frame, ability bar, log, the list of keys, and
  every key and click of the battle except those listed below.
- Added after Barry's first play (4 December 2026): the spell menu and the right-click menu of
  a bar button (`BattleMenus.swift`), and the effect tiles on the party frames, the target frame
  and over heads. The Mac game's tiles use Apple's system glyphs, which exist only on a Mac, so
  the Godot game has pictures of its own (`EffectArt.swift`): one per kind of effect and per
  element, and one apiece for spells that would otherwise look alike (Fortitude a heart, Arcane
  Shield a starred shield, Barkskin a tree, songs a note).
- Also added that day: the right-click menu of a party frame (how much of the script runs, mana
  kept back), and on the target frame the consider meter and the tiles for what a monster
  resists, is weak to, cannot have done to it, and whether it mends.
- Also that day: the card offered after a win (leave or stay) and the summary of the run
  (`BattleEnd.swift`). The summary's button closes the game, there being no Guild Hall yet, and
  nothing is saved. Long lines in the log now wrap.
- Also that day (`BattleStory.swift`): talking to people (numbered questions, Esc for farewell),
  what a place is like as you walk in, things read, the journal (J), the quests-here list, the
  field book's notes as cards, the recorded voices for all of these, and the music (the zone's
  track, or the theme at the stage for the zone's level, quieter while someone speaks). The
  recordings are read from `Assets/Voice` and `Assets/Music` beside the project; a built game for
  another computer will need them packed in, which is not done.
- Not carried over yet: folding a conversation away to one moving line so the game can be played
  while they talk, the "in plain words" button, watching Lark sing a song (the sheet can be
  read), and moving the panes.
- The first screens outside a battle (4 December 2026). The game now opens on the Guild Hall
  (`Game.swift`, `Hall.swift`): the roster, the adventurer being looked at (stats, what is worn,
  skills, abilities) and the stash, all shown and none of it changeable yet. Adventure
  (`Adventure.swift`) lists every zone and trial and picks the party and helpers by the Mac
  game's rules. Entering starts the battle with the guild's own adventurers; its summary card
  leads back to the hall, says what those who went have to say (spoken), and the run is written
  into the save as the Mac game writes it (`Guild.swift`: levels, loot, quests, rewards, trials
  passed, commission ranks, remarks heard).
- Saves: the same files as the Mac game's, in Godot's own folder for the game (on this Mac
  `~/Library/Application Support/Godot/app_userdata/Counted/saves`). The first time it runs with
  none of its own it copies in the Mac game's saves and leaves those where they are; from then
  on the two are played apart. It opens the save played last.
- `./scripts/godot-play.sh` with nothing after it opens the hall; with a scenario's name it opens
  the test battle with its stock party, as before, and saves nothing. `--hall --saves <folder>`
  plays from another folder of saves (used for testing, so Barry's are not touched), and
  `--press` there takes `a` (adventure), `e` (enter), `n` (next adventurer), `w` (wheel down).
- Fordwatch and recruiting are built (Town.swift, Recruit.swift). Fordwatch (button in the hall,
  or F) lists who is in town with their `!`, `?` and NEW marks, the journal beside them, and a
  "Read on" button when a chapter has come due; clicking someone (or their number) opens the
  same conversation card as in a battle, with the recorded voices, and what is said is paid for
  and saved at once. Recruiting (button in the hall, or R; opened by itself for an empty guild)
  has the classes by job, each one's page (who speaks for it, the pitch read aloud with
  autoplay, where it excels, the catch, pips, kit, abilities by level), a name that follows the
  class until one is typed, and one of each class. J in the hall opens the journal. Talking,
  cards, the journal and the voice are now one piece of code shared by the battle and the hall
  (Telling.swift). `--press` in the hall also takes `f` (Fordwatch), `t` (talk to the first
  person), `1` `2` (ask), `x` (Esc), `j` (journal), `r` (recruit), `c` (next class), `R` (recruit them).
- Not in the Godot town yet: the journal's "Go to ..." buttons, the yellow words in speech as
  things to click, "in plain words", and "Hear it again".
- The card's editors are built (Editors.swift), each change saved as it is made: where they
  stand (a menu beside the name), a tick on each known ability for the numbered bar, auto-buff
  (a menu: off, everyone, or names ticked one by one), the level a spell is cast at (minus and
  plus), "Got it" for newly learned spells, the hotkeys (a list, and a card with name, key,
  trigger and commands to type into), and the script (how much they do by themselves, back-up
  spells, and each rule's condition, number, action, order and removal; reset asks twice).
  Menus are drawn by the game itself on a layer above everything. `--press` takes `p` (open an
  auto-buff menu) and `k` (open the hotkey card).
- The list of saves is built (Saves.swift; the Saves button beside the save's name in the
  hall): play, rename (typed in place), copy, delete (asked twice; the file goes to the Trash on
  a Mac), new save, "Keep a waypoint" of the save being played, and "Play from here" on a
  waypoint. Opening a save that has not started plays Edda's greeting once, then an empty guild
  is sent to choose its first adventurer. `--press` takes `v` (saves), `y` (keep a waypoint),
  `N` (new save).
- The evening's events are built (Evening.swift). Home from a zone, one thing at a time: Edda's
  word the first time the guild can field a duo or trio (and when the watch is done), then the
  song Lark has ready (its sheet put up to read, with its setting and tune, and kept in the
  journal; one an evening, none after something grave), then Edda closing the ledger after a
  story beat or a few adventures ("Carry on" or "Stop for tonight", which saves and closes the
  game). The hall's left column shows "Lark has a song" and "Edda has closed the ledger" while
  they stand. `--press` takes `S` (sing the song that is due) and `L` (close the ledger).
- Outside a battle, still to build: watching Lark sing (the song stage; only the sheet is shown).
- Putting the game together to hand to someone (`scripts/godot-package.sh`): makes
  `dist/godot/Counted-<system>/` for the system it is run on, holding the project and the
  rules (`game/`), the recordings (`Assets/`, beside the project, where the game already
  looks), Godot itself (`engine/`) and something to double-click (`Counted.command`,
  `Counted.sh` or `Counted.bat`). On this Mac the folder is 548 MB (the engine is 333 MB of
  that, being Godot's whole editor), runs from a copy outside the repository, and plays its
  music and voices. The rules built on one system run only there, so
  `.github/workflows/godot.yml` now makes all three after its check, tries to open each in a
  window (OpenGL drawn in software, since those machines have no graphics card) to take
  pictures of the hall, recruiting and a battle, and keeps the folders and pictures to
  download from the run. Not yet run there: it needs a push. Still to do after that: a
  smaller game made with Godot's export templates, with its own name and icon; signing.
- The battle's leftovers are built. A conversation or anything read has "In plain words" where
  the rules give it a gist, and "Hear it again" once the voice is quiet (both in town as well).
  In a battle, "Play on while they talk" folds a conversation to one line at the top that keeps
  pace with the voice; click it for the full text, or its cross to stop the voice. "Arrange
  panes" (last line of the controls pane) makes the party, target, controls, ability bar and
  log each a handle to drag; "put back" returns one to its own place; where they are left is
  kept in settings.txt. Panes move but are not resized, unlike the Mac game. `--press` in a
  battle takes `&` (arrange, with two panes moved), `{` (talk to Edda) and `|` (fold).
- Checked here: three pictures taken by the game itself (`--shot`), one outdoors, one indoors
  with fog and firelight, and one after keys were pressed by a script (`--press`) through the
  same path as the keyboard, which targeted, attacked and killed a wolf. Sound played with no
  errors reported, but nobody has listened to it. Nobody has yet played it by hand.
- Not checked: Windows and Linux. The new code has only been built on this Mac; GitHub will
  build it on the other two when it is next pushed, and that run has no screen.
- The Godot copies of the art and sound are copies. Until the Mac front end is retired, a sprite
  changed in `Sources/Counted/Sprites.swift` must be changed in `SpriteArt.swift` as well.

No machine was needed for that first step: `.github/workflows/simcheck.yml`
builds `simcheck` on GitHub's own Linux, Windows and macOS machines at every push, runs
`simcheck all` on each and compares what the three print. The repository is public, so it costs
nothing. To see a front end on Windows or Linux later, UTM (free) runs both in a window on this
Mac; a tester with a real PC is still wanted before publishing.

Not needed for a friend with a Mac (3 December 2026): an Intel MacBook is served by
`./scripts/make-app.sh --share`, which builds for both kinds of Mac (see
`docs/sending-the-game.md`). This to-do waits for a tester on Windows or Linux, or for publishing.

Town journal as a sidebar (4 December 2026, after Barry missed it in a playthrough): in Fordwatch
the journal is again a column down the right, as in the Mac game, and each unfinished goal that
names a place has a yellow "Go to <place>" row under it, which opens the adventure screen with
that place chosen (`goPlace` in `Town.swift`; the rows are made in `journalBody`, and a battle
offers none). The middle says who to speak to. Checked by the game's own pictures with a test
key (`G`), not by a hand click. Still left in town: the clickable yellow words.

The battle's controls and the way out (4 December 2026, from Barry's new playthrough: walking
through the zone line did not leave, there was no way to leave at all, and the corner list of
words was not the Mac game's controls). The Controls pane is rebuilt as buttons, as in the Mac
game (`controls` in `BattleHUD.swift`): pause and the four speeds, Follow, Camp here, Release,
when the group attacks (a click moves through the three rules), Keys, Sound, Fog of war, Field
book, Journal, Arrange panes, and one row that is "Leave zone" out of a fight, "Run for the zone
line" in one and "Stand and fight" while running; it folds away, and a click on it no longer
falls through to the ground. Out of a fight, standing on the zone line puts up "This is the zone
line. Leave <place> (L)", and L leaves from there. By the rules the line itself only takes a
party that something is chasing, which is why walking through it did nothing; that is unchanged.
Not kept between runs yet: fog, field book and the group-attack rule. Checked by pictures of the
pane; the Leave click and the prompt at the line have not been tried by hand.
Changed the same day (Barry): out of a fight, walking onto the zone line leaves at once, with no
button and no L key (`atZoneLine`). It counts only after whoever is played has been away from the
line, so a party that starts beside it is not sent home. Not tried by hand.

Spells that are only in the menu (4 December 2026, Barry: a level 1 druid's Barkskin is easy to
miss). Until an adventurer's Spells menu has been opened in a battle, the button glows and a small
label above it names what is not on the bar ("Barkskin is only in here"); a click on either opens
the menu, and the label is gone for that adventurer for the rest of the battle (`spellButton` in
`BattleMenus.swift`). It comes back in the next battle while anything is still off the bar.
Also that day: pointing at a button of the Controls pane shows its key and what it does.

The first run that put the game together on all three (GitHub run 47433357896, 4 December 2026):
- Every step passed on Linux, Windows and macOS: the rules build and play as simcheck plays them,
  and the package script made a folder on each (about 300 MB each once zipped by GitHub).
- Linux: the game opened in a window with no graphics card (xvfb, OpenGL drawn in software) and
  saved pictures of the hall, recruiting and a battle. macOS saved its two. The pictures and the
  folders need a GitHub sign-in to download, so nobody has looked at them yet.
- Windows: the window step failed (exit 127) and saved no pictures; the step is allowed to fail,
  so the run still showed green. Likely cause, fixed: the folder held Godot's console program
  renamed to `godot.exe`, but that program only starts the plain one, which it finds by its own
  name with `_console` taken off. Both now keep their own names.
- Also fixed for Windows, found by reading: the game looked for its recordings at a path with a
  "/" put before the drive letter, so there would have been no voices or music.
- The picture steps now put the game's last lines of output in the run's public notices, so a
  failure can be read without signing in
  (`curl https://api.github.com/repos/bjo0/eqlite/check-runs/<job id>/annotations`).
- These fixes went in by accident inside commit c7240f1, whose message is about something else
  (another session committed everything that was changed at the time). Not yet pushed or run.

---

## Waiting on ElevenLabs credits

Nothing here can be done until the month's credits reset on 2 January 2027. In the order to spend
them: 62 first (it finishes work already begun), then the test in 67, which decides 68.

### 74. Record the remarks

From to-do 65. The 393 lines the adventurers say after a fight are written and directed, and none
is recorded: `scripts/voices.py plan --only remarks` counts 20,361 characters. The game already
plays a remark's recording when there is one.

### 82. Record the "In plain words" explanations (the February 2027 credits)

Barry, 3 December 2026: "voiceovers for all the 'in plain words' stuff", probably for the February
reset, since January's credits are spoken for by the items above.

From to-do 80. The plain words are shown and never spoken: 255 of them, written with `.plain("…")`
in `Sources/GameCore` (`Story.swift`, `StoryContent.swift`, `StoryWeave.swift`, `StoryAct4.swift`,
`TrialScenes.swift`, `ZonesEpic.swift`), 57,392 characters in all. The two rates seen so far
(to-do 62 at about 0.44 credits a character, to-do 74 at about one) put that between 25,000 and
57,000 credits, so it may be most of a month by itself.

- Decide whose voice reads them. One voice for all of them (the narrator, or a new plain-spoken
  one) keeps them apart from the card's own words; the speaker's own voice does not.
- Teach `scripts/voices.py` to find the `.plain` texts (a `--only plain`), give them acting
  directions in `Assets/Voice/acting.txt`, and run `plan` for the real count before `make`.
- In the game: opening "In plain words" speaks the text, it stops what the card was saying, and
  "Hear it again" has a way to repeat it. A text with no recording yet is shown and not spoken.
- `simcheck story` should then fail on a plain-words text with no recording, as it does for one
  that is missing.

### 62. Re-record the last 87 directed lines (on or after 3 January 2027)

On 3 December 2026 every spoken line that had no acting direction was given one in
`Assets/Voice/acting.txt` (400 lines), and the re-recording ran until the month's ElevenLabs
credits were gone: 313 lines were made, 87 are left. The 87 still play their old, undirected
recordings, so nothing is silent in the meantime. The credits reset on 2 January 2027.

- Run `python3 scripts/voices.py plan --only all` first; it should show 87 lines, 22,451 characters
  (narrator 13,575, Ysolde 4,189, Maren 3,042, Pell 809, Hesk 594, Orlenne 242). At the rate of the
  first run that is about 9,900 credits.
- Then `python3 scripts/voices.py make --budget 23000 --only all`, commit the new recordings and
  `manifest.json`, and rebuild the app.
- One line more than the 87 has been written since and has never been recorded: the narrator's
  word the first time a mud-lump takes hold in the druid's first trial (`hint/dru3/mudgrip`, directed
  in `acting.txt`). The same run makes it; until then it is shown and not spoken.
- Before this run, reword the direction `[level, a plain warning, ...]` in `acting.txt` (117
  lines) to something that can only be a manner: 53 recordings said it aloud and had to be cut
  (to-do 83, `docs/voice-spoken-directions.md`). Rewording makes all 117 due again, so count them
  with `plan` first and decide whether the ones that came out right are worth the credits.
- Six more never recorded: what Edda, Pell, Maren, Ilse, Hesk and Sela say when asked for work
  while a piece of theirs is still in hand (to-do 85, `<name>/holding`), directed in `acting.txt`.
- Another never recorded: the narrator's note on running low on mana in the same trial
  (`hint/dru3/lowmana`, to-do 84), directed in `acting.txt`.
- Five recorded lines were reworded on 3 December 2026 for to-do 72 and are silent until this
  run makes them again, with fourteen new story lines beside them (Edda, Maren, Pell, Hesk, Ilse,
  the narrator). All are directed in `acting.txt`. The counts above are therefore low: run `plan`
  for the real ones.
- Listen to a handful of the directed lines against their old versions before moving this to Done;
  if a direction made a line worse, change it in `acting.txt` and the line is made again.

### 92. Edda says the group has grown

From to-do 91, which tells it in plain text on the card that ends the fight. If it should be
spoken, it is Edda's to say on coming home: one short line per size (two to six), and one each for
"recruit someone" and "somebody is at home". Barry to say whether it is wanted before any is written.

### 89. Record Edda's note on what breaks a root

Asked for (Barry, 3 December 2026): the game should tell you that direct damage spells break
root, "and we can add a todo for voicing that". The note is written and shown (to-do 87,
`hint//rootbreak` in `SimHints.swift`) and directed in `Assets/Voice/acting.txt`; it has no
recording. About 480 characters, so a few hundred credits. The run of to-do 62
(`voices.py make --only all`) makes it with the other notes written the same day: the low-mana
note of to-do 84 and the six "finish what you have" lines of to-do 85. Listen to it afterwards:
it is long for a note said in a fight, and may want cutting to its first three sentences.

### 67. The singing test (on or after 2 January 2027)

From to-do 61. About 3,000 credits. Decides how to-do 68 is done, or whether it can be.

Take one short song from to-do 66 and make it three ways, as set out in
`docs/humor-and-music.md`:
- A. Eleven Music with the lyrics and a description of the singer.
- B. The same, with the vocal split off and converted to Lark's voice by Voice Changer, then laid
  back over the accompaniment.
- C. A rough sung guide recorded at a microphone (Barry, or anyone) converted to Lark's voice,
  over a lute bed.

Listen for: whether Voice Changer keeps the tune, whether it still sounds like Lark, what
stem separation costs, and whether the singer in A holds from one song to the next. Also try a
single spoken line with `[sings]` for a hummed aside. Write down what was found and what each
cost, and choose.

Competes with to-do 62 for January's credits (62 needs about 9,900).

### 69. A lute figure for each bard song in a fight

From to-do 61. A few hundred credits (Sound Effects, 40 a second).

A bard's song is a 3-second cast repeated all fight, so it cannot be sung each time. Give each
kind of song (march, hymn, anthem, lullaby, chant, chain, binding, psalm, discord) a short lute
phrase of its own, played quietly when Lark begins it, so a player can hear what she is weaving
without looking. Decide by ear whether every cast plays it or only a change of song.

### 94. The level-up gong made with Sound Effects

Asked for (Barry, 3 December 2026), after to-do 93: "is this a job for elevenlabs? if so put it
on the todo with the reference notes."

Yes, probably. The gong of to-do 93 is built from sine waves: it can be loud and it can ring, but
a real gong is thousands of partials that swell and wander, and a model trained on recordings
gets that weight for nothing. Sound Effects is the right tool (the same one as to-do 69), 40
credits a second, up to 30 seconds, made from a written description.

**Reference notes** (what to aim for, to write the descriptions from):
- EverQuest's level-up sound, as Barry remembers it: "a satisfying and loud gong". One blow, not
  a tune. It was the loudest thing in the game, louder than the fight around it, and it gave
  players the word "ding" for gaining a level (which this game's log already uses: "DING! Brakka
  is now level 6."). Claude knows it only from descriptions and has not heard it: Barry's ear is
  the judge.
- What makes it satisfying: a hard mallet blow with no fade-in, a bright metallic crash in the
  first tenth of a second, then a long clean ring that falls away over three or four seconds, no
  echo of a room so it sits over the game's music, and nothing after it.
- It is a reference for the feeling, not something to copy: describe a gong in our own words, do
  not name the game in the description, and do not use or imitate the recording itself.
- The synthesized one to beat is `Audio.levelUp`; `Counted --gongs <folder>` writes all fourteen
  for comparing by ear side by side.
- The class figures of to-do 93 are the brief for the class versions: warrior a war drum and
  steel, cleric chapel bells, paladin a fanfare, ranger a bowstring and a horn, shadow knight the
  deepest gong and a falling tritone, druid a pipe, monk a temple block, bard a run on the lute,
  rogue a blade drawn and two coins, shaman a skin drum, necromancer two low voices sinking,
  wizard a climbing bolt and sparks, magician a rush of air and four notes, enchanter a shimmer.

**A first description to try** (to be changed by ear): "A single large bronze temple gong struck
once, hard, with a padded mallet. Loud, bright metallic attack, deep full body, long shimmering
ring fading over four seconds. Dry, close, no room echo, no music, no voice."

**To do**, in this order so the credits are not spent on fourteen of something that is no better:
1. The test: four takes of the one plain gong, 4 to 5 seconds each (about 800 credits). Barry
   listens to them beside the synthesized ones. If none is better, this to-do ends there.
2. If one is: use it for every class with the synthesized figure laid over it (no more credits),
   and listen again. That may be enough.
3. Only if the figures then sound thin beside a real gong: a take or two for each class from its
   own description (14 classes, 4 seconds, two takes: about 4,500 credits).

**To build with it**: `Audio` makes every cue at startup and reads no files, so it needs to load
a recording as a buffer (as `Music` and `Voice` already do theirs, from `Assets`), brought to the
same loudness as the synthesized gong, with the synthesized one kept for when the file is
missing. A small script beside `scripts/music.py` to make the takes, named so that a retake does
not overwrite a kept one. Check the Sound Effects licence for a game the same way the music's
was checked (`docs/humor-and-music.md`).

Waits on January's credits, after 62 and beside 69, which uses the same tool.

### 68. Record the songbook and play it in the game

From to-do 61. Roughly 50,000 to 60,000 credits for ten songs of 45 seconds with retakes, by
route B; more than a month's credits may hold, so it can be done a few songs at a time.

- `scripts/songs.py`, in the manner of `music.py` and `voices.py`: a plan and a budget, a manifest
  of what each recording was made from, nothing paid for twice.
- Playback: a song is heard where to-do 66 says, with the zone or theme music faded out, not just
  lowered, and the words shown as it is sung. Mute and skip work as for speech.

Needs to-dos 66 and 67.

### 77. A one-minute narrated pitch

Asked for (Barry, 3 December 2026): a pitch of about a minute, narrated, that explains the game,
what it aims to teach, and what else a player might learn along the way. To work out: who it is
for (a parent, a colleague at the play-test of to-do 46, a child), where it is heard (the title
screen, the start of a new playthrough, outside the game), and whether it is spoken over pictures.
What it has to draw on is written down: the aims in to-do 72, the fourteen ways of acting in to-do
70 (`simcheck afterwords ways`), and the story in `docs/world.md`. About 150 words at the
narrator's pace; recording it waits on credits like the rest.

### 88. Tell the player about the spells a new level brings

Asked for (Barry, 3 December 2026): "when you level up and get new spells, the game should tell
you about them. there should be something we do now, and something we defer to later (the
character explaining it to you), 'in plain words' versions, etc. When you get a new buff you
might want to know how to cast it on yourself (and why)."

**To do now** (no recording, no new writing by hand for every spell):
- When an adventurer gains a level that brings a spell or ability (`ClassInfo.abilities`, and a
  new rank of one already known from `SpellLadders.swift`), say so where the level is announced:
  the name, what it does (the ability's own description), and where it has gone, since a lasting
  buff goes to the Spells menu and not the numbered bar (`barByDefault`).
- For a buff, how to use it and why: cast it on yourself or on someone, or set it to be kept up
  (the buff planner, "auto-buff"), and what it is good for in a fight.
- The same on coming home, on the adventurer's card in the Guild Hall, for anything learned while
  out that has not been looked at yet.
- To settle when building: a card that stops play or a line that does not; how much is said in a
  fight against afterwards; what is said when several arrive at once (a druid at 9 gets two).

**The part to do now is built** (3 December 2026; `Sources/GameCore/NewSpells.swift`; the choices
are Claude's and none was put to Barry first):
- **In the fight**: a line in the log for each thing the level brought ("Fern: New: Root I. Holds
  a monster in place. ... It is on the numbered bar.") and "NEW: Root I" over the adventurer's
  head. A line, not a card: nothing stops play.
- **On the card that ends the fight**, under "Fern reached level 9", the whole of it for each:
  what it does (the ability's own description), where it has gone (the numbered bar, or the
  Spells menu for a lasting buff), and for a buff how to cast it (on yourself with nobody picked,
  on a friend by clicking their face or "Cast on" in the Spells menu, once for everyone if it is a
  group spell), how to have it kept up (Keep up in the Spells menu, auto-buff in the Guild Hall;
  Auto-repeat for a short one), and why (who should wear it, by what it does: thorns on whoever
  is being hit, health and armor on whoever stands in front, and so on).
- **A stronger rank** of something already known gets one line: its name and what it now costs.
- **In the Guild Hall**: a yellow "new" beside the adventurer in the roster, "New since you last
  looked: ..." at the head of Abilities on their card, and each new ability marked with the same
  where, how and why under it, until "Got it" is clicked. Kept in the save (`Character.unread`).
- Several at once are simply listed one after another.
- Nothing is written spell by spell: all of it is put together from what the abilities already
  say of themselves, so a new spell is told with no more work.
- `simcheck newspells` walks all fourteen classes from 1 to 50: 157 new abilities each told once
  at the level it is learned, the 48 buffs each with how and why, 343 stronger ranks; and a
  druid who gains a level in a fight has it said in the log.

Not seen in the app: the card, the roster mark and the Abilities panel were built and compiled,
not looked at. Not spoken: none of it has a recording, and being assembled from parts it would
need one per spell, which is the later part.

**For later** (moved here on 3 December 2026 at Barry's word, since what is left ends in recordings):
- The adventurer explains the new spell in their own voice (the fourteen of to-do 59), written
  for each class and level, with acting direction and a recording when there are credits.
- "In plain words" for each (to-do 80), and those recorded with the rest (to-do 82).
- A try-it moment: the first time the new spell would have helped and was not used, a word about it.

## Design

### 72. What the game teaches a child who plays it

Asked for (Barry, 3 December 2026): he may one day play this with his kids, so as the lessons of
to-do 55 are built in, ask of each what it teaches a child. A lens for the other design to-dos
more than a feature of its own; this item is where the thinking is written down and where
anything it turns up gets built.

Where to start, from the reading in `docs/humor-and-music.md`:
- **What the game already says.** One at a time. The healer and the hero are parts of a
  whole (Barry, 3 December 2026: not that the healer matters more; they are equally important and
  each depends on the other). Every
  class is needed by some other class (commissions). Running away is allowed. A name in a ledger
  is a person. The enemy turns out to be someone who could not be understood. Write the list out
  and decide which of these are meant.
- **What the scores say.** Levels, gear and ranks pull harder on a child than on an adult, and a
  child is less able to step back and ask whether it is still fun. Nguyen's test for a game is
  that you can put it down. Look for anything that tells a child to keep going after it has
  stopped being fun (ranks without end, the experience boost), and for natural places to stop.
- **Losing.** A trial lost costs nothing and gets a plain line on why (to-do 70) and sometimes a
  joke. That is the lesson most worth teaching and it should be checked from a child's seat: is
  the reason one a ten-year-old can act on?
- **Ways of acting.** Each class is a different way to be useful: patience, holding still,
  keeping others up, going first. Naming them (to-do 70) is a vocabulary a child can take away.
- **Playing together.** With to-do 46, a parent and a child in one guild: which pairs of classes
  let a less able player matter, and does the game ever make one player the other's helper only?
- **What a child should not have to carry.** Go through the story for what is too heavy or too
  frightening at ten (the cairn, the Regent, the dead), and decide whether that is the story's
  business or a setting.
- **The humor** already aims here (to-do 61, `docs/writers-guide.md`).

**Settled with Barry on 3 December 2026:**
- **Who and how.** A child of 7 to 9, in the same guild as a parent, each on their own Mac. So this
  rests on to-do 46 and is the best reason to build it.
- **What it should teach:** all four. Losing well; needing each other; patience and a plan; and
  the story's point (a name in a ledger is a person, the enemy was someone nobody understood,
  counting is not caring).
- **A fifth lesson: putting in the work** (Barry, later the same day). Getting good at something
  takes practice, and the practice is worth doing. He wondered whether the solo trials carry it
  and thought they come late. They do not: each class has one at levels 3, 10, 20 and 30; what
  comes late (48 to 50) is the Third Proving, the duos, the trios and the commissions. But since
  to-do 49 no trial holds anyone back, so a child can walk past all of them. To work out: how the
  early trials are offered to a child so that trying one again and again until it is solved is
  the thing praised (to-do 70), and how to keep this apart from the grind the worry below is
  about. The test from the reading: work that makes the player better is practice; work that
  only makes a number bigger is not.
- **The worry** is the pull of the numbers, not darkness, difficulty or the fighting. Three
  answers, all wanted:
  - *A place to stop.* The game offers an end to the sitting: after a story beat or a few
    adventures Edda closes the ledger for the night, and stopping is finishing, not quitting.
  - *Ranks that end.* Commission ranks and anything else that climbs for ever get a top, and
    somebody says "enough" when it is reached.
  - *Praise in words.* After a fight, how it was won and who mattered is the thing made much of
    (to-do 70), with experience and loot shown smaller beside it.
- **The child's seat grows.** They start on a class that is easy and whose mistakes are small, and
  the game opens harder seats as they show they are ready, the way trials open.
- **A wipe a child causes** keeps its loot, and the cost is that Lark may sing about it (to-do
  66): the loss becomes the story of the evening. To work out: whether that holds only with a
  young player along or for everybody, and how the game knows.

- **A sixth lesson: asking why you are still doing it** (Barry, 3 December 2026, as a thought on
  to-do 55). The game should hint that the player ask whether the reason they are still doing
  something is the right reason, or whether it is time to move on. And it should teach the sunk
  cost fallacy for real: what has been put into the game is no reason not to leave it behind.
  This goes with the place to stop and the ranks that end, and it applies to the whole game as
  well as to one evening of it.

**Built on 3 December 2026** (the parts that do not need a second player; the wording and the
numbers are Claude's choice and none was put to Barry first):
- *A place to stop* (`Sitting.swift`, `closeLedger()` in `AppModel.swift`). Coming home from an
  adventure that finished a quest, or from the third adventure of a sitting, Edda closes the
  ledger for the night: a card with her line and two buttons, "Carry on" and "Stop for tonight"
  (which saves and closes the game), and a note in the hall for the rest of the sitting. It is an
  offer and never a lock. A sitting is one run of the app. Nothing is said after something grave.
- *Asking why, and sunk cost.* On the sixth time home in one sitting she asks, once, whether the
  player is going out again because they want to or because they were already going; on the
  ninth she says that what has been put in obliges nobody to stay. After that she says nothing.
- *Ranks that end.* Commission ranks already stopped at five (`World.topRank`) and the experience
  boost at seven capped adventurers; nothing else climbs for ever. Now somebody says so: the first
  time a commission is won at its top rank Edda says "Enough", on the card.
- *Praise in words.* On the card that ends a fight, what Edda and the adventurers say comes first
  and largest; levels gained, the count of monsters and the loot come after it, smaller.
- *Losing* and *putting in the work* are to-do 70's: a plain reason for a trial lost, and praise
  for a trial won after several tries.

`simcheck afterwords` checks the order of a sitting (story beat, three, six, nine, then silence)
and the lines. Seen in the app: the ledger closing after the third time home, with both buttons,
and the smaller count on the card. The lines are not recorded.

**The list is written** (3 December 2026): `docs/what-the-game-says.md`, forty things the game
says today, each with where it is said and how loudly, and a last part of eight that may not be
meant (killing is how things get done, the numbers are the point, losing does cost outside a
trial, and others). It also notes what is missing.

**Parts of a whole, written** (3 December 2026, Barry asked for it): the healer and the one in
front owe each other, said both ways. Edda's field-book note `whole` (`SimHints.swift`), shown
once after a group with a cleric, druid or shaman makes its third kill; three remarks for the
warrior and the cleric; and six exchanges (cleric and warrior three times, druid and warrior,
paladin and shaman, shadow knight and cleric) at the head of `exchanges` in `RemarkLines.swift`.
The wording is Claude's. None is recorded; they go with to-do 74.

**Barry's marks on part 5** (3 December 2026), written into the list under each item, and what
was written for them the same day:
- 33, killing: *change*. We stand up for ourselves; it should not feel like going out to kill
  innocents. Edda says why before the first quest; two remarks.
- 34, the numbers: not sure what can be done. Nothing changed.
- 35, losing costs: *change*. A small setback, and failure is the best teacher. The rule stays;
  Edda's note on dying, the card for a wipe and three remarks now say so.
- 36, lying for a good end: *not meant*. Major consequences to reputation, made much of. Edda's
  notice on the Hall door and what a lie costs; Maren, Pell and Hesk on it; chapters VIII and XII.
- 37, no right answer: *meant*.
- 38, terrible things on principle: the lesson is that nobody is simply good or bad, and that
  writing someone off is easier than not being sure. Sister Ilse on Ysolde; one exchange.
- 39, paying a bully: *change*. It backfires because the bully sees an income. Krag's reckoning,
  Edda twice, chapter VII.
- 40, bravery: *change*. Blind bravery is not a virtue; think for yourself; a life or a limb is
  too much to pay when retreat is the obvious choice. Edda's zone-line note and her word on the
  cairn; four remarks.

All of it is in `StoryContent.swift`, `StoryWeave.swift`, `SimHints.swift`, `RemarkLines.swift`
and `Assets/Voice/acting.txt`; `simcheck remarks`, `story`, `afterwords` and `songs` pass. Not
seen in the app. Five lines that were recorded have new words and are silent until made again
(Edda on dying, Edda on paying a thing on a hill, Krag's reckoning, the last paragraphs of
chapters VII and XII); the new lines have never been recorded. They go with to-do 62.

For 33 Barry also settled (3 December 2026) that the story keeps its own turns: the fold dog, the
frogs' singers, the Regent and the wyrm are still killed and still turn out to have been
misunderstood. Edda's line sets the standard and the story shows the Hall failing it.

**Item 36, settled further by Barry the same day:** the cost to Maren and Nix is that they are
shunned, and their world becomes very small and sad. "Trust is lost in buckets and gained in
drips and drops." But they can redeem themselves: he does not want to teach his kids that their
life is over if they get something badly wrong. The player should be made to like them before
the fall, and see them come back into the flock. Written as three stretches:
- *Liked first.* Tam on Maren before anything is known (half his loaf goes to the archive; on wet
  days she has the town's children reading old complaints about drains in voices). Hesk on his
  sister as she was (she taught him his letters; she carried the small ones' coal).
- *Shunned.* Edda's notice; the town crossing the square; the bare benches at the shrine; Maren
  with nobody to eat supper with; Nix's bowl left at the turn of the passage; Hesk not looking
  up. Pell says the saying: out by the bucket, back by the drop, "It does fill, mind."
- *Back in.* The drops are shown: Sela's one line, Ilse moving her chair one bench, and at the
  end of the main story Tam's six-year-old asking "are you still sorry?" and going in. After the
  first quest of Act IV Edda takes the notice down, pastes it in the back of the book and writes
  Maren into the ledger in pencil ("It isn't the end of anybody, if they'll do the walking
  back"); Hesk looks up, and Nix mends beside him on market days.
The shunning lines are not heard once the return has happened. It is all words: nothing in the
rules changes, and Maren gives work throughout. Two of Hesk's recorded lines have new words.
None of this was seen in the app.

**Still open:** the child's seat that grows and a wipe a child causes (both need to-do 46 and a way to
know a young player is along); the story gone through for what is too heavy at seven to nine;
everything a child needs in a fight being spoken or shown; and whether three, six and nine are the
right numbers, which is for play with a child to say.

What follows for the reading at this age: a 7-to-9-year-old reads slowly, so everything a child
needs in a fight must be spoken or shown, not only written; and the story's secret will go over
their head the first time, which is fine if the parent is there for it.

---

### 95. A place to stop that does not close the game

Asked for (Barry, 3 December 2026): when the game suggests a break, he is not sure it should quit
outright. It should take the player to a screen that lets them quit, tells them in the game's own
voice that the world is asleep (or something like it), and says there may be more work if they
check back tomorrow.

Asked for again, more firmly (Barry, 4 December 2026): he does not like that the break simply
quits, and the player should not be able to keep going past it without a hidden setting.
- The screen must make it clear that there is no more play until tomorrow. It is themed and
  narrated, and says something like: the town is asleep, or there is nothing more to do today.
- The purpose is to make the player put the game down and help them accept it, and to take the
  edge off the craving to go on.
- Play testing needs a way past it. His suggestion: a setting stored in the save file when the
  game is created, with the button for it shown at that moment only while the Option key is held
  down (or something as hidden as that). A game created without it has no way past the screen.

This settles one of the questions below: the player may not go back in the same day.

Where it stands: the place to stop was built for to-do 72. Edda closes the ledger after a story
beat or a few adventures, and agreeing to stop saves everything and closes the game at once
(`closeLedger` and the lines after it in `Sources/Counted/AppModel.swift`, which end in
`NSApp.terminate`). To work out: what the screen shows and who speaks on it (Edda, or the town at
night); whether "more work tomorrow" is only a promise or is true, with something new waiting when
the day has turned; and whether the player may go back in from that screen the same day or only
quit.

Built on 4 December 2026, in the Godot game only (`Evening.swift`; the Mac game still closes at
once and is being retired with to-do 79).
- When Edda closes the ledger her note has one way on, "Good night". Putting it down (or Esc)
  goes to the night screen: a night sky over Fordwatch's roofs, the Hall with the one lamp left
  over its door, "Fordwatch is asleep", Edda's last word (one of three, `Sitting.night`), a line
  saying there is no more to play today and everything is saved, and one button, "Close the
  game". If a song or the New gear card is up when she closes the ledger, her note waits until it
  is put down.
- The day is written in the save (`SaveData.asleep`). Opened again the same day, the game goes
  straight to the night screen, and nothing leads back into the hall. A day turns at four in the
  morning (`Sitting.day`), so stopping at eleven at night still means waiting for the morning.
  Each save sleeps by itself: another save can still be played.
- Past it, for play testing: on the Saves screen, holding Option (Alt) turns "+ New save" into
  "+ New save for play testing"; a save made that way (`SaveData.mayPass`, set then and never
  after) keeps "Carry on" on Edda's note and has "Wake the town" on the night screen. A save made
  without it has no way past.
- Checked in pictures with a scratch save: the night screen, and that a restart the same day
  opens on it even with a key pressed that would open the adventure screen. `simcheck story` and
  `simcheck afterwords` pass. Not checked: the turn of the day, the Option choice by hand.
- Not done: the three night lines are not recorded yet, so the screen is silent (they are in the
  voice script under `afterword/sitting/night`; `voices.py` has no way to make just those three,
  and the plan lists 691 other lines not yet made). "More work tomorrow" is only a promise:
  nothing new is made when the day turns. With every closing now final, Edda's later lines (why
  at six outings, sunk at nine) are only reached by a play-testing save.
- For Barry to decide: whether a story beat alone should still close the ledger (it can now end
  the day after one outing), and whether another save should be barred too.

### 96. A magician or a druid first, and the damage shield at level 6

Dropped on 4 December 2026 (Barry's decision). What was built from it stays: the first
adventurer is limited to the classes rated 4 or more alone (see the end of this item). The damage
shield stays at level 5 and gets no new hint.

Asked for (Barry, 3 December 2026), three things that belong together:

- Weigh whether making the first character a magician or a druid is a good choice. Nothing is
  decided; this is to be thought through and put to Barry, not built.
- Move their damage shield up to level 6. Today the druid's Thorns and the magician's Shield of
  Flame both come at level 5 (`Sources/GameCore/Classes.swift`).
- When that spell is introduced, imply that it is especially good for helping a lower-level
  companion (anything that hits the companion is hurt by the higher one's spell).

Where it stands: the first adventurer may be of any class ("Choose your first adventurer" in
`Sources/Counted/RecruitView.swift`). To work out for the first point: what a new player gains
from those two (a pet or a snare to lean on, and a spell that makes a newcomer useful at once)
against what is lost by taking the choice away, and whether to require it or only recommend it;
how level 6 sits with the point where the group first grows (to-do 91) and the telling of new
spells (to-do 88); and whether the ranger's Thorns at 12 and the bard's Psalm of Embers want the
same hint.

Decided and built (Barry, 4 December 2026; he named to-do 97, but it is this one's first point):
the first adventurer may only be of a class rated 4 or more for "Alone, early on" on the recruit
screen. That leaves six: paladin, shadow knight, druid, ranger, necromancer and magician. The
other eight can be recruited once the guild has its first adventurer. The cut-off is
`ClassKind.firstSolo` and the list is `ClassKind.offered(first:)` in
`Sources/GameCore/ClassGuide.swift`; both recruit screens use it, and the Godot one says under
the list why only some are shown.

### 97. Simpler druids, and perhaps other classes

Dropped on 4 December 2026 (Barry's decision). Nothing was built.

Asked for (Barry, 3 December 2026): weigh whether simplifying druids a bit, and possibly other
classes, would be good. It feels to him that they have some things that are not worth having, and
his example is the area direct-damage spell. To be thought through and put to Barry, not built.

Where it stands: the druid has 23 abilities, more than any class but the necromancer (24); the
shaman has 21, the enchanter 20, the cleric and the ranger 18, the wizard 13, the magician 10.
The spell he names is Lightning Storm (`storm`, level 4, damages every monster near the target),
in `Sources/GameCore/Classes.swift` and `Abilities.swift`. To work out: for each druid ability,
what a player does with it that nothing else of theirs does, and how often the stock tactics and
a real player reach for it (`simcheck` can count casts); which to drop, which to fold into
another, and which only come too early; what a save that already has a dropped spell on its bars
or in its rules should do; and then the same reading for the other long lists. Sits beside to-do
96 (a druid as a first character wants a short list) and to-do 88 (telling of new spells).

### 98. Does "Equip best" think for the player?

Asked for (Barry, 4 December 2026): he thinks the "Equip best" button may be simplifying a game
that the player should spend more time thinking about. To be weighed and put to Barry, not built.

Where it stands: the button is "Equip best from stash" on the guild screen
(`Sources/Counted/GuildView.swift`, `equipBest()`), and it picks by the rough score in
`Sources/GameCore/Items.swift` ("Rough desirability of this item for a class"). To work out: what
choices gear really holds (one number against another, a stat a class wants against one it does
not, who in the group gets a shared piece), and whether the score hides them or there is little
to hide; what goes wrong without the button (fourteen characters dressed by hand after every
outing); and the ways between keeping it and dropping it: drop it, keep it only for characters
not being played, have it suggest and explain rather than do, or leave the pieces where the
choice is close for the player. Sits beside to-do 72 (what the game teaches) and to-do 97 (what
is worth having). Whatever is decided has to be carried to the Godot front end (to-do 79), which
has no guild screen yet.

Added (Barry, 4 December 2026): as part of this, the game needs a better way of showing the slots
and the gear available for each. The two go together: if the player is to choose, the choosing
has to be easy to see. To work out: how the guild screen shows a character's slots and the stash
now, and what is hard about it (finding what fits a slot, seeing what this class can wear,
telling whether a piece is better or worse than what is worn, and seeing who else wants it); and
then a layout to put to Barry, most likely each slot with what is worn in it and the pieces in
the stash that could go there beside it, each marked with what would change. To be drawn for the
Godot front end rather than built twice.

Decided and built (Barry, 4 December 2026), in the Godot game only (`Hall.swift`, `gearPanel`):
- The layout is slot rows with candidates. Each slot shows what is worn, and under it the stash
  pieces the adventurer's class can wear there, alike ones counted once and the best first, each
  with what it would change ("+3 AC, +8 HP"), "needs level N" where it cannot be worn yet, and
  "also better for" naming anyone else in the guild it would improve. A click wears it; "take
  off" sends a piece to the stash. Pieces that are no better are folded into one line that opens.
- "Equip best" is dropped: the Godot game has no such button, and every piece is put on by hand.
- A stash row has a cross to throw the piece away, asked for twice.
- Not checked by hand: the clicks. The picture was taken by the game itself.

Asked for next (Barry, 4 December 2026): a step for assigning each new piece of gear as it comes
in, which makes plain who can wear it, who it is the biggest upgrade for, and whether the piece
it would replace on that adventurer is useful to someone else.

Built (4 December 2026, Godot only, `Assign.swift`): the New gear card. What comes home from a
zone alive, and every quest reward, is remembered in the save as not yet handed out
(`SaveData.incoming`). Back in the hall each piece is put up by itself: its numbers, then a row
for everyone whose class can wear it, those who can wear it now first and the one who gains most
at the top marked "biggest upgrade". Each row says what they wear in that slot, what would change,
"needs level N" where they are too low, and what would become of the piece they take off: who
else it would be better for, or that it is no better for anyone. Give (or the row's number) hands
it over; a replaced piece that would improve someone else is put up next, so one new piece can be
passed down the guild. Keep in the stash (S) puts it by, Throw away asks twice, Later (Esc) leaves
the rest for the "New gear" button in the hall. The game marks and explains; it never chooses.
Not checked by hand: the clicks (the pictures were taken by the game, one after a give by key).
Still open: the Mac game has none of this and keeps its "Equip best" button until it is retired.

Asked for (Barry, 4 December 2026): both the basic display and a cloth doll display.

Built (4 December 2026, Godot only, `Hall.swift`): the Equipment panel has two buttons, List and
Doll. List is the slot rows as before. Doll shows the adventurer in the middle with a box for each
slot, six down each side and five beneath (weapon, offhand, ranged, ring, feet), each with the
slot's picture (those drawn for to-do 101) in the colour of what is worn, the piece's name beside
it, and a green mark when the stash holds something better that can be worn now. Clicking a box
opens that one slot underneath, with the same rows as the list (`slotRows`, shared by both).
Checked in one picture of a new druid with an empty stash (test key `D`); the green mark and the
clicks are not checked. The choice of view is not kept between runs of the game.

### 99. Seasons, and a sense of time passing

Asked for (Barry, 4 December 2026): it would be good to bring in a sense of time passing, with
seasons that can be seen in different contexts: a cosy fireplace in winter, falling leaves in the
autumn, and so on. To be thought through and put to Barry, not built yet.

To work out: what moves the seasons (the real calendar, the days the player has played, or the
story's own progress), and which of those sits best with a game meant to be put down each day
(to-do 95: "come back tomorrow" means more if tomorrow looks a little different); where a season
shows (the guild hall and its hearth, the town, the outdoor zones' ground and trees, weather
over a battle, the light, the sounds and music, what people say, the stop screen); what stays
the same whatever the season (the rules: a season should be seen and heard, not change a
fight, unless Barry wants otherwise). The art is drawn by code, so a season is mostly a
change of palette and a few falling things. To be drawn for the Godot front end (to-do 79)
rather than built twice.

Decided (Barry, 4 December 2026): the extreme zones can be always extreme. The Rime stays cold
and the Ember stays hot whatever the season; seasons show only where the climate is mild.

### 100. The story as a bedtime series for a four-year-old

Barry, 4 December 2026: turn the game's story into a bedtime story series, in segments of about
three minutes each, geared for a four-year-old.

To work out and put to Barry before writing it:
- How many episodes, and where the story is cut. Three minutes read aloud is roughly 350 to 400
  words, and each episode should end somewhere restful.
- What a four-year-old's version keeps and what it leaves out. The game's story has fighting,
  death, the undead and a hard choice at the end; a bedtime version needs gentler stand-ins and
  nothing frightening just before sleep (my reading, to be confirmed).
- Whose voice tells it, and whether there is a refrain or a closing line every night.
- What form it takes: text to read aloud, recordings in a narrator's voice (ElevenLabs is already
  set up for the game's voices), or both, and whether it lives in the game or beside it.

### 101. A victory screen that is easy to take in

Barry, 4 December 2026, on the Godot summary card after a tusk1 win: fix up this screen so the
information is easier to digest. "Icons, speech, layout, all of it."

What the card he saw looked like: one centred column of text. Four "reached level 4" lines, each
followed by the full description of every new or stronger spell (the enchanter's Warding entry
alone ran to six lines of how-to), then "11 monsters slain", then three pieces of loot written out
as sentences with every class that can wear them, then one button.

What to do (my reading of the request, to be shown to Barry as pictures before it is final):
- Layout. One block per party member with their face, class and the new level, set side by side
  or in a grid and not stacked as centred paragraphs. Kills and loot in their own area.
- Icons. Each new or stronger spell as its picture and name (the pictures of to-do 79's
  EffectArt, and the spell's own where there is one), with the long description on mouse-over
  or on a click, not printed in full. "New" and "stronger" told apart at a glance.
- Loot as item tiles in rarity colour with the slot's picture; stats and who can wear it on
  mouse-over; a mark on anything that is an upgrade for someone in the party.
- Speech. The party's remarks afterwards (not in the Godot version yet), spoken with the recorded
  voices, and the level gong of to-do 93.
- The how-to text ("it is in the Spells menu beside the bar...") is shown once, where it is
  needed, and kept short.
- Do it in the Godot front end (BattleEnd.swift); the Mac summary is being retired with to-do 79.

Built on 4 December 2026, in the Godot front end (`BattleSummary.swift`; the summary record in
`BattleEnd.swift` now carries `party` and `better`). The card is wide. Everyone who went has a
block, side by side (three to a row past four): face, name, class, and "LEVEL 4, was 3" in green
if they gained one. Under it each new or stronger spell is a picture tile with its name and one
short line: "NEW · on the bar", "NEW · in the Spells menu" (yellow) or "STRONGER" (cyan).
Pointing at one gives the full description, how to use it and why. The how-to is one line under
the blocks. Loot is in its own area in two columns: a tile in rarity colour with a picture of
where it is worn (17 new pictures, `SlotArt`), the name, and in green who of those who went it
is better for; pointing gives the stats. Kills are at the right of that heading. The party's
remarks and Edda's afterwords are in their own area, each with the speaker's face, and are
spoken as before. The words beside the pointer now draw over the card. Test key `$` in a battle
(`tusk1 --press '$'`) shows the card as after a good run. Checked in one picture of a four-person
card with spells, loot and the pointer on a sword. Not done: nothing new is rung on this card
(the level gong rings in the battle when the level is gained); the Mac summary is unchanged.
To show Barry: the picture, before it is called final.

### 102. The same gear drops again too often

Barry, 4 December 2026, after a tusk1 win that gave three pieces of gear for eleven kills: "I
think the drop rate for gear improvements is probably too high. Let's tune it down a bit."
Later the same day he narrowed it: "maybe we should focus on turning down the drop rate of the
same item again." So the work is on repeats, not on drops as a whole.

To do:
- Measure first, over many simcheck runs per zone and level band: how many pieces drop per run,
  how many are an item the guild already has (worn, or in the stash), and how many are the same
  item twice in one run.
- Make an item the guild already holds less likely to drop again, and leave first-time drops
  alone. Turn it down a bit (his word), not a lot, and show Barry the before and after numbers.
- Decide what counts as "the same item": the same name, or the same name at the same quality.
- Only if repeats alone do not bring the total down far enough, lower drops as a whole.
- Check what leans on the present rate: the stash filling, quest rewards against drops, and how
  fast a new recruit catches up.

Built on 4 December 2026, in the rules, so both front ends have it. A run is told what the guild
holds when it sets out (worn or in the stash: `Simulation.held`, each name at its best level). A
piece that drops from a kill and is already held, or has already dropped on this run, drops only
65 times in 100 (`Simulation.repeatKeep`, one number); otherwise nothing drops in its place.
"The same item" is the same name at the same level or better, so a stronger one of the same name
drops as ever. First-time drops, trial and quest rewards, chests and stolen goods are untouched.
Measured with `simcheck repeats [zone ...]`: eight runs in a row by a guild that keeps everything
(the worst case for repeats), pieces per run, before and after:

| zone | pieces | already held | twice in a run | new |
|---|---|---|---|---|
| tusk1 | 2.9 to 2.9 | 0.1 to 0.0 | 0.5 to 0.4 | 2.2 to 2.5 |
| tusk3 | 3.8 to 5.1 | 1.1 to 1.9 | 0.4 to 0.4 | 2.2 to 2.9 |
| mire2 | 4.2 to 6.5 | 1.1 to 1.6 | 0.6 to 0.5 | 2.5 to 4.4 |
| ember1 | 23.0 to 19.1 | 13.5 to 8.4 | 1.1 to 0.6 | 8.4 to 10.1 |
| ember2 | 26.5 to 17.1 | 18.4 to 10.9 | 2.8 to 1.0 | 5.4 to 5.2 |
| rime1 | 12.2 to 9.5 | 6.9 to 4.8 | 1.1 to 0.5 | 4.2 to 4.2 |

The small zones are noise: the rule changes the dice, so those runs went differently and killed
more (tusk3 7.0 kills to 9.2, mire2 14.4 to 17.9). In the long zones, where most of what drops is
a repeat, the total falls by a fifth to a third and new pieces stay as they were. At 50 in 100
the total in those zones halved, which is more than "a bit". What leans on it: the stash fills
more slowly; rewards are unchanged; a second adventurer who wants the piece the first one wears
waits longer for it, since worn pieces count as held. For Barry to decide: whether 65 is right,
and whether worn pieces should count.

---

# Done

## Design

### 105. "Light the Lamps" sung again at the end, with its words changed

Decided with Barry on 4 December 2026, out of to-do 103. Nothing is sung for the story after
"Sung Backwards", so chapters IX to XVII have no song. The first song comes back at the end of
chapter XVII (Lit, or Fewer), where the lamp over the Hall door is already the picture, with the
words changed to fit what has happened; the two endings may want different words. Write the
words and put them to Barry first. About one more song to record (67, 68).

Built on 4 December 2026. Barry read the words in the chat and said to build both. Two songs of
three stanzas in `Songbook.swift`, each marked `again: "lamps"` (a new field: such a song may
share lines with the one it sings again), with asides as in 104 and 106. "The Lamps Are Lit"
(`lit`) comes where the Elder was asked: what she used to make up has come true, the last line
turns to "The lamps are lit, and we are home.", and the guild sings the old line over hers.
"Light the Lamps, Once More" (`fewer`) comes where the Elder was struck: the fight she always
wanted is short, the last line stays as it was, and she sings it alone. Neither is marked
straight. Three pictures each in `SongPictures.swift`; `simcheck songs` walks both endings. Not
watched on the stage in the app. Two more songs to record (67, 68).

### 106. Spoken asides for "Light the Lamps" and "It Went Well, Considering"

Decided with Barry on 4 December 2026, out of to-do 103. These two are the nearest of the nine
to the talk-and-chorus form (the second's tune already asks for deadpan patter and a half-spoken
refrain). Give each spoken asides between its stanzas, as in 104, keeping the sung lines and the
syllable counts as they are. The other seven are left alone, and the straight song stays
straight. Put the words to Barry first.

Built on 4 December 2026. Barry read the words in the chat and said to build them. Both songs
now carry `before` and `after` asides in `Songbook.swift`, shown on the song stage and in the
sheet by the code from 104: "Light the Lamps" has talk before each of its four stanzas and after
the first three (nothing after the last, so the true line is left alone); "It Went Well,
Considering" has talk before each of its six verses and after all but the first. No sung line
changed. `simcheck songs` passes.

### 104. The bard's own song: talk and chorus by turns, growing with the bard's levels

Asked for (Barry, 4 December 2026, out of to-do 103): one song in a new form, a chorus anyone can
join with the bard stopping to talk between, a new verse as the bard gains levels and more of her
inside shown each time, and the guild joining the chorus. The model was Steve Martin's "Caroline";
none of its words or tune are used.

Built, in words and on the song stage; nothing is recorded. "Where Would We Be Without Her"
(`Songbook.swift`, id `her`), to the win tune "The Ford Road", six verses. A verse comes due when
the guild's bard reaches level 5, 10, 15, 20, 25 and 40 (`Song.Call.level`), one an evening and in
order, after anything the story or a loose verse has waiting. The levels are a first guess.

Each verse has something she says before it and, for the first four, after its chorus
(`before`, `after`). She begins by explaining that everyone is in the book but her and that the
hall's one line is about how grateful it is, and ends having noticed that nobody asked her to
stay and nobody has asked her to leave. The chorus is "Oh, where would we be without her?"; in
the last verse she changes it to "Oh, where would I be without you?" and the guild sings the old
words over hers (Barry's choice).

On the stage the talk is shown in quotation marks above and below the verse and is given its own
time before the singing starts and after the chorus, at a talking pace; the chorus is marked "All
together", and the last one shows the guild's line under hers. Six new pictures. The sheet in the
journal carries the talk too, marked "(Spoken)". `simcheck songs` checks the levels, that a
verse never comes before its level, and the syllables.

Still to do, elsewhere: the recording waits on 67 and 68 (the talk is plain speech in her voice,
the chorus is recorded once). The Godot game picks the song up by the party's level, not the
bard's own, until its bridge passes the bard's level (`Songbook.due(..., bard:)`). Nobody has
watched it through in play.

### 103. Lark's comic songs, after Steve Martin, and musical breaks like musical theatre

Asked for (Barry, 4 December 2026): take Steve Martin's song as a model for a bard who goes back
and forth between self-aware ditties and fun choruses, aim the musical breaks at musical theatre,
and perhaps tie the songs to the bard gaining levels, to build up the bard's inner life.

Researched and put to Barry; nothing was written or recorded. What was found:
- The song is "Caroline" (Steve Martin and the Steep Canyon Rangers, 2017), not "(Oh) Carolina".
  What could be read about it: jolly banjo and fiddle against a break-up, a narrator who is
  obsessive and over-dramatic, a whole story in about three minutes, worked up like a comedy bit.
  The order and length of its parts and what the band does under the talking could not be found
  in writing, and nobody here has listened to it for that; the form rests on Barry's account.
- The nine songs are already self-aware in their sung lines. What they lack: the bard never
  stops to talk, nobody else sings, no song is about the bard herself, and nothing is sung after
  "Sung Backwards".
- Lark is the default name of the guild's own bard, not a separate person in the story.

Barry's answers: Lark stays "she". One song that grows with the bard's levels, with the guild
joining its chorus (to-do 104). "Light the Lamps" comes back at the end with its words changed
(105). "Light the Lamps" and "It Went Well, Considering" get spoken asides (106).

## Sound

### 93. A gong for a gained level, one for each class

Asked for (Barry, 3 December 2026): "I think there needs to be a better sound effect when you
level up. EQ did it with a satisfying and loud gong sound", and then "Maybe each class can get a
unique level up sound?"

Built. A gained level used to share the small four-note chime of a finished quest. Now it is a
struck gong, made like every other sound in the game (no sound file): ten partials that are not
whole multiples of the lowest, each doubled a hair apart so the tail shimmers, a sag in pitch just
after the blow, a thump and a crack of noise for the mallet, four seconds long and driven into a
soft ceiling so it is the loudest thing in the game.

Each class has its own (`Audio.levelUp`): the same blow at the class's pitch, deep for those in
plate and high for the casters, with a short figure over the tail. Warrior: a war drum and steel.
Cleric: chapel bells. Paladin: a fanfare. Ranger: a bowstring and a horn. Shadow knight: the
deepest gong and a falling tritone. Druid: a pipe. Monk: a temple block. Bard: a run on the lute.
Rogue: a blade drawn and two coins. Shaman: a skin drum. Necromancer: two low voices sinking.
Wizard: a climbing bolt and sparks. Magician: a rush of air and four notes. Enchanter: a shimmer.

When several gain a level on one kill the gongs ring half a second apart, each on a player of its
own so a busy fight cannot cut one short. `Counted --gongs <folder>` writes all fourteen as sound
files. Measured for loudness and length only: nobody has listened to them yet, so it is waiting on
a play-test.

## Groups

### 91. When the group grows, say so, and encourage recruiting someone new

Asked for (Barry, 3 December 2026): "when your group size expands that needs to be announced and
you should be encouraged to recruit someone new."

Built (3 December 2026):

- **Announced on the card that ends the fight**, under the levels, in green like them: "The group
  grows: at level 6 the guild can take two out together." It is told when the guild's highest
  level crosses a tier by any road (a level in the fight, a trial passed, a reward paid).
- **Who fills the place**, in the smaller line under it. If the guild has nobody spare: "choose
  Recruit in the Guild Hall", and which job the guild lacks (a tank first, then a healer, then
  melee, spells, control), and that a newcomer starts at level 1. If somebody stayed at home, they
  are named ("Osric the cleric is at home and can come along").
- **In the Guild Hall, for as long as a place stands empty**: a yellow plus on the Recruit button,
  the empty place drawn yellow among the group figures, and a line under them saying how many may
  go, how many the guild has, and the job it lacks. This comes from the roster itself, so it shows
  in old saves too and goes away when someone is recruited.
- The words are in plain text, in nobody's voice: no line to record. If Edda should say it, that
  is to-do 92.
- **The gap in levels, and helpers first met here** (Barry, 3 December 2026: "i don't think a
  level 1 and 6 can group together to get exp", and then: no, they should not, "this should be
  where the game introduces the helper mechanic for faster leveling").
  - *The rule.* With an even number in the group, `Simulation.keepUpLevel` now measures from the
    higher of the two middle levels, not their average: in a pair, from the stronger one. A level 1
    beside a level 6 gains nothing; a level 2 does (within four levels still keeps up). Barry on
    the level 2 sharing: "fine as is". Groups of
    three and five are as they were.
  - *The card.* Under the line about who fills the place there is a third line when that person
    is four or more levels under the group's highest: "A newcomer starts at level 1, and gains no
    experience in a group with Brakka (6): it takes level 2 to keep up. Bring Brakka as a helper
    instead ...", then how (put the newcomer in the group, press "helper" beside Brakka), what a
    helper does, why the experience is all the newcomer's, and the level from which they can join
    the group itself. Somebody at home that far under is told the same by name. The yellow line in
    the Guild Hall carries it too.
  - *The adventure screen.* Under the orange warning that someone will gain nothing, a button does
    what it advises in one press: "Make Brakka a helper" (or "Make the others helpers").
  - `GroupRules.gapNote`, `keepUp(with:)`, `GroupGrowth.helpers`; `AdventureView.tooLow`.

The rule is `GroupRules.growth`, `emptyPlaces` and `lacking` in `GroupGrowth.swift`; `simcheck
groupgrows` walks every level and checks each case. The card and the Guild Hall marks have not been
looked at in the app: waiting on a play-test.

## Voice and speech

### 90. Stop the voice

Asked for (Barry, 3 December 2026): "add the ability to stop speech, especially in guildhall or
fordwatch."

Built. Before, the only ways to silence a speaker outside a zone were to close what they were
saying or turn all sound off. Now:

- A conversation (Fordwatch, and the scenes in the Guild Hall) and anything read aloud (a song, a
  chapter, a found note, the ledger) has one button that is "Stop the voice" while the voice is
  speaking and "Hear it again" once it is quiet. Stopping leaves the text up.
- ⌘. stops the voice anywhere, in a zone too (it also puts away the moving line of a folded
  conversation).
- Where a voice is speaking with no card of its own (a field-book note played from the journal),
  a small "Stop the voice" shows at the top of the window, outside zones.
- On the recruiting sheet the speaker button turns into a stop while the pitch is being read.

`Voice` now publishes whether it is speaking (`talking`), so buttons come and go with it. Not
checked by the test script, which has no window: waiting on a play-test.

## Classes

### 87. Root and snare: what each does to a monster that is losing

Asked for (Barry, 3 December 2026): "root mechanics. a snared monster can flee and won't attack,
but a rooted monster will fight to the last. direct damage spells break root."

- **Snared.** A monster that turns to run still runs, slowly, and does not attack while it does.
- **Rooted.** A rooted monster cannot run, so it does not try: it stands and fights whoever is in
  reach until it is dead, however little health it has left.
- **Breaking root.** A direct damage spell on a rooted monster breaks the root (damage over time
  does not). To settle when building: always or by chance, whether melee blows break it too, and
  whether a monster's root on an adventurer (the mud-lumps of the Briar Patch) follows the same rule.
- To look at: where fleeing is decided in `Sim.swift` and what root and snare do there now; the
  field-book note `runner` ("Snare it, root it, or drop it"), which this changes the truth of; the
  `crowd` note, which says to root the spares; and every trial that leans on root, which wants
  running through `simcheck` again afterwards.

Done on 3 December 2026.
- **Snared.** This was already so and is now checked: a snared monster still turns to flee when
  it is nearly dead, crawls, and does not hit back while it flees, even with someone on its heels.
- **Rooted.** A rooted monster does not flee however little health it has (that was so), and one
  that is rooted while already fleeing now turns and fights whoever is in reach. When the root
  is gone it may run again. Whether the root should end the running for good is for play to say.
- **Breaking root.** It was a three-in-ten chance for any spell damage. Barry chose, the same
  day, when told that "every time" would undo what the wizard trials teach (root it and burn it
  where it stands, in about eight recorded briefings): every time, the caster's own excepted. So
  anyone else's direct damage spell breaks a root every time, and a caster's own spell on a root
  they cast themselves keeps the three in ten. Blows do not break it; damage over time never does.
  A monster's hold on an adventurer (the mud-lumps) follows the same rule.
- **The game says so** (Barry, the same day): Edda's field-book note `rootbreak`, once, the first
  time a spell breaks a root on a monster; and the descriptions of Root and Ensnare say what each
  does. Directed in `acting.txt`, not recorded (to-do 89).
- The older notes still hold as recorded: `runner` ("snare it, root it, or drop it") and `crowd`
  ("root them where they stand").
- `simcheck rootflee` checks each rule. The trials on stock scripts came out as before (the
  wizard's untouched; leash, hold and the druid's level 20 moved by a kill or half a minute), and
  the zones differ only as one seed differs from another (six seeds of the Mire, either way).

Not seen in the app, and not played: whether a group's wizard freeing every parked monster with
a stray bolt is a lesson or a nuisance is for a play-test.

## Quests and the tracker

### 85. One quest at a time from each giver

Barry, 3 December 2026: "I'm not sure Edda should give out her next quest until you complete the
first one. Same rule for other quests." A thought and not yet a decision.

As it stands a giver offers work as soon as its own conditions are met (level, flags, what has
been won), whether or not the guild is still carrying an earlier piece of work from the same
person. The quests are `Quest` values with a `giver` in `Sources/GameCore/Story.swift` and the
story files beside it; what is under way is `QuestLog.stage`, what is finished `QuestLog.done`.

- The rule to try: a giver with a quest of theirs under way offers no new one until it is done
  (handed in, not only its last goal met). Whether "done" should also mean the reward collected
  (`QuestLog.unpaid`) is to settle.
- To decide with Barry: per giver (Edda holds hers, Maren may still give hers) or one quest at a
  time for the whole guild; and whether any pair of quests is written to be carried together and
  must be let through.
- What the giver says in the meantime: a short line that sends the player back to the work in
  hand, so the missing offer is not taken for a fault. New lines need direction and recording.
- The town mark on the Fordwatch button ("!" for work on offer) and the journal must follow the
  same rule, so nothing points at work that will not be given.
- `simcheck story` plays the story through in an order of its own and will need to follow the
  rule too; it is also the place to prove that no quest becomes unreachable.

Done on 3 December 2026. Barry decided the same day: build it, per giver.
- **The rule** (`held` in `Story.swift`): a line of a giver's that offers a quest of their own (it
  waits on that quest never having been taken) is held back while the guild carries any other
  quest of theirs, taken and not yet handed in. Handed in is enough; the reward need not have been
  collected. Somebody else's work in hand holds nothing: Edda holds hers and Maren still gives hers.
- **What they say instead**: a line each for Edda, Pell, Maren, Ilse, Hesk and Sela (and a plain
  one for anyone else), in `Story.holdingLines`. Edda: "One thing at a time. It goes for work the
  same as for orcs. Finish what you've had from me, and then ask." A greeting that would lead into
  the offer gives way to the giver's next greeting. The wording is Claude's.
- **The town mark** follows: no "!" on a giver, or on the Fordwatch button for them, while their
  offer is held. The journal lists only work taken, so it needed nothing.
- **No pair is let through.** No two quests of one giver were written to be carried together:
  every later one already waits on the earlier being done, except Edda's cairn beside her
  strongbox and warlord, Pell's charms beside Jory, Ilse's and Hesk's and Sela's first pairs. Those
  are now one at a time, which is the point.
- `simcheck story` tries every quest with another of its giver's in hand (it must not start and
  the giver must show no "!"), and with somebody else's in hand (it must still be on offer), and
  then takes it for real, so no quest is out of reach. It no longer picks up other quests on the
  way to the one it is after, which is how it used to carry two of Edda's at once.
- The six lines are directed in `Assets/Voice/acting.txt` and not recorded; until the run of to-do
  62 they are shown and not spoken.

Not seen in the app. Worth knowing: someone who takes Krag (level 8) before finding the cairn
(level 4) cannot be given the cairn until Krag is dead.

## Voice and speech

### 83. Find the recordings that read their direction aloud

Asked for (Barry, 3 December 2026): use macOS's built-in speech to text to audit for narration
that reads out the directing cues instead of acting them; note them, and prepare a to-do for when
there are more ElevenLabs credits.

The directions in `Assets/Voice/acting.txt` are meant to shape how a line is said, and the voice
generator sometimes speaks them as words. This costs no credits and can be done now.

- The listening already exists: `scripts/voice-check.sh` runs every recording through macOS's
  on-device speech recognition and writes what it heard to a `.jsonl`, and
  `scripts/voicecheck/compare.py` sets that beside `manifest.json` to find repeated takes. Add a
  second comparison: for each line, what was heard against the line's text and against its
  direction, flagging a recording that holds words from the direction which are not in the text
  (at the start most likely), or that runs longer than its text by about the direction's length.
- Listen to the flagged ones, since the recognizer mishears: keep only those that really speak the
  cue.
- Note them in a list kept in the repository (line id, speaker, what was heard), with the
  character count `scripts/voices.py plan` gives for making them again.
- Then write the re-recording as a new to-do under "Waiting on ElevenLabs credits": the list, the
  credits it needs, where it falls in the order of spending, and whether a direction should be
  reworded first so the same line is not read aloud again. If a line is only bad at its start,
  `scripts/voicecheck/cut.py` may mend it for nothing.
- Worth having `voice-check.sh` report these every time after that, so a new batch is checked as
  it is made.

Done on 3 December 2026, and it came out better than the plan: nothing needs recording again.
- **Heard**: all 1,199 recordings, by macOS's on-device recognizer. The new comparison is
  `scripts/voicecheck/cues.py`: it lines up what was heard with the line as written, direction
  and all, and lists a recording where two or more direction words in a row were heard where the
  direction stands. `scripts/voice-check.sh` now reports these after the repeated takes, every time.
- **Found**: 55 that begin by saying their direction. 53 are the narrator's trial briefings
  directed `[level, a plain warning, ...]` (117 lines carry it, so nearly half read it out); one
  is Ysolde ("the last sentence barely said") and one Edda ("shut, not today").
- **Mended for nothing**: in every one the direction was at the very start with a silence after
  it, so `cues.py --mend` cut the start off (with `cut.py`). The 55 cut copies were heard again:
  none speaks a direction, each begins with its line's first words. The repeated-take list fell
  from 54 to 34 with them.
- **The list** is `docs/voice-spoken-directions.md`: recording, speaker, line, what was heard,
  where it was cut, and what making the 55 again would cost (9,306 characters; 4,096 credits the
  first time) if a cut sounds wrong.
- **No re-recording to-do was written**, since nothing is left to re-record. What is left is under
  to-do 62: reword "a plain warning" before any of those lines is made again.

Not done: nobody has listened. "Keep only those that really speak the cue" was done by the
recognizer alone, and so was the check of the cuts; a clipped breath or a click at the start of a
cut copy would not show in a transcript. The originals are in git, one commit back.

## Scripts, helpers and recasting

### 86. Group buffs and single buffs that are told to do the same job

Asked for (Barry, 3 December 2026): reconcile conflicting instructions for group buffs and
individual buffs. Prefer the group spell if it is more efficient, else the single one.

A caster can be told to keep up both a single buff and the group spell of the same kind: Barkskin
(`skin`) and Circle of Bark (`groupskin`) share the stacking group "skin" in
`Abilities.stackGroup`, and each can have its own buff plan (`buffPlan`) or its own "ally is
missing this" rule. Each instruction is followed on its own (`plannedBuff` and `.allyMissingBuff`
in `Sources/GameCore/SimAI.swift`), so the two are not weighed against each other: which is cast
goes by the order of the spell list, and mana can go on both for the same people.

- The rule: when two instructions would put the same kind of buff on overlapping people, count who
  is missing it (or due a renewal) and within the group spell's reach, and compare the mana: the
  group spell once against the single spell once for each of them. Cast the group spell when it
  costs less, the single one otherwise. At level 9 that is 25 mana against 10 each, so the group
  spell from three people up; the ranks change the sum, so it is worked out and not fixed.
- Someone out of the group spell's reach (off pulling) still gets the single one, and does not
  hold the group spell back for the rest.
- To settle when building: whether casting time counts as well as mana; what to do when the two
  spells are not the same strength at the caster's level (the group rank can lag or lead the
  single one), so cheaper is not simply better; whether a single buff named for one person (the
  tank only) is ever replaced by the group spell or only joined by it; and whether the same
  weighing applies when only one of the two has been asked for.
- The same for every pair there is, not only the bark spells: find them from the stacking groups
  and the `.group` target, not from a list of names.
- The buff planner on the party screen should say what will happen, so two plans for the same
  people do not read as a mistake.
- `simcheck` should show a druid with both planned spending less mana on buffs than now, with
  nobody left uncovered.

Done on 3 December 2026 (`Sources/GameCore/BuffPairs.swift`; what was left to settle is Claude's
choice and none was put to Barry first):
- **Pairs are found, not listed**: a single-target buff and a group buff in one stacking group,
  both known to the caster and both asked for, by a plan or by an "ally lacks this buff" rule in
  any mix. Today that is Barkskin and Circle of Bark; a new pair needs only its stacking group.
- **One job, settled by mana.** Where the group spell is at least as strong as the single one at
  the caster's level, anyone holding either is done. The caster counts who still needs it within
  the group spell's reach and casts the group spell when it costs no more than the single one for
  each of them, the single one otherwise. At level 9 that is the group spell from three people up
  (25 mana against 10 each). A tie goes to the group spell.
- **Out of reach.** Someone off pulling does not hold the group spell back; it is cast for the
  rest first, and they get the single one afterwards if it was asked for them.
- **Only mana counts**, not casting time: these are long buffs put up between fights.
- **Not the same strength.** Where the single spell is the stronger (a druid at 14 to 18, 24 to 26
  and from 36: the group rank lags), cheaper is not better. The single one goes on the people it
  was asked for, and the group spell is cast only for those it was asked for and the single one
  was not; it is no longer spent on people about to get the stronger one. Where the group spell is
  only a little stronger (a few points of armor), the cheaper way still wins.
- **A single buff named for one person** (the tank only) is replaced by the group spell when the
  group spell is cast and is as strong; it is not cast on top.
- **Only one of the two asked for**: nothing is weighed, and what was asked for is done.
- **The planner** on the adventurer's spell list says, in green under each of the two, what will
  happen: "shares the job with Circle of Bark: cast only while fewer than 3 need it", "cast when 3
  or more need it (25 mana against 10 each)", or which is the stronger and goes first.
- `simcheck buffpair` plays a level 9 druid told to keep both on everyone, with the weighing off
  and on: two people 35 mana then 20, three or six people 35 then 25, nobody uncovered; one of six
  out of reach gets the single spell after the circle; a rule and a plan together; level 16, where
  only Barkskin is cast; and only one asked for. The saving is small because the old order
  happened to cast Barkskin once and then the circle, not six and then the circle.

Not seen in the app: the green line in the planner was read from the harness, not looked at.

## Content

### 84. The Briar Patch: what to do when the mana runs out on the boss

Asked for (Barry, 3 December 2026): on the first druid trial, if you run low on mana while
fighting the boss, explain that you can run ahead and sit until it gets closer, to recover mana
faster, or run for the zone line to try again.

The trial is `dru3` in `Sources/GameCore/Trials.swift`: mud-lumps that hit hard and move slowly
once snared. Sitting brings mana back faster than standing, a snared boss takes a while to cross
open ground, and the zone line (to-do 63) ends the run as "Over the zone line" and not as a
defeat. None of that is said when it is needed.

- A new hint in `SimHints.swift` beside `mudgrip`, told once: the druid low on mana (a fifth or
  so, as the "mana drops below 20%" macro has it) while the boss is alive and after them.
- The words give both ways out: get well ahead of it and sit until it is close, then stand and
  move again; or run for the zone line (Z) and come back to try again with full mana.
- To settle when building: whose voice (the narrator has `mudgrip`; Edda has the zone-line note),
  whether it should wait for the boss to be snared before suggesting sitting, and whether the
  other solo caster trials want the same hint.
- It needs an acting direction in `Assets/Voice/acting.txt` and a recording, which waits on
  credits with the other new lines (to-do 62); until then it is shown and not spoken.
- `simcheck` should show the hint fires in that trial and only once.

Done on 3 December 2026 (the wording and the choices are Claude's; none was put to Barry first):
- A new note, `lowmana` in `SimHints.swift`, beside `mudgrip` and in the same voice (the narrator,
  who briefed the trial). It is told once, the first time the druid is under a fifth of their mana
  while a named monster is up and after them (a new moment, `.dry`), and like the note about being
  held it does not wait out the pause between notes.
- It does not wait for the boss to be snared: the words say a snared lump is slow, which is the
  reminder to snare it first. It gives both ways out, sitting (Comma) well ahead of it and the
  zone line (Z).
- Only this trial has it. The other solo caster trials were left alone: the moment is general
  (`.dry`), so giving one of them a note is a line of words when it is wanted.
- Directed in `Assets/Voice/acting.txt`; not recorded, so it is shown and not spoken until the
  run of to-do 62.
- `simcheck briar` counts the runs in which it was told and fails if it was told twice, or told
  when the Big Lump was not after a druid under a fifth of their mana: told in 7 of 10 runs played
  as the briefing teaches, never in the runs that die before reaching the boss. Not seen in the app.

## Design

### 76. Something to watch while Lark's songs play

Asked for (Barry, 3 December 2026). Once the songbook is recorded (to-do 68) a song lasts a minute
or two, and a sheet of words is not much to look at for that long. His first thought, held
loosely: a scene where the adventurers are in a room, the guild hall perhaps, and move about by
themselves while she sings. To work out together: what the scene is, whether it differs by song
or by mood (a win, a disaster, the one straight song), whether the words are still shown, and
whether it can be built and judged before anything is sung.

Done on 3 December 2026. Barry chose, the same day: the hall with pictures of the tale above it;
the hall differing by mood, with small touches by song; the words shown one stanza at a time under
the scene; and built now, paced in silence.

- **The stage** is `Sources/Counted/SongScene.swift`, drawn the way the rest of the game is (no
  image files). Below is the guild hall: hearth, lamps, the banner, the long table, the door, and
  Lark on her rug with notes rising from the lute. The rest of the save's own roster is in the room
  (up to eight of them). Above is a framed picture of the tale, one to a stanza.
- **By mood.** A win: every lamp lit, the guild goes about its evening and steps in time on the
  refrain. A disaster: the door stands open, they come in one after another and slump or lie down.
  A lament: one lamp, and they stay where they are. For the straight song nobody stirs at all.
- **By song**, from each song's own note: the lamps come on one at each refrain of "Light the
  Lamps"; a coin goes in the hat at each refrain of "The Height of Krag"; she comes in late at the
  door for "A Fair Hearing"; the guild stands in a row for "We Were Prompt" and lifts its knees on
  the refrain; she sits, without the lute until the second verse, for "The Turning of the Tide";
  and one of them turns about in the new piece for "Nothing for the One Who Sang".
- **The pictures** are scripted in `Sources/GameCore/SongPictures.swift`: 38 of them, one for every
  stanza, in fourteen places (the hill, the stockade, the ferry, the warlord's hall, the drowned
  causeway, the shrine-house step, the Regent's court, the cinder tunnels, the trial ring, the
  forge and so on). They show what she sings, not what happened: the warlord grows as the verse
  says he does, and the dragon arrives when she puts it in. The guild in a picture is the roster's
  own. In the straight song's pictures nothing hops, and the last one leaves a gap in the choir.
- **The words** are under the scene, the stanza being sung only, with the line she is on bright,
  the lines to come dim and the refrain in gold. "Wait", "Next verse" and "From the top" are there,
  and "Read the sheet" puts the whole sheet back as it was. A loose verse sung for the first time
  is watched by itself; from the journal a song is watched as far as it is known.
- **The pace**, until there is a recording, comes from the tempo each tune is described with (two
  bars a line: about 2.3 seconds for "The Ford Road", 1.9 for "Down the Stair" with its bar of
  silence before the refrain, 4 for "The Lamp"), so a whole song runs 55 to 75 seconds.
- `simcheck songs` now also fails if a stanza has no picture, a picture holds something that
  cannot be drawn, or anything hops in the straight song. `Counted --song <id> out.png [0-1]`
  writes every stanza of a song to one image; `Counted --songcard <id> out.png` writes the card.

Seen: stills of all 38 stanzas, and the card running in a window for one song. Not done: the
scene is silent and does not follow a recording (to-do 68 should take its pace from the audio and
fade the music); the "hand on her heart" of "The Lad Who Would Not Stay" is two pixels and does not
read; nobody has watched a whole song through in the game with a real save.

## Characters

### 81. Spend the creation stat points for the player

Barry, 3 December 2026, looking at the stats card on a new character (STR to CHA, each with "+"
and "+5" buttons): "I think we should just pre-apply these and leave this step out of the game."
Put the creation points where the class wants them when the character is made, and take the
buttons away; the card then only shows the numbers and what each is for.

Done: a character is made with its 20 points already placed (`Character.autoSpend`, called from
`init`): a caster's go two in three into the stat its mana comes from and the rest into stamina;
anyone else's go half into strength and half into stamina. That is the rule the test harness has
always used, so the balance numbers are the ones the game was tuned against. The "+" and "+5"
buttons are gone, the card's title is just "Stats", and the yellow "+20" beside a name in the roster is gone. A save that still had points
to place gets them placed the same way when it is loaded; points already placed by hand stay where
they were put. The ready-made parties of the trials get their points too, which they did not
before in the app (the harness always gave them).

## Interface

### 80. In plain words: what a card was getting at

Barry: "a thing you can click in case you didn't understand something in a dialog, especially in
the guildhall or fordwatch. Just like a plain english explainer for what you were supposed to take
away from the card."

Done: every reply of more than a line or two from anyone you can talk to, every scene of the story,
Edda's two words in the Guild Hall, every note and every chapter of the account has its plain words
(254 of them), written beside it in the source with `.plain("…")`. A card that has them shows
"In plain words" beside "Hear it again"; clicking it opens a box under the card's own words, and
the next reply starts with it shut. They are short sentences for a young reader: who this is, what
they just told you, what it means, and what to do next. They say only what the card itself gives
away, never what the story reveals later. They are not spoken and have no recording.

`simcheck story` fails if a reply of more than 25 words, a note or a chapter has none, or if one
runs past 90 words. `Counted --plain <person> out.png` writes a picture of a reply and a note with
theirs open.

Not done: the walk-in briefings for the trials (they are instructions already), Edda's closing of
the ledger, Lark's songs, the remarks and the field-book hints have none. On a puzzle clue the plain
words say what the clue means, which is most of the answer; nobody has yet said whether that is too
much.

### 78. Group items of the same name, and show the best one

Asked for (Barry, 3 December 2026): group identically named items even when the guild holds
several levels of them, and show the best one.

Built: `grouped()` in `Items.swift` gathers items by name, best copy first, and the stash
(`GuildView.swift`) and the loot on the card that ends a fight (`BattleView.swift`) show one line
to a name with a count. Settled while building:

- **Best** is for the adventurer selected in the guild: a copy they can wear now beats one they
  cannot, and of those they can wear the one that scores highest for their class wins (the score
  "Equip best from stash" uses). Where nobody is selected, nobody can wear any of them, or it is
  the card after a fight, the highest level wins, then the rarer, then the one with more on it.
- **Equip** on the line equips the best copy. When the copies are not all alike the count becomes
  a button (×4 ▸) that lists each kind below the line, with its own Equip and × buttons; that is
  the way to the others.
- **Throwing away**: a line whose copies differ has no × of its own, since which copy would go is
  not plain; "all" throws away every copy shown, and single copies go from the opened list.
- The filters and the sort act on the copies before they are grouped, so with "Upgrades only" on
  the count is of the upgrades.

`simcheck groups` checks the grouping and what counts as best. Not yet looked at in the app with a
stash that holds one name at several levels.

## Design

### 75. The game's name: Counted

Done on 3 December 2026. Asked for (Barry, 3 December 2026): he is no longer sure "Train to Zone" is right. The name is an
old players' joke about running from a fight with every monster in the place behind you; the game
has since grown a long story (the Lamplighters, the ledger, the Open Sky) that the name says
nothing about. To work out together: what the name should promise, candidates drawn from the story
and the world (`docs/world.md`), and whether the old name survives somewhere inside the game (the
zone line is real now, to-do 63). A change touches the app's name and bundle id
(`local.traintozone`, where the saves are kept), the title screen, the icon and the repository.

**Settled (3 December 2026): the game is called Counted.** Barry was offered Lamplighters, A Lamp
in Daylight, That We Be Counted and Ford to Stone. He liked That We Be Counted (the Hall's first
article: the lamps are lit at dusk "that we be counted") but "there's no way to say let's play that
we be counted", and from four sayable forms of it (Lamplighters with the line beneath, The Count,
Counted, I Am Here) chose Counted.

Built: the app is `dist/Counted.app` with bundle id `local.counted`; the package, the target and
its folder are `Counted` (`Sources/Counted`); the window, the saves screen and the guild screen say
Counted. Saves live in `~/Library/Application Support/Counted`: the first run under the new name
copies the old `TrainToZone` folder across (leaving it where it was as a backup) and carries the
settings over from `local.traintozone`. Left as they were: the keychain entry for ElevenLabs
(`traintozone-elevenlabs`) and the repository's folder.

The icon: `scripts/icon.py` now holds three pictures and `scripts/icon.py --options out.png` draws
them side by side (`docs/icon-options.png`). `road`: dusk on the ford road, five lamps from the
ford to the stone and the fourth one dark. `noon`: the lamp over the Hall door burning in full sun.
`tally`: four lamps standing and a stroke of light across them, a tally of five. Barry chose
`road` (3 December 2026); it is the icon (`PICK` in the script). "Train to Zone" is dropped
entirely (Barry, 3 December 2026): the zone line keeps its rule and nobody calls it by the old
name. Nothing in the game says it.

### 70. Trial afterwords: what a win taught, how it was won, why a loss was lost

From to-do 55. After a trial Edda says something on the card that sums up the fight, above what
the adventurers say (`Afterwords.swift`). All of it is words: no number, total or meter, and
nothing is paid in gear.

- **What it taught.** The fourteen ways of acting are written side by side
  (`Afterwords.ways`, printed by `simcheck afterwords ways`) and no two are the same: standing
  fast (warrior), looking after someone (cleric), holding in reserve (paladin), keeping your
  distance (ranger), fighting unfair (shadow knight), using what's there (druid), restraint
  (monk), keeping time (bard), choosing the moment (rogue), getting ready (shaman), the long view
  (necromancer), doing the sums (wizard), trusting your second (magician), deciding who fights
  (enchanter). Each of the 56 solo trials has a line of Edda's own that says what was done and
  names the class's way; duos, trios and commissions name "needing each other" (seven lines by
  kind of duo or trio, three for the commissions, one for the Long Watch). A line is said once in
  a save.
- **How it was won.** Seven kinds of praise that cannot be ranked against one another, and never
  speed: it took several tries; won by one who is usually left at home; won without anything the
  briefing named; won with half the mana unspent; the companion never below half; alone and never
  below half; nobody fell. The sim reports which are true (`Afterwords.manners`) and the rarest is
  said, in a wording not yet heard while there is one.
- **Why it was lost.** One plain line, and nothing taken away: the companion fell; the objective
  was nearly down; nothing the briefing named was used (it names the first such ability); too many
  at once; ran dry; they mended what was broken; nothing was killed; or none of these.

The sim now counts what the party used, the least health each was left with, the most monsters on
the party at once and how much monsters healed one another. A save remembers losses at each trial
since it was last won, and how often each adventurer has gone out, for the first two kinds of
praise. `simcheck afterwords` checks every line (a direction, no exclamation mark, no adventurer
named, nothing about speed, each lesson named) and plays a few trials to print what is said;
`simcheck afterwords book` prints all 101 lines, and `scripts/voices.py plan --only afterwords`
counts them for recording.

Not done: none of it is recorded (it waits on credits with to-do 74), and the card with Edda's
line on it was not seen in the app (the trial tried there did not end quickly; the card itself
is the one the remarks already use). The reasons for a loss are the sim's best guess and want a
play-test: "the briefing asked for X" is only said when nothing the briefing named was used at
all. No joke is made on a loss here; a ridiculous loss is still Lark's (to-do 66) and the
adventurers' (to-do 65).

### 63. "Run for the zone line": there is no zone line to run for

Asked for (Barry, 3 December 2026): Edda says "run for the zone line" at the first pull and nothing
in a zone was one. Made true, so her line and its recording stand as they are.

Built (the rules are Claude's choice; none was put to Barry first):
- **Where it is.** At the edge of every zone, at the far end of a passage three tiles wide that
  runs out from where the party comes in (Barry, 3 December 2026: it should be on the edge of the
  zone, a corridor you run down to exit). Every map is entered near its west side, so
  `MapBuilder.finish` gives each a band of rock ten tiles wide on that side, cuts the passage
  through it and moves everything else east (`Layout.passage`, `Layout.exit`). Two white posts and
  a pale band across it, labelled "Zone line" (`addZoneLine()` in `BattleScene.swift`). The path
  does not end at the posts: it runs on for four tiles and is lost in the dark at the edge of the
  map, with nothing closing it off (Barry, the same day: no trees past the line; the path should
  be seen to continue).
- **Running for it.** In a fight, where Leave zone was greyed out, the same button now reads "Run
  for the zone line" (Z). Everyone drops what they are doing and runs for the posts
  (`Command.run`, `Simulation.running`). Z again, "Stand and fight", calls it off for whoever is
  still inside. With nothing after the party the order is refused, and Leave zone works as before.
- **Crossing.** While anything is after the party, each adventurer who reaches the posts is out
  for the rest of the run, with their pet, whether the order was given or they walked there
  themselves (`crossLine()` in `Sim.swift`). Whatever was chasing them
  forgets them, and so turns on whoever it still has a grudge against, or walks home: that is
  what one crossing alone means for the rest, and why Edda says to run away from your friends.
  Monsters are not stopped by the line itself and still have no leash. Reaching the line with
  nothing after the party does nothing; Leave zone is for that.
- **How it ends.** When nobody is left inside alive the run ends as "Over the zone line"
  (`Outcome.left`): not a defeat, and the party keeps what it was carrying even if some died on
  the way. If the fight ends first, the running stops.
- **Told once.** A new field-book note from Edda (`zoneline` in `SimHints.swift`) the first time a
  fight is going badly: the party down to a third of its health, or one of several fallen.
- Evacuate still takes the party to the zone entrance, the inner end of the passage, as it says.

`simcheck zoneline` checks that every zone's line is at the edge, ten tiles or more down a
passage that can be walked; that one adventurer far from the line runs and gets out, that of three
each one over the line is forgotten while the rest are still hunted, that the order is refused
with nothing after the party, and that it can be called off. Seen in the app with one druid on
the Lower Slope: the passage through the trees and the posts, the button changing in a fight, the
run down the passage with a wolf behind, and the card at the end. Only that one map was looked
at; the passages cut into the indoor maps were checked by the harness and not by eye. Not played
with a group in the app, and whether running is too safe or too deadly is for a play-test. Edda's
new note is not recorded (it waits on credits with to-do 74).

## Bugs

### 73. The first death is never explained when it is the whole party's

Reported (Barry, 3 December 2026): the first time he died, nothing was said about it. Edda's
field-book note for the first death (to-do 13) was raised by `checkHints()`, which runs once a
second while the fight is going. A first death is nearly always the last one standing, the fight
ended in the same step, and the check never came round.

Built: `kill()` raises the note about dying as the death happens (`checkHints(death: true)`), ahead
of the pause between notes. When that death ends the run, the page stays up above the "Wiped out"
card and is spoken there (`BattleView.swift`). A trial lost works the same way. `simcheck fixes`
walks a lone level 1 wizard into the Tuskhold and a lone druid into the Briar Patch and checks the
note is raised in both. Not yet seen or heard in the app.

### 71. Changing target with attack on sends you running across the zone

Asked for (Barry, 3 December 2026). With auto-attack on, pressing Y (or Tab) to step through
targets could land on a monster a long way off, and the adventurer ran to it. His suggestion:
changing target turns auto-attack off.

Built as suggested, for every target the player picks: a `.target` command that came from the
player and names a different target turns attack off and stops the walk towards the old one
(`Sim.swift`). Picking the same target again changes nothing, and A starts the attack on the new
one. A script's `/target` and `/assist` are left as they were and keep attacking. `simcheck fixes`
checks it. Settled afterwards (Barry): while anything is fighting the party, Y steps only
through those monsters and never out of the fight (`nextTarget()`); with no fight on it steps
through whatever is near, as before. Whether a
click on a monster in reach should carry the attack over is a play-test question.

## Design

### 66. Lark's songbook: the words

From to-do 61. No credits needed; this is the writing, so that recording (to-do 68) is only
recording.

- Two or three stanza shapes, fixed, and one tune for each mood (a win, a disaster, a lament),
  each tune described in words the way `scripts/music.py` describes the theme. Every verse fits
  one of the shapes, so a new verse goes to an old tune.
- The songs: one for the guild itself (the one worth humming), songs for the story's big wins,
  verses for a trial lost badly and for a commission won, and one straight song, kept for the
  moment that earns it. Every song is Lark wanting something, and retells what happened with spin.
- For each song, the event that calls it and where it is heard (the guild hall after coming home
  is the first place; a camp between fights if it fits).
- Until there are recordings the words can be read in the game as a song sheet, the way notes are.

Needs to-do 64, which is done. Original in words and tune; nothing borrowed.

Done on 3 December 2026. The book is `Sources/GameCore/Songbook.swift`: three stanza shapes, one
tune to each, and nine songs (38 stanzas, 178 sung lines, 6,955 characters).

- **The tunes**, each described as `scripts/music.py` describes the theme (a list of styles and a
  sentence of what happens): "The Ford Road" for a win (four lilting lines, then the refrain, which
  rises on the main theme's four notes), "Down the Stair" for a disaster (four quick lines in
  couplets, then the refrain half spoken) and "The Lamp" for a lament (three slow lines, and the
  refrain is the fourth).
- **The guild's song** is "Light the Lamps", sung the first evening there is a bard in the guild.
- **The story's songs**, each called when its quest is finished in town: "The Lad Who Would Not
  Stay" (The Missing Hand), "The Height of Krag" (Break the Hold), "A Fair Hearing" (What the Frogs
  Keep), "We Were Prompt" (The Regent's Seal) and "Sung Backwards" (The Singing). Nothing is sung
  for the story after The Singing: what follows is the forge, the glass and the endings.
- **The straight song** is "The Turning of the Tide", called by Fewer Voices (Ilse going down to
  the water). It is on the lament's tune, which until then has only been used in fun, and it takes
  back what "A Fair Hearing" said about the frogs. Claude chose this moment and Barry
  confirmed it on 3 December 2026.
- **Loose verses**, one new one each time: six of "It Went Well, Considering" for a trial lost
  without a single kill, and four of "Nothing for the One Who Sang" for a commission won (not for
  the bard's own pieces).
- **In the game.** With a bard in the guild, the next song is put up as a sheet on coming home to
  the hall, one an evening, in the order of the book (so a bard who joins late catches up over
  several evenings); a "Lark has a song" button in the hall does the same; none comes after a run
  that touched a grave part of the story. Songs heard are kept in the journal under "Lark's
  songbook". Seen in the app on a throwaway save: the sheet in the hall and the entry in the journal.
- `simcheck songs` checks each stanza against its shape by a rough count of syllables, that nobody
  in the guild is named, that each mood has one tune and there is one straight song, and that the
  songs come due once and in order; `simcheck songs book` prints the whole book. `simcheck story`
  runs the same checks. Rhyme and stress are checked only by ear.

Not done: nothing is sung (to-dos 67 and 68). The sheet opening by itself on coming home from a
real fight, and the hush after a grave run, are covered by the code path but were not played.

### 65. Remarks: the adventurers say something after a fight

From to-do 61. Today each of the fourteen speaks once, in the class guide, and never again. Give
them somewhere to be heard. Text first; recording is a later run of `scripts/voices.py`.

- When a fight ends, one or two of those who were in it may say a line, shown where the summary is.
  What can call a line: a win, a wipe, a trial lost, who fell and who did not, a level gained, a
  drop for somebody else's class, who was left at home, a narrow win, a first time in a zone.
- Each line is tied to a particular event and to who is present, and is retired once heard. When
  nothing unheard fits, nobody speaks. No line twice, per save.
- Lines between two adventurers come from the table in to-do 64.
- A first set large enough that a play-through to level 20 does not run dry; count them and say so.
- `simcheck` checks that every line names speakers that exist and that every event has lines.

Done on 3 December 2026. When a run of a zone ends, one of those who went may say a line on the
summary card (six times in ten when anything fits), and now and then a second from someone else;
a wipe gets one line at most, and a run that touched a grave part of the story gets none. 313
remarks: 250 from one voice and 63 exchanges, 393 spoken lines. Each is tied to an event (a win or
a hunt walked out of alive, nobody down, a narrow win, a wipe, a trial lost, the speaker falling,
somebody else falling, a level, a drop the speaker cannot use, somebody left at the hall, a first
visit) and to who was there; twelve wait for an earlier line in the same thread (Wynne's count,
Uthek's charm, the books, "modest", the elemental, Silas's seat, Aldous's plan). A save remembers
what it has heard. The engine is `Sources/GameCore/Remarks.swift`, the lines
`Sources/GameCore/RemarkLines.swift`, and their direction is in `Assets/Voice/acting.txt`.

`simcheck remarks` checks every line (a direction, twenty words at most, no exclamation mark,
nobody named, every event covered, each of the fourteen with a line of their own for whatever can
happen to them alone), reads the facts off two real fights, and plays 200 guilds to level 20. That
play-through is a guess at pace (four runs to a level, 80 runs): a remark after 47 of them on
average, and at most 4 runs in any guild where everything that fitted had been heard. `simcheck
story` runs the line checks too.

Not done: nothing is recorded (to-do 74), so the lines are read, not heard. The card has not been
looked at in the app with a remark on it.

### 64. A writers' guide for the humor, and what the fourteen think of each other

From to-do 61. No credits needed. Everything funny written after this is written against it.

- The guide: the ten rules and the seven kinds of two-height joke from `docs/humor-and-music.md`,
  made into a short working document with two or three examples of each kind in this game's own
  voices, and the places humor may not go (a death in the story, a loss that matters, a
  revelation).
- A table of the fourteen adventurers against each other: what each thinks of every other one and
  what the two of them would talk about (Aldous and anyone whose plan it was; Emmet's elemental;
  Wynne, who has buried enough of them). Banter is written from the table, not invented line by
  line.
- The townspeople and the narrator: a line each on how far their register bends toward a joke.

Written on 3 December 2026: `docs/writers-guide.md`. Ten rules, the seven kinds of joke with two
examples each in the game's voices, where humor does not go, how far each of the story's people
bends, things to know before writing a line (a spoken line never says another adventurer's name,
since the player can rename them), a table of what each of the fourteen wants and where they are
sore, all 182 opinions of one another, and eight threads that can run through a play-through.
Barry read it on 3 December 2026 and passed it. Two things settled then: Sable is a woman ("she";
there are no races, so nothing calls for anything else, and it makes five women in the fourteen
instead of four), and the world has our days of the week (Sundays, Thursdays).

### 61. Humor and music woven into the game (researched and split)

Asked for (Barry, 3 December 2026). What he loved in The Witcher television series was the humor,
and the songs sung by its bard. Do the same here: use Lark's own voice (the bard of to-do 59) to
make real music, and find out how far ElevenLabs can be pushed to do it. And weave humor through
the game beside it.

To work out:
- Music. What ElevenLabs can do for singing in Lark's voice, and what it cannot: try it properly
  before designing around it. Original songs only, ours in words and tune. Where a song is heard:
  the guild hall, a camp between fights, after a raid or a commission is won, a song about what
  the guild itself has just done. Whether the bard's songs in a fight (the march, the dirge, the
  lullaby) can be heard as music.
- Humor. Where it lives without undercutting the story: the adventurers' own voices and what they
  say to each other, Lark's songs about the guild's worse moments, the notes and things to read,
  the trial briefings. The fourteen personas of to-do 59 are the place to start.
- How the two meet: a bard who writes a rude, catchy song about something that just happened is
  both at once.

The aim for the humor (Barry, 3 December 2026) is what Bluey often manages: varied, with some of it
landing for a ten-year-old and some for a forty-year-old, often in the same scene. So more than one
kind of joke, and none that needs the other audience to leave the room.

Researched on 3 December 2026: `docs/humor-and-music.md` (what ElevenLabs can do for singing, how
the songs and jokes should be written, where the game stands). Split into to-dos 64 to 69.

### 55. Craft: what Adrian Tchaikovsky and C. Thi Nguyen can teach this game (read and split)

One investigation, because they turn out to be about the same thing. Tchaikovsky is how to tell
it (world first, plot as information reaching the right person, side threads that funnel, things
named early and painted in late, climaxes that each reframe the last, the other mind as a
person). Nguyen is what a game is for (the art of agency; striving play, where the goal is taken
up for the sake of the struggle; value capture, where a clear score replaces the thing it
counted). The first pass is written up in `docs/world.md` under "Act IV and after" and was used
to write Act IV (to-do 56). Tchaikovsky was read from interviews; Nguyen only from summaries of
*Games: Agency as Art*, so the proper read is still owed: the book, "Value Capture", and the
essays on gamification.

The proper read and the research for to-do 61 were done together on 3 December 2026 and are
written up in `docs/humor-and-music.md`, with a verdict on each proposal below. Split: to-do 70
takes the first, second and fourth proposals as changed by the read.

Proposals from the first pass, none built, for Barry to pick from:
- **Name the agency.** Each class trial teaches one way of being an agent (the puller's
  patience, the enchanter's control). Say so in a line when it is won, beside the prize, and
  check that no two of the fourteen teach the same one.
- **Reward the manner, not only the win.** A repeated commission gives more gear at each rank.
  Record instead, or as well, how it was won (nobody fell, no helper, the fastest) so that a
  better fight is the thing sought. This is Nguyen's "aesthetics of one's own action".
- **Watch the scores that could capture.** Levels, ranks and the experience boost are clear and
  simple and pull hard. The story now has an answer in its own terms (the count, the roll, the
  column Edda was proud of). After the lamps are lit, the guild hall could show the roll of
  names struck beside the takings: a number that is deliberately not a score.
- **Make losing worth having.** If the goal is disposable, a defeat in a trial should cost
  nothing and teach something: one line on what went wrong.
- **An elegant answer for every fight.** The stock scripts lose most solo trials, which is the
  right sign. The play-test question for each is whether there is one clean solution a player
  can find and feel clever for.

Left over, to pick up only if wanted:
- The rest of the reading: the book *Games: Agency as Art* itself, *The Score* (2026), "How Twitter
  Gamifies Communication", "The Right Way to Play a Game", "The Seductions of Clarity".
- Commission ranks climb without end for stronger gear, the structure here most likely to capture
  a player. Give them a point at which somebody in the guild says "enough". Belongs with the
  play-test of to-do 53.
- The roll of names struck, shown beside the takings after the lamps are lit.
- "An elegant answer for every fight" stays a play-test question (to-do 2).

## Content

### 52. Commissions: the other twelve classes

What a commission is: gear made for one class and won by others. At 48 to 50 a class's three best
pieces come from a chain of three short trials that the class itself cannot do alone: one of its
feeder classes wins the first piece solo, the other two win the second as a pair, and the class
claims the third beside its soloist. Each piece is locked to the class it is for. The point is to
give every class a reason to be levelled for somebody else's sake, and a guild a reason to hold
all fourteen. The Long Watch opens the chains. Since to-do 53 a chain can be won again at a higher
rank for a stronger piece.

Done on 3 December 2026, before the first slice was played (Barry's call). Waiting on a play-test.
- Twelve more chains (36 trials, 36 pieces, a briefing each) in `Trials.swift`, on the agreed
  feeders. Who solos was chosen so that each of the fourteen classes solos exactly once: Cleric's
  chain is Paladin, then Druid + Necromancer; Shaman's is Necromancer, then Ranger + Rogue; Bard's
  is Ranger, then Rogue + Wizard; Monk's is Rogue, then Shadow Knight + Paladin; Paladin's is
  Cleric, then Warrior + Bard; Shadow Knight's is Warrior, then Shaman + Enchanter; Ranger's is
  Druid, then Bard + Monk; Druid's is Shaman, then Cleric + Magician; Necromancer's is Enchanter,
  then Shadow Knight + Cleric; Magician's is Wizard, then Shaman + Enchanter; Wizard's is Bard,
  then Magician + Cleric; Rogue's is Monk, then Warrior + Bard. The claim is the class with its
  soloist. Every claim piece has a click.
- Four more gear-check fights for six, no helpers, beside the Sleepless King (decided 3 December:
  commissions keep fights of their own, and the five raids at 50 are not tuned around this gear):
  the Lightless Choir (cleric, paladin, druid), the Tithe-Taker (shadow knight, necromancer,
  shaman), the Glass Colossus (monk, rogue, ranger; spells slide off it) and the Smoke That Walks
  (wizard, magician, bard; weapons pass through it). With the King, every class's gear is wanted
  somewhere (`World.gearChecks`).
- How the four are tuned, from Barry's suggestions while it was being built. Each boss rallies: it
  heals itself fast once under half its health (`rally` on a monster), so a group without enough
  damage sticks at half. And each of the 36 new pieces is made against its fight (`Bane`): the
  wearer and their pet deal 30% more there for each piece worn and the wearer takes 10% less,
  worth nothing anywhere else. The Warrior's and Enchanter's pieces and the Sleepless King are as
  they were. Resist gear was the other idea for a check and is not used here.
- Scripted adventurers now use a click that helps the whole party, in a fight (the bard's horn, the
  paladin's and druid's claim pieces).
- `simcheck gearcheck` runs all five fights with a six that holds the classes each wants: plain,
  each one class's pieces alone, and all. Every fight is lost without its gear and won with it
  (the King three in five, the other four five in five; the paladin's pieces alone win the Choir
  one time in five). `--hp`, `--dmg`, `--mend`, `--rally` try a different boss. `simcheck prizes`
  checks every chain has its piece and its briefing.
- On stock scripts most chain trials are lost, as the first six are: stock scripts do not hide,
  kite, charm or feign. Won there: the Shaman's pair every time, the Magician's pair two times in three, and the
  Druid's claim one time in three. Not judged by the harness, so not known to be winnable by hand: the solos
  that depend on sneaking, feigning, kiting or charming (Monk's, Rogue's, Wizard's, Necromancer's,
  Magician's, Bard's, Ranger's first trials) and the Necromancer's claim.
- Briefings recorded with acting directions in `Assets/Voice/acting.txt`, the first slice's
  re-recorded to match: 144 lines for 10,823 credits.

## Characters

### 59. One voice, name and persona per class

Asked for (3 December 2026): now that a guild holds one of each class (to-do 57), give each class
its own voice, a default name and a persona, and have the recruit screen let each character
explain themselves in the first person.

Built. Each class has one person who stands for it (`ClassGuide.name`, `about`, `pitch`): Garrick
the warrior, Thea the paladin, Corvane the shadow knight, Wynne the cleric, Rowan the druid, Uthek
the shaman, Sable the monk, Fitch the rogue, Bryn the ranger, Lark the bard, Lucan the enchanter,
Aldous the wizard, Emmet the magician, Silas the necromancer. The recruit page opens with their
name, a line about who they are, and the class explained in their own words in place of the
narrator's; autoplay and the speaker button play their recording. The name field offers their name
and follows the class as you browse until you type one of your own, so it can still be changed.
Fourteen lines recorded (1,955 credits) with direction in `Assets/Voice/acting.txt`; the narrator's
fourteen old class recordings were removed.

The voices: the account has 21 stock voices and the story already uses 18, so only three of the
fourteen are new to the game (Wynne, Rowan, Lark). The rest reuse a voice with settings of their
own, chosen away from the people heard most (Edda, Tam, Pell, Maren and the narrator are not
reused): Garrick shares Krag's, Thea Sela's, Corvane Brann's, Uthek Oolu's, Sable Nix's, Fitch
Hesk's, Bryn Ilse's, Lucan the Regent's, Aldous the old court's, Emmet Jory's, Silas Skrit's. To
give all fourteen a voice nobody else has, more voices would have to be added to the ElevenLabs
account; then change the `voice` in `cast.json` and `scripts/voices.py make --only classes`.

Not built: the adventurers speaking anywhere else (a trial briefing, a death, a level), and a
portrait.

## Saves

### 60. Clone a save, to restart play from a waypoint

Asked for (3 December 2026): the ability to clone a save file so you can restart play from a
specific waypoint.

Built. The Guild Hall has a "Keep a waypoint" button under Saves: it asks for a name (offering
"<save>, level N"; "before the Roost" is the sort of thing to type) and sets aside a copy of the
guild as it stands, without leaving play. A waypoint is a save file like the others with a `kept`
date. On the Saves screen it carries a blue WAYPOINT tag and "Kept <date>", and has Rename, Delete
and "Play from here" in place of Copy and Play. A waypoint is never played itself, so it cannot be
spoiled by mistake: "Play from here" opens a fresh save named "From <waypoint>" holding what the
waypoint holds, and the waypoint stays to be started from again. The game never opens into a
waypoint, and deleting the last playable save beside waypoints leaves an empty one in its place.

## Groups

### 58. Raids at level 50: a ladder of checks, opened by the trials

Asked for: move the raids to level 50, unlocked after the solo, duo and trio challenges, as a
ladder in which each raid improves key gear for the next and each is a different check, some
immune to slows and some depending on them, exercising each class's strength where practical.
And: do not break the story, and nothing tedious or discordant at 28.

Built:
- **Vaskyr at 28 is a group fight.** The Wyrm's Roost seats your own group (five at that level).
  She is level 32 and far smaller. On stock scripts in plain gear five at 29 lose with her at
  about a fifth; five at 32 win three or four in four (`simcheck roost`). The lines that had a
  raid kill her now say a handful did.
- **Five raids at 50**, everything in them raised to the cap. Their fourteen seats open when the
  guild has won every Third Proving, duo and trio, and each rung wants the one below it won
  (`World.ladder`, `World.raidLock`). Before that a group can still walk in, so Act IV's quests
  (the cairn, the lintel, the link, Ysolde) are done as before, between 45 and 48.
- **The rungs:** Ysmere, tanking and healing, and it depends on slows (a raid with nobody who
  slows lost every time). Morkaleth, mana: immune to slow and very long. Sevrane, damage: she
  mends, and blades do six tenths. The brood, four in a row, two immune to slow, the Eldest
  mending. Athravane, all of it.
- **Checked with `simcheck ladder`** (the dragon alone, stock scripts, four tries): in harness
  gear every rung is lost. In trial gear Ysmere is won 4 of 4, Morkaleth 2, the other three 0.
  With the drops of the rungs below, every rung is won 4 of 4.

Not done, or to watch:
- The gear was not redesigned piece by piece to answer the next check. The ladder works because
  each rung's drops are simply stronger; only loosely do they match (Ysmere's mana pieces before
  the mana fight, Morkaleth's weapons before the damage race).
- Sevrane in too little gear is a stalemate, not a wipe: thirty minutes with nobody dead and her
  at half. A raid would have to walk out. An enrage or a clock would be kinder.
- The ladder gates by wins, so gear is not strictly required; a well-played raid may skip ahead of
  what the harness needs.
- Only the dragons were tuned. The rooms before them were raised to level 50 and not looked at.
- Under *Lit* the Elder still returns to be fought as the fifth rung; under either ending the
  first four dragons are killed for gear after the player has been told what they are. That is
  meant, and is written into `docs/world.md`.

### 57. Group size opens later, one of each class, raids of fourteen

Asked for: the group cap should open later, so that you have to go back and level the next
adventurer; the second seat right after the first character outruns the group experience limit,
and so on in that fashion up to six. Then: one of each class, with raids capped at the class count.

Built (Barry chose the chain on the highest character): a seat opens when your highest has outrun
the level the last seat opened at, under the two-thirds rule. That gives a group of 2 at level 6,
3 at 11, 4 at 17, 5 at 26 and 6 at 40 (`GroupRules.tiers`). A guild holds one of each class: the
recruit screen will not take a second, and in a guild from before the rule a second of a class
takes the first one's place in a party. Raids seat fourteen. The test raid is one of each class.
Eight spoken lines that said "twelve" now say fourteen, and were re-recorded.

What the test harness shows (stock scripts, plain gear, so a floor):
- **Raids are easier with fourteen**, not harder: two more bodies outweigh the lost second cleric.
  The dragon-only test wins all seven four times in four, including the Open Sky, which the old
  twelve lost every time. To-do 58 then rebuilt them at level 50.
- **Places are tighter with fewer seats** but passable from the upper half of their level range:
  three at 16 hold the middle Mire, five at 29 hold the last of the Reach, and both lose at the
  middle of the range where six or five used to manage.
- **Levels 3 to 5 are the pinch.** A lone warrior at 5 dies on the Upper Slope, which was a place
  for two. Two at 6 clear it two times in three. Nothing was softened; this is for the play-test.

## Content

### 56. Act IV: the story carried from level 28 to the Open Sky

Asked for: the dead-share explained properly, and the story, with its interiority and its
non-obvious outcome, carried through to the end; then, learning from Adrian Tchaikovsky, one
continuous story with rising climaxes at 28, 50, 55 and 60.

Built (`Sources/GameCore/StoryAct4.swift`, design in `docs/world.md`):
- The dead-share: after the cairn Edda reads out the Hall's articles once (the lamps, one at a
  time, the dead-share and that a name is not struck until it is carried), and her confession
  now says what it is.
- Four quests: Past the Stone (Pell, 35), A Part for Many Voices (Ilse, 41), The Climbers' Book
  (Edda, 45), Called Three Times (Maren, 48). A new person, Ysolde Marrane, at the top of the
  Open Sky. Two ways to end it, Lit and Fewer, with the Act III ending deciding what Maren has
  to tell. Chapters XIV to XVII of the account, XVI from the Elder's side.
- The Open Sky raid stays after the peaceful ending, as the Elder trying the guild.
- Sathrene (55) and the Hush (60) are designed, not built: see to-do 54.
- `simcheck story` now hails people as often as they have news, at level 50, and plays the
  peaceful ending.

Not done: none of it is recorded (see the plan from `scripts/voices.py plan --only act4`), the
"Fewer" ending is checked only by the build, and nobody has played it. Ysolde stands a step
from the link at the mouth of the second cave; if the sky warders reach that far she needs moving.

### 36. Goofy things players really did

EverQuest allowed some wild things. One remembered example: a raid of level one characters on the
dragon Lord Nagafen ("Naggy"), who bound themselves inside his zone, died, ran straight back and
threw themselves at him again and again until, as remembered, he died, though it is not clear how.

Look up what players have written about that raid and about similar goofy feats (zerging a boss
with a crowd of the newly made, and whatever else turns up), work out which rules made each one
possible, and write a plan for what our game would need so that players could do the same sort of
thing here. Research and a plan first; building follows from the plan.

Done on 2 December 2026: research and a plan, in `docs/goofy-feats.md`. No written account of a
level 1 kill of Nagafen turned up; the nearest are guilds who would "bind and naked rush", a
fifty-person pickup raid, Fansy's charmed giants, trains, feign-death raids, the High Pass ledge
and Kerafyrm. As remembered by someone there, Nagafen's area attacks meant no level 1 ever got a
swing in: it was a conveyor belt into the fire, so the plan makes the belt possible and leaves
the arithmetic honest (a crowd of level 1s can kill Krag, not a dragon). Phase 1 was
turned into a to-do and then dropped: it did not seem right.

### 20. Epic dungeon and dragon fights

Asked for: some of the great set-piece fights in the manner of EverQuest's (the level 50 dragons,
the Kunark dragons, the Velious dungeons), under our own names, with the cap raised first.

Built on 2 December 2026:

- **Level cap 50.** The spell lists already ran to 50, so every class keeps learning.
- **Rimefall (35-45):** The Giants' Road, The Rimeglass Maze, and the raid Ysmere's Hollow (cold
  breath that slows; three horns to sound in the right order take her roar away).
- **Sallowmere (41-48):** The Sunken Fane and the raid The Rot Garden (poison breath that keeps
  working, a wing buffet that stuns; four censers weaken Morkaleth).
- **The Wyrmspine (45-50):** three raids. The Bone Aerie (Sevrane is undead, her breath drinks the
  raid, and she calls three risen at each quarter of her health); The Hall of the Brood (four
  dragons in a row: fire, cold, rot, then Orrowyn); The Open Sky (Athravane, level 52, who calls
  stormlings and whom nothing weakens).
- 52 new pieces of gear, our own and not looked up. Each place's gear resists the breath of its
  dragon (cold, poison, magic). Three new weapon procs.
- New for monsters: calling others at each quarter of health; a `resist:` of their own.
- `simcheck lair` puts twelve straight in front of each raid's dragon. In harness gear the five
  lesser dragons fall about as Vaskyr does in the same test; Athravane is won two times in four.

Not done: no quests or people for the new places (six things to read only; their
recordings were made afterwards), no trials at 40 or 50, and the dungeons' guards were not tuned beyond "six
survive them". Kunark and Velious are each stood for by one place, not by every fight they had.

## Characters

### 42. Is the variety of races worth having?

Evaluated on 2 December 2026, then acted on the same day: **races are removed altogether.** Barry's
reasoning went further than the recommendation below: races in the original earned their place
through factions and hostile home cities (and perhaps as a way to spread players across starting
zones), we have neither, so a race kept only as a look has no job either.

What was built: a character's starting stats come from its class. Each class starts with the body
the zones were balanced against (the warrior the old ogre's, the wizard the old lorekin's, and so
on), so the stock test party is unchanged apart from losing its small traits. The race traits, the
class limits, the picker on the recruit sheet and the skin tints are gone. An old save is carried
over on loading: each character takes its class's stats and keeps the points it had placed.
Checked by the test script: the story passes, the zones come out much as before, and the warrior
trials are easier on stock scripts (they had been tested with the weak human warrior; the level
30 one now passes). Not played.

The evaluation as written, for the record:

**Verdict: as rules, the races are useless complexity. As looks, they cost nothing. Keep the
looks, drop the rules.**

What a race does today (all of it is in `Classes.swift`, `Character.swift` and five lines of
`Sim.swift`): starting stats, the list of classes it may be, at most two traits, and a skin tint
on the class sprite. There is no sprite per race, no gear limited by race, and no trial rule that
reads it.

- There is one right answer for each class, and the 20 points placed at creation cannot close the
  gap. An ogre warrior's weapon hits about 41% harder than a human's and it has about 20% more hit
  points; a lorekin wizard has about 40% more mana than a human one; a high elf cleric about 27%
  more. The price (ogre, troll and saurian level 13 to 15% slower) is small on our gentle
  experience curve. Human, the default on the creation screen, is the weak pick for most classes.
- It decides fights exactly when the player knows least. Warrior and cleric at the second Tusk
  camp, 24 seeds, stock scripts: human and human were wiped out in 16 runs; ogre and high elf in
  6; troll and high elf in 2. With three members the pattern is already lost in the noise (three
  gnomes did better than the "best" picks), and with four at the first Mire camp every mix cleared
  59 or 60 monsters with no wipe.
- The class limits remove choices without adding any: a shaman must be a barbarian, ogre, troll or
  saurian, a monk a human or saurian.
- The story does not know races exist. No line in the story, the notes, the trials, the acting
  directions or docs/world.md names a player race (the only "ogre" and "troll" are monsters). No
  option below forces a single re-recording. Only docs/mechanics.md (the "Races" section) and the
  blurbs on the creation screen describe them.

Options:

1. Looks only (recommended). Every race gets the same starting stats and may be any class; the
   traits go; the picker stays as a choice of appearance. Saved guilds still load, because the
   field stays. The 20 creation points become the one stat decision. About a day's work, most of
   it retuning: the test party the zones were balanced against is the strong picks (ogre warrior,
   lorekin wizard), so the shared stats should sit near those, not at human, or the early camps
   get harder for everyone.
2. Fewer races with real trade-offs. More design and balance work for a choice that stops
   mattering by the fourth party member. Not worth it.
3. No races. Saves one picker and loses the tints; needs a change to saved games. No gain over 1.

Not measured: the solo class trials, where a strong race probably matters more than in a group.

## Content

### 41. A story that reads like a real novel

The full game should read like a legitimate novel: a story you are invested in for its own sake,
woven through everything, interconnected, and never too obvious about how it will come out.

Built as a layer over the old story (`Sources/GameCore/StoryWeave.swift`; the design is in
docs/world.md under "The weave"). The old lines were not rewritten, so their recordings stand,
but many now mean something else: the fire the Compact kept is the wyrm's egg. Six new quests tie
the Sundered Reach and every townsperson into the one plot; two new people (Sela Alder, Nix);
nine new things to read; a thirteen-chapter prose account that builds up in the journal; and four
endings, one of which ends the Roost without a fight. Two of Barry's own story ideas are folded
in: the guardian dog (Old Greymane and the wolves) and the squad with outsized power (the
Lamplighters' drift toward ruling, and old skills that outlast it).

New machinery: flags raised by a named kill, quests closed when made impossible, an object that
makes a monster leave (`Act.depart`), gifts made at a set level, and chapters. `simcheck story`
now plays all twenty quests, all four endings, and the give-it-back route in a live zone.

Recorded: all 370 new lines, each with an acting direction in acting.txt, for 31,847 credits
(608 lines and 51,455 credits in all). Nix and Ysolde were recast to voices that are on the
account (River and Matilda); Sela is Sarah.

Still out: no new field-book notes, and only the checker has played any of it. Nobody has
listened to the new recordings yet.

### 2. Solo, duo and trio challenges every ten levels (3, 10, 20 and 30 done)

A solo challenge for every class at 3 and then every ten levels, each built on what the class has
newly learned. Healers' challenges ask for real healing (a companion to keep alive) and for their
side skills, such as a cleric's spells against the undead. A solo challenge gives one piece of
class gear for the class's main role, found nowhere else. Duos and trios have fixed seats, each
taking one class or a short list (Shadow Knight + Shaman; Cleric + Enchanter with a charmed pet).

Done: solos at 3, 10, 20 and 30, all with gear; companions for the healers; seats for the duos;
trios at 10 and 20; duos at 30, each with a problem of its own. See "Solo trials, duos and trios" in docs/formulas-and-status.md.

Since added: the level 30 solos and the level 20 trios each have a problem of their own, listed in
the same section of the docs.

Still out: a play-through. The test script walks up and swings, so it cannot judge the trick
trials; only the monk's level 30 trial has been checked the intended way (`simcheck feign`). The
mending rates and levels in the new trials are first guesses. The level cap is 35, so there is no
tier above 30 until it rises.

## Classes

### 37. Investigate fixing feign death

Found: each monster forgot on a coin flip at the moment of feigning, whatever its distance, and the
ones that still remembered walked home anyway, so a split was luck.

Done: forgetting now goes by distance. The furthest monster loses interest first and walks home,
then the next, and the nearest stands over the body longest; stand up between two of them leaving
and you have split the camp. See "Feign death" in docs/formulas-and-status.md. The monk trials at
20 and 30 now kill 10 of 11 where they killed 8. Not played by hand.

## Experience

### 35. The "French dating rule" for experience in a group

Whether you gain experience in a group depends on how your level compares with the group's.

Done: "two thirds". You need two thirds of the group's median level (never more than 4 under the
median) to learn from its kills; see "Keeping up" in docs/formulas-and-status.md. It began as
"half plus five", never more than 3 under, but the fixed five counted for more than the half in
low groups and left almost no room: a 9 could not keep up with a group of 13s. The log says so
the first time it happens to someone, Edda has a field-book note for it (`leftbehind`, recorded
in her voice), and the adventure screen warns before you enter, names a lower place, and
suggests bringing the higher characters as helpers. Seven proved too tight for a level cap of 35.

## Classes

### 23. More reasons to try other classes

As it stood the best group was always the same one: cleric, warrior, shaman, enchanter, bard and
one damage dealer, so there was no reason to play the rest.

Done: monsters can now take only a share of weapon damage or of spell damage, close their own
wounds every second, and be immune to slowing as well as the rest (`weapon`, `magic`, `mend` and
`immune` on `MobTemplate`); what a monster shrugs off is written under its health when you target
it. Beasts of one pack answer a packmate at once, except when the one who struck is a druid or
ranger. A new zone, the Sundered Reach, has three places built on this: the Antler Wood (10-14,
wants a druid or ranger to pull), the Slag Quarry (16-21, wants spell damage) and the Mirror Halls
(24-29, wants melee damage and a second tank). Each says who to bring on the adventure screen, and
the field book warns you on the way in if you have not, and says where to go instead. With stock
tactics the usual group fails all three and a suited group wins all three (`simcheck reach2 "" 1 40
--party WAR,CLR,WIZ,MAG,NEC,DRU` and the like).

The eight new field-book notes are recorded (`scripts/voices.py make --only reach`), without acting
directions.

Left: a play-through, since the harness cannot judge
charming, kiting or feign-death pulls (a monk can still split a pack that way); nothing yet makes
anyone leave the cleric or the warrior at home; no rewards of their own for these places.

### 1. Rogue mechanics

Backstab from behind, evade, hide and sneak are in; see "Rogues" in `docs/formulas-and-status.md`.
Since added: pick pockets, disarm, instill doubt, picking the lock of a chest, and a party that
waits in follow mode while the one in front is hidden or sneaking. Still out: traps and corpse
dragging, which have nothing in the game to act on.

### 3. Lifetap logic for shadow knights and necromancers

Their scripts now use "Lifetap as needed" (`@tap`, `smartTap` in `SimHealing.swift`) in place of
the fixed health and mana thresholds. See "Lifetap" in `docs/formulas-and-status.md`.

### 34. Casters should keep their pets up unless told not to

A caster with a pet spell should summon the pet when it has none, and again when it dies, without
being asked. It should be possible to tell one not to.

Done: anyone with a pet spell (enchanter, magician, necromancer, shadow knight, shaman) calls the pet when they have none: between fights straight away, mid-fight once nothing in their script wanted doing first. The one you are driving does it too, between fights while standing still. A charmed monster counts as the pet. To stop it, right-click the spell and choose "Never cast by itself" (`keepPet` in `SimAI.swift`). `simcheck pets` checks it.

## Pets and mesmerize

### 6. Pets should not break mesmerize

Pets and charmed monsters no longer pick a mesmerized monster as a target, including their
master's target, and hold their swing if the one they are fighting gets mesmerized.

### 10. Scripted members should not break mesmerize

Scripted and auto-repeating characters should not damage a mesmerized monster and wake it.
Debuffing one is allowed. When it is time to wake it, a warrior, if one is present, should
normally taunt it first and be the one to break it.

Done: members acting by themselves (scripts, auto-repeats, a melody) no longer use anything that
would damage a mesmerized monster, area spells that would reach one included. While you are driving
someone, a group with only mesmerized monsters left waits: debuffing one changes nothing, and it
is woken when you attack it or call it (G), or when the spell runs out. Once called, a scripted
warrior taunts it and then wakes it, and the rest wait until it is awake; with no scripted warrior,
anyone may. With nobody driving, the group wakes the next one by itself. Your own key presses are never blocked.
`simcheck mezwake` checks it.

### 14. Enchanter animations only attack when their owner is hit

With the engage rule on "on my call", a pet ignored the monster its owner was auto-attacking until
that monster turned on the owner. A pet now goes for what its owner is swinging at straight away,
under every rule (`simcheck petattack`). Casting on a monster or calling a target (G) already sent it.

## Scripts, helpers and recasting

### 4. Helper mode: druid goes off script

The druid was running its class script, which nukes, snares and roots; auto-repeat only applied
while you were driving. Now there is a tactics setting per character (full script, support only,
only what I set), helpers default to support only, auto-repeat carries on when you switch away,
and any ability can be marked "never cast by itself". See "Tactics" in
`docs/formulas-and-status.md`.

### 5. Buffs and debuffs: recast only when due

Scripts, buff plans, auto-repeat and a bard's melody now start a buff, debuff or song only so late
that it lands as the old one lapses (long buffs: 10 seconds before, between fights). See
"Recasting only when due" in `docs/formulas-and-status.md`.

### 22. A mana reserve for the spells that matter

There is no good control over how a scripted caster spends mana. An enchanter runs itself dry
casting damage over time, when it should hold a large reserve for mesmerize; a druid does the same
when it should keep a reserve for heals. Wanted: a way to say how much mana is kept back and for
what, so the lesser spells stop once the reserve is reached.

Done: a reserve per character (right-click a face: the usual for the class, none, 25, 50 or 75%),
which damage cast unasked waits for, and a tick on any spell's menu to move it to the other side.
An enchanter in a group now keeps 50% unless told otherwise. See "The mana reserve" in
docs/formulas-and-status.md.

### 9. Helper druid chain-casts snare

Snare set to auto-repeat was cast again the moment it was ready, on a monster already snared.
Auto-repeat now holds any debuff that does no direct damage until its last 10 seconds. Scripts
were not changed: they already wait for a debuff to run out. Item 5 has since tightened this.

## Loot and the stash

### 7. Real loot tables

Every monster now drops from a table taken from its EverQuest counterpart; see "Loot tables" in
`docs/formulas-and-status.md`. Weapon procs, the one useful click effect, spell focus effects,
a ranged slot with bows and thrown weapons, and real plain gear are in too.

Since added: scripted characters use what their gear gives them without a rule (`runGear`): a
protective click effect is kept up, and a melee character shoots the party's target while it is
still more than a few steps out of reach.

Ammunition is in as well: 60 arrows or stones a visit, used up by each shot from range.

Since added: resists by element. Spells have one of five elements, some monsters resist or are weak
to one, and table gear carries resist points for the place it drops in; see "Resists by element" in
docs/formulas-and-status.md. Still out: resist spells, and the source items' own resist numbers.

### 8. Discard trash gear in bulk

The stash has a "Throw away all N shown…" button that discards everything the filters are showing,
after a confirmation that counts rare, magic and plain items. A "Trash only" checkbox narrows the
list to gear that is no upgrade for anyone on the roster whose class can use it.

## Death

### 13. First death: a voice explains dying, and dying costs experience above level 5

The first time anyone in the guild dies, a voiced line (field book, most likely Edda) explains what
death means here. Above level 5, each death should cost a small amount of experience, as a
disincentive that adds stakes. Check what the rules do today (see "Rewards and penalties" in
docs/formulas-and-status.md) and settle the size of the loss and whether it can cost a level.

Done: above level 5 a death costs 5% of the current level's experience and never a level. It
replaces the old 10% loss on a wipe. Edda's field-book note appears on the first death. The note is voiced.

## Quests and the tracker

### 12. "Quests here" tracker does not update

On the Lower Slope the tracker in the corner stayed at "Orc Pawns slain on the Lower Slope 0/5"
after five pawns were dead, while the journal (J) showed 5/5 and the step ticked. The tracker
should follow the same counts as the journal, and move on to the next step ("Report to Edda
Rourke") when one is finished.

Done: the tracker was never redrawn during a fight. It now follows the fight, and lists every goal
of a step that has something to do in the zone, so "Report to Edda Rourke" is there to see.

## Voice and speech

### 44. The narrator introduces a new person

When you enter a conversation with someone for the first time, the default narrator should
introduce them: read who they are, read their description, and so on, before they speak.

Done: the first time the guild hails someone, in town or out in a zone, two narrator lines come before their own: "Name, title." and their description (`Story.introduction`, used by `say` in `StoryViews.swift`). It happens once per person per save (`intro.<id>` in the quest log); people already met in town by an older save are taken as introduced. In town the description that sits above the conversation is left off for that first meeting, since the narrator's line carries it. `simcheck story export` lists the 20 lines as `intro/<id>` so `scripts/voices.py` can record them. The 20 lines are recorded. Not done: nothing was looked at or listened to in the app.

### 39. Read found notes aloud, in the writer's voice

When using an object puts up text to read (the Pay Chest in the Warlord's Hall, a slate, an
inscription), the game reads it aloud. The voice is the writer's, not necessarily the quest-giver's.

Done: every note is read as it opens, paragraph by paragraph, and stops when put away; "Hear it
again" on the note, which also works from the journal. Each paragraph names its reader (`by:` on
`Note` in `StoryContent.swift`): the narrator for what the thing looks like, the writer for the
words. The writers: Edda for her own line on the cairn; `orlenne`, the old court's voice, for its
stones, plaques, liturgy, the Compact and the Fifth Clause; `krag` for his boasts; `orc` for the
Taskmaster's drill; `skrit`, the goblin king, for the pay-chit; `goblin`, a wyrm-speaker, for the
sooted wall; `regent` for the confession; `brann` for the shift-slate. Their voices are cast in
`Assets/Voice/cast.json` and every line has a direction in `acting.txt`.
`scripts/voices.py plan --only notes` lists what is left to record.

Recorded: 41 lines for 2,355 credits (19,608 in all). The voices for the seven new writers were
picked from their descriptions and have not been listened to.

### 38. A spoken note cut off by the next one

Reported from play: at the entrance to the Warlord's Hall a voice started and was cut off, twice
(Maren's "If it has a name over it…" among them).

Done: the pause between field-book notes was 25 seconds of game time, which at 4x speed is six
real seconds, and shorter than some notes even at 1x. Edda's note on entering was cut off by
Maren's on objects, and that one by the next. Now no new note comes while any voice is speaking,
nor for three real seconds after (`Simulation.holdHints`, called from `BattleScene.update`). The
note on screen waits with it, so the text is not swapped mid-sentence either. Not heard in play.

### 11. Voices read key names and punctuation aloud

Some spoken lines contain the name of a key as if it were dialogue. Edda on the Lower Slope says
"Now sit down. Comma." because the field-book note names the sit key. Other field-book notes name
keys the same way (T, A, G, H, E, J). Decide how a key should sound when spoken ("press comma to
sit"), or keep key names out of what is sent to the voice and show them only in the text, then
remake the affected lines.

Done in the script: acting.txt takes {shown|said}, so the text keeps "Comma." and the voice is sent
"The comma key." Six field-book notes use it (walk, sit, both crowd notes, camp, object), and all six have been recorded again.

### 17. Collapse the speech text in a zone so play can start while the voice carries on

The text of a spoken line should be dismissible, or collapse, so you can start playing while the
speech continues. One idea: it collapses to a single line near the top that scrolls right to left
in time with the voice. That needs the timing of each word, which can be measured from the
recordings with the speech models that ship with macOS.

Done: in a zone, "Play on while they talk" folds a conversation to one line at the top that slides
right to left with the voice; click it for the full text, ✕ to stop the voice. The pace is even
across each paragraph (each is its own recording), not measured word by word.

### 19. Hear a spoken line again

A way to have a line spoken again after it has played: for example a replay button on the speech
text and on entries in the journal.

Done: "Hear it again" under a conversation, and a speaker button on a field-book note and on each
field-book page in the journal. Quest entries in the journal have no single line to replay.

### 16. A shortcut from a Fordwatch quest to the zone it sends you to

A quest in Fordwatch that asks for something in a particular zone should offer a way to go
straight there, without backing out to the guild hall first.

Done: in Fordwatch, each unfinished goal in the journal that names a zone has a "Go to …" button
that opens the party screen on that zone.

### 15. Aggro penalty for being far below your companions' level

Someone much lower in level than the rest of the group should draw monsters onto themselves: a
level 1 brought along with level 50s gets picked off straight away. Settle how the penalty grows
with the gap, and how it sits with helpers, who come along outside the group to power-level.

Done: see "Out of your depth" in docs/formulas-and-status.md. It starts 5 levels under the group's
highest; helpers outside the group are neither counted nor penalised.

## Tutorial

### 18. Tutorial text and speech for the group controls

Check that there is a field-book note, with a recording, for each of the less obvious controls,
such as setting how the group attacks (the engage rule). Add the ones that are missing.

Done: four notes from Edda that appear once there is more than one of you, after 1, 2, 4 and 6
kills: switching who you drive (and R), the Group attacks setting with G and F, right-clicking a
face for how much someone does unasked, and right-clicking a bar spell plus the Spells button.
Their voice direction is in acting.txt, and all four are recorded.

## Interface

### 45. Make the Fordwatch legend glanceable

The line under the town list ("! has work for the guild. ? is waiting to hear how it went. More
people come to Fordwatch as the guild makes its name.") is a sentence to read. Make it something
taken in at a glance, in the manner of to-do 40.

Done: the sentence is now a key of the marks themselves with a word each: "! work", "? report", and the green NEW badge with "not yet met". The full sentence is the tooltip (`TownView` in `StoryViews.swift`). Not looked at in the app.

### 24. The party-size line on the guild screen should be glanceable

"Highest level 1: you can adventure with one character. Group of 2 at level 3." is a sentence to
read (`GuildView.swift`). Show the same thing so it is taken in at a glance: the group size now,
and the level at which it next grows.

Done: the sentence is now six figures, filled for the group you can take out now, with "+1 at level N" beside them; the full sentence is the tooltip (`groupSize` in `GuildView.swift`).

### 25. The Fordwatch button should show when there is business there

The Fordwatch button on the guild screen looks the same whether or not anyone in town has
something for you. Mark it (a badge or a dot) when there is: someone with new work, or a task to
hand in.

Done: the button carries a yellow badge: "?" when someone is waiting to hear how a quest went, "!" when someone has new work, the same marks as beside the names in town (`Story.business`).

### 27. Beating a zone's boss should offer the way out, not force it

When the boss of a zone is dead and the fight is over, the game decides you are done and takes
you out. It should leave you in the zone. Either highlight the leave-zone button, or put leaving
on the summary that pops up when combat finishes, as one choice beside staying.

Done: when the objective is dead and the fight is over, a card offers "Leave for the Guild Hall" or "Stay"; staying sets the zone going again (`Simulation.stay`), the zone still counts as cleared, and Leave zone in the controls turns yellow. A wipe after staying is still a wipe. Not yet played through.

### 28. The control pane does not stay where it is put

Moved to the bottom left, just above the "quests here" pane, the control pane does not stay
there: it never seems to keep the place it was anchored to. Find out when it loses the place
(a new battle, a relaunch, a window resize) and make it keep it.

Done: the pane was an offset from the top right corner, so it drifted whenever the window or the pane itself (folded, keys shown) changed size. It now hangs from whichever of nine anchor points of the window it was dropped nearest, and cannot leave the window (`Panes.swift`). The old saved position is not carried over. Not yet tried in the running game.

### 30. Getting a quest item should be more noticeable

When something a quest asks for comes into your hands, it is easy to miss. Make it stand out
from ordinary loot: its own message, sound or mark on the screen, and how many are still needed.

Done: a quest item coming into your hands now has its own chime, gold sparks and its name over whoever you are driving, a gold-edged banner at the top of the screen saying how many you have and how many are still to go (it leaves after five seconds or at a click), and a gold line in the log. The core reports it as its own event (`FX.found`). Not yet seen in the running game.

### 31. A quest reward item should be called out, with what it does

When a quest pays out an item, make a moment of it: show the item plainly as the reward, with
its properties laid out (slot, stats, who can use it), so you know what you were given and
whether it is worth wearing. Not the same as 30, which is about picking up what a quest asks for.

Done: an item paid out by a quest (or handed over in talk) now stops the screen with a card: the quest, the item in its rarity colour, its slot and level, each property on its own line, the level it needs, which classes can use it, and for everyone in the guild who can, whether it betters what they wear (`RewardCard` in `ItemViews.swift`). Not yet seen in the running game.

### 29. Resize panes, and move the others

Only the control pane can be moved, and no pane can be resized. Let every pane in the battle
view be moved and resized, and remember where each was left.

Done: every pane of the battle screen (party, target, abilities, log, quests here, controls) is now a `Pane` (`Panes.swift`). Controls has a new button, Arrange panes: each pane turns yellow, drags to move, and has a corner mark that drags to resize it (0.6 to 2 times); "Put back" on a pane or "Put everything back" undoes it. Places and sizes are remembered. Resizing scales the whole pane. `TrainToZone --hud <scenario> out.png [--arrange]` draws the panes without playing; dragging itself has not been tried in the running game.

## Content

### 26. The field book tip on splitting a pair does not work as written

In the first zone, Edda's note says of two at one fire: hit the near one from as far off as you
can reach and back away round a corner, since they take a breath to notice you. Tried as written
(Throw Stone on the nearer one, then run), the second, a level 2, still comes. Either the tip is
wrong or the rule it describes is: find out which, then fix the note or the pull so that doing
what it says works.

Done: the rule was at fault: a camp mate joined the instant its friend was hit, from anywhere inside its assist radius, so nothing you did could split them. A called monster now takes the same breath to look up as one that spots you (`answerCall` in `Sim.swift`), and joins only if its friend is still within 1.2 times its assist radius, or you are close and in sight. Hit the near one from full range and it is gone from the fire before the other looks up; hit it from close, or hit the far one, and both come. The note now says that, without the corner, which the open hillside does not have. `simcheck split` checks the three cases (10 of 10, 0 of 10, 0 of 10). The scripted runs get a little easier in the first zones (one seed each: the level 5 pair now wins Trainer's Hill) and are about the same above. The new wording of the note has no voice recording yet.

Changed (Barry, 4 December 2026, after pulling the pawn from beside Scout Rukk without Rukk coming): how near the two stand now decides it. Two within 3 tiles of each other (`fireReach`; a camp of two stands 2 apart) are at one fire, and the second always comes, however far the first is led: parting them takes Lull. A pair further apart than that, up to the assist radius, can still be split as above. Edda's note for a party with no lull says both things. `simcheck split` checks nine cases, with FAIL beside any that goes wrong. The scripted runs are about the same.

### 33. The people of Fordwatch should not all appear at once

Everyone in Fordwatch is there from the start. They should come in a few at a time instead.
How is to be decided: the likely reading is that each is introduced as the story or your level
reaches them, so the town fills up as you go and each arrival is noticed.

Done: my reading of a note that was cut short, so say if you meant otherwise. Only Edda is there at the start. Tam comes at level 3, Pell at 4, Maren at 5 (or once the strongbox is done), Sister Ilse at 7, Hesk at 16 as before: each a little before or as their first work opens. Nobody leaves: anyone you have met, whose work you have taken, or whom a quest sends you to is always there. A new face carries a green NEW tag in town until spoken to, and puts a green + on the Fordwatch button. In a game already under way everyone not yet spoken to since this change shows as new once.

## Graphics

### 21. A graphics upgrade

Better-looking sprites, ground, effects and interface. Still top-down, still drawn in code with no
image files.

Done, first pass: ground and walls by kind (`Terrain.swift`); shaded sprites with a walk, a lunge
and a fall; slashes, sparks, heal motes, outlined numbers and marks for held monsters
(`Effects.swift`); pixel-art objects (`PropArt.swift`); framed health bars, a selection ring on the
ground and a vignette.

Done, second pass: bolts coloured and shaped by the kind of spell (the core now says what was cast:
`Hue` in `Abilities.swift`), with the numbers and the ripple on the target to match; a fog of war
whose edge is blurred and which eases in and out instead of snapping; flickering firelight round a
lit brazier or candle; every sprite, object and item icon at twice the resolution, with rounded
edges and two steps of shading (`Sprites.smooth`: the 16 by 16 grids are doubled by rule, not
redrawn by hand); one frame for the battle panels and menus (`Plaque` in `App.swift`) and bars lit
from above.

To look at any of it without playing: `TrainToZone --map <scenario> out.png` for the ground,
`--sheet out.png` for every sprite and object, `--shot <scenario> out.png [seconds] [--fog] [--lit]`
for a battle in progress, `--hud <scenario> out.png` for the panels.

Not done: the guild, town and journal screens still wear their old plain backgrounds; the sprites
were not redrawn by hand, so they have more smoothness but no more detail than before. Waiting on a
play-test for everything that moves.

### 40. Icons for spell effects, and a pass for reading the fight at a glance

The target panel listed what was on a monster as words with times ("Lull 2m  Ensnare 4m  Languor
3m  Unravel 14m"), and the party frames did the same. Words have to be read.

Done (`Glance.swift`): every effect is a small tile with a picture for its kind (a moon for
mesmerize, a tortoise for a snare, an hourglass for a slow, a flame or snowflake or drop for a
wasting spell by its element, a heart, shield, hare and so on for buffs), edged red if it harms and
green if it helps, with the time left under it, orange in the last ten seconds. The spell's name is
in the tooltip. On the target card and on every party frame.

The rest of the pass. Target card: a six-step meter in the consider colour beside the name; what
the monster resists, is weak to, cannot have done to it and whether it mends, as tiles under short
labels (a red bar across a tile means "does not work"); what it is casting as an orange bar filling
toward the moment it lands; a FLEEING tag and an eye for "unaware". Party frames: a cast is a bar
with the spell's name; the frame reddens as health falls under a third and greys when dead. Ability
bar: a shade drains off a button as its cooldown runs; a blue edge and a line along the bottom show
a spell you cannot yet afford and how close you are.

The pictures are the system's own glyphs, not drawn on our pixel grids like the item icons. Not
done: the words under monsters in the zone itself ("MEZ ROOT") are still words.

### 32. Icons for items

Items are shown by name only. Give each an icon, drawn in code like the sprites and objects
(a text grid per kind of item, tinted), and show it wherever an item appears: loot, inventory,
equipment, quest rewards.

Done: every piece of equipment has an icon (`ItemArt.swift`): one for each kind of weapon, shield, orb, bow, each armour slot, mask, earring, necklace and ring. Armour takes the colour of its material (cloth, leather, chain, plate); weapons and jewellery take their rarity on the hilt or stone; the tile is edged in the rarity colour. Shown in the stash, on worn equipment, in the loot summary, on a trial's reward and large on the reward card. `--sheet` draws them all. Quest items (the things quests ask for) have no icons yet, and battle-log loot lines stay text.

## Saves

### 43. Several save files

Built. Each save is a file of its own in `Application Support/TrainToZone/saves`, holding its name,
when it was last played and the guild. The old single `save.json` is copied in as "First guild" the
first time and left where it was. A Saves screen lists them as cards (name, adventurers and their
levels, camps cleared, last played) with Play, Rename, Copy and Delete on each and New save under
the list; Delete asks first and moves the file to the Trash. The guild hall has a Saves button in
place of the old "New game…" link and shows the save's name; the game opens on the Saves screen
when there is more than one. `TrainToZone --saves out.png` writes a picture of the screen.

