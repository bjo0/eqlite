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

## 10. Scripted members should not break mesmerize (done)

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

## 11. Voices read key names and punctuation aloud (done, not yet re-recorded)

Some spoken lines contain the name of a key as if it were dialogue. Edda on the Lower Slope says
"Now sit down. Comma." because the field-book note names the sit key. Other field-book notes name
keys the same way (T, A, G, H, E, J). Decide how a key should sound when spoken ("press comma to
sit"), or keep key names out of what is sent to the voice and show them only in the text, then
remake the affected lines.

Done in the script: acting.txt takes {shown|said}, so the text keeps "Comma." and the voice is sent
"The comma key." Six field-book notes use it (walk, sit, both crowd notes, camp, object). They keep
their old recordings until `scripts/voices.py make --only act1` is run again.

## 12. "Quests here" tracker does not update (done)

On the Lower Slope the tracker in the corner stayed at "Orc Pawns slain on the Lower Slope 0/5"
after five pawns were dead, while the journal (J) showed 5/5 and the step ticked. The tracker
should follow the same counts as the journal, and move on to the next step ("Report to Edda
Rourke") when one is finished.

Done: the tracker was never redrawn during a fight. It now follows the fight, and lists every goal
of a step that has something to do in the zone, so "Report to Edda Rourke" is there to see.

## 13. First death: a voice explains dying, and dying costs experience above level 5 (done)

The first time anyone in the guild dies, a voiced line (field book, most likely Edda) explains what
death means here. Above level 5, each death should cost a small amount of experience, as a
disincentive that adds stakes. Check what the rules do today (see "Rewards and penalties" in
docs/formulas-and-status.md) and settle the size of the loss and whether it can cost a level.

Done: above level 5 a death costs 5% of the current level's experience and never a level. It
replaces the old 10% loss on a wipe. Edda's field-book note appears on the first death. The note is voiced.

## 14. Enchanter animations only attack when their owner is hit (done)

With the engage rule on "on my call", a pet ignored the monster its owner was auto-attacking until
that monster turned on the owner. A pet now goes for what its owner is swinging at straight away,
under every rule (`simcheck petattack`). Casting on a monster or calling a target (G) already sent it.
