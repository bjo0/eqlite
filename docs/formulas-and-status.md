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
| Mana | (level × (castStat/5 + 2) × (hybrid ? 0.7 : 1) + gear) × racial multiplier. EverQuest's formula |
| Armor class | level × acPerLevel + AGI/8 + gear + racial bonus |
| Experience to next level | 15 × level² × (0.8 + 0.35 × (level − 1)). Cap 35 |
| Stat points | 20 at creation, none on level-up (as in EverQuest). After that only gear and buffs change stats |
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

## Rewards and penalties

- Experience per kill, per member of whoever earns the credit (see "Power-leveling and kill credit"): 15 × L² × (4 if named) / √n, × con multiplier (1.0 at
  even level, up to 1.5 above, 0.85 / 0.7 / 0.5 / 0.3 / 0.15 for 1–5 levels below, 0.03 beyond)
  × racial multiplier. One even-level solo kill is worth 15 × L², so the curve above means about
  1 solo kill for level 2, 4 per level at 10, 7 at 20 and 13 at 35: roughly 220 solo kills from
  1 to 35. Dividing by √n rather than n means each member of a group of six needs about 2.4
  times as many kills as a soloer, not six times.
- Loot tables: each kind of monster has its own table in `LootTables.swift`, taken from the
  EverQuest monsters it stands in for (source: EverQuest Legends wiki, eqlwiki.com, read
  2026-12-01; Tuskhold is Crushbone, Mirefang is Upper and Lower Guk, Emberdeep is Solusek's Eye
  and Nagafen's Lair). `simcheck loot` prints every monster's drop rates. The rules:
  - Unique items keep the source's slot, AC, hit points, mana, stats, haste and class list, under
    our own names (the source name is the `from` field). Resists, procs and click effects are
    left out, as are ranged weapons. Item level is the level of the monster that dropped it.
  - Drop chances are the source's where it gives them (table chance times the item's share),
    otherwise common about 75% and rare about 25% of the table.
  - Many source items come from a rare monster that appears in place of a common one. Here the
    common monster carries that table at 10% (`Loot.rareSpawn`). Bosses carry theirs in full.
  - Plain gear (rusty and bronze weapons, cloth, netted, mesh, raw-hide) is a common item from
    the old generator, 20-35% per kill. Animals drop nothing. Random magic items no longer drop.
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
- Wipe: every character loses 10% of a level's experience and the run's loot is lost. Leaving
  alive keeps both.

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
already fighting, awake and in reach; a debuff that does no direct damage (snare, slow, root, a
pure damage-over-time) is held while the target still has it with more than 10 seconds left, or
more than half its length if it is shorter than 20 (`debuffHolding`); buffs recast when within 2 seconds of lapsing (songs: one second more than their cast time);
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

### Spell slots

A character can have eight spells memorized (`Character.spellSlots`). Skills (kick, taunt, feign
death) use no slots. Only memorized spells exist in a zone: not on the bar, not for scripts,
hotkeys or auto-repeat. Until you choose, the spells a character's script uses are memorized
first and the rest fill up in the order learned; the guild hall's Abilities panel shows a
checkbox per spell once a character knows more than eight. The first change freezes the choice
(`Character.benched` holds the spells set aside); spells learned later fill any free slot.
Memorization cannot be changed inside a zone, and extra slots from alternate advancement do not
exist yet. `simcheck slots` and `simcheck slotsall` check this and list what each class drops.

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

### Line of sight

Scattered outdoor obstacles (trees, boulders) are "low": they block movement but not sight or
spells (`GameMap.sees` vs `clear`). Before this, a ranged cast ordered from afar could walk to
melee range looking for a clear line (`simcheck range` reproduces the check).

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
- In follow mode the rest of the party still walks after a hidden rogue and gets noticed. Hold a
  camp before scouting.
- Pick pockets, pick lock, sense/disarm traps, disarm and instill doubt are absent (there is
  no coin, doors or traps). Poison exists only as the Envenom strike. No corpse dragging.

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
- Scripted bards start a song from their rules when it has 7 seconds or less left (twice the cast
  time plus one), which in practice has them going round their three buff songs without pause;
  with nothing due, in a fight, they loop the song they sang last. They let a lullaby go once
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
