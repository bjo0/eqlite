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

## 5. Buffs and debuffs: recast only when due (done)

Scripts, buff plans, auto-repeat and a bard's melody now start a buff, debuff or song only so late
that it lands as the old one lapses (long buffs: 10 seconds before, between fights). See
"Recasting only when due" in `docs/formulas-and-status.md`.

## 6. Pets should not break mesmerize (done)

Pets and charmed monsters no longer pick a mesmerized monster as a target, including their
master's target, and hold their swing if the one they are fighting gets mesmerized.

## 7. Real loot tables (done)

Every monster now drops from a table taken from its EverQuest counterpart; see "Loot tables" in
`docs/formulas-and-status.md`. Weapon procs, the one useful click effect, spell focus effects,
a ranged slot with bows and thrown weapons, and real plain gear are in too. Left out: resists
(nothing resists by element), ammunition, and scripted characters using bows or click effects
without a rule telling them to.

## 8. Discard trash gear in bulk (done)

The stash has a "Throw away all N shown…" button that discards everything the filters are showing,
after a confirmation that counts rare, magic and plain items. A "Trash only" checkbox narrows the
list to gear that is no upgrade for anyone on the roster whose class can use it.

## 9. Helper druid chain-casts snare (done)

Snare set to auto-repeat was cast again the moment it was ready, on a monster already snared.
Auto-repeat now holds any debuff that does no direct damage until its last 10 seconds. Scripts
were not changed: they already wait for a debuff to run out. Item 5 has since tightened this.

## 10. Scripted members should not break mesmerize

Scripted and auto-repeating characters should not damage a mesmerized monster and wake it.
Debuffing one is allowed. When it is time to wake it, a warrior, if one is present, should
normally taunt it first and be the one to break it.
