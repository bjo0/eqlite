# Formulas, tuning state and open work

Snapshot as of the initial commit (2026-12-01). The numbers here were chosen by estimate and
adjusted once against the headless harness; none are carefully balanced. If a formula here
disagrees with the code, the code is right.

## Units and timing

- Simulation tick 0.1s, fixed. One "server second" tick for DoTs, regeneration, charm rolls, calls for help.
- One tile = one distance unit. Melee reach = 1.0 + both radii. Default spell range 12.
- Speeds in tiles/s: party 4.0, monsters 4.3 (so you cannot simply outrun them), lava hounds 4.8,
  pets 4.8. Idle or returning monsters walk at ×0.5. Wolf's Stride +45%, snare −55 to −60%.
- Global cooldown 1.0s after a spell, 0.4s after a melee skill.

## Characters

| | Formula |
|---|---|
| Hit points | 25 + level × hpPerLevel × (1 + STA/150) + gear |
| Mana | (level × (castStat/5 + 2) × (hybrid ? 0.7 : 1) + gear) × racial multiplier, where a hybrid (paladin, ranger, shadow knight) counts only levels above 8. EverQuest's formula; hybrids get no spells before 9 |
| Armor class | level × acPerLevel + AGI/8 + gear + racial bonus |
| Experience to next level | 15 × level² × (0.8 + 0.35 × (level − 1)). Cap 35 |
| Stat points | 20 at creation, placed for the player where the class wants them (`Character.autoSpend`: casters two in three into the casting stat and the rest stamina; others half strength, half stamina). None on level-up (as in EverQuest). After that only gear and buffs change stats |
| Melee hit | (weaponDmg × (0.5 + STR/100) + level × classMelee) × rand(0.7–1.3) × (1 + attack buff) |
| Double attack | min(60%, classRate × level) |
| Unarmed monk | 3 + 0.5 × level damage, 2.2s delay |

hpPerLevel: warrior 18, paladin/shadow knight 15, ranger/monk 13, bard/rogue 12, cleric/shaman 10,
druid 9, cloth casters 7. A level-30 caster with 100 in the casting stat has 660 mana before gear.

## Monsters

