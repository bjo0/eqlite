# Mechanics reference: what we are imitating and how it is modeled

**Provenance.** No web research was done for this project. Everything in the "source mechanic"
column is recalled from general knowledge of EverQuest through the Velious era and has not been
checked against a wiki or patch notes. Treat it as a description of the *feel* we are after, not
as a citation. Where it matters, verify before leaning on it.

**Naming rule.** We copy mechanics, not content. Class names are generic fantasy and kept. Zones,
named monsters, spell names and the two lore-specific races are original
(Erudite-like → Lorekin, Iksar-like → Saurian). Do not add EverQuest zone names, NPC names or maps.

Code pointers are to `Sources/GameCore/`.

## Aggro

| Source mechanic | Our model | Where |
|---|---|---|
| Every monster keeps a hate list; it attacks whoever is on top | `Actor.hate: [ActorID: Double]`, `topHate()` picks the highest valid entry, ties broken by id for determinism | `SimAI.swift` |
| Proximity aggro within a radius | `proximity()`: nearest party member inside `aggro` radius (default 5.5 tiles) with line of sight. Monsters more than 8 levels below you ignore you | `SimAI.swift` |
| Social aggro: nearby friends join | `callForHelp()`: idle monsters of the same `faction` within their `assist` radius (default 5) join. Repeated every second while fighting, so dragging a monster past its friends builds a train | `Sim.swift` |
| Damage generates hate | hate += damage × racial hate multiplier, the same for melee and spells | `damage()` |
| Hate fades | Every second each entry keeps 92% of its value (half gone in about 8 seconds, never below 1), so a monster goes for whoever has hurt it most *lately* | `tickSecond()` |
| Healing generates hate | Healing someone a monster is fighting counts the same as damaging it: 1 × amount healed, on every monster that hates the target or the healer | `heal()` |
| Debuffs generate a lot of hate | 12 + 3 × caster level per hostile status; 10 + 2 × level if resisted | `hateFor()`, `resolve()` |
| Taunt puts you on top | 85% chance (plus skill, minus 5% per level the monster is above you): your hate = 1.3 × current max + 10. The lead fades like everything else | `.taunt` |
| Monsters do not leash | None. They chase forever. Bosses flagged `summons` teleport a target that gets more than 7 tiles away (8s cooldown) | `mobThink()` |
| Sitting draws aggro | A sitting character's hate counts half again plus a small flat bonus with anything fighting nearby, so monsters lean toward them without it being automatic; see `formulas-and-status.md` |
| Rooted monsters hit whoever is closest | A rooted monster prefers anything within melee reach over its top hate | `topHate()` |

## Pulling and splitting

