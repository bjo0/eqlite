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
| Mana | (10 + level × manaPerLevel × (1 + castStat/150) + gear) × racial multiplier |
| Armor class | level × acPerLevel + AGI/8 + gear + racial bonus |
| Experience to next level | 60 × level² + 40. Cap 35 |
| Stat points | 20 at creation, 5 per level |
| Melee hit | (weaponDmg × (0.5 + STR/100) + level × classMelee) × rand(0.7–1.3) × (1 + attack buff) |
| Double attack | min(60%, classRate × level) |
| Unarmed monk | 3 + 0.5 × level damage, 2.2s delay |

hpPerLevel: warrior 18, paladin/shadow knight 15, ranger/monk 13, bard/rogue 12, cleric/shaman 10,
druid 9, cloth casters 7. manaPerLevel: pure casters 10–11, hybrids 4.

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

- Sitting (comma key) is how you recover. Any move, swing or cast stands you up.
- Hit points per second, × racial regeneration: out of combat 2% sitting, 0.6% standing; in
  combat 0.4% sitting, 0.2% standing. Idle monsters 5%/s. Pets recover as if sitting.
- Mana per second: 1 + 0.25 × level sitting, a fifth of that standing. Clear Mind and songs add on top.
- Sit aggro: a sitting character gets +1,000,000 effective hate with every monster that has them
  on its list, and any monster already in a fight adds sitters within its aggro radius + 2 tiles.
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

The harness sets test parties to 85% of cap.

## Rewards and penalties

- Experience per kill, per living member: 15 × L² × (4 if named) / √n, × con multiplier (1.0 at
  even level, up to 1.5 above, 0.85 / 0.7 / 0.5 / 0.3 / 0.15 for 1–5 levels below, 0.03 beyond)
  × racial multiplier. Dividing by √n rather than n means a soloer needs about 7 even-level kills
  per level and a group of six about 10 each, instead of soloing being six times faster.
- Loot: trash 20% drop (6% rare, 29% magic, rest common) at monster level. Named always drop a
  rare at level + 2 named after them, plus a 60% magic item.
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

### Passing aggro

A monster that is fighting or fleeing checks once a second for idle monsters within *their*
assist radius. Same faction: they join. Any other monster: it joins only if the target is also
within 1.5 × its own aggro radius and in sight. Nothing joins against a character more than
8 levels above it, and animals never join against druids or rangers (`considersPrey`).

### Line of sight

Scattered outdoor obstacles (trees, boulders) are "low": they block movement but not sight or
spells (`GameMap.sees` vs `clear`). Before this, a ranged cast ordered from afar could walk to
melee range looking for a clear line (`simcheck range` reproduces the check).

### Power-leveling

Each monster remembers the highest-level character who has *damaged* it (`Actor.topHitter`; pets
and charmed monsters count as their master, and it resets when the monster gets home). At the
kill, every member's con multiplier is computed against the higher of their own level and that
level. So a veteran who attacks makes the kill worthless to the recruit, while one who only
buffs and heals does not. Thorns damage is credited to whoever wears them, not whoever cast them,
which makes a druid (thorns, regeneration, heals, run speed) the best power-leveler.

`simcheck pl`, level-1 warrior in The Lower Slope with a level-18 druid: druid buffing and
healing only → recruit level 4 in 3.2 minutes and the zone cleared; druid also nuking → recruit
still level 1; recruit alone → dead after four kills.
Early scenarios are sized to match: The Lower Slope is singles with one pair and a boss plus one,
Trainer's Hill is pairs, The Warlord's Hall and Upper Causeways are pairs and trios.

Requested but not built: a level-60 cap with end-game raids of five groups of six. The cap is 35
and the one raid takes 12, because there is no content between 35 and 60 yet.

Small-group harness runs (scripted, entry level for each size) after resizing: solo wins single
fights in tusk1 but dies if it pulls the boss pair; duo clears tusk1 at 3 and tusk2 at 5 but dies
in tusk2 at 3–4; trio clears tusk3 at 8; four clear it at 9.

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

## Not yet tested by hand

Manual driving (right-click move and attack, number keys, cursor-targeted heals), the recruit
sheet, equipping from the stash, the end-of-run summary, and save/load round trip.

## Known gaps and ideas, roughly by value

1. Auto-puller should be able to advance camp, or prefer monsters toward the objective.
2. Balance pass: monster damage is low relative to healing; the raid dragon should kill people.
3. Charmed and pet casters do not use their abilities.
4. No economy: no coin, vendors or selling. Unwanted items can only be discarded.
5. Bard songs are short group buffs, not true twisting with a song limit.
6. No mana for monsters, no gating or fleeing-to-heal behaviour.
7. Two-handed weapons do not block the offhand slot; no dual wield; no weapon skills.
8. No resist types (fire, cold, magic): one resist roll for everything.
9. No sitting aggro bonus, no fizzles, no spell slots to memorize, no corpse runs.
10. Sprites are procedural 12×12 pixel art from text grids in `Sprites.swift`, tinted per class or
    monster: three party bodies (fighter, caster, light) and five monster bodies (brute, beast,
    undead, dragon, wisp). No animation frames, no per-zone monster art, floor and walls are still
    flat tiles. Sound is synthesized in `Audio.swift` (no files) and has not been tuned by ear.
11. Multiplayer: `Command` is not yet `Codable`, and nothing sends it anywhere. The simulation
    is deterministic from seed + command stream, with hate-list ties broken by id, which is the
    property lockstep needs.