| | Formula |
|---|---|
| Hit points | (1.2 × L² + 20 × L + 15) × template multiplier |
| Damage per swing | (3 + 2 × L) × multiplier × rand(0.6–1.2), 2.0s delay |
| Armor class | 3 × L |
| Double attack | 5%, named 20% |
| Damage taken | × `weapon` for blows, × `magic` for spells and lingering damage (both 1 unless the template says otherwise) |
| Mending | `mend` × L health a second, fighting or not (0 unless the template says otherwise) |
| Rally | `rally` × L health a second, only while under half health (the commissions' gear-check fights) |
| Made against it | gear with a bane for this enemy: its wearer and their pet deal 30% more for each piece worn, and the wearer takes 10% less (never more than 60% less) |
| Pack animals | kin of an animal join at once, with no notice delay; never against a druid or ranger |

The Sundered Reach uses these: stone takes 8% from weapons and mends 1.1 × L; glass takes 20% from
spells and mends 2.2 × L; neither can be slowed or mesmerized. A scripted "wait until it is hurt"
rule fires on a mending monster as soon as one blow has landed.

Pets use the monster formulas at owner level − 1: elemental 0.75 HP / 0.6 damage,
skeleton 0.55 / 0.6, spirit wolf 0.5 / 0.55.

## Combat resolution

| | Formula |
|---|---|
| Chance to hit | clamp(0.80 + 0.03 × (attacker − defender level) + (DEX − AGI)/1000, 0.25, 0.97) |
| Mitigation | damage × (1 − AC / (AC + 10 + 10 × attacker level)) |
| Resist (party casting) | 0.04 + 0.045 × (target − caster level) |
| Resist (monster casting) | 0.08 + 0.03 × (target − caster level) |
| Resist modifiers | − vulnerability debuff; − (CHA − 75)/800 for mez, lull, charm; + 0.08 vs named; clamp 0.01–0.90 |
| Cast interrupt | 30% per non-DoT hit taken; always on stun, mez, fear |

## Recovery

- Sitting (comma key) is how you recover. Any move, swing or cast stands you up, and so does
  being hit (but not damage-over-time ticks).
- Duck (D key, `/duck`): a toggle. Going down interrupts the spell being cast and drops a queued
  cast; no spell can be started while ducking (melee abilities still work). D again, X, sitting
  or walking stands you up. A spell broken this way costs no mana.
- Hit points per second, × racial regeneration: out of combat 2% sitting, 0.6% standing; in
  combat 0.4% sitting, 0.2% standing. Idle monsters 5%/s. Pets recover as if sitting.
- Mana per second: 1 + 0.25 × level sitting, a fifth of that standing. Clear Mind and songs add on top.
- Sit aggro: a monster weighs a sitting character's hate at 1.5x, plus 1 + a quarter of the monster's level
  (`sitHateMult`, `sitHateBase`, `sitHatePerLevel` in `Sim.swift`). Any monster already in a fight
  adds sitters within its aggro radius to its list at 1 hate. So a sitter is picked over
  someone the monster barely cares about, but not over whoever is really hurting it.
  Scripted characters sit between fights when below full and stand the moment anything engages.
- Meditating mid-fight (`wantsToMeditate`, `safeToSit`): a scripted caster (ranged stance, has mana,
  not a bard) under 50% mana sits down between casts during a fight and stays down until 65%. While
  it is saving mana it holds spells that are nothing but damage (nukes and plain damage over time);
  heals, crowd control, debuffs and buffs still go out, and casting stands it up as usual. It only
  sits while safe: no monster in the fight is on it, and none would rate it, seated, above 70% of
  what it feels for its current target. It stands the moment that stops being true. The character
  you drive is left alone. `simcheck meditate`, twelve 20-minute runs over four scenarios: 531
  kills with it on against 541 off; casters were seated 2% of fighting time and a seated caster
  became a monster's target 9 times. One of the twelve runs with it on was a wipe (ember2) and none
  with it off, but over ten seeds of ember2 there was one wipe each way, so the harness shows no
  clear effect on survival, and no gain in kills either: these groups are rarely under half mana.

## Skills

Skills (`Skills.swift`) rise by 1 on use with probability max(5%, 50% × (1 − skill/cap)); the cap
is 5 × level + 5. A new or newly relevant skill starts at par, 70% of the current cap. The effect
of a skill is (skill/cap − 0.7) × scale, so par is neutral. Monsters and pets are always at par.

| Skill | Trained by | Effect (scale) |
|---|---|---|
| Offense | each melee swing | chance to hit (0.25) |
| Defense | each swing at you | chance to be missed (0.25) |
| Meditate | each second sitting below full mana | sitting mana regeneration (0.8) |
| Channeling | being hit mid-cast | interrupt chance 30% − (0.4) |
| Evocation, Restoration, Alteration, Conjuration, Enchantment, Singing | each cast of that kind | fizzle chance = clamp(30% − 36% × skill/cap, 1%, 30%): 4.8% at par, 1% at cap. A fizzle costs half the mana |
| Taunt, Feign Death | each use | success chance (0.5, 0.4) |
| Kick, Bash, Flying Kick, Stunning Fist, Backstab, Envenom, Aimed Shot, Throwing, Mend | each use | damage or healing (0.5) |
| Hide, Sneak, Evade | each use | chance to work (0.6 around a base of 80%) |

The harness sets test parties to 85% of cap.

## Consider

Every monster has a small disc under its feet in its consider colour, judged against the character
you are driving (the main assist when you drive nobody). The target frame says the same in words.

| Colour | Monster's level against yours | Meaning |
|---|---|---|
| Red | 3 or more above | you stand no chance alone |
| Yellow | 1 or 2 above | a hard fight |
| White | the same | an even fight |
| Blue | 1 to 3 below | a fight you should win |
| Light blue | 4 or 5 below | easy, a little experience |
| Green | 6 or more below | no experience at all |

The colour is information only: what makes a red monster deadly is the existing level gap in the
hit, damage and resist formulas. Green used to be worth 3% of the experience and is now worth none.

## Resists by element

Every hostile spell is made of one of five elements, or of none (`Abilities.elements`): fire
(the flame lines, a monster's Fire Bolt, a drake's and the wyrm's breath), cold (a shaman's frost
and a wizard's shock line), poison, disease (plague, rot, a monster's Rotting Touch) and magic
(holy damage, lightning, life taps, and every spell that only stills, slows, frightens or charms).
Melee skills, blows and a giant's stomp have no element.

- **Monsters** (`MobTemplate.resist`, a share by element). Things born in the fire (forge giants,
  dragons, summoned things, lava hounds) turn aside 50% of fire and take 30% more from cold. The
  Mirefang dead turn aside 40% of cold and take 25% more from fire. Mirefang's frogs turn aside
  40% of poison and of disease. Nothing else resists anything. The target pane says so
  ("shrugs off fire", "weak to cold").
- **Characters** resist by points on their gear. Only gear from the loot tables carries any, and
  each piece resists the element of the place it drops: Tuskhold magic, Mirefang disease,
  Emberdeep fire (`Loot.dropElement`). A rare piece gives 6 + level / 3 points, another 3 + level / 5;
  weapons and bows give none. Points turn into a share of points / (points + 150), at most 75%.
  The numbers are worked out from the item, so gear in older saves has them too.
- **What a share does.** Damage of that element, direct or over time, is multiplied by
  1 − share. Half the share is also added to the chance of resisting the spell outright
  (`Simulation.resistChance`), which is how gear helps against fear.
- `simcheck resist` prints what each line is made of, how many table items resist what, and a
  level 30 Fire Bolt on a warrior: 93 a cast in plain gear, 32 in a full set from Emberdeep (169 points).

Not done: no resist spells or songs; the points on table items are ours, not the source items'
(those were not looked up); the scripts pick spells without regard to element; one element for a
whole spell line, though the source's ranks vary. The Ember Wyrm raid under the test script won 1
seed in 4 before this and 0 in 4 after, since the wyrm now turns aside half the fire thrown at it.
Not played by hand.

## Feign death

Success is 92% for a monk and 82% for anyone else, plus skill. On a success every monster that hates
the feigner is given a time to forget them, by distance from the body: the furthest forgets after
3 s, each nearer one 3 s later, and the nearest of all 9 s after that (so four monsters forget at
3, 6, 9 and 21 s). The time is multiplied by 1 + 0.08 per level the monster is above the feigner
(between 1 and 2), and by 1.5 for a named one. Until its time comes a monster with nobody else to
fight stands over the body; when it comes the monster shows "loses interest", drops the feigner
from its list and walks home. Standing up before then brings back every monster still waiting, so
getting up after the far ones have left and before the nearest does is the split. A scripted
puller stands when at most the number in its rule would return and nothing that has forgotten is
close enough to notice, or after 45 s whatever happens. Constants: `feignFirst`, `feignEach`,
`feignNearest` in Sim.swift. Before to-do 37 each monster forgot on a coin flip (55%) at the moment
of feigning, regardless of distance, and the rest walked home still remembering. `simcheck feign`
plays the first fire of the monk's level 30 trial by hand: the warden forgets first and the runner
comes back alone, 10 times in 10. The monk trials (`simcheck trials`) also improved.

## Out of your depth: the low-level aggro penalty

A group member more than 4 levels under the highest living member of the group is singled out.
With n the number of levels beyond those 4:

- their hate on every monster is multiplied by 1 + 0.5 × n (at most 6) and gets a flat
  2 × n × the monster's level on top, the way sitting does;
- an idle monster notices them from 1 + 0.1 × n times its usual range (at most double);
- a monster already fighting adds them to its list if they are within its aggro range and in sight,
  whether or not they have done anything.

A level 1 among level 50s has n = 45: six times the hate plus 90 × the monster's level, so they are
attacked first. Helpers outside the group are not counted when finding the group's highest level and
are never penalised, so power-levelling a low group with a high helper works as before. Constants:
`runtGap`, `runtHateMult`, `runtHateCap`, `runtHatePerLevel` in Sim.swift. Not checked by a scripted test.

## Rewards and penalties

- Experience per kill, per member of whoever earns the credit (see "Power-leveling and kill credit"): 15 × L² × (4 if named) / √n, × con multiplier (1.0 at
  even level, up to 1.5 above, 0.85 / 0.7 / 0.5 / 0.3 / 0.15 for 1–5 levels below, nothing beyond: see "Consider")
  × racial multiplier. One even-level solo kill is worth 15 × L², so the curve above means about
  1 solo kill for level 2, 4 per level at 10, 7 at 20 and 13 at 35: roughly 220 solo kills from
  1 to 35. Dividing by √n rather than n means each member of a group of six needs about 2.4
  times as many kills as a soloer, not six times.
- Loot tables: each kind of monster has its own table in `LootTables.swift`, taken from the
  EverQuest monsters it stands in for (source: EverQuest Legends wiki, eqlwiki.com, read
  2026-12-01; Tuskhold is Crushbone, Mirefang is Upper and Lower Guk, Emberdeep is Solusek's Eye
  and Nagafen's Lair). `simcheck loot` prints every monster's drop rates. The rules:
  - Unique items keep the source's slot, AC, hit points, mana, stats, haste and class list, under
    our own names (the source name is the `from` field). Resists are left out: nothing here
    resists by element. Item level is the level of the monster that dropped it.
  - Weapon procs (14 weapons): the source's spell with its numbers, under our own name
    (`Loot.effects`). A hit sets one off with chance weapon delay × (0.5 + DEX/200) / 30, about
    two a minute at 100 dexterity whatever the weapon's speed; the source's "+75% rate" on Staff
    of Writhing is not modelled. The monster can resist it like any spell. A proc needs the
    source's level or the level of the monster that dropped the weapon, whichever is lower,
    because levels here are compressed (the cap is 35; Short Sword of the Ykesha asks for 37).
    Substitutions: Steal Strength is 8% less monster damage for three minutes, Tashania is our
    25% resist debuff, Rune IV absorbs 350 (the wiki gives 305-394), Haste is a flat 20%.
    Where the wiki's description and slot data disagree (Dismiss Undead, Chaotic Feedback) the
    slot data is used.
  - Click effects: only Bladestopper's rune has any use here; it appears as an ability while the
    shield is worn, costs no mana and never fizzles. Scripts do not use it unless given a rule
    for it. Illusion, water breathing and infravision effects are left out.
  - Focus effects: spell haste (15% off casts of two seconds or more), enhancement haste (30% off
    lasting beneficial spells) and extended enhancement (15% longer buffs). Best of each counts.
    The source's level-44 limit on them is ignored. Scripts still time recasts by the unshortened cast.
  - Ranged slot: bows and thrown weapons. Wearing one grants Shoot (range 13, half-second draw,
    ready again after the weapon's delay, dexterity in place of strength), which does nothing
    within a step of melee range. A ranger's Aimed Shot uses the bow from range and the melee
    weapon up close. Ammunition: each shot from range uses one of the 60 arrows or stones
    carried into a zone (`Simulation.quiver`); they are not recovered, and the quiver is full
    again on the next visit. With none left Shoot cannot be used and Aimed Shot is a melee swing.
    The bar shows the count. The source's Throwing Boulder is a permanent item that uses them too. Bow damage is converted like melee: against the source's Short Bow (6/40).
    Three drop: a longbow in Tuskhold, a bone fork in Mirefang, the boulder from forge giants.
  - Drop chances are the source's where it gives them (table chance times the item's share),
    otherwise common about 75% and rare about 25% of the table.
  - Many source items come from a rare monster that appears in place of a common one. Here the
    common monster carries that table at 10% (`Loot.rareSpawn`). Bosses carry theirs in full.
  - Plain gear, 20-35% per kill, is the source's (`Loot.plainItem`): rusty weapons with cloth,
    tattered, patchwork and raw-hide up to monster level 10; bronze weapons with netted, mesh,
    leather and ringmail to 19; fine steel with ringmail, banded and bronze armor above. Armor is
    the source's by slot; weapons keep the source's delay and are converted as above. 30% weapon,
    5% bow (Hunting Bow, Short Bow, Longbow: not zone drops in the source, added so archers can
    find one), 10% shield or tome from the old generator (the sets have none), the rest armor.
    Plain gear follows our armor and weapon rules, not the source's class lists. Average plain
    blade damage a second is 2.0 / 4.1 / 6.6 at levels 5 / 15 / 28, against 2.3 / 4.2 / 6.9 before.
    Animals drop nothing. Random magic items no longer drop. `simcheck gear` checks all of this.
  - Weapon damage is converted, because plain weapons here hit harder than in the source: a
    unique weapon keeps its damage-per-second advantage over the source's plain weapon of its
    kind (for example Short Sword of the Ykesha is 75% better than a fine steel sword, so ours
    is 75% better than a common sword of the monster's level). Delay is the source's.
  - Worn haste shortens weapon delay; only the best item counts.
  - New slots for these items: face, ear, shoulders, back, wrist, hands, waist. More slots
    means more total power than before; nothing was retuned for it.
- Class locks on generated magic items (now only found in older saves): magic and rare items are locked 60%
  of the time, common items never. Three times in four the set is shared (an archetype such as
  tanks, priests, arcane casters or light melee, or a pairing); otherwise a single class.
- Level requirement: items up to level 5 can be worn by anyone; above that you must be within
  four levels of the item (`Item.requiredLevel`). Gear already equipped is never taken off.
- Item stats: weapon damage (3 + 0.55 × L) × kind multiplier; armor AC (1.5 + 0.45 × L) × material
  (cloth 0.4, leather 0.65, chain 0.85, plate 1.0) × slot (chest 1.5, legs 1.2).
- Death: above level 5, each death costs 5% of the experience the character's current level
  takes (`Simulation.deathCost`, `deathFreeLevel`). The loss stops at the start of the level, so a
  death never costs a level. The first death in a guild brings up a field-book note from Edda.
- Wipe: the run's loot is lost. There is no further experience loss beyond each member's death.

## Group size

The roster starts empty; the player creates one adventurer. Group size is capped by the level of
the highest character on the roster (`GroupRules` in `Character.swift`):

| Highest level | 1 | 3 | 6 | 9 | 12 | 15 |
|---|---|---|---|---|---|---|
| Group size | 1 | 2 | 3 | 4 | 5 | 6 |

Raids open at their full size (12) once the highest character reaches the raid's minimum level.
Recruiting itself is unlimited. Every recruit starts at level 1.

### Hotkeys (macros)

Each character can carry player-written hotkeys (`Macro`, edited in the guild hall): a name, an
optional key, an optional trigger, and a list of slash commands separated by new lines or
semicolons. They apply only to the character being driven and are interpreted in the core
(`Macros.swift`), so they are deterministic and testable (`simcheck macro`).

- Commands: `/assist [name]`, `/target nearest|attacker|none|<name>`, `/attack [on|off]`
  (`/autoattack`), `/cast <ability> [on self|target|tank|<name>]`, `/auto <ability> [on|off]`,
  `/sit`, `/stand`, `/duck`, `/stop`, `/pause <seconds>`, `/follow`, `/camp`, `/say <text>`.
- Lines run in order, one at a time. A line waits while a cast is in progress or the character
  is walking into range; `/cast` also waits out recovery and cooldowns under 6 seconds, and
  gives up after 8 seconds. A failed line is reported in the log and skipped.
- Triggers fire once on the step a condition becomes true: combat starts, combat ends, a
  monster turns on me, health below 35%, mana below 20%. A trigger queues behind a hotkey that
  is already running; pressing a hotkey replaces whatever was running.
- A hotkey's key takes priority over the built-in binding for that key, which is also how to
  rebind a built-in (for example key `t` running `/attack`).

### Aggro

Hate is damage, 1:1, for melee and spells alike; healing someone the monster is fighting is worth
the same as damaging it; and all hate decays by 8% a second. Constants are at the top of the
aggro section in `Sim.swift` (`healHate`, `hateKeep`, `tauntLead`).

`simcheck aggro` (five level-12 characters, Upper Causeways, four seeds, 12 minutes each), share
of time monsters at camp spent on each character:

| Scripts | Warrior | Monk | Wizard | Cleric | Enchanter |
|---|---|---|---|---|---|
| Default | 60% | 28% | 1% | 5% | 6% |
| Wizard nukes the moment it can | 54% | 29% | 5% | 7% | 5% |
| Cleric tops everyone off constantly | 47% | 22% | 16% | 10% | 4% |
| Wizard waits for 60% health | 58% | 24% | 0% | 7% | 11% |

Eagerness is punished but mildly: taunt (every 6 seconds, 1.3 × the top) and the caster
step-back mean stolen aggro rarely lasts or kills. The constantly-healing cleric took about 11
damage per kill and died once in four runs; no other run lost anyone. `tauntLead` is the dial.

### Auto-attack

Auto-attack (A) is only ever switched on by the player or by one of their hotkeys. It switches
off, and the target is cleared, when the driven character's target dies.

### Auto-target

If the character you are driving has no living target, the first monster to swing at or cast on
them becomes their target (`autoTarget(victim:attacker:)`). It never replaces a target you chose.

### Auto-repeat

Any ability of the character you are driving can be set to repeat (Shift+number or its
right-click menu; saved per character in `autoUse`). It fires as soon as it is ready, but never
starts a fight and never moves you (`autoTarget`): enemy abilities need your current target to be
already fighting, awake and in reach; buffs, debuffs and songs follow "Recasting only when due" below;
heals go to the most hurt ally under 60% (self-heals under 50%). Scripted characters ignore it
and use their rules.

### Tactics: how much a character does by itself

Each character has a tactics setting (`Character.tactics`, read through `Simulation.tactics`):

| Setting | When nobody is driving it |
|---|---|
| Full script | Runs every rule: fights, pulls, heals, buffs. |
| Support only | Runs only rules whose ability is not aimed at a monster. No melee, no pulling. |
| Only what I set | Runs no rules at all. |

Left unset, a character in the group uses the full script and a helper outside the group uses
support only, so helpers no longer take kills by default. In every setting the character still
keeps up its planned buffs and fires its auto-repeat abilities, including ones aimed at a
monster: those are things the player asked for. Auto-repeat used to stop when you switched to
another character; now it carries on, aimed at the party's kill target, and the character will
walk into range for it.

Separately, any ability can be marked "never cast by itself" (`Character.scriptOff`). Rules for
it are skipped, scripted healing and pulling will not pick it, and it is still castable by hand.
Turning auto-repeat on for an ability clears the mark, and setting the mark clears auto-repeat.

Set tactics by right-clicking a party member in a zone, in the Script panel at the guild, or
with `/tactics full|support|manual|default`. Mark an ability by right-clicking it, or with
`/scriptoff <ability> [on|off]`. Both are saved with the character.

An ability can instead be marked "back-up only" (`Character.scriptBackup`), for when two members
have the same spell and one of them should own it. The script skips a back-up ability while another
member has it as a main job and can cast it now (`Simulation.dutyHolder`): alive, not mesmerized,
stunned, feared or feigning, within 40 m, allowed by tactics and not switched off, with the mana
(including the priests' mana reserve), and not more than 6 seconds from being off cooldown. A spell
from the same stacking group counts as the same spell. A member the player is driving counts only
if the spell is on auto-repeat. When nobody qualifies, or everyone who has it is marked back-up, the
back-up casts as usual. It applies to script rules, kept-up buffs, and the scripted heal, root and
damage-over-time actions; pressing the ability yourself and auto-repeat ignore it. It does not check
that the owner's script actually has a rule for the spell. Set it by right-clicking the ability
(or in the Spells menu), in the Script panel at the guild, or with `/backup <ability> [on|off]`.
Marking an ability back-up clears "never cast by itself" and the other way round.

`simcheck backup [scenario] [level]` (warrior, cleric, monk, two shamans, mire2 level 16, four seeds
of 15 minutes; casts of slow by each shaman): nobody marked 101 / 62; second marked back-up
157 / 10; second marked back-up with the first on manual tactics 0 / 97.

`simcheck tactics` (level-18 druid helping a level-8 warrior, class default script, 5 minutes):
unset → no casts on monsters; full script → Ensnare 9, Root 10, Stinging Swarm 6; full script
with the hostile spells marked → none; only what I set → no casts at all; only what I set with
Ensnare on auto-repeat → Ensnare only.

### Spell ladders

Each spell button is a *line* (direct heal, root, fire nuke, skeleton pet…) made of real spells,
one per rank. The level each class gets a rank, its mana cost, cast time, recast and effect sizes
are copied from a classic-era EverQuest spell list; `docs/eq-spells/ladders.txt` is the table,
`scripts/gen-ladders.py` turns it into `SpellLadders.swift` (do not edit that by hand). A cast uses
the highest rank the caster's class has at the cast level, and effects that grow with level grow
only between that rank's own levels. Buttons show the line name and a Roman numeral; the source
spell name is kept in the data only. Melee skills are not in the table and still scale linearly.

Conversions: damage and healing over time are per six-second tick in the source and are divided
by 6 to get per second; mana-per-tick buffs are divided by 2 because our meditation is already
about three times EverQuest's; resist debuffs become vulnerability at 1% per point.

Caveats, all visible in ladders.txt:

- The source is the EverQuest Legends wiki, a custom-tuned classic server, because the Project
  1999 wiki blocks automated reading. Levels and numbers are close to 1999 but not identical
  (some damage-over-time spells are stronger there). Only spells up to level 50 were read and
  only those up to our cap of 35 are ever cast.
- That server has no Complete Heal. Ours stays a cleric level-20 spell: 400 mana, 10-second cast.
- Pet levels for elementals, spirits and animations are estimated from the skeleton curve.
- Rain spells are three waves in one cast; Spirit of Wolf is still a group buff; the cleric
  undead nuke lost its doubling against undead.
- Many unlock levels moved to match the source: enchanters start with Lull and a pet, mage pet at
  5, bard first song at 2, cleric group heal at 30, shaman pet at 32, wizard harvest at 32.

`simcheck ladder <class>` prints the rank each line resolves to at levels 1, 10, 20, 30 and 35.

### Spell bar and menu

There are no spell slots: a character can use everything it knows (`Character.loadout`).

- The numbered bar shows the abilities marked "on the bar", and the first ten get keys 1 to 0.
  A class's original kit comes first, in the order learned, so keys did not move when the
  extra lines below were added.
- The Spells button beside the bar holds the rest: lasting buffs (a minute or more) by default,
  anything moved off the bar by hand, and whatever does not fit in ten slots. Each entry casts on
  a chosen party member or pet, and buffs can be set to "keep up" (the existing buff plan).
- Right-click a bar button, or untick an ability in the guild hall, to move it to the menu;
  "Put on the bar" in the menu moves it back (`Character.barPins`, command `.bar`).

### Extra spell lines

Thirty more lines from the same source, about 120 spells, all in `ladders.txt`:

- Hit points and armor: the druid and shaman skins (single and group), cleric symbols, the
  armor line (cleric, paladin, shaman, enchanter, necromancer), the self-only caster shieldings
  and stoneskins, the druid and ranger coats.
- Stats: strength, dexterity, agility, stamina. Strength adds to melee damage, dexterity to hit
  chance, procs and bow damage, agility to being missed and to armor (an eighth of it), stamina
  to hit points by the class's own rate.
- Pets: necromancer, shadow knight and druid pet haste, necromancer and magician pet heals.
  These only land on a pet.
- Other buffs: wizard, enchanter and necromancer damage shields, a self attack buff, the cleric
  spell-haste blessing (10% off casts of three seconds or more).
- Heals: the short heals over time for druids and clerics (the smart healer uses them), druid
  Healing Water.
- Damage: stun nukes (druid, enchanter, wizard), druid area storms, point-blank words (cleric,
  necromancer, druid), disease and poison bolts, ranger fire arrows, undead-only nukes, more
  damage over time (druid, shaman, necromancer), a necromancer leech that heals the caster.
- Songs: a level-1 bard song (strength, dexterity, armor), an area slow, a damage shield.
- Evacuate now exists as a castable spell for druids and wizards; before, it was listed and did nothing.

Stacking: hit point and armor buffs from different spells add up, except that Fortitude and the
skins share a group in which only the stronger holds, per effect (`Ability.stack`). Stat buffs
of one kind do not add up: the best counts.

Left out because nothing here would make them matter: resists and cures, invisibility, vision,
levitation, travel and summoned items, illusions, blinds, mana taps, monster strength and attack
debuffs, proc buffs, the kind-limited fears and roots, reflect and spell-damage wards.

Default scripts cast the cheap self-only ones (caster shielding, necromancer pet haste, pet heals).
They do not blanket-buff the group with the new lines: at these mana costs that left healers dry
at the pull. Use "keep up" in the Spells menu for the ones you want.

`simcheck spells [level]` lists every class's bar and menu and checks stacking, stat buffs and
the pet-only rule.

### Scripted damage over time ("@dots") and the priest reserve

The script action "@dots" puts every damage-over-time spell the character may use on the group's
target, one at a time, and renews each as it lapses (`smartDots` in `SimAI.swift`). It only ever
picks the target the group is on, never a mesmerized monster, and not one below 30% health unless
it is a named. Snares that also hurt stay with their own rules. Default scripts for druids,
shamans, necromancers and enchanters have it straight after their debuff rules; saved scripts get
it once, in place of their old per-spell rules or ahead of the first plain damage rule
(`upgradeDotScript`), and removing it by hand sticks.

Clerics, druids and shamans in a group keep mana for healing: the script casts damage over time
only at 70% mana or more and direct damage only at 80% or more (`Simulation.priestDotMana`,
`priestNukeMana`), whatever the rule's own condition says. A priest alone does not hold back, and
nothing stops you casting by hand. `simcheck dots` checks all of this.

### The mana reserve

That holding back is a setting per character (right-click a face in the party list, or
`/reserve <percent> | default`): the share of mana kept for the spells that matter. Spells that
wait for it are not cast unasked while mana is below it. By default those are damage over time and
plain damage; heals, crowd control, debuffs and buffs never wait. Any spell can be moved to the
other side from its own menu ("Waits for the mana reserve"), kept per character in `reserveFlip`.

- The usual, when nothing is set, applies only in a group: priests as above (70% and 80%), an
  enchanter 50% (`Simulation.enchanterReserve`) so there is mana for mesmerize, everyone else none.
- A reserve set by hand is one number for every waiting spell, applies alone as well, and holds
  auto-repeat too. The usual one does not hold auto-repeat.
- Nothing stops a spell you cast yourself. `simcheck reserve` checks an enchanter and a druid.
- In the standard runs the enchanter's 50% left the small groups about level (tusk3 62 to 60
  kills, mire1 78 to 82, ember1 51 to 59); the 12-member ember3 run went from 8 deaths in 40
  minutes to a wipe at 14 minutes. One seed each, so not settled either way.

### Scripted healing ("@heal")

One script action, "Heal as needed", replaces the fixed "ally below N% → this spell" rules for
clerics, druids and shamans (`SimHealing.swift`; old saves are converted on load, other classes
keep their rules). Its condition is ignored. Each time it runs it decides who and with what:

- **Prediction.** Every actor tracks recent damage taken (`hurt`, fading 25% a second), giving
  damage per second. For each heal spell the healer works out the target's health when the cast
  would finish: health now, plus other casters' heals already in flight that land first, minus
  expected damage.
- **In time.** A spell that would land after the target is dead (under 8% predicted) is out. If
  none lands in time, the quickest is thrown anyway.
- **No overhealing.** A spell must land at least 80% of its size (`healWaste` 0.2). Only 30% of
  the damage expected during the cast counts toward that (`healForesight`), since the monster
  may die first; between fights nothing counts and natural mending is subtracted.
- **Efficiency.** Of the spells that pass, the one restoring the most health per mana wins. If
  it cannot keep up with incoming damage, the one restoring most per second wins instead.
- **Aggro.** Healing is hate. While the target is predicted to stay above half health, a heal
  that would put the healer within 90% of the top of a monster's hate list is skipped, so a
  tank who has just picked up a monster is not healed until they have it or need it.
- **Roles.** The main healer is the best healing class standing with mana (cleric, then
  druid/shaman, then others). It heals the tank first and, when another healer is up, other
  people only below 40%. A backup healer heals everyone but the tank, and patches the tank with
  a quick spell only if the tank is under 30% or about six seconds from dying with no heal on
  the way, or when there is no main healer.
- **Group heal** when three or more people nearby would each take at least 80% of it.
- **Over time.** With nothing better to do, long regeneration is kept on the tank, and the
  cleric's Lingering Light (level 26, 150 mana, 20 a second for 24 seconds, no hate) goes on a
  tank taking steady damage above 45% health.
- **Letting go.** A scripted healer drops a heal in mid-cast once it would land less than half
  of itself, as a player would by ducking. Mana is only spent when a spell finishes.

Lingering Light is not from the spell table: EverQuest's first heal over time is level 44, above
our cap, so this one is made up at about the same health per mana.

Measured (`simcheck heal`, tank plus healers against one named monster, ten seeds, old rules
against new): results are the same or slightly better, and two healers casting on the same
target at once drops from 3–6 seconds a fight to under half a second. Overhealing is 0–9%. These
fights are decided by total mana, not by spell choice, and with our spell table the small heals
are as mana-efficient as the big ones until tanks pass about 1,100 health, so Complete
Restoration is rarely the pick; that matches the break-even rule rather than breaking it.
`simcheck healroles` shows the split: cleric heals the tank, druid heals the wizard, and a lone
hurt tank gets one heal. `simcheck <scenario> ... -h` prints healing landed and wasted;
`--oldheal` runs the old rules.

### Lifetap as needed ("@tap")

The shadow knight and necromancer scripts use one rule, "Lifetap as needed", in place of the old
fixed thresholds (tap below 60% or 50% health; the necromancer also tapped whenever mana was above
50%). Old saves are converted on load. `smartTap` in `SimHealing.swift` decides like this:

- Work out where health will be when the spell lands: current health, plus heals already being
  cast on me, minus the damage coming in over the cast time.
- **In danger** (below 45% by then): tap.
- **A caster** (necromancer) otherwise taps whenever the tap would land nearly in full (at most
  20% overheal, the same waste limit healers use).
- **A fighter** (shadow knight) otherwise does not tap. It stops swinging to cast, and health comes
  back free after the fight; in trials every earlier tap cost it fights.

`simcheck tap <level>` compares old and new over 20 seeds in the first zone. At level 5: shadow
knight alone wins 13 of 20 (14 before, within noise); with a cleric it wins 20 of 20 either way
and taps 0 times (32 before). Necromancer with a cleric at level 4 wins 18 of 20 (16 before) and
wastes 2% of its tap healing (13% before). A necromancer alone taps far more and does about the
same. The necromancer no longer uses lifetap as a filler nuke at high mana; add an "always"
rule for the spell to get that back.

### Pets and mesmerize

Pets and charmed monsters never choose a mesmerized monster, including their master's target, and
hold their swing if the monster they are fighting is mesmerized. `simcheck petmez` checks both.

### Casting below full power

Any spell can be cast "as level N" for any N from the level it was learned up to your own
(`Character.castLevel`, stored in `ranks`). N selects the rank, so mana cost, cast time and effect
all drop to that spell's. The setting is per character and per ability, is used by scripts too,
and is changed by right-clicking the ability button in battle or with the stepper in the guild
hall. Unset means full power and keeps growing with you. `simcheck rank`: a level-18 druid's
thorns deal 7.3 per hit taken for 57 mana at full power, 6.0 for 37 as level 12, and 4.0 for 37
at level 7 where the line starts.

### Casters under attack

Each time a monster swings at a scripted character whose stance is "stays at range", that
character finishes any cast in progress, steps 2.6 tiles directly away (trying angled steps if
blocked), and stops. One step per swing, never a continuous run, so the monster stays near the
melee. Player-driven characters are not moved.

### Passing aggro

A monster that is fighting or fleeing checks once a second for idle monsters within *their*
assist radius. Same faction: they join. Any other monster: it joins only if the target is also
within 1.5 × its own aggro radius and in sight. Nothing joins against a character more than
8 levels above it, and animals never join against druids or rangers (`considersPrey`).

### Riposte and standing behind

A monster may riposte a melee swing: the swing does nothing and the monster hits back at once
with a free swing (which cannot itself be riposted). Chance is 4% + 0.2% per monster level,
capped at 12%. Only monsters of level 12 and up do it, and never animals or summoned creatures.
It never happens to a swing from the rear half of the monster, or while the monster is stunned,
mesmerized or feared. Characters do not riposte.

Scripted melee characters and pets that the monster is not fighting walk round to its back,
fanned out so they do not share one spot (`rearSpot` in `SimStealth.swift`). The character you
are driving is not moved for you.

`simcheck riposte` (level 20 warrior, monk, ranger, rogue and cleric on a Cinder Goblin, 8
seeds): whoever is not being attacked is behind it 95-98% of the time. Ripostes land almost
only on whoever it is fighting.

### When the group joins your fight

"Group attacks" in the battle panel (`EngageRule`, kept between adventures) decides when the
scripted group goes for a monster you attack:

- Automatic (the old behaviour): following, as soon as you attack; camped, when the monster comes
  within 11 of camp, or at once if you are driving the tank.
- As soon as I attack: in either mode, whoever you are driving.
- Only on my call (G): they stay put until you target a monster and press G. Until then they use
  nothing hostile (no mesmerize, root or taunt on it) and scripted pulling is off. They still heal,
  and they defend themselves if a monster turns on anyone but you or your pet. Each new monster
  needs its own call.

`simcheck engage`: on "only on my call" none of the other three touched the monster in 25 seconds,
following or camped, driving the tank or the rogue, and they joined after G.

### Two stalls fixed along the way

- A monster mesmerized between 11 and 14 from camp was close enough to be kept mesmerized but too
  far to be the kill target, so the enchanter held it for ever and the party stood idle. With
  nothing else to fight, a camped party now goes for a mesmerized or rooted monster within 14.
- A puller who was noticed again on standing up from feign death flopped straight back down on the
  same spot, indefinitely. Standing up now resets the point it must get 9 away from first.

`simcheck <scenario> -t` prints a line every two minutes with what is engaged and where everyone is.

### Line of sight

Scattered outdoor obstacles (trees, boulders) are "low": they block movement but not sight or
spells (`GameMap.sees` vs `clear`). Before this, a ranged cast ordered from afar could walk to
melee range looking for a clear line (`simcheck range` reproduces the check).

### Recasting only when due

Nothing that lasts is cast on top of itself while it still has time to run. This holds for class
scripts, buff plans, auto-repeat and a bard's melody alike (`renewAt`, `debuffHolding`, `covered`).

- Short buffs, songs and debuffs are started when the time left is the cast time plus half a
  second, so the new one lands as the old one lapses. Script rules with "assist target lacks this
  effect" wait for it to be gone altogether.
- Long buffs (60 seconds and up) are renewed with 10 seconds left, and only between fights.
- A debuff means anything hostile with a lasting effect, including damage over time with a hit up
  front (Suffocate, the shaman poisons, damaging roots). Only a spell with direct damage and a
  rider under 10 seconds (the stuns) is cast freely.
- If someone else is already casting the same thing on the same target, it counts as there.
- A short group buff or song goes by the caster's own copy, so somebody walking back into range
  does not cut it short for everyone else. A long group buff is recast for anyone in reach who
  lacks it.
- In a plan, a self-only buff is only ever for the caster, and a group buff ignores anyone more
  than 18 away.
- A bard's melody skips a song that is still running and comes back to it when it is due.

`simcheck recast` counts every effect put on top of a running one, for scripts, plans and
auto-repeat. Before: songs landed with 2.2 seconds left, Suffocate with up to 44, a planned Dark
Pact was chain-cast 384 times and two casters doubled up on Fortitude 20 times. After: the most
thrown away anywhere is 0.4 seconds.

### Buff plans

Each character has a buff plan (`Character.buffPlan`): ability → `"*"` for everyone who came
along, or a list of names. Whoever is missing the buff gets it (`plannedBuff`). Long buffs are
cast only between fights and are renewed with 10 seconds left; short ones such as songs are also
refreshed mid-fight, after the script's rules. It applies whether the character is scripted or
driven (a driven character only buffs while standing free and in range, never while sitting; a
bard may also sing on the move).
A plan for an ability switches off the blanket "an ally lacks this buff" rule for that ability.
Set it from the ability's menu in the guild hall or its right-click menu in battle.

### Power-leveling and kill credit

Every recruit starts at level 1. Characters can be taken into a zone as helpers, outside the
group (up to six, chosen on the adventure screen; `Actor.grouped == false`). Helpers do not count
toward the group-size cap.

Each monster records direct damage by who gets the credit (`Actor.dmgBy`): the group as one
unit, or each helper separately. Pets and charmed monsters count as their master. Thorns (damage
shields) are credited to nobody. When it dies, whoever has the most credited damage takes all
the experience: the group (shared, divided by the square root of its size) or a lone helper.
If nobody has any credited damage, nobody gets experience. Inside the group, each member's con
multiplier is judged against the highest-level group member who damaged the monster
(`topHitter`), so grouping a veteran who fights does not work either.

**Keeping up ("two thirds").** A member of a group of two or more gains experience from the
group's kills only at or above a level worked out from the group's median level (of the living
members sharing the kill; helpers are not in it): two thirds of the median, rounded up, but never
more than 4 below the median. So the room grows with level: a group whose middle is 35 asks for
24, 30 asks 20, 20 asks 14, 15 asks 10, 13 asks 9, 12 asks 8, 9 asks 5, 6 asks 2. (It was "half
plus five", never more than 3 below, until the fixed five proved too strict for low groups: a 9
could not keep up with a group of 13s.) Anyone under it gets nothing, whoever struck the blows, is told so once in
the log, and Edda's field-book note `leftbehind` explains it the first time. The adventure screen
warns before you go in, names a place nearer their level, and suggests making the higher ones
helpers. Constants: `keepUpShare`, `keepUpNear`, `Simulation.keepUpLevel` in Sim.swift. Test:
`simcheck tusk2 "" 1 6 --party WAR:12,CLR:12,SHM:12,ENC:5,BRD:7` (a level after a colon) reports
who was left behind: the enchanter and the bard.

The intended use: the recruit is the group, veterans come as helpers and only buff and heal.
With a veteran's thorns on, the recruit has to land a single blow to claim the kill.

`simcheck pl`, level-1 warrior in The Lower Slope with a level-18 druid, 14 kills each: helper
giving thorns and heals only → recruit level 5; helper who also nukes → level 3; the same druid
inside the group and nuking → level 3; recruit alone → level 3 and dead.

## Harness results (full groups, before the group-size change)


`swift run -c release simcheck all`, fully scripted party, mid-range level, plain gear, seed 1,
40 simulated minutes:

| Scenario | Level | Result | Deaths |
|---|---|---|---|
| tusk1 | 2 | win, 3.8 min | 0 |
| tusk2 | 5 | win, 7.0 min | 0 |
| tusk3 | 8 | win, 29.3 min | 0 |
| mire1 | 10 | timeout | 0 |
| mire2 | 13 | win, 15.3 min | 1 |
| mire3 | 17 | timeout | 0 |
| ember1 | 21 | timeout | 5 |
| ember2 | 25 | win, 28.8 min | 0 |
| ember3 (raid) | 32 | win, 13.7 min; timeout on seed 7 | 0 |

Reading: content is probably too easy when it is winnable at all (zero deaths is the norm), and
the timeouts are a scripting limit rather than difficulty: the auto-puller always fetches the
monster nearest camp, so respawns near the entrance keep it busy and it never advances. A human
would move camp deeper.

## Harness after skills, sitting and passing aggro

Scripted small groups at mid-range level now mostly lose or stall: solo tusk1 at 2, duo tusk2 at
5 and trio tusk3 at 8 are defeats; larger groups survive but time out because the auto-puller
never advances camp. The raid stalls at 11 kills with no deaths. Small-group difficulty needs a
tuning pass; it has not had one since passing aggro was added.

## Harness after removing per-level stat points

Characters now have 20 stat points for life instead of up to 190, so high-level parties have
noticeably less health and mana. Low and mid zones run about as before (small groups still lose
at mid-range level); the 12-character raid now wipes at level 32 where it used to win or stall.
High-level monster damage and item stat budgets were tuned against the old totals and need
revisiting.

## Harness after spell ladders and spell slots

Default scripted parties, seed 1: tusk1 at 3 (duo) wins in 3.7 minutes; tusk2 at 6 (trio) wins in
11.0; mire2 at 15 (six) wins in 11.1; mire1 at 12 (five) and ember2 at 25 (six) time out with no
deaths, as before. Spells cost more, take longer and hit harder than the old linear ones, and
mana pools are about 1.4 times larger at high level. Adding haste and a pet to the enchanter's
default script made every scenario slower (mana spent on upkeep delays pulls), so the default
scripts were left alone; the enchanter's haste, charm and rune start set aside.

## Not yet tested by hand

Spell ladders, spell slots, the buff lines on party and target frames, and the movable controls
panel have only been checked by the harness and the compiler, not on screen.


Manual driving (right-click move and attack, number keys, cursor-targeted heals), the recruit
sheet, equipping from the stash, the end-of-run summary, and save/load round trip.

## Known gaps and ideas, roughly by value

1. Auto-puller should be able to advance camp, or prefer monsters toward the objective.
2. Balance pass: monster damage is low relative to healing; the raid dragon should kill people.
3. Charmed and pet casters do not use their abilities.
4. No economy: no coin, vendors or selling. Unwanted items can only be discarded.
5. Bards have no instruments or instrument skills, and several real songs are missing (the level 1
   battle chant, the self-only haste song, charm, fear, the direct-damage shout, resist songs).
6. No mana for monsters, no gating or fleeing-to-heal behaviour.
7. Two-handed weapons do not block the offhand slot; no dual wield; no weapon skills.
8. No resist types (fire, cold, magic): one resist roll for everything.
9. No sitting aggro bonus, no fizzles, no spell slots to memorize, no corpse runs.
10. Sprites are procedural 16×16 pixel art from text grids in `Sprites.swift`: party members are
    assembled from a body, hat, weapon and shield per class; monsters have 14 drawings mapped by
    template. There is an idle bob and a hit flash but no walk or attack frames. Outdoor trees are
    drawn; other floors and walls are flat tiles. Sound is synthesized in `Audio.swift` (no files)
    and has not been tuned by ear.
11. Multiplayer: `Command` is not yet `Codable`, and nothing sends it anywhere. The simulation
    is deterministic from seed + command stream, with hate-list ties broken by id, which is the
    property lockstep needs.

## Gear used by scripts

A scripted character uses what their gear gives them when none of their rules mentions it
(`runGear` in SimAI.swift, after the rules, not under "only what I set"): a click effect on
themselves is cast when it is ready and not already on them; a harmful one goes on the party's
target; and a melee character with something in the ranged slot shoots the party's target while it
is more than 3 beyond melee reach. "Never cast by itself" applies to these as to any ability.
Not covered by a scripted check: the test parties carry no bows or click items.

## Rogues

Rules follow classic EverQuest as the emulator projects (EQMacEmu/TAKP and EQEmu) implement it;
the Project 1999 wiki could not be reached when this was researched. Code: `SimStealth.swift`.

**Facing.** Every actor has a facing. A monster looks at what it is fighting (it keeps turning
even when rooted); otherwise an actor looks where it last walked. Stunned, mesmerized and feigned
actors do not turn. On screen each monster has a small arrowhead on the side it is looking; it
turns green when the character you are driving could backstab the monster they have targeted.

**Backstab.** Needs a piercing weapon and a position in the rear half-circle of the monster
(the full 180 degrees, as in EverQuest). Then it is a weapon swing x3.2 (x skill), never for less
than the rogue's level. From the front, or without a piercing weapon, it is one ordinary swing
and still uses the 7 second timer. Scripted rogues walk round to the monster's back whenever it
is attacking someone else, and hold the backstab until they are there; an ability set to
auto-repeat holds it the same way. "Equip best" halves the worth of non-piercing weapons for a rogue.

**Evade.** Works 80% of the time at par Hide skill; each monster that hates the rogue keeps
40-70% of that hate (EQEmu's numbers; TAKP removes a flat level x 10). 10 second timer shared
with Hide. Pressing Hide while anything is after you is the same evade.

**Sneak** (level 1). A toggle. Speed is 45% + 30% x level/35, adjusted by skill (about three
quarters speed at 35). A monster only notices a sneaker inside the 112 degree cone it is looking
down, so you can walk right up behind one. Swinging or being hit ends it.

**Hide** (level 3). 80% at par skill, and the game tells you whether it worked. Idle monsters do
not notice a hidden character at all, undead included; named monsters see through it. Moving
breaks it unless you are a rogue who is sneaking; attacking, using any other ability, being
hurt, or switching Sneak off also breaks it. It does nothing about monsters already chasing you.

Not supported, and where we differ:

- Backstab is learned at 1 (EverQuest: 10) and its multiplier is flat 3.2 rather than
  2 + skill x 0.02; double backstab (55) is beyond the level cap.
- Evade does not need attack switched off first.
- Rogue Hide/Sneak only: no racial versions for other classes, no monsters that see through sneak.
- Sense and disarm traps are absent (there are no traps), and there is no corpse dragging (there
  are no corpses to recover). Poison exists only as the Envenom strike.

**Scouting.** In follow mode the rest of the party stays where it is while the one they follow is
hidden or sneaking, until a fight starts.

**Pick Pockets** (level 6). On a humanoid, from behind it, or on an idle one while hidden. 75% at
even level, 5% more or less per level of difference (10% to 95%). Success takes one item from the
monster's own loot table (a plain item of its level if it has none) and does not break Hide; each
monster can be robbed once. Failure reveals the rogue and the monster attacks. There is no coin.

**Disarm** (level 14). The monster swings about a quarter less often for 12 seconds (a 30% slow;
it does not add to a shaman's slow). EverQuest removes the weapon; here monsters have none to drop.

**Instill Doubt** (level 18). A 5 second fear, every 30 seconds. EverQuest's version often fails;
this one is treated like any other fear.

**Pick lock.** A rogue opens a locked chest without its key. Doors and puzzle locks are not picked.

None of these four is used by a rogue's script, and none has a scripted check.

`simcheck rogue` (level 12 rogue, 20 seeds): backstab from behind averages 52, from the front
16, without a piercing weapon 16. A scripted rogue next to a tank is behind the monster 95% of
the time and every backstab it uses is from behind. Evade worked 34 of 40 times, leaving 54% of
the hate. Walking up to or past an idle monster: unhidden, hidden-but-walking and sneaking in
front of it are noticed 10 of 10 times; sneaking up to its back and sneaking while hidden, 0 of 10.

## Bards

Checked against the EverQuest Legends wiki's bard page (eqlwiki.com/Bard, read 2026-12-01).

- Songs are sung, not cast (`isSong`: any spell used by a bard). A bard keeps swinging and keeps
  walking through the three seconds a song takes to start, and being hit does not interrupt it.
  Stun, mesmerize, fear, dying, sitting down mid-start, ducking and the stop order do.
- Songs cost no mana and can still fail on a missed note, by the same roll as a fizzle on the
  Singing skill. One song runs straight into the next (0.1 seconds of recovery, not 1).
- Songs loop (`Actor.melody`, `continueMelody`). A song that has been sung is sung again as soon
  as it ends, cast bar and all, until the bard is stopped (stop order, sitting, ducking, stun,
  mesmerize, fear, death). Walking does not stop it.
- Chaining: singing another song while one is going adds it to the loop, and the bard takes them
  in turn, up to four (a fifth pushes out the oldest). Picking a song that is already in a chain
  of several drops it from the chain. A song whose target is gone drops out by itself.
- Each song lasts 12 seconds and takes 3 to sing (the wiki's figures), so a chain of three
  overlaps comfortably and a chain of four only just, with no room for a missed note.
- Scripted bards start a song from their rules when it is about to lapse (its cast time plus half
  a second left; see "Recasting only when due"), which in practice has them going round their
  three buff songs; a song still running is never sung over. They let a lullaby go once
  the party turns on the monster it is holding.
- "An ally lacks this buff" now ignores allies more than 18 away for group buffs (all classes),
  so nobody keeps casting for a puller who is out of reach.
- Not modelled: instruments and their skills, and the songs listed under known gaps.

`simcheck bard [level] [seed] [minutes] [scenario]` (warrior, cleric, bard, wizard; measured
while the tank is in earshot during fights). Level 40, Cinder Tunnels: anthem up 93% of the
time, hymn 76%, cantata 89%, bard in melee reach 83%. Level 24, Upper Causeways: 66%, 56%, 61%,
reach 48%; fights there last about seven seconds and the tank comes back from each pull with
every song lapsed, so three songs are barely up before the monster dies.

`simcheck melody` drives a lone bard: one song restarts every 3.1 seconds while walking, three
chained songs take turns, picking one again drops it, and the stop order silences the bard.

## Casters stepping out of a monster's reach

A scripted caster who is swung at takes one 2.6 m step and stops (`hopSpot` in `SimAI.swift`).
It tries twelve directions and keeps the best one that is walkable and opens at least half a
metre from the attacker. Lower score wins:

- distance from the middle of the other living party members, so the step bends back toward the group;
- minus 1.5 x the distance opened from the attacker, counted only up to its reach + 2;
- plus 100 if the spot (or the midpoint of the step) is within an idle monster's notice range + 1,
  tapering from 9 over the next 3 m;
- plus 8 if it is within reach + 1 of another monster in the fight, tapering over the next 2 m.

Mesmerized monsters are ignored. With no spot that opens distance, the caster stays put.
The harness prints the number of steps and how many ended inside an idle monster's notice range
after each scenario line.

## Scripted root ("@root")

The script action "Root adds nobody can mesmerize" (`smartRoot` in `SimAI.swift`) is in the default
scripts of clerics, druids, shamans, wizards, enchanters and necromancers. Saved characters of those
classes get it once on load (`upgradeRootScript`): in place of an old "adds: root" rule, else after
the smart heal, else after a mesmerize rule, else first. The theory it follows, from player guides
(Project 1999 wiki and forum: Loraen's Enchanter Guide, The Intrepid Wizard's Guide, a druid thread
on "root parking"):

- Root stands in for mesmerize. With a living scripted mesmerizer in the group (Mesmerize or the
  bard's lullaby) only monsters immune to mesmerize are rooted.
- A rooted monster hits whoever is nearest, so it is rooted before it reaches the fight. Adds with a
  melee character within reach + 1.2 are skipped. First choice is one nobody is in reach of yet; then
  one that is on a caster, who steps away.
- The caster does not walk toward an add to root it, and a cleric leaves it to any other caster who can.
- It is recast when under cast time + 1.5 s is left. Never on the kill target.
- A monster that turns to flee with no snare on it is rooted too.
- The kill target is chosen among loose monsters before parked ones, so nothing is thrown at a parked
  monster until the rest are dead.
- A scripted caster in reach of a parked monster steps out without waiting to be hit. A fighter the
  kill target is on walks 3.5 m out of a parked monster's reach and the fight follows.

`simcheck root [scenario] [level]`: warrior, cleric, monk, wizard, druid, camped, six seeds of
20 minutes, without and with the rule. mire2 level 11: kills 237 → 274, deaths 10 → 4, wipes 2 → 0.
ember1 level 19: kills 211 → 227, no deaths either way. Fighters still spend some time in a parked
monster's reach (about 2% of the run).

## Fog of war and the notice delay

**Fog of war** (`SimSight.swift`, `Simulation.fogOfWar`, on by default; button beside the sound
toggle in a zone). The player sees only tiles some living party member has a clear line to within
`sightRadius` (20 m), plus the walls bordering them. Walls block sight; trees and boulders do not.
Tiles seen before but not now are dimmed and show no monsters; tiles never seen are black.
Monsters, their corpses, and their floating numbers are hidden outside current view, and cannot be
clicked or tab-targeted there. Sight is taken from the centre of the tile each member stands on and
recomputed only when someone changes tile. Pets do not add sight. What has been explored is kept
for the visit and not saved.

This is display only. Scripted characters, and the puller in particular, still know where every
monster is; nothing in the simulation's decisions reads the fog, and the harness never computes it.

**Notice delay** (`Simulation.noticeDelay`, 1.2 s). An idle monster that has someone in its notice
range and in sight no longer attacks at once. It stops, turns to face them, shows "?", and attacks
only if on a later check, 1.2 s or more after, someone is still in range and in sight. If nobody
is on any check in between, it forgets and the clock starts again next time. Anything that adds
hate directly (a spell, a hit, a call for help from a neighbour) skips the delay.

The delay changes scripted play too: a puller running past idle monsters often clears their
notice range before they react. `simcheck all`, before and after: mire2 116 -> 111 kills, mire3
114 -> 113, ember1 91 -> 62 (97 -> 63 averaged over three seeds), no deaths in either; the
two-person and raid runs lose as before, sooner (3.3 and 15.6 minutes). Why ember1 drops by a
third has not been confirmed; fewer accidental adds per pull is the guess. `NOTICE=<seconds>` in the
environment overrides the delay for a harness run.

## Story, quests and puzzles

The setting, the people and every solution are in `docs/world.md`. The mechanics:

- **Town.** The guild hall has a Fordwatch button. People there mark `!` when they have work and
  `?` when they are waiting for a report. Talking is by keyword, as in the source game: the yellow
  words in what someone says are what you can ask about next. The same word gets different answers
  as the story moves.
- **Quest log.** One per guild, not per character, saved with the game (`SaveData.story`). A quest
  is a list of steps; a step is a list of goals (kill a kind of monster, gather a quest item, do
  something in a zone, report to someone). A step completes when all its goals are met.
- **Kills and drops** count only while a step wants them, and only in the zone it names. Quest
  items drop only for a step that is gathering them.
- **Progress survives a wipe.** Loot is still lost on a wipe; what was done for a quest is not.
- **Rewards.** Experience is a fraction of a level for a character of the quest's level, paid to
  everyone in the group that last went out (the whole roster if none has). Items go to the stash.
- **Objects in zones.** Signs to read, chests, levers, stones, plates, doors, and people. Click
  one, or press E for the nearest: the character you are driving walks to it and uses it. A
  flagstone works by being stood on. Everything read is kept in the journal (J), in or out of a zone.
- **Puzzles** are sets of objects: use them in an order; light them all where each flips others;
  hold several down at once; or in order against a clock. A wrong step in an ordered puzzle resets
  it and may spawn monsters. Solving can open a door, spawn guards, give an item, or weaken a boss.
- **Doors** are wall until they open. Nothing is spawned behind one until it does, so the puller's
  script never tries to reach a monster it cannot path to.
- **The battle pauses** while you read, talk, or have the journal open.
- **Zone-entry narration** plays once per zone, the first time the guild walks in.

- **The field book.** Notes on how to handle what is in front of you, written in the margins by
  the people of Fordwatch who know each place (Edda for the hill, Pell and Ilse for the drowned
  city, Hesk for Emberdeep). A note comes up, without pausing the fight, the first time its moment
  arrives: two monsters at one fire in view (a different note depending on whether anyone in the
  party has Lull), a healer in view, a monster turning to run, four on the party at once, the first
  kill, the first usable object. Each shows once per guild, at most one every 25 seconds, and is
  kept in the journal. "Field book on/off" in the controls turns them off.

Checked by `swift run simcheck story`: content references, every object reachable, every puzzle
solvable (logic puzzles by trying every combination), every quest played through its dialogue from
offer to reward, and a live run confirming kills and drops are counted.

Voices: generated with ElevenLabs and played when a line is shown; see the Voices section of
`docs/world.md` for the cast, the continuity scheme and the generator.

Not built: cutscenes beyond the entry narration, reputation, and any penalty for killing the frogfolk the
story asks you to think twice about.

## Solo trials, duos and trios

`Sources/GameCore/Trials.swift`. A trial is a short scenario built round what one class, one pair
or one three can do that nobody else can. They sit in `World.trials`, apart from the story zones,
and are listed under them on the adventure screen.

- **Solo trials** admit one adventurer of one class, with no helpers. There is one for each of the
  14 classes at level 3, 10, 20 and 30. Only the trials for classes on your roster are listed.
- **Class gear.** Winning a solo trial gives one piece of gear locked to that class
  (`World.trialRewards`, keyed by the trial's id). Nothing drops it. It is given once to each
  adventurer: not again while they wear it or one sits in the stash.
- **Level 30** asks each class a question of its own (to-do 2), not the level 20 one again. The
  rewards keep their ids (`war30` and so on) with names to match the new trials.
- **Trios** come at 10 (`trio(up:)`) and at 20 (`trioTwenty`): the same seats, three new problems.
- **Companions.** The healers' trials (cleric at 3, 10 and 30, druid and shaman at 10) supply a warrior
  (`Scenario.wards`) who fights in the group. If the companion dies the trial is lost.
- **Duos and trios** have a seat for each adventurer and no helpers. `Scenario.classes` is the
  class each seat was built for and `Scenario.alts` the others that may take it;
  `Scenario.admits` says whether a party fits. Duos, each at 10, 20 and 30: Shadow Knight + Shaman,
  Cleric + Enchanter/Bard, Rogue + Magician/Necromancer, Warrior/Paladin/Shadow Knight + Druid.
  Trios, at 10: Hold, Mend, Hush (a tank, a healer, Enchanter/Bard); Three Leashes (Magician,
  Necromancer, Enchanter/Shaman); The Long Way Round (Druid/Ranger, Wizard, Bard).
- Nothing in a trial respawns: each is a fixed problem, three or four camps and a named objective.
- Trial monsters have keys of the form `x.<art>`. The part after the dot picks the sprite; the
  whole key has no loot table, so apart from the reward trials drop ordinary gear of their level.
- Still to build: the tiers at 30 and up, duos and trios beyond those above, and rewards at 20.

Level 3 trials use only what a class knows by then: warrior, a plain run of bouts; cleric, keep a
pilgrim alive against the dead; paladin, ward undead and Lay on Hands; ranger, shoot slow trolls;
shadow knight, blight and Harm Touch; druid, snare and burn; monk, split pairs by feigning; bard,
keep two songs up; rogue, hide past gatemen; shaman, self buffs and frost; necromancer, rot and
drain; wizard, burn before they arrive; magician, the elemental tanks; enchanter, mesmerize one of two.

What each one asks for:

| Class | Level 10 | Level 20 |
|---|---|---|
| Warrior | Drill Yard: rest between fights, bash the healer | Hold the Stair: bulwark against a heavy hitter |
| Cleric | Shallow Graves: keep Brother Hale alive; root, banish | The Ossuary: fear, rot and a boss that drains |
| Paladin | Oath at the Barrow: stun the caster, one Lay on Hands | The Barrow King: lull and root to split graves |
| Ranger | Long Meadow: bears ignore you; snare and shoot slow brutes | High Pasture: giants that cannot be rooted |
| Shadow Knight | Dread Road: fear and life tap | Fear and Snare: a boss that cannot be feared |
| Druid | Thornwalk: thorns and heals on Old Bram; root the second | The Borrowed Bear: charm a bear against poachers |
| Monk | Three Fires: split camps of three by feigning | Silent Halls: camps of four, stun the caster boss |
| Bard | The Marching Song: walk and chant | The Long Chorus: four at once |
| Rogue | The Quiet Door: sneak past wardens, knife the Paymaster | The Counting House: more wardens, a harder mark |
| Shaman | The Heavy Hand: slow ogres, buff and heal Quarryman Dunn | The Giant's Patience: giants that stomp |
| Necromancer | Bone and Patience: pet, fear, snare, rot | The Borrowed Dead: dominate a knight |
| Wizard | Standing Stones: root and burn glass cannons | Four Corners: snare four, one pillar |
| Magician | The Elemental's Share: the pet tanks | Fire Against Fire: casters behind each fighter |
| Enchanter | Three's a Crowd: mesmerize two, fight one | Their Best Against Them: charm the pit champion |

Duos: Slow and Dread (ogres, then giants, that must be slowed); The Lamp and the Lullaby, then The
Leash and the Lamp (undead in threes; at 20 a bound knight to charm while the cleric keeps it
alive); Behind the Fire (very high hit points: the elemental holds, the rogue backstabs); Thorns
on the Wall (swarms of weak, fast rats that die on a thorned warrior).

Level 30 solos, each with the problem it sets:

| Class | Trial | The problem |
|---|---|---|
| Warrior | The Champion's Round | Four bouts: a berserker to outlast, two chanters who mend each other, a man who mends himself (0.3), a Champion who summons back anyone resting |
| Cleric | The Last Vigil | Keep Ser Anwen alive against heavy single blows (Complete Heal timing); shades that fear and burn |
| Paladin | The Unhallowed Well | Living cultists heal the dead and are untouched by the ward; a boss who heals himself |
| Ranger | The Wind Pasture | Nothing can be snared and everything is faster than you; all of it can be rooted |
| Shadow Knight | The Sunken Chapel | Undead that cannot be feared, three to a room: split them by feigning; a living boss who heals |
| Druid | What Grows Back | Trolls that mend and take 30% from weapons, so a charmed bear is no use: stack damage over time |
| Monk | The Slow Wardens | A warden six levels up at every fire: feign so the warden leaves and the quick one stays |
| Bard | The Drover's Hounds | Slow oxen to kite plus hounds faster than the march and immune to snare: lullaby or bind them |
| Rogue | The Changing of the Guard | Outdoors with wardens that walk; a mender to knife first; a mark who mends (0.25) |
| Shaman | The Rival Circle | Enemy witch-doctors who heal and rot: a long fight on your own mana |
| Necromancer | The Unafraid | Living zealots immune to fear and charm: pet, mesmerize, snare and rot; feign off the boss |
| Wizard | The Tide | One huge mending giant at a time (0.25, boss 0.3 and unrootable): burn without resting |
| Magician | The Kiln-Born | Monsters that take 25% from spells: the elemental does the killing, you keep it going |
| Enchanter | The Sleeping Room | Nothing can be charmed; five to a room; a boss who cannot be mesmerized with four who can |

Level 20 trios: The Stamping Hall (a giant in each room that cannot be mesmerized and stomps; the
boss room has two giants); Three Leashes, No Fire (brutes that take 30% from spells, so the pets
kill and the masters support; a boss who mends); The Byre (the kiting trio's oxen indoors, immune to
snare, where they must be slept, rooted or charmed instead).

Under the test script the new trials come out much as the old ones did: it reaches the last camp
for warrior and ranger, wins nothing, and dies at once in the trick trials, since it walks up and
swings. Only the monk's has been checked the intended way (`simcheck feign`). None has been played
by hand, and the numbers (mending rates above all) are first guesses.

The level 30 duos each add a problem of their own: a healer behind the giants (Slowest and
Dreadest); two knights to a room, one to charm and one to put to sleep, and ghouls that poison
(Two Leashes, One Lamp); nukers beside the healers (The Whole Foundry); wolves among the rats that
thorns will not kill (The Wall Itself). On stock scripts they score about as the level 20 ones do
(first room or two, then a loss), except The Wall Itself, which gets 6 of 16 where level 20 gets
11 of 15. Tuned by those numbers only; nobody has played them.

**Tuning.** `swift run -c release simcheck duel <level>` shows what each class can kill alone on
stock tactics: at 10, the melee classes and the wizard beat a plain level 11, the druid 10, bard,
rogue, necromancer and magician about 9, cleric and shaman 7, enchanter 6. `simcheck trials [id]`
plays every trial with its class or pair on stock tactics, three seeds, and prints kills out of
the total. Stock tactics do not hide, kite, charm or split with lull, so the straight-fight trials
(warrior, paladin, monk, magician, thorns) are tuned so that the script reaches the last camp and
usually dies to the named monster, and the trick trials are set near the class's level on the
assumption that the trick is used. Last run: monk 10 and thorns 10 are won outright by the script;
warrior, paladin, magician, monk 20 and thorns 20 reach the last camp; the rest die early, as
expected of a script that walks up and swings.

**Not tested by hand.** None of the trials has been played. The ones most likely to need
adjusting are those that depend on a trick the script cannot try: rogue (stealth past wardens ten
levels up), bard and ranger (kiting), wizard 20 (four at once), and every charm trial.

## Past the Roost (to-do 20)

- The level cap is 50 (`Character.levelCap`). Experience, monster health and damage use the same
  formulas as below 35; nothing was re-fitted for the new range.
- Zones and their monsters, notes, gear and loot tables are in `Sources/GameCore/ZonesEpic.swift`.
  The gear is ours: unlike the tables for the first three zones, none of it was looked up.
- A monster template may have `calls: (key, count)`: at three quarters, a half and a quarter of
  its health it spawns that many of that kind beside it (`Simulation.damage`).
- New monster spells: Ice Shard, Venom Spit, Frost and Rot Breath (drakes), Rime Breath (cold,
  slows attacks 30%), Breath of Rot (poison, lingers 18s), Grave Breath (a lifetap on everyone),
  Storm Breath (magic), Wing Buffet (force, stuns 2.5s).
- `simcheck lair [id]`: twelve in harness gear against each raid's dragon alone. Known gaps: the
  ordinary `simcheck <raid>` run does not reach Ysmere or Sevrane in its time, so their guards are
  judged only by "nobody died"; The Rot Garden and The Open Sky are lost by the stock raid on the
  way in or at the dragon, as the Roost is at level 32.
