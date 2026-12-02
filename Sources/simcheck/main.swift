import Foundation
import GameCore

// Headless harness: runs scenarios with a fully scripted party and reports how it went.
// usage: simcheck [scenarioID|all] [level] [seed] [minutes]

let args = CommandLine.arguments
let which = args.count > 1 ? args[1] : "all"
let levelArg = args.count > 2 ? Int(args[2]) : nil
let seed = args.count > 3 ? UInt64(args[3]) ?? 1 : 1
let minutes = args.count > 4 ? Double(args[4]) ?? 40 : 40

func makeParty(level: Int, size: Int) -> [Character] {
    let six: [(String, Race, ClassKind)] = [
        ("Brakka", .ogre, .warrior), ("Sister Ione", .dwarf, .cleric), ("Vell", .highElf, .enchanter),
        ("Tam", .human, .monk), ("Oriss", .lorekin, .wizard), ("Fern", .woodElf, .druid),
    ]
    let more: [(String, Race, ClassKind)] = [
        ("Hale", .human, .paladin), ("Mother Ysa", .human, .cleric), ("Grol", .troll, .shaman),
        ("Pip", .halfling, .rogue), ("Lyre", .halfElf, .bard), ("Zeth", .darkElf, .necromancer),
    ]
    var rng = RNG(seed: 99)
    return (six + more).prefix(size).map { n, r, c in
        var ch = Character(name: n, race: r, cls: c, level: level)
        ch.outfit(level: level, rng: &rng)
        ch.autoSpend()
        return ch
    }
}

func run(_ s: Scenario) {
    let lvl = levelArg ?? (s.levels.lowerBound + s.levels.upperBound + 1) / 2
    let party = makeParty(level: lvl, size: s.maxParty)
    let sim = Simulation(scenario: s, party: party, seed: seed)
    sim.enqueue(.mode(.hold))
    var steps = 0
    let maxSteps = Int(minutes * 600)
    while sim.outcome == nil && steps < maxSteps { sim.step(0.1); steps += 1 }
    let out = sim.outcome.map { "\($0)" } ?? "timeout"
    let lv = sim.characters.map { "\($0.character!.cls.info.short)\($0.level)\($0.alive ? "" : "†")" }.joined(separator: " ")
    print(String(format: "%-8@ L%-2d %-8@ %5.1f min  kills %3d  deaths %2d  loot %2d  [%@]", s.id, lvl, out, sim.time / 60, sim.kills, sim.deaths, sim.loot.count, lv))
    if args.contains("-v") { for l in sim.log.suffix(60) { print("   ", l) } }
}

for z in World.zones {
    for s in z.scenarios where which == "all" || which == s.id { run(s) }
}

if args.contains("-d"), let s = World.scenario(which) {
    let lvl = levelArg ?? (s.levels.lowerBound + s.levels.upperBound + 1) / 2
    let sim = Simulation(scenario: s, party: makeParty(level: lvl, size: s.maxParty), seed: seed)
    sim.enqueue(.mode(.hold))
    for i in 0..<Int(minutes * 600) where sim.outcome == nil {
        sim.step(0.1)
        if i % 300 == 0 {
            print(String(format: "t=%.0f engaged=%d kills=%d", sim.time, sim.engaged.count, sim.kills))
            for a in sim.characters {
                print(String(format: "   %-12@ hp%3.0f mana%3.0f pos(%.1f,%.1f) pull=%@ feign=%d cast=%@ goal=%@", a.name, a.hpPct, a.manaPct, a.pos.x, a.pos.y, "\(a.pull)", a.feigned ? 1 : 0, a.cast?.ability.name ?? "-", "\(String(describing: a.moveGoal))"))
            }
        }
    }
}
