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

The second builds `dist/Train to Zone.app`. Saves live in
`~/Library/Application Support/TrainToZone/save.json`.

## Controls

| | |
|---|---|
| Click a party member (or their frame), Q / E | take control of them |
| Right-click ground / monster | move / attack |
| Click monster, Tab | target |
| 1–9, 0 | abilities. Heals and buffs land on whoever is under the cursor |
| H | camp here: the party holds this spot and only fights what reaches it |
| F | follow me |
| G | everyone attack my target |
| A | release control: everyone runs their script |
| , | sit / stand. Sitting restores mana and health far faster, and makes you the first thing monsters attack |
| X / S | stand up / stop |
| Space, − / = | pause, speed. Orders can be given while paused |
| M | sound on / off |

Set a camp with H and a scripted puller (the monk by default) will fetch monsters by itself.

## Layout

- `Sources/GameCore` — the whole game as a deterministic simulation with no UI imports.
  State changes only through `Simulation.enqueue(Command)` and `step(dt)`, with one seeded RNG.
  That is the seam for multiplayer: send commands, not state.
  - `Sim.swift` combat, hate, spells · `SimAI.swift` monsters, pets, party scripts, pulling
  - `Abilities.swift`, `Classes.swift`, `Items.swift`, `Zones.swift` — all content is data
- `Sources/TrainToZone` — SpriteKit battle view and SwiftUI menus. `Sprites.swift` draws the pixel art
  from text grids and `Audio.swift` synthesizes every sound; there are no asset files.
- `Sources/simcheck` — headless harness that plays scenarios with a fully scripted party:

```bash
swift run -c release simcheck all
```

`simcheck <scenario> <level> <seed> <minutes> -v` prints the combat log; `-d` traces the party.
`simcheck queue`, `simcheck range` and `simcheck pl` are focused checks for walking into range and for power-leveling.
