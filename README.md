# Train to Zone

A top-down, single-player party game for macOS built around classic late-90s MMO group
mechanics: tank / healer / crowd control, pulling singles out of a camp, feign-death splits,
mesmerize that breaks on damage, charm that breaks when it wants to, snaring runners, and a
ten-second heal you have to start before you need it.

You run a guild. Pick six (twelve for raids), enter a scenario, kill the named monster.
You drive one character at a time; everyone else follows a script you can edit.

## Run

```bash
swift run TrainToZone
```

```bash
./scripts/make-app.sh
```

```bash
./scripts/play.sh
```

The second builds `dist/Train to Zone.app`. The third builds it and launches it, quitting any
copy already running (`--no-build` launches the last build as it is). Saves live in
`~/Library/Application Support/TrainToZone/save.json`.

## Controls

| | |
|---|---|
| Click a party member (or their frame), [ / ] | take control of them |
| Arrow keys (hold), or right-click ground | move. Two arrows together go diagonally |
| Click monster | target it |
| T or F8 | target the nearest monster |
| Y or Tab | cycle through nearby monsters |
| U, or Shift-click | cycle through / pick a friendly target. Heals and buffs go to it |
| / | show or hide the key list in battle. Drag its title bar to move it; ▾ folds it |
| A | auto-attack on / off. It never turns on by itself |
| Shift + 1–9 | auto-repeat that ability whenever it is ready (also in its right-click menu) |
| 1–9, 0 | abilities. Heals and buffs land on whoever is under the cursor. Right-click a button to cast it as a lower level |
| H | camp here: the party holds this spot and only fights what reaches it |
| F | follow me |
| G | everyone attack my target |
| R | release control: everyone runs their script |
| D | duck / stand. Ducking breaks the spell you are casting, and you cannot cast until you stand (D again, X, or walk) |
| , | sit / stand. Sitting restores mana and health far faster, and makes monsters more inclined to attack you |
| X / S | stand up / stop |
| Space, − / = | pause, speed. Orders can be given while paused |
| M | sound on / off |

Each character can also have its own hotkeys: lists of slash commands such as
`/assist; /autoattack; /cast burst-of-flame`, bound to a key or fired by a trigger like the start
of combat. Edit them under Hotkeys in the guild hall; "Show commands" lists the language.

Party frames list each character's buffs in green and afflictions in red, with time left; the
target frame does the same for your target. There are no spell slots: the numbered bar holds the first ten abilities,
and lasting buffs and anything else sit in the Spells menu beside it.

Set a camp with H and a scripted puller (the monk by default) will fetch monsters by itself.

## Layout

- `Sources/GameCore` — the whole game as a deterministic simulation with no UI imports.
  State changes only through `Simulation.enqueue(Command)` and `step(dt)`, with one seeded RNG.
  That is the seam for multiplayer: send commands, not state.
  - `Sim.swift` combat, hate, spells · `SimAI.swift` monsters, pets, party scripts, pulling
  - `SpellLadders.swift` is generated from `docs/eq-spells/ladders.txt` by `scripts/gen-ladders.py`
  - `Abilities.swift`, `Classes.swift`, `Items.swift`, `Zones.swift` — all content is data
- `Sources/TrainToZone` — SpriteKit battle view and SwiftUI menus. `Sprites.swift` draws the pixel art
  from text grids and `Audio.swift` synthesizes every sound; there are no asset files.
- `Sources/simcheck` — headless harness that plays scenarios with a fully scripted party:

```bash
swift run -c release simcheck all
```

`TrainToZone --sheet out.png` writes every sprite to one image.
`simcheck <scenario> <level> <seed> <minutes> -v` prints the combat log; `-d` traces the party.
`simcheck queue`, `range`, `macro`, `buffs`, `pl`, `spells`, `ladder druid`, `heal`, `healroles`, `rogue`, `tactics`, `petmez`, `petattack`, `mezwake`, `tap` and others are focused checks; see the bottom of `Sources/simcheck/main.swift`.