| Source mechanic | Our model |
|---|---|
| The party sits at a camp; a puller brings monsters to it | Hold mode (`H`): party stays at `camp` and only engages monsters within 11 tiles of it. Follow mode (`F`): party trails the leader |
| Feign Death: monsters lose interest; some forget immediately, others remember until they are home | On success (92% monk, 82% others) each monster hating you rolls to forget at once: 0.55 − 0.04 × (monster level − your level), −0.2 if named. The rest keep you on their list while walking home and wipe it on arrival. Stand up before then and only the rememberers return |
| Monsters walking home do not rally their friends | Monsters in `.returning` state do not answer social calls, but do still proximity-aggro. This is the rule that makes splits work |
| Lull / pacify | `lull` status, 60s: aggro radius shrinks to 1.2 tiles and the monster neither gives nor answers social calls. A resisted lull has a 35% chance to aggro |
| Memory blur | 75% chance to wipe a non-named monster's whole hate list |
| Scripted pulling (ours, not EQ's) | `@pull` rule action: walk to the nearest idle monster, tag it with the cheapest ranged ability, run back to camp. Will not feign within 9 tiles of where it tagged, and stands up unconditionally after 20s to avoid lying next to a camp forever |

Not modeled: pathing differences between monsters (all use the same A*), differing run speeds as a
split tool (only hounds are faster), line-of-sight pulls around corners, harmony as an area lull,
invisibility, sneak, faction standing.

## Crowd control

| Effect | Behaviour |
|---|---|
| Mesmerize | Target does nothing. Breaks on any damage, including damage-over-time ticks. Scripted party members will not attack a mezzed assist target unless nothing else is awake |
| Root | Cannot move, still attacks in reach. 30% chance to break on each direct spell hit. Scripted casters root adds that have not reached the melee when nobody can mesmerize them |
| Stun | Does nothing; interrupts a cast in progress. Ogres resist 75% |
| Snare | −55% to −60% movement. Rooted or snared monsters cannot effectively run for help |
| Fear | Target runs to random nearby points and does not attack. It can run into other camps |
| Charm | Monster changes side and fights as a pet. Each second: break chance 0.02 + 0.008 × max(0, monster level − caster level + 3) − (CHA − 75) / 4000, floor 0.004. On break it gets 300 + 20 × level hate on the charmer. One charm per caster. Charm Animal and Dominate Undead are kind-restricted |
| Slow | Attack delay × (1 + magnitude). Shaman 40%+, enchanter 30% |

Bosses carry an `immune` set, typically mez, charm, fear, root, stun. The raid dragon adds snare.
Slow is deliberately left usable on bosses.

## Monster behaviour

- **Fleeing.** Non-undead monsters flee once at under 20% health unless rooted. They run to the
  nearest idle same-faction monster within 30 tiles and bring it back; with no friend in range they
  run away from the attacker. Lasts 10s or until above 40% health. A fleeing monster limps: 25%
  slower when it turns at 20% health, 65% slower near death. Snare adds to that rather than
  multiplying, so a monster under a 60% snare flees at 15% speed at the moment it turns and
  stops dead once it is below about 13% health.
- **Casters.** Monster abilities are in the same catalog as player abilities, paced by cooldown,
  no mana. Healers pick the lowest ally under 55%. Casts can be interrupted by stun, or 30% per
  non-DoT hit.
- **Respawn.** Trash respawns 300s after death at its spawn point. Named never respawn.
- **Roamers.** Some spawns wander within a radius of home.
- **Animals** never proximity-aggro druids or rangers.
- **Undead** never flee and take double damage from cleric Smite.

## Classes: the role each is meant to play

| Class | Signature | Notes |
|---|---|---|
| Warrior | Taunt, Bash, Bulwark (50% mitigation, 15s) | Highest HP and AC per level, nothing else. Intentionally the narrowest kit |
| Cleric | Complete Restoration (10s cast, 100%), Resurrection, Holy Might stun, Divine Aura | Smite doubles vs undead |
| Paladin | Lay on Hands (full heal, 15 min), stuns, small heals, later rez | Tank |
| Shadow Knight | Harm Touch (15 min), life tap, fear, snare, Feign Death at 16 | Tank |
| Ranger | Aimed Shot, snare, root, small heal | Animals ignore |
| Druid | Snare, root, DoT, heals, run speed, thorns, Charm Animal, evacuate | Animals ignore |
| Monk | Feign Death at level 1 (EQ: 17), Mend, stun | The scripted puller. Fights bare-handed |
| Bard | Free 12s songs, sung while fighting and moving; a song loops until stopped, and singing another chains it in: haste, regen, mana, speed, mez, snare, DoT | No mana |
| Rogue | Backstab ×3.2 from behind with a piercing weapon; Evade sheds 30–60% of hate; Hide and Sneak to pass monsters unseen (see "Rogues" in formulas-and-status.md) | |
| Shaman | Slow, heals, DoT, Cannibalize (HP → mana), haste, pet | |
| Necromancer | DoT stacking, life tap, pet, fear, snare, Feign Death at 16, Dominate Undead | |
| Wizard | Biggest nukes, two AEs, stun, root, evacuate, Harvest | |
| Magician | Elemental pet from level 1, nukes, damage shield, pet haste | |
| Enchanter | Mesmerize, AE stun, lull, slow, haste, charm, mana regen, rune, memory blur | |

Spells come in ranks copied from a classic EverQuest spell list: each line (direct heal, root,
fire nuke…) upgrades to a new spell at the level that class really got it, with that spell's
mana, cast time and power. There are no spell slots: everything a character knows is ready. Lasting buffs live in the
Spells menu beside the numbered bar. See "Spell ladders" and "Spell bar and menu" in `formulas-and-status.md`. Melee skills still
scale linearly with level. Full list: `Abilities.swift`,
class tables: `Classes.swift`.

## Races

Human, Barbarian, Lorekin, Wood Elf, High Elf, Dark Elf, Half Elf, Dwarf, Halfling, Gnome, Ogre,
Troll, Saurian. Each has base stats, an allowed-class list, and at most one or two traits:
Troll ×3 regeneration, Saurian ×2 regeneration and +10 AC, Ogre 75% stun resist, Dwarf +6 AC,
Halfling +5% experience and −10% hate, Dark Elf −5% hate, Wood Elf +5% speed, High Elf and
Lorekin +5% mana, Gnome +3% mana. Ogre, Troll and Saurian learn 13–15% slower.

## Party control

- One character is player-driven; all others evaluate their rule list every 0.25s.
- A rule is `condition (+ number) → ability or @pull / @stand`. First rule that holds and is
  ready fires. Conditions also choose the target (lowest-health ally, a loose add, a casting
  monster, and so on). List in `Character.swift` (`CondKind`), evaluation in `ruleTarget()`.
- The **assist target** is chosen by the first tank in party order: casters and healers first,
  then lowest health. A player attack order overrides it in follow mode; `G` overrides explicitly.
- With no rule firing, melee characters attack the assist target and casters hold position.
- Healers use one rule, "Heal as needed", which picks the target and the spell from predicted
  damage, heals already on the way, mana efficiency and aggro, and splits the work: the best
  healer takes the tank, the others take everyone else and patch the tank in an emergency.
  Details in `formulas-and-status.md` under "Scripted healing".

## Power-leveling

Source mechanic: a high-level character stays outside the group and keeps a low-level one alive
with damage shields, regeneration, heals and run speed. Experience goes to whoever did the most
damage, and damage-shield damage belongs to nobody, so the low-level character only has to land
one blow. Druids were the classic choice. Ours follows that: recruits start at level 1, veterans
come along as ungrouped helpers, and kill credit works as described in `formulas-and-status.md`.

## Content

| Zone | Scenario | Levels | Teaches |
|---|---|---|---|
| Tuskhold (orc fort) | The Lower Slope | 1–3 | Single pulls, roamers |
| | Trainer's Hill | 3–6 | Camps of 2–3 with healers |
| | The Warlord's Hall | 6–10 | Indoor pulls, boss immune to control with four adds |
| Mirefang Ruins (frogfolk, undead) | Upper Causeways | 8–12 | Packs of three with healers |
| | The Drowned Court | 11–15 | Ranged casters, boss with full court |
| | Halls of the Restless | 14–19 | Undead never flee; boss summons |
| Emberdeep (goblins, giants, dragon) | Cinder Tunnels | 18–23 | Long pulls, packs of four |
| | The Giants' Forge | 22–28 | Few huge monsters with AE stun |
| | RAID: The Wyrm's Roost | 28–35 | 12 characters; AE breath, AE fear, summon, uncontrollable |

Maps are built in code with `MapBuilder` (rooms, halls, scattered obstacles), not from art or
tile files.
