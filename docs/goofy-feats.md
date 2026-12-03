# Goofy things players really did, and what it would take here (to-do 36)

Research and a plan. Nothing here is built. Phase 1 was briefly made a to-do and dropped as not
right; none of the phases is scheduled.

## What the research found

Done on 2 December 2026 with web searches. Most forum pages (Project 1999, Massively OP, Fandom,
Tapatalk) refused automated reading, so much of what follows rests on search-result summaries and
one Usenet thread. Anything marked *anecdote* is one player's memory.

| Feat | What players did | Rules that allowed it | What the developers did |
|---|---|---|---|
| **Level 1s on Lord Nagafen** (the remembered one) | Not found in any written source. The nearest: a Project 1999 thread on dragon kills says guilds would "bind and naked rush", or kite and train, until they had a very large group. *Anecdote*. | Bind point near the boss; respawn at the bind on death; no experience loss on death at low level; a boss that does not reset while anyone is on it | Unknown. Later Nagafen and Vox banished anyone above level 52 (a ceiling, not a floor). Treat the level-1 kill as folklore until someone finds a first-hand account |
| **Fifty-person pickup raid on Nagafen** | Rushed in on one call, a team on his guard (the magus), everyone else on the dragon. Over "in less than four minutes". *Anecdote*, Usenet 2003 | Numbers; no cap on raid size; his roar fears people out of the fight | None |
| **Fansy the Famous Bard** | A level 5 bard charmed high-level Sand Giants and ran trains of them onto high-level players in the Oasis, using Spirit of the Wolf to stay ahead | No player-versus-player under level 6; charm had no level ceiling a bard could not reach; monsters with no leash chase forever | A GM asked him to stop; the loophole was closed |
| **Trains** | Pull a crowd, run past (or to the zone line), let the crowd fall on whoever is in the way | Social aggro; no leash; monsters switch to whoever is nearest when their target escapes | Etiquette, then rules on deliberate training |
| **Feign-death raids** | Monks split raid bosses off their courts by feigning | Feign death wipes hate; monsters walk home | Never fixed; it became the way raids were done |
| **The High Pass ledge** | A player on a ledge nuked guards and high-level monsters that could not reach him. *Anecdote* | Pathing: a monster that cannot reach you does nothing about it | A 24-hour ban and a warning in the patch notes |
| **Kerafyrm, the Sleeper** | A dragon meant to sleep for ever. Players woke him, and on one server killed him | An encounter designed to be unwinnable, with a trigger players could reach | Despawned him on another server, which players held against the studio |
| **Bound on the wrong side** | A GM event bound everyone on one side of Veeshan's Peak before they had to cross it: a massacre. *Anecdote* | Binding anywhere; death returning you to the bind | It was a GM's event |

Sources: the Usenet thread "Lord Nagafen is still Dead" (alt.games.everquest, 2003); Massively
OP's "The ballad of Fansy" (2021); the eqprogression.com page for Lord Nagafen (banish above 52,
level 55, about 32,000 health); search summaries of Project 1999 threads "Dragon/Raid Mob Kills",
"an idea to stop zerging" and "Veeshan's Peak"; the Fandom "20 Years of EverQuest" pieces and
PC Gamer (titles only; the text was not readable).

## What it probably was

From someone who was there: Nagafen used his area attacks so often that a level 1 never got a swing in.
It was most likely a prank: talk a crowd of level 1s into binding by the lair and keep them
walking into the fire, a conveyor belt of the newly made. Nobody needed him to die. That fits
the arithmetic below and the absence of any written account of a kill. **The feat to make
possible is the conveyor belt, not the kill.**

## The rule behind the Nagafen story

Every version of the zerg rests on the same four things:

1. **You come back.** Death returns you to a bind point near the fight, not out of the game.
2. **Dying costs nothing** at the level you are at (EverQuest took no experience below level 6).
3. **The boss never resets** while someone is still on it: no leash, no healing mid-fight.
4. **Nothing limits the crowd.**

## Where our game stands against each

| Rule | Here today | Where |
|---|---|---|
| You come back | **No.** The dead stay dead until resurrected; when everyone is dead it is a wipe and the run is lost | `kill()`, `checkOutcome()` in Sim.swift |
| Dying is free when low | **Yes**, up to level 5 (`deathFreeLevel`) | Sim.swift |
| The boss does not reset | **Mostly.** No leash; a monster heals 5% a second only when idle, so it keeps its wounds while anyone is on its list | `tickSecond()` |
| No limit on the crowd | **No.** A group is at most 6 (by the highest level on the roster), a raid 12, plus 6 helpers | `GroupRules`, `maxParty` |
| A monster ignores you far below it | Yes: a monster more than 8 levels above you does not notice you, so level 1s can walk right up to the dragon | `proximity()` |
| Charm with no level ceiling | Yes: a level 1 enchanter can charm a level 30 giant about one try in ten, and it breaks within seconds | `.charm`, `tickSecond()` |
| Trains | Yes: social aggro every second and no leash. Nobody to dump them on until there is multiplayer (46, 47) | `callForHelp()` |

