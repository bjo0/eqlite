# To do

Things set aside for later so the current goal stays in focus. Newest ideas go at the bottom.
Known gaps found while building are listed in `docs/formulas-and-status.md`; this file is for
features we have decided we want.

## 1. Rogue mechanics (done)

Backstab from behind, evade, hide and sneak are in; see "Rogues" in `docs/formulas-and-status.md`.
Left out, to pick up if wanted: pick pockets, lock picking and traps (nothing in the game to use
them on), disarm, instill doubt, corpse dragging, and a party that waits while the rogue scouts
in follow mode.

## 2. Class trials at max level

One trial per class, unlocked at the level cap. Any class may attempt any trial, but each is
designed so that only its own class can realistically finish it. For example, a healer trial
might be keeping a group alive through a fight.

## 3. Lifetap logic for shadow knights and necromancers (done)

Their scripts now use "Lifetap as needed" (`@tap`, `smartTap` in `SimHealing.swift`) in place of
the fixed health and mana thresholds. See "Lifetap" in `docs/formulas-and-status.md`.

## 4. Helper mode: druid goes off script (done)

The druid was running its class script, which nukes, snares and roots; auto-repeat only applied
while you were driving. Now there is a tactics setting per character (full script, support only,
only what I set), helpers default to support only, auto-repeat carries on when you switch away,
and any ability can be marked "never cast by itself". See "Tactics" in
`docs/formulas-and-status.md`.

## 5. Buffs and debuffs: recast only when due

Reported while playing: buffs and debuffs get recast while they still have plenty of time left.
A buff or debuff should not be cast again until it is about to run out, or just after it has run
out, whichever suits the case (for example: refresh a long buff shortly before it lapses between
fights, but let a debuff or a short song lapse first rather than clip it mid-fight). Applies to
scripts, kept-up buffs and auto-repeat alike.

## 6. Pets should not break mesmerize (done)

Pets and charmed monsters no longer pick a mesmerized monster as a target, including their
master's target, and hold their swing if the one they are fighting gets mesmerized.

## 7. Real loot tables (done)

Every monster now drops from a table taken from its EverQuest counterpart; see "Loot tables" in
`docs/formulas-and-status.md`. Left out: item procs and click effects, resists, ranged weapons,
and real stats for plain gear (rusty, bronze, netted, mesh), which still comes from the generator.

## 8. Discard trash gear in bulk

A way to throw away unwanted gear from the stash many items at a time, instead of one by one.

## 9. Helper druid chain-casts snare (done)

Snare set to auto-repeat was cast again the moment it was ready, on a monster already snared.
Auto-repeat now holds any debuff that does no direct damage until its last 10 seconds. Scripts
were not changed: they already wait for a debuff to run out. Item 5 still covers buffs.