Measured: six level 1 warriors sent into The Warlord's Hall (`simcheck tusk3 "" 1 10 --party
WAR:1,...`) are all dead in 40 seconds, before reaching Krag. With a way back, every one of those
deaths would have been free.

### Would the numbers let it happen?

Rough figures from the formulas, not a test. A level 1 warrior lands about 7 a blow before armour.

| Boss | Health | A level 1's blow after armour | Chance to land | Level 1s swinging for 3 minutes to kill it |
|---|---|---|---|---|
| Warlord Krag (10) | 1,340 | about 3 | 53% | about 15 |
| Forgemaster Brann (28) | about 15,600 | about 1.8 | 25% | about 330 |
| Vaskyr the Ember Wyrm (34) | about 87,000 | about 1.6 | 25% | about 2,000 |

So a crowd of level 1s can take Krag today, given a way back, and cannot touch a dragon, whose
breath kills them faster than they arrive anyway. That matches the memory above. Keep the numbers
honest: the zerg works where the arithmetic says it can, and against a dragon it is a spectacle.
The game should make the spectacle worth watching rather than add a rule that lets level 1s matter.

## The plan

### Phase 1: bind and run back

The smallest change that makes the zerg, and the "bound on the wrong side" disaster, playable.

- **A bind stone** in every zone, at the entrance, as a prop (`SimProps.swift`). A character who
  touches it is bound there for this run; everyone starts bound to it. Later, a cleric, druid,
  shaman, necromancer, wizard or enchanter (EverQuest's binders) can bind someone elsewhere: the
  spell lets a group bind deep in a zone, beside the boss, at their own risk.
- **Rising.** A dead character who is bound rises at the stone after 10 seconds, at a quarter of
  health and no mana, with a short "weakened" status (half damage, 60 s) so a death still costs
  something. Resurrection still works and skips all of that.
- **A wipe is no longer the end** while anyone is bound: it ends only when the party gives up (a
  button) or nobody can rise. The run's loot is kept while the run goes on.
- **Monsters go home** when nobody they hate is left alive, and heal on the way: the existing 5% a
  second when idle. That gives "keep a body on him" its meaning.
- **Death still costs experience** above level 5, each time. That is the brake: veterans will not
  zerg, level 1s will.
- Scripts: a new rule action `@rush` (walk back from the stone to the assist target). Without it
  scripted characters who rise stand at the stone.
- **The tally.** The dragon keeps count: the log says "Vaskyr has eaten 37 of you", and the
  result screen of a run that ends this way lists deaths by who did the killing. Edda gets a
  field-book note the first time a level 1 dies to a raid boss ("you will want to hear what
  happened to the last lot who tried this").
- Test: `simcheck zerg`, a group of level 1 warriors with `@rush` against Krag; does he fall, how
  long, how many deaths. And the ordinary harness runs must not change where nobody dies.

### Phase 2: the crowd

- **A rabble.** Characters at or below `deathFreeLevel` may come along beyond the group cap, up
  to 36 on the field, as helpers in a "rabble" that shares one rule list. They earn nothing (a kill
  by the rabble teaches nobody, so it cannot be a levelling trick) but they can win the zone.
- **Muster.** A button in the guild hall to recruit a batch of level 1s at once, named from a list,
  so the player does not make thirty by hand. They go to the Trash when dismissed.
- Check that 48 actors on a field keep the frame rate and the harness speed.
- Open questions: should a rabble win count for quests and the story (Krag dead is Krag dead),
  and should the bosses say anything about it (Edda's field-book note on "a hundred bad ideas at
  once")?

### Phase 3: corpses and naked runs (optional, larger)

The "naked rush" only means something if gear stays on the body. A character who rises does so
without their gear's stats until they reach their corpse and loot it; corpses keep for the run.
This brings back the corpse run, which `formulas-and-status.md` lists as deliberately absent, so
it should be a choice per save ("Hard deaths") rather than the default.

### Phase 4: the other feats, checked rather than built

Each becomes a `simcheck` scenario that shows it works, or a decision that it should not:

- **Charm a giant at level 5** (Fansy). Works today one try in ten and breaks in seconds. Decide:
  keep, or give charm a ceiling of caster level + 3 as EverQuest's spells effectively had.
- **A fear kite and a snare-and-DoT kite** on a boss that is not immune: should work today.
- **A monster that cannot reach you** (the ledge). Find out what ours do. Recommended: one that
  has no path for 6 seconds goes home and heals.
- **Feign splits** are already the monk's game (to-do 37).
- **Trains onto another party** wait for multiplayer (46, 47).
- **A sleeper**: a creature meant never to be fought, with a trigger the player can reach. A content
  idea for later, not a rule.
- **A ceiling.** Athravane (level 52) could banish anyone more than a few levels above the raid's
  range, as Nagafen and Vox did above 52. Only matters if levels pass 50.
